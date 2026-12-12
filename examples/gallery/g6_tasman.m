function out = g6_tasman()
%G6_TASMAN  GMT example 27 redrawn: shaded gravity, land masked hard.
%
%   SYNTAX
%     OUT = G6_TASMAN()
%
%   DESCRIPTION
%     The GMT gallery ex27 depiction: free-air gravity over the
%     Tasman Sea, HILLSHADED so fracture zones and seamounts read as
%     texture, a green-centred +-120 mGal scale, and the land masked
%     to SOLID BLACK - the mask as statement, not decoration. The
%     field is synthetic: a ridge-and-trench fabric plus a seamount
%     chain; Australia and New Zealand are crude polygons.
%
%     WISH, recorded: the original's colourbar floats inside the map
%     as a white boxed panel - embedded colourbar placement is the
%     same wishlist row g6_clipping files.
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
%     g6_tasman();
%
%   LIMITATIONS
%     Polygons, not coastlines; fabric, not Sandwell/Smith.
%
%   See also G6_CLIPPING, GEO.MAP, GEO.BASEMAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end

lon = 145:0.1:170;
lat = (-50:0.1:-25).';
rng(27);

% Ridge-and-trench fabric: oriented banding, a seamount chain, and a
% strong trench signal off the eastern edge - the mGal look.
LO = repmat(lon, numel(lat), 1);
LA = repmat(lat, 1, numel(lon));
Z = 18 * sind(9 * (LO + 0.6 * LA)) .* cosd(7 * (LA - 0.3 * LO)) ...
    + 12 * sind(23 * LO + 5 * LA) .* cosd(19 * LA) ...
    - 90 * exp(-((LO - 0.35 * (LA + 50) - 164).^2 / 0.8)) ...
    + 60 * exp(-((LO - 0.35 * (LA + 50) - 165.5).^2 / 1.2));
for k = 1:9
    cx = 150 + 1.4 * k + 0.7 * randn;
    cy = -27 - 2.1 * k + 0.5 * randn;
    Z = Z + 85 * exp(-(((LO - cx) / 0.35).^2 + ((LA - cy) / 0.3).^2));
end

aus = inpolygon(LO, LA, [145 145 149 151 149.5 148 145], ...
                        [-25 -39 -38.5 -33 -29 -25 -25]) ...
    | inpolygon(LO, LA, [145 148 147.5 145 145], [-40 -41 -44 -43.5 -40]);
nz = inpolygon(LO, LA, [166 170 170 167.5 166], [-44 -41 -50 -47 -44]);

G = geo.grid(lon, lat, Z);
H = geo.map(G, "mercator", ...
    Basemap = struct('Colormap', geo.colormaps("get", "broc"), ...
        'CLim', [-120 120], 'Mask', aus | nz, 'MaskColor', [0 0 0], ...
        'Hillshade', "single", 'Ambient', 0.85), ...
    Coastline = false, Graticule = true, ...
    Colorbar = struct('Label', "free-air gravity  [mGal]"), ...
    Title = "Tasman Sea gravity (synthetic), land masked");
out = string(fullfile(od, "g6_tasman.png"));
geo.export(H.Figure, out, Width = 13, Resolution = 150, ...
    CloseAfter = true);
end
