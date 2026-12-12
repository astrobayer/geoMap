function R = geoMapRepeatRate(selector, n, opts)
%GEOMAPREPEATRATE  How often a point fails, as a RATE rather than an outcome.
%
%   SYNTAX
%     R = GEOMAPREPEATRATE(SELECTOR)
%     R = GEOMAPREPEATRATE(SELECTOR, N)
%     R = GEOMAPREPEATRATE(..., Quiet = true)
%
%   DESCRIPTION
%     Runs the points matching SELECTOR N times and reports the failure
%     RATE per point, with the binomial uncertainty that rate carries.
%
%     WHY THIS EXISTS (V17, and it is the most expensive lesson in the
%     project so far). PV-157 is a real defect that fails about 40% of
%     the time. Both verification tiers run every point exactly ONCE, so
%     neither can see it: CI has been green on PV-157 throughout not
%     because CI starts a fresh MATLAB, but **because it rolled well**.
%
%     Worse than missing it, a once-per-point suite actively misleads
%     anyone who tries to diagnose it. At a 40% rate two arms of one run
%     each agree by chance about half the time, so a bisect over such a
%     symptom is a coin toss dressed as evidence. Four consecutive wrong
%     diagnoses of PV-157 were recorded as findings before anyone counted
%     — a regression in the wrong file, "deterministic given a warm
%     session", "a persistent latches it", and a DRAWNOW that measurement
%     later cleared. Those were not four lapses. They were one instrument
%     with no power against an intermittent signal, used four times.
%
%     WHAT A RATE BUYS THAT AN OUTCOME CANNOT. A single green run is
%     consistent with a 0% defect and with a 40% one. Twenty runs
%     separate those decisively. They do NOT separate 40% from 50%, and
%     this function says so rather than letting a reader infer a
%     difference from two numbers that differ — which is why the interval
%     is printed beside every rate and not on request.
%
%     IT DOES NOT JUDGE. There is no pass or fail here and no gate
%     conditions: a rate is evidence, and what an acceptable rate is
%     depends on the point. RUNGEOMAPTESTS remains the one runner whose
%     count is authoritative. This is the instrument you reach for once
%     that runner has shown a point to be unstable.
%
%   INPUTS
%     selector  (1,1) string  Substring of the point name, as
%                             RUNGEOMAPTESTS takes: a class, or
%                             "Class/method" for a single point.
%     n         (1,1) double  [20] Repetitions. See LIMITATIONS for what
%                             a given N can and cannot resolve.
%
%   OPTIONS
%     Quiet  (1,1) logical  [false]  Suppress the printed table.
%
%   OUTPUTS
%     R  (:,1) table  One row per point that ran at least once:
%          Name       (1,1) string   The point.
%          Runs       (1,1) double   How many times it executed.
%          Failures   (1,1) double   How many of those failed.
%          Rate       (1,1) double   Failures / Runs.
%          CI95Low    (1,1) double   Wilson lower bound.
%          CI95High   (1,1) double   Wilson upper bound.
%
%   ACCURACY
%     The interval is the **Wilson score** interval, not the textbook
%     normal approximation. That choice matters here rather than being
%     fastidious: the normal interval is badly wrong exactly where this
%     function is most often used — at or near a zero count, where it
%     collapses to the useless width [0, 0] and would report "0 of 20
%     failures" as certainty that the rate is zero. Wilson gives
%     [0, 0.161] for that case, which is the honest answer and the one
%     that stops a repair being declared proven by twenty lucky runs.
%
%   ERRORS
%     geoMapRepeatRate:NoPointsMatched - SELECTOR matched nothing, which
%                                        is a typo rather than a rate of
%                                        zero, and is refused as such.
%       geoMapRepeatRate:Reentrant       - SELECTOR matched a point that
%                                        calls this function, so each
%                                        repetition would spawn N more.
%                                        Refused rather than run: the
%                                        symptom is a wedged machine,
%                                        not a wrong number (PV-158).
%
%   EXAMPLE
%     R = geoMapRepeatRate("TestE4_panel/theMapTilesHaveEqualPlottedHeights", 20)
%
%   LIMITATIONS
%     **N is a resolution, and 20 is not a large number.** At n = 20 a
%     true rate of 0.4 and one of 0.5 are not distinguishable, and this
%     function will not pretend otherwise. To claim a repair worked, the
%     interval after the repair must exclude the rate measured before it;
%     for a defect near 40%, that needs roughly n = 50, and for a rate
%     near a few percent, several hundred.
%
%     Every repetition is a fresh point in the same MATLAB session, so a
%     defect that needs a fresh PROCESS is outside this instrument's
%     reach — as is one that only appears under a different renderer or
%     platform. It measures repetition, not environment.
%
%   See also RUNGEOMAPTESTS, GEOMAPTESTRECORD.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 23-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    selector (1,1) string
    n (1,1) double {mustBeInteger, mustBePositive} = 20
    opts.Quiet (1,1) logical = false
end

% RE-ENTRANCY IS REFUSED, because the failure mode is not a wrong
% answer but a wedged machine. A selector that matches a test which
% itself calls this function makes every invocation spawn N more:
% exponential, silent, and indistinguishable from a slow suite. It
% wedged a CI run for 17 minutes before anyone looked (PV-158).
%
% A depth counter rather than a name check: what matters is that this
% function is already running, not which selector reached it, and a
% name check would need to know every caller.
persistent DEPTH
if isempty(DEPTH)
    DEPTH = 0;
end
if DEPTH > 0
    error("geoMapRepeatRate:Reentrant", ...
        "geoMapRepeatRate is already running. The selector '%s' has " + ...
        "matched a point that calls it again, so each repetition would " + ...
        "spawn N more. Point the probe at a class that does not contain " + ...
        "the probe.", selector);
end
% RESET BY ASSIGNMENT, NOT BY `clear`. The first version released the
% guard with an onCleanup calling `clear geoMapRepeatRate`, which does
% not reset a persistent in a function still on the stack: DEPTH stayed
% at 1 and every later call in the session was refused as re-entrant.
% Two of this file's own tests failed that way. try/catch is uglier and
% it works, which settles it.
DEPTH = 1;

try
root = geoMapRoot();
addpath(root, fullfile(geoMapDevRoot(), 'tests'), fullfile(geoMapDevRoot(), 'tools'), ...
        fullfile(geoMapDevRoot(), 'docs', 'dev', 'records'));

import matlab.unittest.TestSuite
suite = TestSuite.fromFolder(fullfile(geoMapDevRoot(), 'tests'));
suite = suite(contains(string({suite.Name}), selector));
if isempty(suite)
    error("geoMapRepeatRate:NoPointsMatched", ...
        "'%s' matched no test point. An empty selector is a typo, not " + ...
        "a rate of zero, so it is refused rather than reported as 0%%.", ...
        selector);
end

names = string({suite.Name});
uniq = unique(names, 'stable');
failures = zeros(numel(uniq), 1);
runs = zeros(numel(uniq), 1);

runner = matlab.unittest.TestRunner.withNoPlugins();
for rep = 1:n
    res = runner.run(suite);
    for k = 1:numel(res)
        idx = uniq == string(res(k).Name);
        runs(idx) = runs(idx) + 1;
        failures(idx) = failures(idx) + double(res(k).Failed);
    end
    if ~opts.Quiet
        fprintf('.');
        if mod(rep, 50) == 0
            fprintf(' %d\n', rep);
        end
    end
end
if ~opts.Quiet
    fprintf('\n');
end

rate = failures ./ max(runs, 1);
[lo, hi] = wilson(failures, runs);
R = table(uniq(:), runs, failures, rate, lo, hi, ...
    'VariableNames', {'Name', 'Runs', 'Failures', 'Rate', 'CI95Low', 'CI95High'});

if ~opts.Quiet
    fprintf('\n-------------------------------------------------------------\n');
    fprintf(' FAILURE RATE OVER %d REPETITIONS\n', n);
    fprintf('-------------------------------------------------------------\n');
    for k = 1:height(R)
        fprintf('  %-52s %3d/%-3d  %5.2f  [%4.2f %4.2f]\n', ...
            extractAfter(R.Name(k), max(strfind(R.Name(k), '/'), 0) + 0), ...
            R.Failures(k), R.Runs(k), R.Rate(k), R.CI95Low(k), R.CI95High(k));
    end
    fprintf(['  The interval is Wilson, and it is printed because a rate\n' ...
             '  without one invites the comparison it cannot support: at\n' ...
             '  n = %d, 0.40 and 0.50 are the same reading.\n'], n);
end
DEPTH = 0;
catch err
    DEPTH = 0;
    rethrow(err);
end
end

% ======================================================================
function [lo, hi] = wilson(k, m)
%WILSON  Score interval, which behaves at k = 0 where the normal one does not.
z = 1.959963984540054;                  % two-sided 95%
m = max(m, 1);
p = k ./ m;
denom = 1 + z^2 ./ m;
centre = (p + z^2 ./ (2 * m)) ./ denom;
half = (z ./ denom) .* sqrt(p .* (1 - p) ./ m + z^2 ./ (4 * m.^2));
lo = max(centre - half, 0);
hi = min(centre + half, 1);
end
