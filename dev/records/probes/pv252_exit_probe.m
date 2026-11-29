function R = pv252_exit_probe(outDir)
%PV252_EXIT_PROBE  Which classes leave the runner's MATLAB slow to exit?
%
%   SYNTAX
%     R = PV252_EXIT_PROBE(OUTDIR)
%
%   DESCRIPTION
%     PR 161's CI was cancelled twice at the 20-minute limit. Both times the
%     suite and audit had passed and the last line printed 3.4 minutes
%     before the cancel; the last green run (45052575369) ended its step 6 s
%     after the same line. The identical command exits in 5 s on the bridge.
%     This probe runs the three classes PV-252 changed, then prints the
%     clock and what could keep a process alive: timers, figures, and
%     non-daemon Java threads. The gap between its last line and the step's
%     end, read from the job log, says whether these classes are the cause.
%
%   INPUTS
%     OUTDIR  (1,1) string   -   folder for the report.
%
%   OUTPUTS
%     R  struct   -   Passed, Failed, Incomplete, Threads.
%
%   ACCURACY
%     Not applicable: a probe that reports counts and names.
%
%   LIMITATIONS
%     It cannot time its own exit; the job log does.
%
%   See also rungeoMapTests.
%
%   geoMap v2.5 | 29-Nov-2026 | Claude (Anthropic)
arguments
    outDir (1,1) string
end
if ~isfolder(outDir)
    mkdir(outDir);
end
r = runtests(["TestC1_io" "TestC2_dataPool" "TestStage0_instruments"]);
R.Passed = sum([r.Passed]);
R.Failed = sum([r.Failed]);
R.Incomplete = sum([r.Incomplete]);
threads = java.lang.Thread.getAllStackTraces().keySet().toArray();
names = strings(numel(threads), 1);
keep = false(numel(threads), 1);
for k = 1:numel(threads)
    keep(k) = ~threads(k).isDaemon();
    names(k) = string(threads(k).getName());
end
names = names(keep);
R.Threads = names;
fprintf('PROBE passed %d failed %d incomplete %d\n', R.Passed, R.Failed, R.Incomplete);
fprintf('PROBE timers %d figures %d\n', numel(timerfindall), ...
    numel(findall(groot, 'Type', 'figure')));
fprintf('PROBE non-daemon thread: %s\n', names);
fprintf('PROBE body done at %s\n', string(datetime('now', 'TimeZone', 'UTC', ...
    'Format', 'HH:mm:ss')));
writelines(names, fullfile(outDir, 'threads.txt'));
end
