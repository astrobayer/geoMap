function R = pv252_exit_probe(outDir)
%PV252_EXIT_PROBE  What keeps the runner's job alive after the CI command?
%
%   SYNTAX
%     R = PV252_EXIT_PROBE(OUTDIR)
%
%   DESCRIPTION
%     PR 161's CI was cancelled twice at the 20-minute limit. Both times the
%     suite and audit had passed and the last line printed 3.4 minutes
%     before the cancel; main (run 46245187760, 29-Nov-2026) ended its step
%     7 s after the same line. The identical command exits in 5 s on the
%     bridge, and the three classes PV-252 changed, run alone on the runner,
%     exit in 5 s (run 46243897130). This second form repeats the CI
%     command phase by phase - pool, audit, manifest, the default suite,
%     build_help - stamping each, then lists what could hold the job open:
%     open files, timers, figures, non-daemon Java threads, and the child
%     processes of this MATLAB, which would hold the step's output pipe.
%
%   INPUTS
%     OUTDIR  (1,1) string   -   folder for the report.
%
%   OUTPUTS
%     R  struct   -   Audit, Suite, Threads, Children.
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
stamp("start");
pool = string(getenv("READING_DATA_POOL"));
if strlength(string(getenv("DATAPOOL"))) == 0 && strlength(pool) > 0
    setenv("DATAPOOL", pool);
end
fprintf('PROBE DATAPOOL=%s\n', getenv("DATAPOOL"));
R.Audit = geoMapAudit();
stamp("audit");
makeManifest;
R.Suite = rungeoMapTests("default");
stamp("suite");
here = pwd;
cd(fullfile(geoMapRoot(), 'dev', 'docbuild'));
build_help;
cd(here);
stamp("build_help");
threads = java.lang.Thread.getAllStackTraces().keySet().toArray();
names = strings(numel(threads), 1);
keep = false(numel(threads), 1);
for k = 1:numel(threads)
    keep(k) = ~threads(k).isDaemon();
    names(k) = string(threads(k).getName());
end
R.Threads = names(keep);
pid = matlabProcessID;
[~, R.Children] = system(sprintf(['powershell -NoProfile -Command "' ...
    'Get-CimInstance Win32_Process -Filter ''ParentProcessId=%d'' | ' ...
    'Format-Table ProcessId,Name,CommandLine -AutoSize -Wrap | Out-String -Width 300"'], pid));
fprintf('PROBE audit %d suite %d\n', R.Audit, R.Suite);
fprintf('PROBE open files %d timers %d figures %d\n', numel(fopen('all')), ...
    numel(timerfindall), numel(findall(groot, 'Type', 'figure')));
fprintf('PROBE non-daemon thread: %s\n', R.Threads);
fprintf('PROBE children of %d:\n%s\n', pid, R.Children);
writelines(R.Children, fullfile(outDir, 'children.txt'));
stamp("body done");
end

function stamp(what)
fprintf('PROBE %-10s %s\n', what, string(datetime('now', 'TimeZone', 'UTC', ...
    'Format', 'HH:mm:ss')));
end
