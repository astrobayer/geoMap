function ok = rungeoMapTests(selector, opts)
%RUNGEOMAPTESTS  The one project runner. Its count is authoritative.
%
%   DESCRIPTION
%     Never call MATLAB's directory-discovery entry point directly: a
%     runner that reports what it did is the instrument. This one verifies
%     the transfer manifest BEFORE running anything, then reports what
%     loaded, per-suite seconds, the warning inventory by identifier, every
%     measurement left behind by a passing assertion, and the per-function
%     test-category coverage.
%
%     A green gate means: zero failures AND every suite loaded AND no new
%     warning identifier AND no speed budget exceeded AND the manifest
%     verified AND no test left a figure open. Not "the number went up".
%
%     The figure census was added last and is the one that had already
%     been failing silently: a green 516-point run left four visible
%     figures on the target machine, and no gate here could see them
%     (PV-149).
%
%   SYNTAX
%     ok = rungeoMapTests()             % the fast tier (every pull request)
%     ok = rungeoMapTests("extended")   % slow correctness points, EXTENDED.md
%     ok = rungeoMapTests("realdata")   % points that read the full products
%     ok = rungeoMapTests("speed")      % speed tier only
%     ok = rungeoMapTests("all")        % every tier
%     ok = rungeoMapTests("TestB1")     % name filter
%     ok = rungeoMapTests(..., SkipManifest=true)
%
%   INPUTS
%     selector  (1,1) string  ["default"] "default" | "extended" |
%                             "realdata" | "speed" | "all" | any other
%                             value is treated as a test-name substring
%                             filter. "default" is the fast tier: the
%                             correctness points less those tagged
%                             realdata and those EXTENDED.md lists.
%
%   OPTIONS
%     SkipManifest  (1,1) logical  [false]  Skip manifest verification.
%                                           Under Tier B this is a debt,
%                                           not a convenience.
%     Verbosity     (1,1) double   [2]      matlab.unittest verbosity.
%
%   OUTPUTS
%     ok  (1,1) logical  True only if the full green-gate definition holds.
%
%   ACCURACY
%     The pass count is authoritative but not sufficient: a suite that
%     silently fails to load is indistinguishable from a green run by the
%     pass count alone. Predict the count before the run and reconcile it
%     against the three sums this function prints.
%
%   ERRORS
%     Tree integrity:
%       geo:runner:ManifestMismatch - a shipped file is missing, truncated
%                                     or altered relative to MANIFEST.txt
%       geo:runner:NoTests          - the selector matched nothing
%       geo:runner:StaleExtendedList - EXTENDED.md names a test the suite
%                                     does not declare
%
%   EXAMPLE
%     ok = rungeoMapTests("all");
%
%   LIMITATIONS
%     The warning inventory captures the LAST warning raised per test
%     method, via lastwarn. MATLAB offers no global warning hook, so a test
%     that raises two different identifiers reports only the second. This
%     under-reports and is recorded as such (finding PV-013). It is
%     adequate for the gate because the gate asserts the inventory is
%     EMPTY except for one deliberate probe: any leak shows up as a
%     non-empty inventory regardless of ordering.
%
%   See also GEOMAPTESTCASE, MAKEMANIFEST.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 13-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    selector (1,1) string = "default"
    opts.SkipManifest (1,1) logical = false
    opts.Verbosity (1,1) double = 2
    opts.KeepFigures (1,1) logical = ...
        strlength(string(getenv("GEOMAP_KEEP_FIGURES"))) > 0
end

root = geoMapRoot();
addpath(root, fullfile(geoMapDevRoot(), 'tests'), fullfile(geoMapDevRoot(), 'tools'), ...
        fullfile(geoMapDevRoot(), 'records'));

% D-037: figure review. Armed for the WHOLE run through the harness's
% capture hook - a default DeleteFcn, so every figure is exported at
% the moment it closes, whoever closes it. Off by default, zero cost
% when off; the env variable is the batch-friendly spelling.
if opts.KeepFigures
    outDir = fullfile(geoMapDevRoot(), 'figure_review', ...
        char(datetime('now', 'Format', 'yyyyMMdd_HHmmss')));
    GeoMapTestCase.armFigureCapture(outDir);
    cleanupCapture = onCleanup(@() GeoMapTestCase.armFigureCapture(""));
    fprintf(' figure review     -> %s\n', outDir);
end

fprintf('\n=============================================================\n');
fprintf(' geoMap v2 test runner   %s\n', string(datetime("now")));
fprintf(' machine: %s\n', geoMapMachineTag());

% THE RENDERER IS A PROPERTY OF THE MACHINE, SO THE RUNNER REPORTS IT
% AND DOES NOT LET IT ARRIVE AS A STRAY WARNING (PV-154). A hosted
% runner has no GPU, so the first real render raises
% MATLAB:graphics:HardwareUnavailable - once, and non-deterministically:
% it appeared in CI run 235 and not in 234, on rendering code that had
% not changed between them. Gating on it makes the suite flaky about the
% hardware rather than informative about the toolbox.
%
% It is turned off HERE, for the duration, with a cleanup-based restore,
% and the fact it carried is promoted to a measured line in this header.
% Nothing is hidden: a reader now learns the renderer on EVERY run,
% rather than learning it from one warning on the first render of a
% session. VALIDATION_GUIDE Part 5 gives the idiom; R3 gives the reason
% - a diagnostic is a claim about the world, so derive it from what the
% run actually holds.
prevHW = warning('off', 'MATLAB:graphics:HardwareUnavailable');
restoreHW = onCleanup(@() warning(prevHW));                     %#ok<NASGU>
fprintf(' renderer: %s\n', rendererDescription());
fprintf(' screen: %s\n', screenDescription());

% THE DATA POOL IS REPORTED FOR THE SAME REASON THE RENDERER IS. The fast
% tier reads only the committed excerpts and never the pool (plan
% 2026-11-29); the realdata points read the pool, or the old flat folder
% of geo.dataFolder for one release, and skip without it. A run's header
% says which, so a realdata run that skipped everything cannot read as one
% that measured the full products.
fprintf(' data pool: %s\n', dataPoolDescription());
fprintf('=============================================================\n');

% --- 1. Manifest, before anything runs ------------------------------
manifestOk = true;
if opts.SkipManifest
    fprintf('\n[manifest] SKIPPED - this is a verification debt, not a\n');
    fprintf('           convenience. A transfer loss will now surface as\n');
    fprintf('           a mysterious test failure rounds later.\n');
else
    [manifestOk, mreport] = verifyManifest(root);
    fprintf('\n[manifest] %s\n', mreport);
end

% --- 2. Build the suite ---------------------------------------------
import matlab.unittest.TestSuite
import matlab.unittest.TestRunner

suite = TestSuite.fromFolder(fullfile(geoMapDevRoot(), 'tests'));
% Coverage is judged on what the suites DECLARE: a "default" run leaves the
% speed tier out, and fed the selection the judge reports MISSING: speed.
declared = suite;
if isempty(suite)
    error('geo:runner:NoTests', ...
        'No tests found in %s.', fullfile(geoMapDevRoot(), 'tests'));
end

suite = selectTier(suite, selector);
if isempty(suite)
    error('geo:runner:NoTests', ...
        'Selector "%s" matched no tests.', selector);
end

% --- 3. Run ----------------------------------------------------------
geoMapTestRecord('reset');
runner = TestRunner.withTextOutput('OutputDetail', opts.Verbosity);
plugin = WarningInventoryPlugin();
runner.addPlugin(plugin);
figCensus = FigureCensusPlugin();
runner.addPlugin(figCensus);

result = runner.run(suite);

% --- 4. Report -------------------------------------------------------
fprintf('\n-------------------------------------------------------------\n');
fprintf(' FILES LOADED\n');
fprintf('-------------------------------------------------------------\n');
classes = unique(extractBefore(string({suite.Name}) + "/", "/"));
for i = 1:numel(classes)
    n = sum(startsWith(string({suite.Name}), classes(i)));
    fprintf('  %-40s %4d points\n', classes(i), n);
end

fprintf('\n-------------------------------------------------------------\n');
fprintf(' PER-SUITE SECONDS\n');
fprintf('-------------------------------------------------------------\n');
names = string({result.Name});
dur = [result.Duration];
for i = 1:numel(classes)
    m = startsWith(names, classes(i));
    fprintf('  %-40s %8.2f s\n', classes(i), sum(dur(m)));
end
fprintf('  %-40s %8.2f s\n', 'TOTAL', sum(dur));
fprintf(['  NOTE: do not compare these across rounds of different\n' ...
         '  colour. A failing verification makes the framework build a\n' ...
         '  diagnostic, resolve a stack and format links, which is not\n' ...
         '  free.\n']);

nInc = sum([result.Incomplete]);   % read here: the filter inventory needs it

fprintf('\n-------------------------------------------------------------\n');
fprintf(' WARNING INVENTORY\n');
fprintf('-------------------------------------------------------------\n');
inv = plugin.Inventory;
% The filter registry is the allow-list for the geo:filter:* family.
% Audit finding A-1: a filtered point did not run, and the gate had no
% way to tell one that was expected from one that was not. Registering
% the REASON rather than bounding the COUNT reuses the alarm that was
% already here; nothing was added to the gate.
registered = readFilterRegistry(fullfile(geoMapDevRoot(), 'tests', 'FILTERS.md'));
allowed = ["geo:internal:testProbe", registered];
warnOk = true;
if isempty(fieldnames(inv))
    fprintf('  (empty)\n');
else
    ids = string(fieldnames(inv));
    for i = 1:numel(ids)
        id = ids(i);
        realId = inv.(id).id;
        n = inv.(id).count;
        isAllowed = any(realId == allowed);
        fprintf('  %-50s %4d %s\n', realId, n, ...
            string(missing2str(isAllowed)));
        if ~isAllowed
            warnOk = false;
        end
    end
end
if ~warnOk
    fprintf(['  GATE FAILED: an identifier appeared that is neither the\n' ...
             '  deliberate probe (%s) nor a filter\n' ...
             '  reason registered in tests/FILTERS.md. A test that\n' ...
             '  raises a warning on purpose must call\n' ...
             '  tc.suppressWarning(id); a test that filters must call\n' ...
             '  tc.filterBecause(id, why) with a REGISTERED id.\n'], ...
             allowed(1));
end

fprintf('\n-------------------------------------------------------------\n');
fprintf(' FILTER INVENTORY  (points that did NOT run)\n');
fprintf('-------------------------------------------------------------\n');
reportFilters(inv, registered, nInc);

fprintf('\n-------------------------------------------------------------\n');
fprintf(' MEASUREMENTS LEFT BY PASSING ASSERTIONS\n');
fprintf('-------------------------------------------------------------\n');
recs = geoMapTestRecord('get');
speedOk = true;
% Audit finding A-1, second half. speedOk was initialised true and then
% ANDed over whatever ratio records existed, so an empty set earned the
% tick: the gate could not tell "the budgets were met" from "the budgets
% were not measured". The three-state answer is decided below, after the
% records are read, from what the SUITE contained rather than from what
% it happened to leave behind - five weak graphics ratios survived the
% probe run and would have gone on earning the tick.
speedSel = arrayfun(@(x) any(string(x.Tags) == "speed"), suite);
nSpeedSel = sum(speedSel);
nSpeedRan = nSpeedSel - sum([result(speedSel).Incomplete]);
nVal = 0; nRatio = 0; nWeak = 0;
for i = 1:numel(recs)
    r = recs{i};
    switch r.kind
        case "value"
            nVal = nVal + 1;
            fprintf('  [value] %-44s %12.6g %s (bound %s %.6g)\n', ...
                r.label, r.actual, r.units, r.cmp, r.bound);
        case "ratio"
            nRatio = nRatio + 1;
            nWeak = nWeak + double(r.weak);
            pass = (r.direction == "<=" && r.ratio <= r.budget) || ...
                   (r.direction == ">=" && r.ratio >= r.budget);
            speedOk = speedOk && pass;
            fprintf('  [ratio%s] %-42s %8.4g %s %-8.4g band %.4g..%.4g\n', ...
                repmat('*', 1, double(r.weak)), r.label, r.ratio, ...
                r.direction, r.budget, r.band(1), r.band(2));
    end
end
fprintf('  (%d value records, %d ratio records, %d of them weak/graphics)\n', ...
    nVal, nRatio, nWeak);

if nSpeedSel > 0 && nSpeedRan == 0
    speedOk = false;
    speedNote = sprintf(['NOT MEASURED: %d speed-tagged points were ' ...
        'selected and every one filtered'], nSpeedSel);
elseif nSpeedSel == 0
    speedNote = 'tier not selected by this run';
else
    speedNote = sprintf('%d of %d speed-tagged points ran', ...
        nSpeedRan, nSpeedSel);
end
fprintf('  speed tier: %s\n', speedNote);

fprintf('\n-------------------------------------------------------------\n');
fprintf(' FIGURE CENSUS  (methods that left a figure open)\n');
fprintf('-------------------------------------------------------------\n');
% PV-149. Every other condition below reads results, warnings, filters,
% budgets, coverage or sources; none of them reads the graphics root,
% and a green 516-point run left four visible figures behind without a
% single instrument noticing. Reported, never cleaned up: closing them
% here would make the gate green by destroying its evidence, and would
% close figures the operator opened for their own reasons.
leaks = figCensus.Leaks;
figOk = isempty(leaks);
if figOk
    fprintf('  (none - the graphics root ends as it began)\n');
else
    for i = 1:numel(leaks)
        fprintf('  %-58s +%d\n', leaks(i).name, leaks(i).delta);
    end
    fprintf(['  GATE FAILED: a test that leaves a figure open has\n' ...
             '  changed the machine it measures. Either the method must\n' ...
             '  close what it opened, or - the usual case - a library\n' ...
             '  function created a figure and failed before finishing\n' ...
             '  it. See geo.internal.discardOnFailure.\n']);
end

fprintf('\n-------------------------------------------------------------\n');
fprintf(' TEST-CATEGORY COVERAGE BY FUNCTION\n');
fprintf('-------------------------------------------------------------\n');
covOk = reportCategoryCoverage(root, declared);

fprintf('\n-------------------------------------------------------------\n');
fprintf(' STATIC AUDIT\n');
fprintf('-------------------------------------------------------------\n');
% Part of the green gate by definition (handover 2.6.1), so it is read
% here and not only in the shell script. SelfTest is off: the audit's
% fixtures are already exercised as test points by TestStage03_audit, and
% running them twice would double the cost for no new information.
[auditOk, auditFindings] = geoMapAudit(root, SelfTest = false, ...
    Verbose = false);
if auditOk
    fprintf('  geoMapAudit: 0 findings\n');
else
    for i = 1:numel(auditFindings)
        fprintf('  ! [%s] %s: %s\n', auditFindings(i).check, ...
            auditFindings(i).file, auditFindings(i).message);
    end
end

% --- 5. The gate -----------------------------------------------------
nFail = sum([result.Failed]);
nPass = sum([result.Passed]);

fprintf('\n=============================================================\n');
fprintf(' RECONCILE THE COUNT THREE WAYS\n');
fprintf('-------------------------------------------------------------\n');
fprintf('  passed + failed + incomplete = %d + %d + %d = %d\n', ...
    nPass, nFail, nInc, nPass + nFail + nInc);
fprintf('  suite size                   = %d\n', numel(suite));
fprintf('  per-class sum                = %d\n', numel(result));
fprintf(['  Compare these against the count you predicted BEFORE the\n' ...
         '  run. A prediction that misses is the cheapest available\n' ...
         '  signal that the change was not the change you thought you\n' ...
         '  made. Do not write the number into any document.\n']);

% --- 5b. The version, reported and not judged (PV-238) ---------------
% D-058's patch == suite-size condition is retired: the patch is a
% semantic fix counter (ruling of 21-Sep-2026). The three-literal chain
% is version_sync's and the audit's; a third copy here would be F6.
isFullRun = (selector == "all");

ok = (nFail == 0) && manifestOk && warnOk && speedOk && covOk && ...
     auditOk && figOk;
% A subset run may be green and is not a green GATE. The words are
% reserved for the run the gate is defined over, so a screenshot of a
% partial run cannot be read as one (audit finding A-1).
if isFullRun
    fprintf('\n GREEN GATE: %s\n', ternary(ok, 'PASS', 'FAIL'));
else
    fprintf('\n PARTIAL RUN (selector "%s"): %s\n', string(selector), ...
        ternary(ok, 'clean so far', 'FAIL'));
    fprintf(['   This is NOT the green gate. The gate is defined over\n' ...
             '   rungeoMapTests("all").\n']);
end
fprintf('   zero failures      %s\n', tick(nFail == 0));
fprintf('   manifest verified  %s\n', tick(manifestOk));
fprintf('   warning inventory  %s\n', tick(warnOk));
fprintf('   speed budgets      %s   (%s)\n', tick(speedOk), speedNote);
fprintf('   category coverage  %s\n', tick(covOk));
fprintf('   figure census      %s   (%d leaking method(s))\n', ...
    tick(figOk), numel(leaks));
fprintf('   static audit       %s\n', tick(auditOk));
fprintf('   version            %s   (reported; not a condition since PV-238)\n', ...
    geo.version().String);
fprintf('=============================================================\n\n');
end

% ----------------------------------------------------------------------
function suite = selectTier(suite, selector)
%SELECTTIER  The points a selector names (plan 2026-11-29, D5).
%   "default" is the FAST tier, the one every pull request runs: the
%   correctness points, less the realdata points (they read the user's
%   pool) and less the points EXTENDED.md lists (correctness points too
%   slow for a 5-minute job; measured, listed by name, nothing deleted).
%   "extended", "realdata", "speed" and "all" run only when started.
correctnessTags = ["contract" "reference" "precision" "robustness" ...
                   "vectorisation" "metamorphic"];
extended = readExtendedList(fullfile(geoMapDevRoot(), 'tests', 'EXTENDED.md'), suite);
isRealdata = arrayfun(@(x) any(string(x.Tags) == "realdata"), suite);
isExtended = ismember(string({suite.Name}), extended);
switch selector
    case "default"
        suite = selectAnyTag(suite(~isRealdata & ~isExtended), correctnessTags);
    case "extended"
        suite = suite(isExtended);
    case "realdata"
        suite = suite(isRealdata);
    case "all"
        % everything
    case "speed"
        suite = suite(arrayfun(@(x) any(string(x.Tags) == "speed"), suite));
    otherwise
        suite = suite(contains(string({suite.Name}), selector));
end
end

function names = readExtendedList(file, declared)
%READEXTENDEDLIST  The test names EXTENDED.md lists, each checked to exist.
%   A row naming no declared test is refused: a renamed point would
%   otherwise fall silently back into the fast tier, and a list that
%   cannot drift is the reason it lives in one file.
L = strtrim(string(splitlines(fileread(file))));
t = regexp(L(startsWith(L, "| Test")), '^\| (\S+) \|', 'tokens', 'once');
names = string(cellfun(@(c) c{1}, t, UniformOutput = false))';
known = string({declared.Name});
stale = setdiff(names, known);
if ~isempty(stale)
    error('geo:runner:StaleExtendedList', ...
        'EXTENDED.md lists tests the suite does not declare: %s', ...
        strjoin(stale, ', '));
end
end

function s = selectAnyTag(suite, tags)
keep = false(1, numel(suite));
for i = 1:numel(suite)
    keep(i) = any(ismember(tags, string(suite(i).Tags)));
end
s = suite(keep);
end

function ok = reportCategoryCoverage(root, suite)
required = ["contract" "reference" "precision" "robustness" ...
            "vectorisation" "metamorphic" "speed"];
exemptFile = fullfile(geoMapDevRoot(), 'tests', 'EXEMPTIONS.md');
exempt = readExemptions(exemptFile);

classes = unique(extractBefore(string({suite.Name}) + "/", "/"));
ok = true;
for i = 1:numel(classes)
    cls = classes(i);
    try
        mc = meta.class.fromName(char(cls));
        pIdx = find(string({mc.PropertyList.Name}) == "CoveredFunctions", 1);
        if isempty(pIdx)
            % A FINDING, NOT A SKIP. Audit finding A-5: this printed and
            % left ok untouched, so a suite could opt out of category
            % coverage by FORGETTING to declare what it covers - the
            % same shape as A-1, a condition satisfied by the absence of
            % the thing it checks.
            fprintf(['  %-30s NO CoveredFunctions DECLARED. Category ' ...
                     'coverage cannot be measured for a suite that does ' ...
                     'not say what it covers. Declare it empty if it ' ...
                     'covers scenarios rather than functions.\n'], cls);
            ok = false;
            continue
        end
        covered = string(mc.PropertyList(pIdx).DefaultValue);
        if isempty(covered)
            % AN EMPTY DECLARATION IS A DECISION, and the distinction is
            % the whole of A-5. TestIntegration covers no single
            % function - that is what makes it an integration suite -
            % and claiming one would promise all seven categories for it
            % HERE, where they belong in that function's own suite. The
            % first repair made that documented decision a red gate,
            % which is a check refusing a legitimate answer rather than
            % an omission. Saying so out loud is what an omission could
            % not do.
            fprintf(['  %-30s declares no covered function: scenarios, ' ...
                     'not functions.\n'], cls);
            continue
        end
    catch loadErr
        % And a class whose metaclass will not load printed NOTHING at
        % all, which is worse: it left no trace that a suite had been
        % passed over.
        fprintf('  %-30s METACLASS WOULD NOT LOAD (%s)\n', cls, ...
            loadErr.identifier);
        ok = false;
        continue
    end
    m = startsWith(string({suite.Name}), cls);
    tags = unique([suite(m).Tags]);
    tags = string(tags);
    for f = covered(:)'
        missingTags = setdiff(required, tags);
        missingTags = missingTags(~isExempt(exempt, f, missingTags));
        if isempty(missingTags)
            fprintf('  %-30s %-22s all categories\n', cls, f);
        else
            fprintf('  %-30s %-22s MISSING: %s\n', cls, f, ...
                strjoin(missingTags, ', '));
            ok = false;
        end
    end
end
if ok
    fprintf('  (no gaps outside EXEMPTIONS.md)\n');
else
    fprintf(['  An exemption is a claim that the test is impossible, not\n' ...
             '  that it is inconvenient. Add a row to EXEMPTIONS.md with a\n' ...
             '  reason, or ship the category.\n']);
end
end

function e = readExemptions(f)
e = struct('fcn', strings(0), 'cat', strings(0));
if exist(f, 'file') ~= 2, return, end
lines = string(splitlines(fileread(f)));
for i = 1:numel(lines)
    if ~startsWith(strtrim(lines(i)), "|"), continue, end
    parts = strtrim(split(lines(i), "|"));
    parts(parts == "") = [];
    if numel(parts) < 3, continue, end
    if parts(1) == "Function" || startsWith(parts(1), "---"), continue, end
    e.fcn(end+1) = parts(1);
    e.cat(end+1) = parts(2);
end
end

function tf = isExempt(e, fcn, cats)
tf = false(size(cats));
for i = 1:numel(cats)
    tf(i) = any(e.fcn == fcn & e.cat == cats(i));
end
end

function out = ternary(c, a, b)
if c, out = a; else, out = b; end
end

function s = tick(c)
s = ternary(c, 'ok', 'FAILED');
end

function s = missing2str(isAllowed)
s = ternary(isAllowed, '(deliberate probe)', '<-- NEW, fails the gate');
end

% ----------------------------------------------------------------------
function d = dataPoolDescription()
%DATAPOOLDESCRIPTION  Where the realdata points look, measured.
%   Never raises: a runner that fails while describing the machine is
%   worse than one that says it could not tell.
[pool, from] = geo.internal.dataPool();
if strlength(pool) == 0
    d = "(none set; realdata points skip unless geo.dataFolder names the old folder)";
elseif ~isfolder(pool)
    d = pool + " (" + from + ")   <-- SET BUT MISSING; realdata points will skip";
else
    d = pool + " (" + from + ")";
end
if ispref("geoMap", "DataFolder")
    d = d + "; old folder " + string(getpref("geoMap", "DataFolder"));
end
end

function d = screenDescription()
%SCREENDESCRIPTION  The screen is a fact the suite depends on (PV-195).
%   A visible figure larger than the screen is clamped by the window
%   manager after it is shown, and every rectangle read from it moves;
%   the self-hosted runner drew a 630 pt page 102 pt short before anyone
%   knew its screen was small. Printed on every run so a tier difference
%   is read, not guessed.
scr = get(groot, 'ScreenSize');
d = sprintf('%d x %d px at %g px/in', scr(3), scr(4), ...
    get(groot, 'ScreenPixelsPerInch'));
end

function d = rendererDescription()
%RENDERERDESCRIPTION  Hardware or software OpenGL, measured.
%   Reported rather than assumed, and never allowed to raise: a runner
%   that fails while describing the machine is worse than one that says
%   it could not tell.
%   RENDERERINFO, NOT OPENGL('DATA'). The first version called
%   opengl('data'), which was REMOVED in R2026a - and the broad catch
%   below swallowed the error and printed "could not be determined",
%   which reads like a machine that would not answer rather than a call
%   that no longer exists. The static audit named it (OPGLD) where the
%   runtime had hidden it, which is the argument for a check that reads
%   sources and not only results.
%
%   The probe figure is deleted immediately rather than on cleanup: the
%   figure census measures a delta per test method, so a figure living
%   across the run would count as zero and still be wrong.
d = "renderer could not be determined";
probe = [];
try
    probe = figure('Visible', 'off');
    info = rendererinfo(axes('Parent', probe));
    d = string(info.GraphicsRenderer);
catch
    % Left as the default. A runner must not fail while describing the
    % machine it is about to measure.
end
if ~isempty(probe) && isgraphics(probe)
    delete(probe);
end
end

function ids = readFilterRegistry(file)
%READFILTERREGISTRY  Reason ids permitted by tests/FILTERS.md.
%   The registry is the allow-list, and it is read rather than mirrored
%   here: one authority per fact. A missing registry is an error, not an
%   empty list - an allow-list that silently becomes empty forbids
%   everything, and an allow-list that silently becomes everything
%   forbids nothing. Which of those a typo produced should not be a
%   coin flip.
if ~isfile(file)
    error('geo:runner:NoFilterRegistry', ...
        ['tests/FILTERS.md is missing. Every filtered point names a ' ...
         'registered reason; without the registry the runner cannot ' ...
         'tell an expected filter from a new one.']);
end
tok = regexp(fileread(file), 'geo:filter:[A-Za-z]\w*', 'match');
ids = unique(string(tok));
if isempty(ids)
    error('geo:runner:EmptyFilterRegistry', ...
        'tests/FILTERS.md registers no reason ids.');
end
end

% ----------------------------------------------------------------------
function reportFilters(inv, registered, nInc)
%REPORTFILTERS  What did not run, by reason.
%   The count is REPORTED, never asserted (BEST_PRACTICE 3.4.1 - an
%   absolute figure with no baseline cannot detect the change it was
%   written for, and a bound permits silent drift up to itself). Predict
%   it before the run like every other count. What the gate holds is the
%   reason: an unregistered one is already red in the warning inventory
%   above.
seen = string.empty;
if ~isempty(fieldnames(inv))
    keys = string(fieldnames(inv));
    for i = 1:numel(keys)
        realId = inv.(keys(i)).id;
        if startsWith(realId, "geo:filter:")
            fprintf('  %-46s %4d %s\n', realId, inv.(keys(i)).count, ...
                ternary(any(realId == registered), '', ...
                        '<-- NOT REGISTERED, fails the gate'));
            seen(end+1) = realId; %#ok<AGROW>
        end
    end
end
if isempty(seen)
    fprintf('  (no filter reason raised)\n');
end
fprintf(['  %d point(s) incomplete. The warning inventory counts a\n' ...
         '  reason ONCE PER TEST, so these two numbers agree only when\n' ...
         '  each filtered point raised its own warning; a divergence\n' ...
         '  means a point was filtered by some other route.\n'], nInc);
unregistered = setdiff(registered, seen);
if ~isempty(unregistered)
    fprintf(['  registered but not raised this run: %s\n' ...
             '  (not a failure - a reason that stops firing is good\n' ...
             '  news, and the row says what closes it)\n'], ...
             strjoin(unregistered, ', '));
end
end
