function out = g6_sinai()
%G6_SINAI  The final reference: a GRACE regional-mean time series.
%
%   SYNTAX
%     OUT = G6_SINAI()
%
%   DESCRIPTION
%     The Zahran Sinai depiction: temporal variation of a region's
%     mean gravity from GRACE monthly solutions - one series of
%     monthly points, 2003 through 2011, seasonal oscillation over a
%     drift, WITH THE RECORD'S OWN GAPS (the missing GRACE months are
%     NaN and the line breaks there - the toolbox's gap convention is
%     exactly this figure's honesty) and an uncertainty band. Drawn
%     by GEO.TIMESERIES, the front the panel's series tiles use, so
%     the final example exercises the series machinery standalone.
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
%     g6_sinai();
%
%   LIMITATIONS
%     Seasonal amplitude, drift and gap months are invented; only
%     the depiction imitates the reference.
%
%   See also G6_GREENLAND, GEO.TIMESERIES, GEO.TRACK.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

here = fileparts(mfilename('fullpath'));
od = fullfile(here, 'out');
if ~isfolder(od), mkdir(od); end
rng(3);

t = 2003 + (0.5:107.5) / 12;                 % monthly epochs
v = 5.5 * sin(2 * pi * (t - 0.22)) ...       % the seasonal cycle
    + 1.8 * sin(4 * pi * t + 0.7) ...
    - 0.45 * (t - t(1)) ...                  % a slow drift
    + 0.9 * randn(size(t));

% The record's own holes: GRACE months that never were.
gaps = [6, 18, 30, 66, 67, 90, 97, 103];
v(gaps) = NaN;

T = geo.track(t, zeros(size(t)), Obs = v, ...
    Time = t);   % series draws Time as the NUMBER it holds (its help, l.93)
H = geo.timeseries(T, ...
    Uncertainty = {1.4 * ones(size(t))}, ...
    ReferenceLines = 0, ...
    YLabel = "gravity variation  [\muGal]", ...
    Title = "Temporal variation in Sinai from GRACE monthly solutions (synthetic)");
out = string(fullfile(od, "g6_sinai.png"));
geo.export(H.Figure, out, Width = 18, Resolution = 150, ...
    CloseAfter = true);
end
