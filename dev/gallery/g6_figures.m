function out = g6_figures(which)
%G6_FIGURES  The G.6 acceptance gallery: four publication depictions.
%
%   SYNTAX
%     OUT = G6_FIGURES()          % all four
%     OUT = G6_FIGURES([1 3])     % a subset
%
%   DESCRIPTION
%     Renders the four depictions D-046 froze from the Landerer
%     GRACE-FO STM 2025 deck, on SYNTHETIC input - the depiction is
%     under test, not the data - and exports each to gallery/out/.
%     Every call is public API; anything this script cannot express
%     is a finding, which is the point of G.6.
%
%   INPUTS
%     which  (1,:) double  Figure numbers, default 1:4.
%
%   OUTPUTS
%     out    (1,:) string  The written files.
%
%   ACCURACY
%     Not applicable: the gallery asserts nothing numeric; its
%     verdicts are read from the images (R-048 workflow).
%
%   ERRORS
%     (none of its own - failures are the toolbox's, undisguised)
%
%   EXAMPLE
%     g6_figures(1);
%
%   LIMITATIONS
%     Figure 4 wants a series spanning the full width UNDER a map
%     triptych; geo.panel has no row span (D-046 finding), so the
%     depiction ships as two stacked exports.
%
%   See also GEO.MAP, GEO.PANEL, GEO.COLORMAPS, GEO.EXPORT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

arguments
    which (1, :) double = 1:4
end
here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end
out = strings(1, 0);
for k = which(:).'
    switch k
        case 1, out(end+1) = fig1_globalTrend(od);   %#ok<AGROW>
        case 2, out(end+1) = fig2_greenland(od);     %#ok<AGROW>
        case 3, out(end+1) = fig3_matrix(od);        %#ok<AGROW>
        case 4, out = [out, fig4_triptych(od)];      %#ok<AGROW>
    end
end
end

% ======================================================================
function f = fig1_globalTrend(od)
%FIG1  Global TWS trend, Robinson, GRACE colour convention.
lon = -179.5:179.5;
lat = (-89.5:89.5).';
Z = 2.2 * sind(2 * lat) .* cosd(2 * lon + 30) ...
    + 1.5 * exp(-((lat - 5).^2 / 400 + (lon + 60).^2 / 900)) ...
    - 2.6 * exp(-((lat - 22).^2 / 250 + (lon - 78).^2 / 400)) ...
    - 2.0 * exp(-((lat - 68).^2 / 160 + (lon + 45).^2 / 700)) ...
    + 0.3 * sind(7 * lat) .* sind(5 * lon);
G = geo.grid(lon, lat, Z);
H = geo.map(G, "robinson", ...
    Basemap = struct('Colormap', flipud(geo.colormaps("get", "vik")), ...
        'CLim', [-3 3]), ...
    Coastline = true, Graticule = true, ...
    Colorbar = struct('Label', "GRACE TWSa trend  [cm/yr]"), ...
    Title = "Terrestrial water storage trend");
f = string(fullfile(od, "g6_fig1_global_trend.png"));
geo.export(H.Figure, f, Width = 16, Resolution = 150, CloseAfter = true);
end

% ======================================================================
function f = fig2_greenland(od)
%FIG2  Greenland ice-mass change: strong coastal loss, quiet interior.
lon = -75:0.5:-10;
lat = (59:0.25:84).';
cx = -42; cy = 72;
interior = exp(-(((lon - cx) / 16).^2 + ((lat - cy) / 7).^2));
rim = exp(-(((lon - cx) / 22).^2 + ((lat - cy) / 10).^2)) - interior;
Z = 0.3 * interior - 3.6 * max(rim, 0) .* (1 + 0.5 * sind(3 * lat + 2 * lon));
G = geo.grid(lon, lat, Z);
H = geo.map(G, "stereographic", ...
    Basemap = struct('ColormapName', "roma", 'CLim', [-4 0.5]), ...
    Coastline = true, Graticule = true, ...
    Colorbar = struct('Label', "ice mass change  [m w.e., rel. 2002]"), ...
    Title = "Greenland ice mass change");
f = string(fullfile(od, "g6_fig2_greenland.png"));
geo.export(H.Figure, f, Width = 10, Resolution = 150, CloseAfter = true);
end

% ======================================================================
function f = fig3_matrix(od)
%FIG3  The monthly-solutions availability matrix: 12 x 24 thumbnails.
%   Gaps carry an all-NaN field - the honest 'draws nothing' tile.
years = 2002:2025;
gapList = { ...
    [2002 1], [2002 2], [2002 3], [2002 6], [2003 6], [2011 1], ...
    [2011 6], [2012 5], [2012 10], [2013 3], [2013 8], [2013 9], ...
    [2014 2], [2014 7], [2014 12], [2015 6], [2015 10], [2015 11], ...
    [2016 4], [2016 9], [2016 10], [2017 2], [2017 7:12], ...
    [2018 1:5], [2019 8], [2019 9]};
isGap = false(12, numel(years));
for g = 1:numel(gapList)
    e = gapList{g};
    isGap(e(2:end), e(1) - 2001) = true;
end
lon = -177:6:177;
lat = (-87:6:87).';
% A STRUCT ARRAY, not a cell: panel's arguments block said so on
% the first render (position 1 must be struct).
n = 0;
for m = 1:12
    for y = 1:numel(years)
        n = n + 1;
        if isGap(m, y)
            Z = nan(numel(lat), numel(lon));
        else
            ph = 30 * years(y) + 30 * m;
            Z = 120 * sind(2 * lat) .* cosd(2 * lon + ph) ...
                + 60 * sind(3 * lon - ph) .* cosd(lat);
        end
        % 288 tiles must not each draw labelled axes: unreadable,
        % and it is what made this figure take 24 minutes.
        spec(n) = struct('Data', geo.grid(lon, lat, Z), ...
            'Options', {{'Graticule', false, 'Frame', false}}); %#ok<AGROW>
    end
end
H = geo.panel(spec, Layout = [12 numel(years)], ...
    Title = "Monthly solutions 2002-2025", Colorbar = "none");
f = string(fullfile(od, "g6_fig3_matrix.png"));
geo.export(H.Figure, f, Width = 30, Resolution = 100, CloseAfter = true);
end

% ======================================================================
function f = fig4_triptych(od)
%FIG4  Assimilation triptych over a time series - two stacked exports,
%   because geo.panel has no row span (the D-046 finding).
lon = -12:0.5:42;
lat = (34:0.25:62).';
base = 6 * sind(2 * lat) .* cosd(3 * lon) ...
    - 8 * exp(-(((lat - 47).^2) / 30 + ((lon - 25).^2) / 60));
noise = 3 * sind(11 * lat + 3) .* cosd(9 * lon - 7);
mk = @(Z) struct('Data', geo.grid(lon, lat, Z));
H1 = geo.panel([mk(base + noise), mk(base + 0.4 * noise), mk(base)], ...
    Layout = [1 3], Title = "original | assimilated | GRACE/-FO", ...
    Colorbar = "last");
f1 = string(fullfile(od, "g6_fig4a_triptych.png"));
geo.export(H1.Figure, f1, Width = 20, Resolution = 150, CloseAfter = true);

rng(42);   % the gallery must render the same twice
t = 2003 + (0:107) / 12;
season = 90 * sin(2 * pi * t);
obs = season .* (1 + 0.15 * sin(2 * pi * t / 7)) + 25 * sin(2 * pi * t / 5);
fig = figure('Visible', 'off', 'Color', 'w');
set(fig, 'Position', [80 80 1200 320]);   % PV-207: sized AFTER creation, deterministically
ax = axes('Parent', fig);
plot(ax, t, obs, '-', 'Color', [0.75 0.1 0.1], 'LineWidth', 1.2);
hold(ax, 'on');
plot(ax, t, season, '-', 'Color', [0.55 0.55 0.55]);
plot(ax, t(1:3:end), obs(1:3:end) + 12 * randn(1, 36), 'k.');
grid(ax, 'on');
xlabel(ax, 'year');
ylabel(ax, 'terrestrial water storage [mm]');
legend(ax, ["assimilated model" "original model" "GRACE"], ...
    'Location', 'northeast');
f2 = string(fullfile(od, "g6_fig4b_series.png"));
geo.export(fig, f2, Width = 20, Resolution = 150, CloseAfter = true);
f = [f1 f2];
end
