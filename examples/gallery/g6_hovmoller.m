function out = g6_hovmoller()
%G6_HOVMOLLER  Latitude against time: what the toolbox says to it.
%
%   SYNTAX
%     OUT = G6_HOVMOLLER()
%
%   DESCRIPTION
%     A Hovmoeller diagram - zonal-mean EWH, latitude against TIME -
%     is a staple GRACE depiction whose x axis is not a longitude.
%     Step one ASKS the geo machinery honestly: geo.grid is offered
%     the year axis as "longitude" inside a try, and whatever it says
%     - refusal or acceptance - is printed as the finding. Step two
%     draws the honest fallback: a plain axes carrying the toolbox's
%     OWN palette and gap convention, so the depiction ships today
%     while the finding names what a first-class Hovmoeller would
%     need.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     out  (1,1) string  The written file.
%
%   ACCURACY
%     Not applicable: gallery scripts assert nothing numeric.
%
%   ERRORS
%     (none of its own - failures are the toolbox's, undisguised)
%
%   EXAMPLE
%     g6_hovmoller();
%
%   LIMITATIONS
%     The fallback bypasses geo axes machinery by design - that is
%     the finding, not a defect of this script.
%
%   See also G6_SINAI, GEO.COLORMAPS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end

t = 2003 + (0.5:0.5:263.5) / 12;       % ~22 years, twice monthly
lat = (-88:2:88).';
Z = 9 * sind(2 * lat) .* cos(2 * pi * (t - 0.2)) ...
    + 4 * cosd(lat) .* cos(2 * pi * t / 6 + lat / 30) ...
    - 0.15 * (t - t(1)) .* sind(3 * lat);
Z(:, [40:42 200:203]) = NaN;           % the record's holes

% Step one: the honest question.
try
    geo.grid(t, lat, Z);
    fprintf(['g6_hovmoller finding: geo.grid ACCEPTED a year axis ' ...
        'as longitude - silence where a refusal or a NonGeoAxis ' ...
        'route belongs.\n']);
catch ME
    fprintf(['g6_hovmoller finding: geo.grid refuses the year axis ' ...
        '(%s) - honest, and the wishlist row is a first-class ' ...
        'non-geographic axis.\n'], ME.identifier);
end

% Step two: the depiction, with the toolbox's palette and gaps.
fig = figure('Visible', 'off', 'Color', 'w');
set(fig, 'Position', [80 80 1100 500]);   % PV-207: sized AFTER creation, deterministically
ax = axes('Parent', fig);
im = imagesc(ax, t, lat, Z);
set(im, 'AlphaData', ~isnan(Z));       % gaps stay white, the convention
set(ax, 'YDir', 'normal', 'Color', 'w');
colormap(ax, flipud(geo.colormaps("get", "vik")));
clim(ax, [-12 12]);
cb = colorbar(ax);
cb.Label.String = 'zonal-mean EWH anomaly  [cm]';
xlabel(ax, 'year');
ylabel(ax, 'latitude  [\circ]');
title(ax, 'Hovm\"oller: zonal-mean EWH (synthetic)', ...
    'Interpreter', 'latex');
out = string(fullfile(od, "g6_hovmoller.png"));
geo.export(fig, out, Width = 18, Resolution = 150, CloseAfter = true);
end
