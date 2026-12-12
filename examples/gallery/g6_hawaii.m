function out = g6_hawaii(step)
%G6_HAWAII  GMT example 2, redrawn: Hawaiian topo and geoid (D-046).
%
%   SYNTAX
%     OUT = G6_HAWAII()          % the [2 1] stacked panel
%     OUT = G6_HAWAII("a")       % topo alone
%     OUT = G6_HAWAII("b")       % geoid alone
%
%   DESCRIPTION
%     The classic GMT gallery ex02 - two stacked regional maps of the
%     Hawaii region, 160E to 160W ACROSS THE DATELINE, 20-50N: (a)
%     relief topography in km under hillshade with its own colourbar,
%     (b) the geoid in metres as DISCRETE steps with an underflow
%     colour, the island chain riding as a geoid high. Input is
%     synthetic; the depiction - the dateline window, the hillshade,
%     the discretised classes, per-map colourbars - is what is under
%     test.
%
%     DELIBERATE DEVIATIONS, documented rather than accidental: broc
%     stands in for GMT's topo palette and a discretised roma for the
%     rainbow (D-045 ships CVD-safe palettes only).
%
%   INPUTS
%     step  (1,1) string  "a" | "b" | "panel" (default).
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
%     g6_hawaii("b");
%
%   LIMITATIONS
%     The chain is a ridge of Gaussian bumps, not Hawaii's bathymetry.
%
%   See also G6_SWARM, G6_FIGURES, GEO.MAP, GEO.PANEL.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

arguments
    step (1, 1) string {mustBeMember(step, ["a" "b" "panel"])} = "panel"
end
here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end

% The window crosses the dateline: longitudes run 160..200 (= 160E to
% 160W), which is exactly the [170 190]-style convention trackmap's
% help documents for geo.region.
lon = 160:0.25:200;
lat = (20:0.25:50).';
[T, N] = fields(lon, lat);

GT = geo.grid(lon, lat, T);
GN = geo.grid(lon, lat, N);
aTile = struct('Data', GT, 'Options', {{ ...
    'Basemap', struct('ColormapName', "broc", 'CLim', [-7 3]), ...
    'Colorbar', struct('Label', "topography  [km]"), ...
    'Title', "a)  topography"}});
bTile = struct('Data', GN, 'Options', {{ ...
    'Basemap', struct('ColormapName', "roma", 'CLim', [-2 14], ...
        'DiscreteLevels', 8, 'Hillshade', "off"), ...
    'Colorbar', struct('Label', "geoid  [m]"), ...
    'Title', "b)  geoid"}});

switch step
    case "a"
        H = geo.map(GT, "mercator", aTile.Options{:});
        f = string(fullfile(od, "g6_hawaii_a.png"));
        geo.export(H.Figure, f, Width = 16, Resolution = 150, ...
            CloseAfter = true);
        out = f;
    case "b"
        H = geo.map(GN, "mercator", bTile.Options{:});
        f = string(fullfile(od, "g6_hawaii_b.png"));
        geo.export(H.Figure, f, Width = 16, Resolution = 150, ...
            CloseAfter = true);
        out = f;
    case "panel"
        P = geo.panel([aTile, bTile], Layout = [2 1], ...
            Colorbar = "each", ...
            Title = "Hawaiian topo and geoid (synthetic)");
        f = string(fullfile(od, "g6_hawaii_panel.png"));
        geo.export(P.Figure, f, Width = 14, Resolution = 150, ...
            CloseAfter = true);
        out = f;
end
end

% ======================================================================
function [T, N] = fields(lon, lat)
%FIELDS  Synthetic topo (km) and geoid (m) sharing one island chain.
%   The chain runs WSW-ENE across the dateline like Hawaii's, as a
%   ridge of Gaussian bumps; the topo adds rough abyssal texture, the
%   geoid a smooth high over the ridge plus long-wavelength lows.
rng(7);
cLon = linspace(172, 198, 9);
cLat = linspace(29, 35, 9);
ridge = zeros(numel(lat), numel(lon));
for k = 1:9
    ridge = ridge + exp(-(((lon - cLon(k)) / 1.6).^2 ...
        + ((lat - cLat(k)) / 1.1).^2));
end
rough = 0.9 * sind(23 * lat + 5) .* cosd(19 * lon) ...
    + 0.6 * sind(41 * lon + 13 * lat);
T = -4.5 + 5.5 * min(ridge, 1.15) + rough ...
    + 1.2 * sind(3 * lat) .* cosd(2 * lon + 40);
N = 1.5 + 11 * conv2(ridge, ones(9) / 81, 'same') ...
    + 3 * sind(2 * lat - 20) .* cosd(1.5 * lon + 10) - 2.2 * (lat > 42);
end
