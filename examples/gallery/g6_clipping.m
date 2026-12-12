function out = g6_clipping()
%G6_CLIPPING  GMT example 17 redrawn: a field clipped at the coast.
%
%   SYNTAX
%     OUT = G6_CLIPPING()
%
%   DESCRIPTION
%     The GMT gallery ex17 depiction: the Indian-Ocean geoid drawn in
%     colour OVER THE OCEAN ONLY, the land held in a neutral grey -
%     the coastline as a clip boundary. Here the clip is the
%     basemap's own MASK channel (Mask + MaskColor): the field is
%     everywhere, the mask says where it may not speak. The land
%     polygon is a deliberately crude Iberia-of-India silhouette -
%     input is arbitrary, the masked depiction is under test.
%
%     DEVIATIONS AND WISHES, recorded: the original lays a SECOND,
%     grey-shaded relief layer inside the clip - a two-field stack
%     one map cannot say today (wishlist: a second Basemap layer or
%     an Overlay grid element); and its colourbar floats INSIDE the
%     map frame, which geo.colorbar does not offer (wishlist:
%     embedded placement).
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
%     g6_clipping();
%
%   LIMITATIONS
%     The India silhouette is a hand-drawn polygon, not a coastline.
%
%   See also G6_TASMAN, GEO.MAP, GEO.BASEMAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end

lon = 60:0.25:90;
lat = (-10:0.25:25).';

% A long-wavelength geoid with two ridge-like highs, metres.
Z = 6 * sind(3 * lat + 10) .* cosd(2.2 * lon - 40) ...
    + 9 * exp(-(((lon - 73) / 3).^2)) .* sind(2 * lat + 30) ...
    + 5 * exp(-(((lon - 87) / 4).^2 + ((lat - 12) / 9).^2)) ...
    - 4 * exp(-(((lon - 82) / 5).^2 + ((lat - 4) / 6).^2)) + 1;

% The crude subcontinent: a polygon roughly tracing India plus a
% Sri-Lanka blob, rasterised to the grid as the mask.
pLon = [68 70 72.5 77 80 82 87 90 90 88 80 77 72 68];
pLat = [25 20 19 8 6 10 16 21 25 25 25 25 25 25];
land = inpolygon(repmat(lon, numel(lat), 1), repmat(lat, 1, numel(lon)), pLon, pLat) ...
    | ((repmat(lon, numel(lat), 1) - 80.7).^2 + (repmat(lat, 1, numel(lon)) - 7.6).^2 < 1.2);

G = geo.grid(lon, lat, Z);
H = geo.map(G, "mercator", ...
    Basemap = struct('Colormap', geo.colormaps("get", "roma"), ...
        'CLim', [-6 16], 'Mask', land, 'MaskColor', [0.62 0.62 0.62]), ...
    Coastline = false, Graticule = true, ...
    Colorbar = struct('Label', "geoid  [m]"), ...
    Title = "Clipping of images: the field speaks over the ocean only");
out = string(fullfile(od, "g6_clipping.png"));
geo.export(H.Figure, out, Width = 15, Resolution = 150, ...
    CloseAfter = true);
end
