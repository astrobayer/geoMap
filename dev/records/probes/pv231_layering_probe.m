function R = pv231_layering_probe(outDir)
%PV231_LAYERING_PROBE  Can a field be drawn over an image with today's code?
%
%   SYNTAX
%     R = PV231_LAYERING_PROBE()
%     R = PV231_LAYERING_PROBE(OUTDIR)
%
%   DESCRIPTION
%     PV-231's first step, and the one that decides the shape of batch K.
%     The row asks for a data field over a caller-supplied image with an
%     opacity that follows |value|. Before any API is designed this
%     MEASURES what the present code does when asked for it, case by
%     case, against the RASTER rather than against another conversion
%     (the PV-210/PV-215 lesson):
%
%       C0  baselines: the image alone, the field alone (opaque), and the
%           opacity rendered as a grey field, on one page.
%       C1  a second GEO.BASEMAP call on the image's axes. Read from the
%           source, the call is IDEMPOTENT and replaces the surface; this
%           counts the surfaces and compares the raster to the field alone.
%       C1b the same with the field cut to NaN where |Z| < 0.3: does the
%           image show through the hole, or the axes background?
%       C2  the field drawn by hand as a second surface at z = 0.5 above
%           the image, AlphaData = min(1, |Z|/2). The composite is held to
%           a*F + (1-a)*I, with F, I and a each read from their own render.
%       C3  GEO.COLORBAR on the C2 axes, without and with an explicit
%           scale: which layer does the bar describe?
%       C4  the whole route through GEO.ANIMATE: the field as the stack,
%           the image put UNDER it at z = -0.5 by FrameFcn and the
%           basemap's AlphaData set from |Z|. Three frames, rendered twice;
%           the two files are compared frame by frame.
%       C5  GEO.MAP given a GEO.IMAGEGRID, with and without a colour bar.
%       C6  GEO.ANIMATE asked for a SOUTH polar map. Its CRS option is a
%           string, and polarstereographic's hemisphere is an option.
%       C7  R-070 left 8.3 % of C2's pixels outside the 3-level budget,
%           with a candidate it did not measure: pixels that straddle a
%           cell edge. The first form of this case (R-071) found NO pixel
%           inside one cell at 72 dpi - a rim cell is ~3 px wide - so it
%           could not fire. It now renders the same page at 72, 144 and 288
%           dpi: every cell in its own colour splits the residual into
%           one-cell and edge pixels, and if the candidate is right the
%           over-budget share falls about by half per doubling.
%       C8  GraphicsSmoothing off. R-071 measured C2's numbers to the last
%           digit with it off, so this now reports directly whether the
%           renders differ at all.
%
%     The fixture is synthetic and north polar (Greenland's projection):
%     a grey checkerboard as the image, a -6 m bump and a +2 m bump as the
%     field, on a 1-degree cell grid from 60.5 to 89.5 N.
%
%   INPUTS
%     outDir  (1,1) string  [tempname]  Folder for the PNGs and GIFs, so a
%                                       reviewer can look at what was
%                                       measured. Created when absent.
%
%   OUTPUTS
%     R  (1,1) struct  One field per case, each a struct of the numbers
%                      printed for it, plus an Error field holding the
%                      identifier and message when the case raised.
%
%   OPTIONS
%     None.
%
%   ACCURACY
%     Not a numerical function: it renders and compares. The C2 residual
%     carries two known terms - the grey render quantises a to 1/255, and
%     the renderer blends in 8 bits - so a few levels of residual are the
%     instrument, not a finding. The 3-level band reported beside the
%     maximum is that budget, stated before the run rather than after it.
%     Edge pixels are excluded by a 2-pixel erosion of the map's interior,
%     because antialiasing at the rim is neither layer.
%
%   ERRORS
%     None of its own. Every case runs inside try/catch and REPORTS what
%     it caught, because a refusal is a result here, not a failure.
%
%   EXAMPLE
%     R = pv231_layering_probe("C:\temp\pv231");
%
%   LIMITATIONS
%     It measures today's behaviour; it designs nothing. C2 and C4 reach
%     the surface handle through GEO.INTERNAL.LAYOUT, which no user code
%     should - that they work at all is the finding, not a recommendation.
%     The synthetic image is opaque; a real backdrop's own alpha is
%     covered by GEO.IMAGEGRID's tests, not here.
%
%   See also GEO.BASEMAP, GEO.IMAGEGRID, GEO.ANIMATE, GEO.COLORBAR.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 27-Oct-2026 | Claude (Anthropic)

arguments
    outDir (1,1) string = string(tempname)
end
if ~isfolder(outDir)
    mkdir(outDir);
end
fprintf('PV-231 probe | MATLAB %s | %s\n', version, computer);
fprintf('output folder: %s\n', outDir);

fx = fixture();
R = struct('Fixture', rmfield(fx, {'IG', 'Gd', 'Gnan', 'Ga', 'Cmap'}));

% ---- C0 ---------------------------------------------------------------
[Ri, Hi] = renderBasemap(fx.IG, fx.Crs, {});
[Rd, Hd] = renderBasemap(fx.Gd, fx.Crs, fx.DataOpts);
[Ra, Ha] = renderBasemap(fx.Ga, fx.Crs, fx.AlphaOpts);
inside = interiorOf(Ri);
c0.FrameSize = size(Ri, 1:2);
c0.InteriorPixels = nnz(inside);
c0.MeshesAgree = isequaln(Hi.Surface.XData, Hd.Surface.XData) ...
    && isequaln(Hi.Surface.YData, Hd.Surface.YData);
c0.ImageCDataClass = class(Hi.Surface.CData);
c0.DataCDataClass = class(Hd.Surface.CData);
report('C0 baselines', c0);
R.C0 = c0;
save3(outDir, "c0_image", Ri);
save3(outDir, "c0_field", Rd);
save3(outDir, "c0_alpha", Ra);

% ---- C1 ---------------------------------------------------------------
c1 = struct();
try
    [fig, ax] = newAxes();
    geo.basemap(fx.IG, fx.Crs, Parent = ax);
    c1.SurfacesAfterImage = countSurfaces(ax);
    geo.basemap(fx.Gd, fx.Crs, fx.DataOpts{:}, Parent = ax);
    c1.SurfacesAfterField = countSurfaces(ax);
    base = geo.internal.layout("data", ax, "basemap");
    c1.RegistryIsImage = base.IsImage;
    R1 = grab(fig);
    [c1.PixelsDifferingFromFieldAlone, c1.MaxLevelFromFieldAlone] = ...
        compare(R1, Rd, inside);
    save3(outDir, "c1_second_basemap", R1);
catch err
    c1.Error = errText(err);
end
close all force
report('C1 second geo.basemap on the image axes', c1);
R.C1 = c1;

% ---- C1b --------------------------------------------------------------
c1b = struct();
try
    [fig, ax] = newAxes();
    geo.basemap(fx.IG, fx.Crs, Parent = ax);
    geo.basemap(fx.Gnan, fx.Crs, fx.DataOpts{:}, Parent = ax);
    R1b = grab(fig);
    hole = inside & all(Ra < 0.15 * 255, 3);
    c1b.HolePixels = nnz(hole);
    c1b.HoleShowsImage = nnz(hole & all(abs(double(R1b) - double(Ri)) <= 3, 3));
    c1b.HoleShowsBackground = nnz(hole & all(R1b >= 252, 3));
    save3(outDir, "c1b_nan_hole", R1b);
catch err
    c1b.Error = errText(err);
end
close all force
report('C1b the field cut to NaN, over the image', c1b);
R.C1b = c1b;

% ---- C2 ---------------------------------------------------------------
c2 = struct();
try
    [fig, ax] = newAxes();
    [~, ~, Hs] = geo.basemap(fx.IG, fx.Crs, Parent = ax);
    A = alphaOf(Ha.Surface.CData);
    over = surface('Parent', ax, 'XData', Hs.Surface.XData, ...
        'YData', Hs.Surface.YData, ...
        'ZData', 0.5 * ones(size(Hs.Surface.XData)), ...
        'CData', Hd.Surface.CData, 'FaceColor', 'flat', ...
        'EdgeColor', 'none', 'FaceLighting', 'none', ...
        'FaceAlpha', 'flat', 'AlphaDataMapping', 'none', ...
        'AlphaData', A .* double(Hd.Surface.AlphaData));
    c2.Renderer = string(fig.Renderer);
    c2.SurfacesOnAxes = countSurfaces(ax);
    R2 = grab(fig);
    a = double(Ra(:, :, 1)) / 255;
    E = a .* double(Rd) + (1 - a) .* double(Ri);
    res = abs(double(R2) - E);
    res = max(res, [], 3);
    res = res(inside);
    c2.ResidualMedian = median(res);
    c2.ResidualP99 = quantileOf(res, 0.99);
    c2.ResidualMax = max(res);
    c2.FractionWithin3Levels = mean(res <= 3);
    clearPx = inside & a < 0.01;
    c2.TransparentPixels = nnz(clearPx);
    c2.TransparentShowImage = nnz(clearPx & all(abs(double(R2) - double(Ri)) <= 3, 3));
    save3(outDir, "c2_hand_surface", R2);
    save3(outDir, "c2_expected", uint8(round(E)));

    % ---- C3, on the same axes ----------------------------------------
    c3 = struct();
    try
        geo.colorbar(ax);
        cb = geo.internal.layout("data", ax, "colorbar");
        c3.DefaultBar = "drawn";
        c3.DefaultBarCLim = cb.CLim;
    catch err
        c3.DefaultBar = errText(err);
    end
    try
        geo.colorbar(ax, CLim = fx.CLim, Colormap = fx.Cmap);
        c3.ExplicitBar = "drawn";
        R3 = grab(fig);
        save3(outDir, "c3_with_bar", R3);
    catch err
        c3.ExplicitBar = errText(err);
    end
    c3.OverlayStillThere = isgraphics(over);
    report('C3 geo.colorbar over the C2 composite', c3);
    R.C3 = c3;
catch err
    c2.Error = errText(err);
end
close all force
report('C2 the field by hand at z = 0.5, alpha = min(1,|Z|/2)', c2);
R.C2 = c2;

% ---- C4 ---------------------------------------------------------------
c4 = struct();
try
    T = 3;
    for k = T:-1:1
        stack(k) = geo.grid(fx.Lon, fx.Lat(:), fx.Z * k / T, ...
            Registration = "cell", Units = "m");
        Gak = geo.grid(fx.Lon, fx.Lat(:), min(1, abs(fx.Z * k / T) / 2), ...
            Registration = "cell");
        [~, Hak] = renderBasemap(Gak, fx.Crs, fx.AlphaOpts);
        alphas{k} = alphaOf(Hak.Surface.CData);
    end
    seen = struct('Bar', false(1, T), 'Mesh', false(1, T));
    under = struct('X', Hi.Surface.XData, 'Y', Hi.Surface.YData, ...
        'C', Hi.Surface.CData);
    args = {'CRS', "polarstereographic", 'Width', 5, 'Height', 5, ...
        'Units', "inches", 'Resolution', 72, ...
        'GeoArgs', {'Basemap', struct('Colormap', fx.Cmap, ...
            'CLim', fx.CLim, 'Hillshade', "off")}, ...
        'FrameFcn', @(ax, k) underlay(ax, k)};
    f1 = fullfile(outDir, "c4_route_a.gif");
    f2 = fullfile(outDir, "c4_route_b.gif");
    H4 = geo.animate(stack, f1, args{:});
    geo.animate(stack, f2, args{:});
    c4.NumFrames = H4.NumFrames;
    c4.FrameSize = H4.FrameSize;
    c4.CLim = H4.CLim;
    c4.BarOnEveryFrame = all(seen.Bar);
    c4.MeshMatchedEveryFrame = all(seen.Mesh);
    A1 = imread(f1, 'Frames', 'all');
    A2 = imread(f2, 'Frames', 'all');
    c4.RerenderIdentical = isequal(A1, A2);
    c4.PixelsDifferingBetweenRenders = nnz(A1 ~= A2);
catch err
    c4.Error = errText(err);
end
report('C4 geo.animate, image under the field by FrameFcn', c4);
R.C4 = c4;

% ---- C5 ---------------------------------------------------------------
c5 = struct();
for withBar = [true false]
    key = "ColorbarOn";
    if ~withBar
        key = "ColorbarOff";
    end
    try
        [fig, ax] = newAxes();
        geo.map(fx.IG, fx.Crs, Parent = ax, Colorbar = withBar, ...
            Coastline = false);
        c5.(key) = "drawn";
    catch err
        c5.(key) = errText(err);
    end
end
close all force
report('C5 geo.map given a geo.imageGrid', c5);
R.C5 = c5;

% ---- C6 ---------------------------------------------------------------
c6 = struct();
try
    south = geo.crs("polarstereographic", Hemisphere = "south");
    latS = -fliplr(fx.Lat);
    Gs = geo.grid(fx.Lon, latS(:), flipud(fx.Z), Registration = "cell");
    hemi = strings(1, 0);
    geo.animate(Gs, fullfile(outDir, "c6_south.gif"), ...
        CRS = "polarstereographic", Width = 3, Height = 3, ...
        Units = "inches", Resolution = 50, ...
        GeoArgs = {'CRS', south, 'Coastline', false}, ...
        FrameFcn = @(ax, ~) noteHemisphere(ax));
    c6.Result = "drawn";
    c6.HemisphereDrawn = hemi;
catch err
    c6.Result = errText(err);
end
try
    geo.animate(Gs, fullfile(outDir, "c6_struct.gif"), CRS = south, ...
        Width = 3, Height = 3, Units = "inches", Resolution = 50);
    c6.CrsStruct = "accepted";
catch err
    c6.CrsStruct = errText(err);
end
report('C6 geo.animate asked for a south polar map', c6);
R.C6 = c6;

% ---- C7, C8: R-070's unexplained 8.3 % ------------------------------
for dpi = [72 144 288]
    R.("C7_r" + dpi) = atResolution(fx, dpi, outDir);
    report(sprintf('C7 at %d dpi: residual by cell purity and by ring', dpi), ...
        R.("C7_r" + dpi));
end
R.C8 = smoothingOff(fx, Ri, outDir);
report('C8 does GraphicsSmoothing off change the render at all', R.C8);
close all force

fprintf('\nPV-231 probe complete.\n');

    function underlay(ax, k)
        %UNDERLAY  The image under the field, and the field's opacity.
        b = geo.internal.layout("data", ax, "basemap");
        seen.Mesh(k) = isequaln(b.Surface.XData, under.X) ...
            && isequaln(b.Surface.YData, under.Y);
        b.Surface.AlphaData = alphas{k} .* double(b.Surface.AlphaData);
        surface('Parent', ax, 'XData', under.X, 'YData', under.Y, ...
            'ZData', -0.5 * ones(size(under.X)), 'CData', under.C, ...
            'FaceColor', 'flat', 'EdgeColor', 'none', ...
            'FaceLighting', 'none');
        seen.Bar(k) = ~isempty(geo.internal.layout("data", ax, "colorbar"));
    end

    function noteHemisphere(ax)
        %NOTEHEMISPHERE  Which hemisphere the frame was actually drawn in.
        b = geo.internal.layout("data", ax, "basemap");
        hemi(end + 1) = string(b.Crs.Hemisphere);
    end
end

% ======================================================================
function fx = fixture()
%FIXTURE  Grid, image, field and opacity, all on one cell grid.
fx.Lon = -179.5:1:179.5;
fx.Lat = 60.5:1:89.5;
[LON, LAT] = meshgrid(fx.Lon, fx.Lat);
% A checkerboard of two greys: never white, so every interior pixel of
% the image render is distinguishable from the white axes background.
t = 0.35 + 0.3 * mod(floor((LON + 180) / 15) + floor((LAT - 60) / 5), 2);
fx.IG = geo.imageGrid(fx.Lon, fx.Lat, repmat(t, 1, 1, 3), ...
    Registration = "cell", Source = "pv231 probe");
% A loss bump and a gain bump, so both ends of the asymmetric scale and
% a wide near-zero region (the part that should go transparent) appear.
fx.Z = -6 * bump(LON, LAT, -45, 72, 6) + 2 * bump(LON, LAT, 60, 75, 5);
fx.Crs = geo.crs("polarstereographic");
fx.CLim = [-6 2];
fx.Cmap = scaleMap(fx.CLim);
fx.Gd = geo.grid(fx.Lon, fx.Lat(:), fx.Z, Registration = "cell", Units = "m");
Zn = fx.Z;
Zn(abs(Zn) < 0.3) = NaN;
fx.Gnan = geo.grid(fx.Lon, fx.Lat(:), Zn, Registration = "cell", Units = "m");
fx.Ga = geo.grid(fx.Lon, fx.Lat(:), min(1, abs(fx.Z) / 2), ...
    Registration = "cell");
fx.DataOpts = {'Colormap', fx.Cmap, 'CLim', fx.CLim, 'Hillshade', "off"};
% 256 greys over [0 1], so the render's red channel IS the opacity to
% 1/255 - the one quantisation the C2 residual budget names.
fx.AlphaOpts = {'Colormap', gray(256), 'CLim', [0 1], 'Hillshade', "off"};
end

function b = bump(LON, LAT, lon0, lat0, sigmaDeg)
%BUMP  A Gaussian in great-circle distance, degrees.
c = sind(LAT) * sind(lat0) + cosd(LAT) * cosd(lat0) .* cosd(LON - lon0);
d = acosd(min(1, max(-1, c)));
b = exp(-d .^ 2 / (2 * sigmaDeg ^ 2));
end

function cmap = scaleMap(cLim)
%SCALEMAP  The reference film's scale: dark red to white at 0 to blue.
v = linspace(cLim(1), cLim(2), 256).';
knots = [-6 -4 -2 -0.5 0 2];
rgb = [0.15 0.02 0.10; 0.60 0.05 0.10; 0.95 0.45 0.10; ...
       0.98 0.85 0.45; 1 1 1; 0.35 0.70 0.95];
cmap = interp1(knots, rgb, v);
end

function [RGB, H] = renderBasemap(G, crs, opts, smooth, dpi)
%RENDERBASEMAP  One basemap alone on the probe's page, rendered.
arguments
    G
    crs
    opts cell
    smooth (1,1) string = "on"
    dpi (1,1) double = 72
end
[fig, ax] = newAxes(smooth);
cleanup = onCleanup(@() close(fig));
[~, ~, H] = geo.basemap(G, crs, opts{:}, Parent = ax);
RGB = grab(fig, dpi);
H.Surface = struct('XData', H.Surface.XData, 'YData', H.Surface.YData, ...
    'CData', H.Surface.CData, 'AlphaData', H.Surface.AlphaData);
end

function [fig, ax] = newAxes(smooth)
%NEWAXES  The probe's one page. Sized in POINTS after creation (PV-207).
%   SMOOTH is the figure's GraphicsSmoothing; only C8 turns it off.
arguments
    smooth (1,1) string = "on"
end
fig = figure('Visible', 'off', 'Color', 'w', 'GraphicsSmoothing', char(smooth));
fig.Units = 'points';
fig.Position = [20 20 360 360];
fig.PaperPositionMode = 'auto';
ax = axes('Parent', fig, 'Units', 'normalized', ...
    'Position', [0.05 0.05 0.9 0.9]);
end

function RGB = grab(fig, dpi)
%GRAB  The raster, from print rather than the screen (D-036).
arguments
    fig
    dpi (1,1) double = 72
end
drawnow;
RGB = print(fig, '-RGBImage', sprintf('-r%d', dpi));
end

function in = interiorOf(Ri)
%INTERIOROF  The image's interior, eroded 2 px so no rim pixel counts.
in = any(Ri < 250, 3);
in = conv2(double(in), ones(5), 'same') == 25;
end

function A = alphaOf(C)
%ALPHAOF  The opacity carried by a grey render's first channel.
A = double(C(:, :, 1));
if isinteger(C)
    A = A / 255;
end
end

function n = countSurfaces(ax)
%COUNTSURFACES  Surfaces among the axes' own children.
n = nnz(arrayfun(@(h) isa(h, 'matlab.graphics.primitive.Surface'), ...
    ax.Children));
end

function [n, worst] = compare(A, B, inside)
%COMPARE  Interior pixels that differ, and by how much at worst.
d = max(abs(double(A) - double(B)), [], 3);
n = nnz(d(inside) > 0);
worst = max(d(inside));
end

function q = quantileOf(x, p)
%QUANTILEOF  Order statistic without the Statistics Toolbox.
x = sort(x(:));
q = x(max(1, ceil(p * numel(x))));
end

function save3(outDir, name, RGB)
%SAVE3  Keep the render so a reviewer can look at it.
imwrite(RGB, fullfile(outDir, name + ".png"));
end

function s = errText(err)
%ERRTEXT  A caught refusal, as a result.
s = "ERROR " + string(err.identifier) + ": " + string(err.message);
end

function report(title, s)
%REPORT  One case, every field, one line each.
fprintf('\n== %s\n', title);
names = string(fieldnames(s)).';
for f = names
    v = s.(f);
    if isnumeric(v) || islogical(v)
        txt = mat2str(v, 6);
    else
        txt = strjoin(string(v), " | ");
    end
    fprintf('  %-32s %s\n', f, txt);
end
end

function s = atResolution(fx, dpi, outDir)
%ATRESOLUTION  C2's comparison at one resolution, split by cell purity.
%   The candidate for R-070's 8.3 %: a pixel straddling a cell edge is
%   antialiased in every render, and the product of two antialiased renders
%   is not the antialiased product. A pixel whose 3x3 neighbourhood lies in
%   one cell has no edge to blend, so if the candidate is right its
%   residual sits inside the 3-level budget, the excess lives on edges, and
%   the edge share - and with it the over-budget share - falls about by half
%   per doubling of the resolution.
s = struct();
try
    [Ri, Hi] = renderBasemap(fx.IG, fx.Crs, {}, "on", dpi);
    [Rd, Hd] = renderBasemap(fx.Gd, fx.Crs, fx.DataOpts, "on", dpi);
    [Ra, Ha] = renderBasemap(fx.Ga, fx.Crs, fx.AlphaOpts, "on", dpi);
    R2 = composite(fx, Hi, Hd, Ha, "on", dpi);
    [nLat, nLon] = deal(numel(fx.Lat), numel(fx.Lon));
    idx = reshape(0:nLat * nLon - 1, nLat, nLon);
    % Each cell its own colour, exactly: an image is drawn from its uint8
    % bands with no colour scale in between, so equal colour means one
    % cell. Blue is held at 40 so no cell is white like the background.
    rgb = uint8(cat(3, mod(idx, 256), floor(idx / 256), 40 * ones(nLat, nLon)));
    ig = geo.imageGrid(fx.Lon, fx.Lat, rgb, Registration = "cell", ...
        Source = "pv231 cell id");
    Rid = renderBasemap(ig, fx.Crs, {}, "on", dpi);
    inside = interiorOf(Ri);
    pure = inside & sameAsNeighbours(Rid);
    edge = inside & ~pure;
    res = blendResidual(R2, Rd, Ri, Ra);
    s.FrameSize = size(Ri, 1:2);
    s.InteriorPixels = nnz(inside);
    s.PureShare = nnz(pure) / nnz(inside);
    [~, ~, ~, s.AllWithin3] = stats(res(inside));
    [s.PureMedian, s.PureP99, s.PureMax, s.PureWithin3] = stats(res(pure));
    [s.EdgeMedian, s.EdgeP99, s.EdgeMax, s.EdgeWithin3] = stats(res(edge));
    over = inside & res > 3;
    s.OverBudgetShare = nnz(over) / nnz(inside);
    s.OverBudgetOnEdges = nnz(over & edge) / max(1, nnz(over));
    % Three rings of equal width out from the pole, which sits at the
    % interior's centroid on a polar map: cells shrink toward it.
    [rr, cc] = ndgrid(1:size(res, 1), 1:size(res, 2));
    rho = hypot(rr - mean(rr(inside)), cc - mean(cc(inside)));
    edges = linspace(0, max(rho(inside)) * (1 + eps), 4);
    for k = 1:3
        ring = inside & rho >= edges(k) & rho < edges(k + 1);
        s.("Ring" + k + "Within3") = mean(res(ring) <= 3);
        s.("Ring" + k + "PureShare") = nnz(ring & pure) / max(1, nnz(ring));
    end
    save3(outDir, "c7_composite_r" + dpi, R2);
    save3(outDir, "c7_cell_id_r" + dpi, Rid);
catch err
    s.Error = errText(err);
end
end

function s = smoothingOff(fx, RiOn, outDir)
%SMOOTHINGOFF  Whether GraphicsSmoothing off changes the printed raster.
%   R-071 found C2's residual identical to the last digit with smoothing
%   off, which says the variable was never varied, not that edges are
%   innocent. This reports the difference itself.
s = struct();
try
    [Ri, Hi] = renderBasemap(fx.IG, fx.Crs, {}, "off");
    [Rd, Hd] = renderBasemap(fx.Gd, fx.Crs, fx.DataOpts, "off");
    [Ra, Ha] = renderBasemap(fx.Ga, fx.Crs, fx.AlphaOpts, "off");
    R2 = composite(fx, Hi, Hd, Ha, "off", 72);
    s.ImagePixelsDifferingFromSmoothed = nnz(any(Ri ~= RiOn, 3));
    inside = interiorOf(Ri);
    res = blendResidual(R2, Rd, Ri, Ra);
    [s.Median, s.P99, s.Max, s.Within3] = stats(res(inside));
    save3(outDir, "c8_smoothing_off", R2);
catch err
    s.Error = errText(err);
end
end

function R2 = composite(fx, Hi, Hd, Ha, smooth, dpi)
%COMPOSITE  C2's layering - the image, the field above at alpha - rendered.
[fig, ax] = newAxes(smooth);
cleanup = onCleanup(@() close(fig));
geo.basemap(fx.IG, fx.Crs, Parent = ax);
surface('Parent', ax, 'XData', Hi.Surface.XData, ...
    'YData', Hi.Surface.YData, ...
    'ZData', 0.5 * ones(size(Hi.Surface.XData)), ...
    'CData', Hd.Surface.CData, 'FaceColor', 'flat', ...
    'EdgeColor', 'none', 'FaceLighting', 'none', ...
    'FaceAlpha', 'flat', 'AlphaDataMapping', 'none', ...
    'AlphaData', alphaOf(Ha.Surface.CData) .* double(Hd.Surface.AlphaData));
R2 = grab(fig, dpi);
end

function res = blendResidual(R2, Rd, Ri, Ra)
%BLENDRESIDUAL  Per-pixel worst channel of |composite - (a*F + (1-a)*I)|.
a = double(Ra(:, :, 1)) / 255;
E = a .* double(Rd) + (1 - a) .* double(Ri);
res = max(abs(double(R2) - E), [], 3);
end

function same = sameAsNeighbours(Rid)
%SAMEASNEIGHBOURS  Pixels whose 3x3 neighbourhood is one colour.
P = double(Rid(:, :, 1)) + 256 * double(Rid(:, :, 2)) + 65536 * double(Rid(:, :, 3));
same = true(size(P));
for dr = -1:1
    for dc = -1:1
        same = same & circshift(P, [dr dc]) == P;
    end
end
same([1 end], :) = false;
same(:, [1 end]) = false;
end

function [med, p99, worst, within3] = stats(x)
%STATS  The four numbers every residual in this probe is reported by.
if isempty(x)
    [med, p99, worst, within3] = deal(NaN);
    return
end
med = median(x);
p99 = quantileOf(x, 0.99);
worst = max(x);
within3 = mean(x <= 3);
end
