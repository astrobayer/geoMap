function out = g6_vectors()
%G6_VECTORS  The arrow-field showcase: a gradient as flow on a map.
%
%   SYNTAX
%     OUT = G6_VECTORS()
%
%   DESCRIPTION
%     A divergent EWH-like field under its own gradient arrows - the
%     G.4b(i) element working over a real front: directions bend
%     with the projection, arrows join the extent, one Stride thins
%     the grid. Built on the ELEMENT route (basemap + overlayVectors)
%     because the map front has no Vectors row - wishlist item eight.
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
%     g6_vectors();
%
%   LIMITATIONS
%     The gradient is finite-differenced here for display; real
%     gradients arrive from shAnalysis (D-025).
%
%   See also G6_ANIMATE, GEO.OVERLAYVECTORS, GEO.BASEMAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end

lon = -179:2:179;
lat = (-89:2:89).';
Z = 14 * sind(2 * lat) .* cosd(2 * lon + 20) ...
    + 8 * exp(-(((lon + 60) / 25).^2 + ((lat - 0) / 15).^2)) ...
    - 10 * exp(-(((lon - 90) / 20).^2 + ((lat + 25) / 12).^2));
G = geo.grid(lon, lat, Z);
[dZdx, dZdy] = gradient(Z, 2, 2);

[figH, axH] = geo.basemap(G, "robinson", ...
    Colormap = flipud(geo.colormaps("get", "vik")), CLim = [-16 16], ...
    Hillshade = "off");
crs = geo.crs("robinson");
geo.coastline(axH, crs);
geo.graticule(axH, crs);
geo.overlayVectors(axH, G, crs, U = dZdx, V = dZdy, ...
    Stride = [6 6], Scale = 0.6);   % 2.2 shot arrows across the
                                    % high latitudes (PV-167)
geo.colorbar(axH, Label = "EWH anomaly  [cm]");
out = string(fullfile(od, "g6_vectors.png"));
geo.export(figH, out, Width = 16, Resolution = 150, CloseAfter = true);
end
