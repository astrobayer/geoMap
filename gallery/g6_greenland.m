function out = g6_greenland()
%G6_GREENLAND  The five-panel Greenland comparison (mascon-style).
%
%   SYNTAX
%     OUT = G6_GREENLAND()
%
%   DESCRIPTION
%     The third reference of this batch: five polar-stereographic
%     Greenland tiles in a 2x3 layout WITH AN EMPTY CELL (two filters
%     on the top row, three constrained solutions below), one shared
%     +-30 cm/yr scale, per-tile method titles. The five fields are
%     one synthetic mass-loss pattern under five smoothing/constraint
%     stand-ins: heavier smoothing for the 500 km tiles, sharper
%     coastal concentration for the constrained ones.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     out  (1,1) string  The written file.
%
%   ACCURACY
%     Not applicable: gallery scripts assert nothing numeric; their
%     verdicts are read from the images (R-048 workflow).
%
%   ERRORS
%     (none of its own - failures are the toolbox's, undisguised)
%
%   EXAMPLE
%     g6_greenland();
%
%   LIMITATIONS
%     The pattern imitates coastal thinning, not any release.
%
%   See also G6_HAWAII, GEO.PANEL, GEO.CRS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end

lon = -75:0.5:-10;
lat = (58:0.25:84).';
LO = repmat(lon, numel(lat), 1);
LA = repmat(lat, 1, numel(lon));
cx = -42; cy = 72;
body = exp(-(((LO - cx) / 20).^2 + ((LA - cy) / 9).^2));
rim = max(exp(-(((LO - cx) / 25).^2 + ((LA - cy) / 11.5).^2)) - body, 0);
lobes = sind(4 * LA + 2 * LO) .* rim;
raw = -75 * rim .* (1 + 0.6 * lobes) + 6 * body;   % fills +-30
                                                   % after blurring

blur = @(Z, k) conv2(Z, ones(2 * k + 1) / (2 * k + 1)^2, 'same');
% The fan-shaped graticule IS the reference's signature: every tile
% is polar-stereographic, via the spec's own CRS field.
mk = @(Z, ttl) struct('Data', geo.grid(lon, lat, Z), ...
    'CRS', geo.crs("polarstereographic", CenterLongitude = -45), ...
    'Options', {{'Basemap', struct('Colormap', ...
        flipud(geo.colormaps("get", "vik")), 'Hillshade', "off"), ...
    'Coastline', true, 'Title', ttl}});

spec = [ ...
    mk(blur(raw, 9),  "Filter: 500 km"), ...
    mk(blur(raw, 3),  "Filter: 100 km"), ...
    mk(blur(1.4 * raw .* (1 + 0.4 * lobes), 6), "Constraint+MSE: 500 km"), ...
    mk(blur(1.6 * raw .* (1 + 0.7 * lobes), 2), "Constraint+MSE: 100 km"), ...
    mk(blur(1.6 * raw .* (1 - 0.5 * lobes), 2), "Constraint+Lcurve: 100 km")];

P = geo.panel(spec, Layout = [2 3], SharedCLim = [-30 30], ...
    Colorbar = "shared", ColorbarLabel = "mass trend  [cm/yr]", ...
    Title = "Greenland mass trend, five solutions (synthetic, cm/yr)");
out = string(fullfile(od, "g6_greenland.png"));
geo.export(P.Figure, out, Width = 18, Resolution = 150, ...
    CloseAfter = true);
end
