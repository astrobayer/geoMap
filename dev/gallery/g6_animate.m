function out = g6_animate()
%G6_ANIMATE  The moving showcase: animation plus tracers, one GIF.
%
%   SYNTAX
%     OUT = G6_ANIMATE()
%
%   DESCRIPTION
%     A rotating EWH-like anomaly with particle tracers riding its
%     gradient flow - geo.particles computing RK4 trajectories
%     through the one interpolation kernel and delegating frames to
%     geo.animate's FrameFcn hook, encoded as a GIF: G.4a and G.4b
%     in one file.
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
%     g6_animate();
%
%   LIMITATIONS
%     A solid-body-flavoured flow, chosen for readable trails, not
%     for hydrology.
%
%   See also G6_VECTORS, GEO.PARTICLES, GEO.ANIMATE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end

lon = -178:4:178;
lat = (-86:4:86).';
Z = 12 * sind(2 * lat) .* cosd(2 * lon) ...
    + 6 * cosd(3 * lat) .* sind(lon + 40);
G = geo.grid(lon, lat, Z);

R = 6371000;
omega = 2 * pi / (120 * 86400);
U = -omega * R * sind(lat) .* cosd(lon) ...
    + 8 * sind(2 * lat) .* cosd(2 * lon);
V = omega * R * sind(lon) .* ones(size(lat)) ...
    + 8 * cosd(2 * lon) .* ones(size(lat));

out = string(fullfile(od, "g6_animate.gif"));
seedLon = -150:25:150;
seedLat = 20 - 40 * mod(0:numel(seedLon) - 1, 2);  % alternate bands
geo.particles(G, U = U, V = V, ...
    SeedLon = seedLon, SeedLat = seedLat, ...
    NSteps = 120, TimeStep = 1, FrameStride = 6, ...
    File = out, CRS = "robinson", ...
    AnimateArgs = {'Width', 12, 'Resolution', 80, 'FrameRate', 8});
end
