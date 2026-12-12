function R = pv234_film_probe(outDir)
%PV234_FILM_PROBE  What a panel costs as a frame, and what it needs.
%
%   SYNTAX
%     R = PV234_FILM_PROBE()
%     R = PV234_FILM_PROBE(OUTDIR)
%
%   DESCRIPTION
%     PV-234 wants GEO.ANIMATE to render a GEO.PANEL once per frame,
%     under one colour scale pooled over every frame AND every tile,
%     with the PV-232 cursor at the frame's epoch. The row itself says
%     MEASURE, DO NOT PREDICT: the per-frame render time at 1920 x 1080,
%     because 1280 frames multiply it.
%
%     C1 ASKS WHAT MAKES 1920 x 1080. GEO.PANEL decides its own page
%     from rows, columns and TileSize, in points (PV-195); GEO.ANIMATE
%     states a page in centimetres and a Resolution. Those are two
%     statements of one rectangle, and before choosing which one wins
%     the arithmetic has to be checked against a real raster rather than
%     derived on paper.
%
%     C2 IS THE ROW'S OWN MEASUREMENT - build, print and total for a
%     frame of the reference shape, two polar maps and a series, at
%     1920 x 1080. C8 is the same frame against a single-map frame on
%     the same page, which is the ratio a speed budget can be written
%     against; an absolute millisecond figure is not one.
%
%     C3 CARRIES D-036's CRITERION ACROSS. A re-rendered frame is
%     byte-identical for one map; a panel adds a layout, a shared bar
%     and a tile-height correction, each of which settles over a
%     drawnow. If two builds of one spec differ, the film is not
%     reproducible and the row has a problem before it has a design.
%
%     C4 ASKS WHETHER THE CURSOR CAN LIVE ON A TILE AT ALL. A
%     ConstantLine always claims XLim (R-074), and GEO.PANEL links the
%     x limits of its series tiles; an epoch inside the series' own span
%     could still be outside a LINKED view.
%
%     C5 IS THE MISTAKE THE ROW EXISTS TO PREVENT, measured: what a
%     panel's own shared scale does when it is recomputed per frame from
%     that frame's data alone.
%
%     C6 asks what GEO.PANEL does today with a tile whose Data is empty,
%     because PV-234 wants to give that spelling a meaning.
%
%     C7 is the ceiling: one figure kept and only its field and cursor
%     changed. It is not a proposal - it measures what rebuilding costs
%     so the choice is recorded with a number beside it.
%
%     C9 asks what showing a panel does to its page on this screen,
%     which is the measured reason a film would refuse Visible.
%
%   INPUTS
%     outDir  (1,1) string  Where rasters are written. Default: tempdir.
%
%   OUTPUTS
%     R  (1,1) struct  One field per case.
%
%   ACCURACY
%     Not applicable: every number is a measurement of this
%     installation, reported to be read, with no claim asserted.
%
%   ERRORS
%     None raised. Every case catches and reports.
%
%   EXAMPLE
%     R = pv234_film_probe(tempdir);
%
%   LIMITATIONS
%     One MATLAB, one renderer, one screen. The timings are this
%     machine's and transfer only as ratios.
%
%   See also GEO.ANIMATE, GEO.PANEL, GEO.TIMECURSOR, GEO.TIMESERIES,
%   PROBECASE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Oct-2026 | Claude Opus 5 (Anthropic)

arguments
    outDir (1,1) string = string(tempdir)
end

if ~isfolder(outDir)
    mkdir(outDir);
end
R = struct();

fprintf('\n================ PV-234 PROBE ================\n');
fprintf('MATLAB %s\n', version);
sp = get(groot, 'ScreenSize');
fprintf('screen %d x %d px, %g px/inch\n', sp(3), sp(4), ...
    get(groot, 'ScreenPixelsPerInch'));

R.C1 = probeCase('C1 what page makes 1920 x 1080', @() c1_page(outDir));
R.C2 = probeCase('C2 per-frame cost at 1920 x 1080', @c2_cost);
R.C3 = probeCase('C3 is a rebuilt panel frame identical', @c3_identical);
R.C4 = probeCase('C4 a cursor on a linked series tile', @c4_cursor);
R.C5 = probeCase('C5 a per-frame scale, which is the defect', @c5_scale);
R.C6 = probeCase('C6 a tile whose Data is empty', @c6_emptyData);
R.C7 = probeCase('C7 the ceiling: one figure kept', @c7_reuse);
R.C8 = probeCase('C8 panel frame against single-map frame', @c8_ratio);
R.C9 = probeCase('C9 what showing a panel does to its page', @c9_visible);

fprintf('\n================ END ================\n');
end


% ======================================================================
function s = c1_page(outDir)
%C1_PAGE  The panel's page in points, and the pixels it prints to.
%   TileSize is solved for 1920 x 1080 at 150 dpi rather than guessed:
%   a page of 1920 * 72 / 150 = 921.6 pt wide over two columns is
%   460.8 pt a tile.
s = struct();
r = 150;
want = [1920 1080];
tile = want * 72 / r ./ [2 2];        % [cols rows] = [2 2]
H = referencePanel(tile);
s.Tile = tile;
s.PagePoints = H.Page;
geo.internal.figurePage(H.Figure, struct('Width', H.Page(1), ...
    'Height', H.Page(2), 'Units', "points", 'BackgroundColor', []));
RGB = print(H.Figure, '-RGBImage', sprintf('-r%d', r));
s.Pixels = size(RGB, 1:2);
s.Predicted = round(fliplr(H.Page) / 72 * r);
s.PixelsAsPredicted = isequal(s.Pixels, s.Predicted);
s.HitTheTarget = isequal(s.Pixels, fliplr(want));
imwrite(RGB, char(fullfile(outDir, 'c1_panel_frame.png')));
fprintf('  tile %s pt -> page %s pt\n', mat2str(tile), mat2str(H.Page));
fprintf('  printed %s px, predicted %s, as predicted: %d, 1920x1080: %d\n', ...
    mat2str(s.Pixels), mat2str(s.Predicted), s.PixelsAsPredicted, ...
    s.HitTheTarget);
end

% ======================================================================
function s = c2_cost()
%C2_COST  Build, print, total - the row's own measurement.
r = 150;
tile = [1920 1080] * 72 / r ./ [2 2];
nRep = 3;
tBuild = zeros(1, nRep);
tPrint = zeros(1, nRep);
for k = 1:nRep
    t0 = tic;
    H = referencePanel(tile);
    geo.internal.figurePage(H.Figure, struct('Width', H.Page(1), ...
        'Height', H.Page(2), 'Units', "points", 'BackgroundColor', []));
    tBuild(k) = toc(t0);
    t1 = tic;
    RGB = print(H.Figure, '-RGBImage', sprintf('-r%d', r)); %#ok<NASGU>
    tPrint(k) = toc(t1);
    close(H.Figure);
end
s = struct('Build', median(tBuild), 'Print', median(tPrint), ...
    'Total', median(tBuild + tPrint), 'Repeats', nRep);
s.Over1280Frames = 1280 * s.Total;
fprintf('  build %.3f s, print %.3f s, total %.3f s per frame\n', ...
    s.Build, s.Print, s.Total);
fprintf('  1280 frames: %.0f s = %.1f min\n', ...
    s.Over1280Frames, s.Over1280Frames / 60);
end

% ======================================================================
function s = c3_identical()
%C3_IDENTICAL  D-036's criterion, carried from one map to a panel.
tile = [640 360];
A = frameRaster(tile);
B = frameRaster(tile);
s = struct('Size', size(A, 1:2), 'Identical', isequal(A, B));
if ~s.Identical
    d = A ~= B;
    s.DifferingPixels = nnz(any(d, 3));
    s.OfPixels = numel(A) / 3;
else
    s.DifferingPixels = 0;
    s.OfPixels = numel(A) / 3;
end
fprintf('  %s px, identical: %d (%d of %d pixels differ)\n', ...
    mat2str(s.Size), s.Identical, s.DifferingPixels, s.OfPixels);
end

% ======================================================================
function s = c4_cursor()
%C4_CURSOR  A cursor on a series tile, inside a linked panel.
%   Three questions in one figure: does the tile's axes take a cursor at
%   all; is an epoch inside the series' own span still inside the LINKED
%   view; and does the line move the limits it was drawn into.
tile = [640 360];
H = referencePanel(tile);
ax = H.Axes(find(~H.IsMap, 1));
before = ax.XLim;
epochs = [2003.5 2010.0 2016.9];
s = struct('XLimBefore', before, 'Epochs', epochs);
drawn = nan(1, numel(epochs));
after = nan(numel(epochs), 2);
ids = strings(1, numel(epochs));
for k = 1:numel(epochs)
    try
        C = geo.timeCursor(ax, epochs(k), TimeFormat = "decimalyear");
        drawn(k) = C.Cursor.Value;
    catch err
        ids(k) = string(err.identifier);
    end
    after(k, :) = ax.XLim;
end
s.Drawn = drawn;
s.XLimAfter = after;
s.Refusals = ids;
s.LimitsHeld = all(abs(after - before) < 1e-9, 'all');
s.OneObject = numel(findobj(ax, 'Type', 'constantline'));
t0 = tic;
for k = 1:20
    geo.timeCursor(ax, 2005 + k / 24);
end
s.MovePerCall = toc(t0) / 20;
fprintf('  XLim %s -> held: %d, cursors on the axes: %d\n', ...
    mat2str(before), s.LimitsHeld, s.OneObject);
fprintf('  refusals: %s\n', strjoin(ids(strlength(ids) > 0), ', '));
fprintf('  moving it costs %.1f ms a call\n', 1000 * s.MovePerCall);
close(H.Figure);
end

% ======================================================================
function s = c5_scale()
%C5_SCALE  What a per-frame shared scale does across three frames.
%   GEO.PANEL pools its shared limits from the tiles it was given, which
%   for a film is one frame's data. This measures the spread that
%   pooling over the WHOLE stack is there to remove.
tile = [320 240];
lim = nan(3, 2);
for k = 1:3
    G1 = polarField(1.0 + 0.6 * k, "north");
    G2 = polarField(0.4 + 0.9 * k, "south");
    spec = struct('Type', {"map", "map"}, 'Data', {G1, G2}, ...
        'CRS', {northCrs(), southCrs()});
    H = geo.panel(spec, Layout = [1 2], TileSize = tile, Visible = "off");
    lim(k, :) = H.Axes(1).CLim;
    close(H.Figure);
end
s = struct('PerFrameCLim', lim);
% BOTH ENDS: this field is wholly negative, so the per-frame spread is
% entirely in the LOWER limit and reading only the upper one reports
% 0.0000 for a scale that moved by half its range.
s.Spread = max(max(lim, [], 1) - min(lim, [], 1));
s.Constant = all(abs(lim - lim(1, :)) < 1e-9, 'all');
fprintf('  per-frame limits:\n');
fprintf('    %s\n', mat2str(lim, 6));
fprintf('  constant across frames: %d, upper spread %.4f\n', ...
    s.Constant, s.Spread);
end

% ======================================================================
function s = c6_emptyData()
%C6_EMPTYDATA  What a tile with no data does today.
%   PV-234 wants Data = [] to mean "this tile is filled from the
%   stack". That is only safe if it means nothing today.
spec = struct('Type', {"map"}, 'Data', {[]});
s = struct('Identifier', "none", 'Message', "");
try
    H = geo.panel(spec, Layout = [1 1], TileSize = [320 240], ...
        Visible = "off");
    s.Identifier = "drew";
    s.Message = "a tile with empty Data drew without complaint";
    close(H.Figure);
catch err
    s.Identifier = string(err.identifier);
    s.Message = string(err.message);
end
s.Figures = numel(findobj('Type', 'figure'));
fprintf('  empty Data -> [%s]\n  %s\n', s.Identifier, s.Message);
fprintf('  figures left behind: %d\n', s.Figures);
end

% ======================================================================
function s = c7_reuse()
%C7_REUSE  The ceiling: keep the figure, change the field and the cursor.
%   Not a design - a number to record the rebuild decision against. The
%   surface is reached by handle, which no shipped code does.
tile = [640 360];
H = referencePanel(tile);
geo.internal.figurePage(H.Figure, struct('Width', H.Page(1), ...
    'Height', H.Page(2), 'Units', "points", 'BackgroundColor', []));
surfaces = findobj(H.Axes(H.IsMap), 'Type', 'surface');
ax = H.Axes(find(~H.IsMap, 1));
nRep = 3;
tSwap = zeros(1, nRep);
for k = 1:nRep
    t0 = tic;
    for i = 1:numel(surfaces)
        surfaces(i).CData = surfaces(i).CData * 1.01;
    end
    geo.timeCursor(ax, 2004 + k / 4, TimeFormat = "decimalyear");
    RGB = print(H.Figure, '-RGBImage', '-r150'); %#ok<NASGU>
    tSwap(k) = toc(t0);
end
s = struct('Surfaces', numel(surfaces), 'PerFrame', median(tSwap));
fprintf('  %d surfaces reachable; a kept figure costs %.3f s a frame\n', ...
    s.Surfaces, s.PerFrame);
close(H.Figure);
end

% ======================================================================
function s = c8_ratio()
%C8_RATIO  The panel frame against the single-map frame it will be
%   budgeted against. Both on the same page, both printed.
tile = [640 360];
nRep = 3;
tPanel = zeros(1, nRep);
tMap = zeros(1, nRep);
for k = 1:nRep
    t0 = tic;
    A = frameRaster(tile); %#ok<NASGU>
    tPanel(k) = toc(t0);
    t1 = tic;
    B = mapRaster(2 * tile); %#ok<NASGU>
    tMap(k) = toc(t1);
end
s = struct('Panel', median(tPanel), 'Map', median(tMap));
s.Ratio = median(tPanel ./ tMap);
fprintf('  panel %.3f s, single map %.3f s, ratio %.2f\n', ...
    s.Panel, s.Map, s.Ratio);
end

% ======================================================================
function s = c9_visible()
%C9_VISIBLE  A shown panel against the screen's work area.
%   The measured reason a film must build invisible: CI held 704 px of
%   an 840 px page (PR #119). This asks what THIS screen does.
% LARGER THAN THIS SCREEN ON PURPOSE: 2800 x 1600 pt is 3733 x 2133 px
% at 96 dpi against a 2560 x 1440 screen, so the clamp CI measured at
% 704 of 840 px can be measured here rather than quoted.
tile = [1400 800];
H = geo.panel(mapOnlySpec(), Layout = [2 2], TileSize = tile, ...
    Visible = "off");
built = H.Page;
set(H.Figure, 'Units', 'points');
set(H.Figure, 'Visible', 'on');
drawnow;
shown = get(H.Figure, 'Position');
s = struct('Built', built, 'Shown', shown(3:4));
s.Clamped = any(abs(shown(3:4) - built) > 1);
fprintf('  built %s pt, shown %s pt, clamped: %d\n', ...
    mat2str(built), mat2str(shown(3:4)), s.Clamped);
close(H.Figure);
end

% ======================================================================
function H = referencePanel(tile)
%REFERENCEPANEL  The reference film's shape: two polar maps and a series.
spec = struct('Type', {"map", "map", "series"}, ...
    'Data', {polarField(1.4, "north"), polarField(2.1, "south"), ...
             iceRecord()}, ...
    'CRS', {northCrs(), southCrs(), []}, ...
    'Options', {{}, {}, {'YLabel', "Gt"}}, ...
    'Tile', {[1 1 1], [2 1 1], [3 1 2]});
H = geo.panel(spec, Layout = [2 2], TileSize = tile, Visible = "off", ...
    Colorbar = "shared", ColorbarLabel = "cm EWH", ...
    SharedCLim = [-8 8]);
end

function RGB = frameRaster(tile)
%FRAMERASTER  One reference frame, printed and closed.
H = referencePanel(tile);
geo.internal.figurePage(H.Figure, struct('Width', H.Page(1), ...
    'Height', H.Page(2), 'Units', "points", 'BackgroundColor', []));
RGB = print(H.Figure, '-RGBImage', '-r150');
close(H.Figure);
end

function RGB = mapRaster(page)
%MAPRASTER  One single-map frame on the same page, the way animate does.
fig = figure('Visible', 'off', 'Color', 'w');
geo.internal.figurePage(fig, struct('Width', page(1), ...
    'Height', page(2), 'Units', "points", 'BackgroundColor', []));
set(fig, 'Units', 'points');
p = get(fig, 'Position');
set(fig, 'Position', [p(1) p(2) page]);
ax = axes('Parent', fig);
geo.map(polarField(1.4, "north"), northCrs(), Parent = ax, ...
    Basemap = struct('CLim', [-8 8]));
RGB = print(fig, '-RGBImage', '-r150');
close(fig);
end

function spec = mapOnlySpec()
%MAPONLYSPEC  Four maps, for the page questions that need no series.
spec = struct('Type', {"map", "map", "map", "map"}, ...
    'Data', {polarField(1, "north"), polarField(2, "south"), ...
             polarField(3, "north"), polarField(4, "south")});
end

function crs = northCrs()
crs = geo.crs("polarstereographic", Hemisphere = "north", ...
    CenterLongitude = -45);
end

function crs = southCrs()
crs = geo.crs("polarstereographic", Hemisphere = "south", ...
    CenterLongitude = 0);
end

function G = polarField(scale, hemisphere)
%POLARFIELD  A small ice-sheet-shaped field, north or south.
if hemisphere == "north"
    lon = -75:3:-5;
    lat = 59:2:83;
    [LON, LAT] = meshgrid(lon, lat);
    Z = -scale * 8 * exp(-((LON + 42).^2 / 200 + (LAT - 72).^2 / 50));
else
    lon = -180:6:180;
    lat = -89:2:-61;
    [LON, LAT] = meshgrid(lon, lat);
    Z = -scale * 6 * exp(-((LON - 100).^2 / 900 + (LAT + 75).^2 / 60));
end
G = geo.grid(lon, lat, Z, Units = "cm");
% Set after construction: geo.grid derives the field's kind from nothing
% and leaves it empty, and the suite's own fixtures state it this way.
G.FieldKind = "anomaly";
end

function T = iceRecord()
%ICERECORD  Fourteen years of monthly values, in decimal years.
t = 2003 : 1/12 : 2016.99;
v = -40 * (t - t(1)) + 30 * sin(2 * pi * t);
% ONE LON AND LAT PER SAMPLE: geo.track refuses a two-element position
% against a 168-sample record (geo:track:SizeMismatch, measured).
T = geo.track(zeros(size(t)), zeros(size(t)), Time = t, Obs = v, ...
    Source = "Greenland");
end
