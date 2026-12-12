function out = g6_basin()
%G6_BASIN  A basin outline on the map, its mean as the series.
%
%   SYNTAX
%     OUT = G6_BASIN()
%
%   DESCRIPTION
%     The where-and-what pair every catchment study prints: an
%     Amazon-flavoured basin outline riding an EWH map (the outline
%     is a CLOSED TRACK drawn in line style - there is no polygon
%     element, wishlist row land-fill's sibling), and beside it the
%     basin-mean series with seasonal swing, drift and gaps, through
%     geo.timeseries. Two exports, one story.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     out  (1,2) string  Map and series files.
%
%   ACCURACY
%     Not applicable: gallery scripts assert nothing numeric.
%
%   ERRORS
%     (none of its own - failures are the toolbox's, undisguised)
%
%   EXAMPLE
%     g6_basin();
%
%   LIMITATIONS
%     The outline is hand-shaped; the mean is invented to match the
%     map's wet season, not integrated from it.
%
%   See also G6_SINAI, GEO.OVERLAYTRACK, GEO.TIMESERIES.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end

lon = -85:0.5:-30;
lat = (-25:0.5:15).';
Z = 22 * exp(-(((lon + 62) / 11).^2 + ((lat + 4) / 7).^2)) ...
    .* (1 + 0.4 * sind(6 * lon + 3 * lat)) ...
    - 6 * exp(-(((lon + 42) / 8).^2 + ((lat + 15) / 6).^2)) ...
    + 3 * sind(3 * lat) .* cosd(2 * lon);
G = geo.grid(lon, lat, Z);

bLon = [-77 -73 -68 -60 -52 -49 -51 -57 -66 -74 -78 -77];
bLat = [ -2   3   5   4   0  -4 -10 -14 -14  -9  -6  -2];
B = geo.track([bLon bLon(1)], [bLat bLat(1)], ...
    Obs = zeros(1, numel(bLon) + 1));

H = geo.map(G, "equirectangular", ...
    Basemap = struct('Colormap', flipud(geo.colormaps("get", "vik")), ...
        'CLim', [-24 24]), ...
    Coastline = true, Graticule = true, ...
    Track = struct('T', B, 'Style', "line", 'LineWidth', 2.2), ...
    Colorbar = struct('Label', "EWH anomaly  [cm]"), ...
    Title = "Basin outline over EWH (synthetic)");
f1 = string(fullfile(od, "g6_basin_map.png"));
geo.export(H.Figure, f1, Width = 14, Resolution = 150, ...
    CloseAfter = true);

rng(11);
t = 2003 + (0.5:263.5) / 12;
v = 16 * sin(2 * pi * (t - 0.35)) + 0.3 * (t - t(1)) ...
    + 2.5 * randn(size(t));
v([7 30 31 96 150 151 152 201]) = NaN;
S = geo.track(t, zeros(size(t)), Obs = v, ...
    Time = t);   % series draws Time as the NUMBER it holds (its help, l.93)
HS = geo.timeseries(S, Uncertainty = {3 * ones(size(t))}, ...
    ReferenceLines = 0, YLabel = "basin-mean EWH  [cm]", ...
    Title = "Basin mean from monthly solutions (synthetic)");
f2 = string(fullfile(od, "g6_basin_series.png"));
geo.export(HS.Figure, f2, Width = 18, Resolution = 150, ...
    CloseAfter = true);
out = [f1 f2];
end
