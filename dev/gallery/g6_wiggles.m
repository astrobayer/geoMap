function out = g6_wiggles()
%G6_WIGGLES  GMT example 9 redrawn: wiggles along satellite tracks.
%
%   SYNTAX
%     OUT = G6_WIGGLES()
%
%   DESCRIPTION
%     The GMT gallery ex09 depiction: two dozen parallel altimeter
%     tracks over the Southern Ocean, each carrying a BICOLOR wiggle
%     (red positive, blue negative, filled to the baseline) of a
%     vertical-deflection-like signal. The point of the original is
%     that coherent anomalies line up ACROSS tracks, so the synthetic
%     signal is built from cross-track anomaly bands every track
%     samples at its own longitudes - plus per-track noise. This is
%     the showcase for the D-040 ribbon: one fixed Scale across all
%     tracks, jump-honest, frame-clipped.
%
%     DEVIATIONS AND WISHES, recorded: no track-number labels at the
%     line starts and no wiggle-amplitude legend (the original's
%     "500 urad" bracket) exist as features - both are G.6 wishlist
%     rows, drawn here as nothing rather than faked.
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
%     g6_wiggles();
%
%   LIMITATIONS
%     Tracks are straight rhumb-ish lines, not orbit ground tracks.
%
%   See also G6_SPLINES, GEO.MAP, GEO.OVERLAYTRACK.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end

lon = -176:2:-108;
lat = (-66:2:-44).';
G = geo.grid(lon, lat, zeros(numel(lat), numel(lon)));

% Cross-track anomaly bands: functions of position only, so every
% track that crosses one shows it - the alignment the original shows.
rng(9);
anom = @(lo, la) ...
      420 * exp(-((lo - 0.55 * la + 175) / 2.2).^2) ...
    - 380 * exp(-((lo - 0.55 * la + 148) / 1.8).^2) ...
    + 300 * sind(9 * (lo + 0.4 * la)) .* exp(-((la + 55) / 9).^2) ...
    + 260 * exp(-((lo + 132) / 2.5).^2) .* sind(6 * la);

n = 24;
starts = linspace(-174, -128, n);
T = repmat(geo.track(0, 0, Obs = 0), 1, n);
for k = 1:n
    la = -65:0.35:-45;
    lo = starts(k) + 0.85 * (la + 65) + 0.02 * (la + 65).^2;
    obs = anom(lo, la) + 60 * randn(size(la));
    T(k) = geo.track(lo, la, Obs = obs);
end

% overlayTrack takes T (1,1) - ONE track per call (its help says so;
% geo.timeseries iterates arrays, this sibling does not). So the
% element route, and one call per track.
[figH, axH] = geo.basemap(G, "mercator", ...
    Colormap = [0.92 0.97 0.92], Hillshade = "off");
crs = geo.crs("mercator");
geo.graticule(axH, crs);
% ONE scale for all tracks, which is the whole point of the figure -
% and the API hands it over: draw the LARGEST-amplitude track with
% "auto" (its peak then reaches ScaleFraction of the diagonal), read
% H.Scale back, and give every other track that number. Scale is map
% units per observation unit, so a guessed literal is meaningless.
peak = arrayfun(@(t) max(abs(t.Obs), [], 'omitnan'), T);
[~, lead] = max(peak);
Hlead = geo.overlayTrack(axH, T(lead), crs, Style = "bicolor", ...
    LineWidth = 0.4);
for k = 1:numel(T)
    if k == lead, continue, end
    geo.overlayTrack(axH, T(k), crs, Style = "bicolor", ...
        Scale = Hlead.Scale, LineWidth = 0.4);
end
geo.frame(axH, crs);
title(axH, "Vertical deflections along altimeter tracks (synthetic)");
out = string(fullfile(od, "g6_wiggles.png"));
geo.export(figH, out, Width = 20, Resolution = 150, CloseAfter = true);
end
