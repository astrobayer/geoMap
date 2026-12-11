function ok = preflight(options)
%PREFLIGHT  The MATLAB half of the gates, before a push rather than after.
%
%   SYNTAX
%     OK = PREFLIGHT()
%     OK = PREFLIGHT(Suite = false)
%     OK = PREFLIGHT(Tier = "deep")
%     OK = PREFLIGHT(Suites = ["TestE4_panel" "TestD2_annotations"])
%
%   DESCRIPTION
%     Runs GEOMAPAUDIT and then the test suite, reports BOTH, and returns
%     one verdict. It exists because of a measurement, not a preference.
%
%     WHAT IT COSTS TO SKIP THIS. Measured on run 33167504252: the static
%     gates job takes 6 s, the mirror 30 s, and the MATLAB job 7.7 min -
%     50 s of which is installing MATLAB and 5.9 min of which is the suite
%     itself. Over one branch this session, SEVEN red CI runs were needed
%     to land one round, and FOUR of them reported findings that cost
%     seconds to reproduce here: an %#ok<AGROW> in +geo, an identifier
%     raised and documented nowhere, a front over its line budget, and a
%     stale generated page. That is roughly half an hour of waiting for
%     answers that were already available on this machine.
%
%     WHY IT RUNS BOTH HALVES EVEN WHEN THE FIRST FAILS. CI asserted the
%     audit before the suite, so a red audit hid every test result behind
%     it: the audit was repaired, the next run went red on two test
%     failures that had been waiting the whole time, and the round cost
%     two cycles instead of one. `tools/gates.sh` never had this problem -
%     it accumulates - so this function follows the shell script and CI
%     was changed to match them both.
%
%     WHAT IT DOES NOT COVER, AND THIS IS THE POINT OF SAYING SO. It runs
%     NO Python: not `mcheck`, `provenance_audit`, `ledger_sync`,
%     `oracle_sync` or `version_sync`, and not the mirror. A PASS here is
%     a claim about the audit and the suite and about nothing else - an
%     instrument's silence is evidence only about what it inspects.
%
%     THOSE FIVE ARE NOT OUT OF REACH HERE, and this block said they were
%     until 27-Oct-2026 (R-072, finding 2). It claimed Python was not
%     installed on this machine. Measured: Python 3.13.15 and 3.14.7 are
%     both present, and all five run and pass over this tree in seconds.
%     The claim sent bridge sessions to CI for answers already available
%     on the machine they were sitting at, which is the exact cost this
%     function exists to avoid. Run them before a push:
%
%       python dev/tools/mcheck.py .            % and the other four
%
%     The MIRROR half is still CI's: it wants the GDAL command-line
%     utilities (oracles O7 and O8), which are not installed here.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     ok  (1,1) logical  True only if every part that RAN passed.
%
%   OPTIONS
%     Audit     (1,1) logical  [true]   Run GEOMAPAUDIT.
%     Suite     (1,1) logical  [true]   Run the tests.
%     Suites    (1,:) string   [""]     Named suites instead of all. A
%                                       SUBSET IS NOT THE GATE: it skips
%                                       the coverage judge, so it reports
%                                       PARTIAL and never PASS.
%     SelfTest  (1,1) logical  [true]   Audit's own fault injection.
%     Tier      (1,1) string   ["fast"] The tier RUNTEST_GEOMAP runs
%                                       for the full suite: "fast", as a
%                                       pull request does, or "deep",
%                                       which adds the whole-product and
%                                       the speed points (D-078; it was
%                                       Extended = true through 3.1.4).
%
%   ACCURACY
%     No numerical claim of its own. It reports what GEOMAPAUDIT and
%     RUNGEOMAPTESTS report and adds nothing.
%
%   ERRORS
%     (none raised) A thrown suite is CAUGHT and reported as a failure,
%     so an audit verdict is never lost to an error further down.
%
%   EXAMPLE
%     ok = preflight();                          % before every push
%     ok = preflight(Suites = "TestE4_panel");   % while iterating
%
%   LIMITATIONS
%     One machine, one platform. It cannot see a CI/MCP disagreement,
%     which is the class of defect PV-194 and PV-197 belong to, and it is
%     not a substitute for the hosted run.
%
%     A FULL RUN DOES NOT FIT IN ONE MATLAB MCP CALL. Measured 28-Aug:
%     PREFLIGHT() with the whole suite exceeds the bridge's four-minute
%     reply limit and the call returns nothing, which reads exactly like
%     a crashed bridge and costs four minutes to learn. The suite alone
%     is ~5.9 min on a hosted runner and is not faster here. From a
%     bridge session use one of the two shapes that DO fit, both timed
%     on the same machine:
%
%       preflight(Suite = false)                   audit only,   13.4 s
%       preflight(Audit = false, Suites = [...])   two suites,    8.7 s
%
%     For a full local run, drive it from a shell instead, where nothing
%     is waiting on a reply:
%
%       matlab -batch "runTest_geoMap('fast', Exit = true)"
%
%     which is what tools/gates.sh already does for its MATLAB half.
%
%     THE FULL SUITE IS RUNTEST_GEOMAP'S (D-078). This function calls it
%     and adds the audit with its self-test; the named-subset shape is
%     its own, and is never the gate.
%
%   See also GEOMAPAUDIT, RUNTEST_GEOMAP, RUNGEOMAPTESTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 14-Nov-2026 | Claude Opus 5.5 (Anthropic)
%   geoMap v2.0 | 11-Dec-2026 | Claude Fable 5.2 (Anthropic): the full
%   suite through runTest_geoMap, Tier for Extended (4.0.0, D-078)

arguments
    options.Audit (1,1) logical = true
    options.Suite (1,1) logical = true
    options.Suites (1,:) string = string.empty
    options.SelfTest (1,1) logical = true
    options.Tier (1,1) string {mustBeMember(options.Tier, ["fast" "deep"])} = "fast"
end

t0 = tic;
auditOk = [];
suiteOk = [];
partial = ~isempty(options.Suites);

if options.Audit
    auditOk = geoMapAudit(SelfTest = options.SelfTest);
end

if options.Suite
    try
        if partial
            makeManifest;
            % AGAINST THE TREE, NOT AGAINST PWD. This read
            % fullfile("tests", ...) until PV-221, which worked only
            % because the repository root happened to be the working
            % directory - and silently found nothing anywhere else.
            r = testsuite(fullfile(geoMapDevRoot(), "tests", ...
                options.Suites + ".m"));
            res = run(r);
            suiteOk = ~any([res.Failed]) && ~any([res.Incomplete]);
            fprintf('\n subset: %d passed, %d failed, %d incomplete\n', ...
                nnz([res.Passed]), nnz([res.Failed]), nnz([res.Incomplete]));
        else
            suiteOk = runTest_geoMap(options.Tier);
        end
    catch err
        suiteOk = false;
        fprintf(2, '\n the suite THREW rather than failed: %s\n %s\n', ...
            err.identifier, err.message);
    end
end

ran = [auditOk, suiteOk];
ok = ~isempty(ran) && all(ran);

fprintf('\n=============================================================\n');
fprintf(' preflight  %.1f s\n', toc(t0));
fprintf('   audit    %s\n', verdict(auditOk));
fprintf('   suite    %s%s\n', verdict(suiteOk), subsetNote(partial, options.Suites));
if partial
    fprintf('   VERDICT  PARTIAL - a named subset skips the coverage judge,\n');
    fprintf('            so this is not the gate and must not be read as one.\n');
else
    fprintf('   VERDICT  %s\n', verdict(ok));
end
fprintf('   NOT RUN  the five Python gates and the mirror. CI owns those.\n');
fprintf('=============================================================\n');
end

% ======================================================================
function s = verdict(v)
%VERDICT  Three states, and "did not run" is never printed as a pass.
if isempty(v)
    s = 'not run';
elseif v
    s = 'PASS';
else
    s = 'FAIL';
end
end

% ======================================================================
function s = subsetNote(partial, suites)
%SUBSETNOTE  Name the subset in the report, so a later reader cannot
%   mistake a partial run for a full one by reading the verdict alone.
if partial
    s = sprintf('  (subset: %s)', strjoin(suites, ', '));
else
    s = '';
end
end
