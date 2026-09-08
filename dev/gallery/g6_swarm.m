function out = g6_swarm(step)
%G6_SWARM  The Swarm time-variable geoid depiction (D-046 addendum).
%
%   SYNTAX
%     OUT = G6_SWARM()          % both steps
%     OUT = G6_SWARM("single")  % one figure
%     OUT = G6_SWARM("panel")   % the 2x2 panel
%
%   DESCRIPTION
%     Reproduces the depiction of "geoid height of the time-variable
%     signal" from the combined-Swarm literature: a global map of a
%     LONG-WAVELENGTH field (a low-degree harmonic sum stands in for
%     the SH synthesis - input is arbitrary, the depiction is under
%     test), millimetres, divergent about zero, coastlines and
%     graticule, labelled colorbar. Step two tiles four epochs of the
%     same signal as a 2x2 panel with one shared scale.
%
%     DELIBERATE DEVIATION: the original wears a rainbow scale; this
%     toolbox ships CVD-safe palettes only, so the depiction uses vik
%     (D-045). The deviation is the point, not an oversight.
%
%   INPUTS
%     step  (1,1) string  "single" | "panel" | "both" (default).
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
%     g6_swarm("single");
%
%   LIMITATIONS
%     The synthetic field imitates wavelength and amplitude, not any
%     particular month of Swarm data.
%
%   See also G6_FIGURES, GEO.MAP, GEO.PANEL, GEO.COLORMAPS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

arguments
    step (1, 1) string {mustBeMember(step, ["single" "panel" "both"])} = "both"
end
here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end
out = strings(1, 0);

lon = -179:2:179;
lat = (-89:2:89).';

if step ~= "panel"
    G = geo.grid(lon, lat, geoidmm(lon, lat, 0));
    H = geo.map(G, "equirectangular", ...
        Basemap = struct('Colormap', geo.colormaps("get", "vik"), ...
            'CLim', [-8 8]), ...
        Coastline = true, Graticule = true, ...
        Colorbar = struct('Label', "geoid height  [mm]"), ...
        Title = "Time-variable geoid signal (synthetic)");
    f = string(fullfile(od, "g6_swarm_single.png"));
    geo.export(H.Figure, f, Width = 16, Resolution = 150, ...
        CloseAfter = true);
    out(end + 1) = f;
end

if step ~= "single"
    mk = @(ph) struct('Data', geo.grid(lon, lat, geoidmm(lon, lat, ph)));
    P = geo.panel([mk(0), mk(90), mk(180), mk(270)], ...
        Layout = [2 2], Colorbar = "last", ...
        Title = "Time-variable geoid, four epochs (synthetic)");
    f = string(fullfile(od, "g6_swarm_panel.png"));
    geo.export(P.Figure, f, Width = 18, Resolution = 150, ...
        CloseAfter = true);
    out(end + 1) = f;
end
end

% ======================================================================
function Z = geoidmm(lon, lat, phaseDeg)
%GEOIDMM  A long-wavelength stand-in for a time-variable geoid, in mm.
%   Low degrees only - the Swarm signal is smooth by construction -
%   with a phase argument so the panel's epochs differ believably.
p = phaseDeg;
Z = 5.5 * sind(2 * lat) .* cosd(2 * lon + p) ...
    + 3.0 * cosd(3 * lat + p / 2) .* sind(3 * lon - p) ...
    + 2.0 * sind(lat + p) ...
    + 1.2 * cosd(4 * lat) .* cosd(4 * lon + 2 * p);
end
