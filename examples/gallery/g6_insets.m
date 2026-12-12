function out = g6_insets(step)
%G6_INSETS  GMT example 44 redrawn: locator insets on regional maps.
%
%   SYNTAX
%     OUT = G6_INSETS()          % both figures
%     OUT = G6_INSETS("iberia")  % one of them
%
%   DESCRIPTION
%     The GMT gallery ex44 depiction: regional maps carrying LOCATOR
%     INSETS - Iberia with a rectangular Mediterranean locator, and
%     Australia with the globe-style locator. This is the showcase
%     for geo.inset after D-041 (the normalized anchor): the inset
%     must sit inside the figure at every render size, locator
%     rectangle on target.
%
%     DEVIATIONS AND WISHES, recorded rather than faked: land-polygon
%     FILL (the original's beige land / dark highlight) and political
%     BORDERS are not elements this toolbox has - both are G.6
%     wishlist rows; the maps here are ocean-coloured fields under
%     coastlines, which is what the API can say today.
%
%   INPUTS
%     step  (1,1) string  "iberia" | "australia" | "both" (default).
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
%     g6_insets("australia");
%
%   LIMITATIONS
%     No land fill, no borders (wishlist); the highlight of Portugal
%     is therefore not reproducible yet and is omitted.
%
%   See also G6_HAWAII, GEO.INSET, GEO.MAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

arguments
    step (1, 1) string {mustBeMember(step, ["iberia" "australia" "both"])} = "both"
end
here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end
out = strings(1, 0);
ocean = [0.85 0.94 0.98];

if step ~= "australia"
    lon = -10:0.1:5;
    lat = (35:0.1:44).';
    G = geo.grid(lon, lat, zeros(numel(lat), numel(lon)));
    H = geo.map(G, "mercator", ...
        Basemap = struct('Colormap', ocean, 'Hillshade', "off"), ...
        Colorbar = false, Coastline = true, Graticule = true, ...
        Inset = struct('Location', "northeast"), ...
        Title = "Iberia, with a locator inset");
    f = string(fullfile(od, "g6_insets_iberia.png"));
    geo.export(H.Figure, f, Width = 16, Resolution = 150, ...
        CloseAfter = true);
    out(end + 1) = f;
end

if step ~= "iberia"
    lon = 110:0.2:170;
    lat = (-45:0.2:-8).';
    G = geo.grid(lon, lat, zeros(numel(lat), numel(lon)));
    H = geo.map(G, "mercator", ...
        Basemap = struct('Colormap', ocean, 'Hillshade', "off"), ...
        Colorbar = false, Coastline = true, Graticule = true, ...
        Inset = struct('Location', "northeast"), ...
        Title = "Australia, with a locator inset");
    f = string(fullfile(od, "g6_insets_australia.png"));
    geo.export(H.Figure, f, Width = 16, Resolution = 150, ...
        CloseAfter = true);
    out(end + 1) = f;
end
end
