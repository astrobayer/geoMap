function out = g6_splines(step)
%G6_SPLINES  GMT example 29 redrawn: spherical spline gridding (D-046).
%
%   SYNTAX
%     OUT = G6_SPLINES()          % the [2 1] stacked panel
%     OUT = G6_SPLINES("a")       % variant a alone
%
%   DESCRIPTION
%     The GMT gallery ex29 depiction: two stacked Mollweide globes of
%     a field gridded from scattered points - the COARSE pixel look
%     (5-degree cells, which the basemap's flat faces give verbatim),
%     LABELLED contour lines on top, the scattered black support
%     points as an overlay, and one shared kilometre scale. Variant b
%     is the same field under heavier smoothing, standing in for the
%     spline-with-tension alternative. Input synthetic; the layered
%     depiction - pixels under contours under points, shared CLim -
%     is what is under test.
%
%     DEVIATIONS, deliberate: vik for the rainbow (D-045), and the
%     shared bar sits below the lower map (Colorbar = "last") rather
%     than between the rows - a between-row bar location is a G.6
%     wishlist item, not a defect.
%
%   INPUTS
%     step  (1,1) string  "a" | "panel" (default).
%
%   OUTPUTS
%     out   (1,:) string  The written files.
%
%   ACCURACY
%     Not applicable: gallery scripts assert nothing numeric; their
%     verdicts are read from the images (R-048 workflow).
%
%   ERRORS
%     (none of its own - failures are the toolbox's, undisguised)
%
%   EXAMPLE
%     g6_splines("a");
%
%   LIMITATIONS
%     The support points decorate the depiction; nothing is actually
%     splined - gridding is shAnalysis territory (D-025).
%
%   See also G6_HAWAII, G6_SWARM, GEO.MAP, GEO.PANEL.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

arguments
    step (1, 1) string {mustBeMember(step, ["a" "panel"])} = "panel"
end
here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end

% The COARSE grid is the point: 5-degree cells render as the pixel
% mosaic the original shows, because basemap paints one flat face
% per cell.
lon = -177.5:5:177.5;
lat = (-87.5:5:87.5).';
Za = field(lon, lat, 1);
Zb = field(lon, lat, 2);          % heavier smoothing stands in for b

rng(29);
pl = 360 * rand(1, 320) - 180;
pa = asind(2 * rand(1, 320) - 1); % area-uniform on the sphere
Pts = geo.points(pl, pa, Obs = zeros(1, 320));

% Points speaks MarkerSize (read from overlayPoints), and a
% comment inside a continuation chain ENDS it - which is how the
% first repair of this line produced a 2-row Options cell.
mkTile = @(Z, ttl) struct('Data', geo.grid(lon, lat, Z), ...
    'CRS', "mollweide", ...      % panel defaults to equirectangular
    'Options', {{ ...
    'Basemap', struct('Colormap', geo.colormaps("get", "vik"), ...
        'Hillshade', "off"), ...
    'Contours', struct('Levels', -6:1:14, 'Labels', true, ...
        'LineWidth', 0.5), ...
    'Points', struct('P', Pts, 'MarkerSize', 5, ...
        'Colormap', [0 0 0], 'EdgeWidth', 0), ...
    'Title', ttl}});

switch step
    case "a"
        T = mkTile(Za, "a)  spline gridding");
        H = geo.map(T.Data, "mollweide", T.Options{:}, ...
            Colorbar = struct('Label', "topography  [km]"));
        f = string(fullfile(od, "g6_splines_a.png"));
        geo.export(H.Figure, f, Width = 16, Resolution = 150, ...
            CloseAfter = true);
        out = f;
    case "panel"
        P = geo.panel([mkTile(Za, "a)  spline"), ...
                       mkTile(Zb, "b)  spline, tension")], ...
            Layout = [2 1], SharedCLim = [-6 14], Colorbar = "last", ...
            Title = "Spherical gridding of scattered data (synthetic)");
        f = string(fullfile(od, "g6_splines_panel.png"));
        geo.export(P.Figure, f, Width = 14, Resolution = 150, ...
            CloseAfter = true);
        out = f;
end
end

% ======================================================================
function Z = field(lon, lat, smooth)
%FIELD  A Mars-flavoured long-wavelength field in km, -6..14.
%   One dominant high (the Tharsis-like bulge), a deep basin, and
%   mid-wavelength texture; SMOOTH widens the averaging window so
%   variant b reads as the tenser, smoother solution.
raw = 11 * exp(-(((lon + 105) / 38).^2 + ((lat - 2) / 26).^2)) ...
    + 4.5 * exp(-(((lon - 55) / 30).^2 + ((lat + 5) / 22).^2)) ...
    - 5.5 * exp(-(((lon - 120) / 24).^2 + ((lat + 32) / 14).^2)) ...
    - 3.0 * exp(-(((lon - 15) / 40).^2 + ((lat - 10) / 30).^2)) ...
    + 2.0 * sind(3 * lat + 20) .* cosd(2 * lon - 40) - 1.5;
k = smooth;   % a light window; the 5-degree mosaic must survive it
Z = conv2(raw, ones(k) / k^2, 'same');
end
