function ok = runTest_geoMap(tier, options)
%RUNTEST_GEOMAP  The one test entry point: a tier of the suite, judged.
%
%   SYNTAX
%     RUNTEST_GEOMAP()
%     ok = RUNTEST_GEOMAP()
%     ok = RUNTEST_GEOMAP("fast")
%     ok = RUNTEST_GEOMAP("deep")
%     ok = RUNTEST_GEOMAP("deep", DataPool = folder)
%     RUNTEST_GEOMAP(tier, Exit = true)
%
%   DESCRIPTION
%     Runs one tier of geoMap's suite through RUNGEOMAPTESTS, the engine
%     whose count is authoritative, and returns its verdict: zero
%     failures, every suite loaded, the manifest verified, the warning
%     inventory, the speed budgets, the category coverage, the figure
%     census and the static audit.
%
%     THE ONLY TEST ENTRY POINT OF THIS REPOSITORY, in its root and named
%     after it as in every astrobayer toolbox (docs/DATA_POOL.md section
%     5, D-078). A developer, buildtool, tools/gates.sh and the CI
%     job call this file. RUNGEOMAPTESTS stays the engine below it, and
%     PREFLIGHT, which adds the audit's self-test and runs named suites
%     while iterating, calls this file for its full run.
%
%     TWO TIERS.
%       "fast"  every correctness point on the excerpts committed to the
%               repository (the engine's "default" selection, D-077). It
%               reads no data folder and no network: DATAPOOL is cleared
%               for the run. What every pull request runs.
%       "deep"  the fast tier plus the points that read the WHOLE
%               products (tag realdata) and the speed budgets (tag speed):
%               the engine's "all". The data folder is DataPool, or
%               without it the environment variable DATAPOOL. A realdata
%               point whose product is absent is FILTERED, with a message
%               that names the file and where it comes from; missing data
%               never fail a test.
%
%     WHAT IT DOES AROUND THE RUN. It calls setup_geoMap(Save = false),
%     so the path is set for the run and pathdef.m is not written; writes
%     the transfer manifest the engine verifies (as the CI job and
%     gates.sh did before 4.0.0); hands the data folder to the tests as
%     DATAPOOL; and restores the path and the variable it found, however
%     the run ends.
%
%   INPUTS
%     tier  (1,1) string  ["fast"]  "fast" or "deep".
%
%   OUTPUTS
%     ok  (1,1) logical  True only if the engine's whole green-gate
%                        definition holds for the tier.
%
%   OPTIONS
%     DataPool  ""     The ABSOLUTE path of an existing data folder
%                      (docs/DATA_POOL.md), for the deep tier. It is
%                      inspected only: not created, not stored. "" asks
%                      the environment variable DATAPOOL; with neither,
%                      the realdata points are filtered.
%     Exit      false  End MATLAB when the run is over, with status 0
%                      for a green run and 1 otherwise. For
%                      `matlab -batch`.
%     FileID    -1     File identifier from fopen this entry point's
%                      line also goes to (-1: none), through
%                      geo.internal.logbook (ci-admin R8).
%     ShowOnScreen true  Print that line on screen.
%
%   ACCURACY
%     No numerical claim of its own. It reports what RUNGEOMAPTESTS
%     reports and adds nothing.
%
%   ERRORS
%     Argument validation:
%       geo:runTest:UnknownTier     - the tier is not "fast" or "deep"
%       geo:runTest:PathNotAbsolute - DataPool is a relative path
%       geo:runTest:PoolNotAFolder  - DataPool is not an existing folder
%       geo:runTest:PoolWithFast    - DataPool with the fast tier, which
%                                     reads no data folder: two
%                                     statements, one of them without
%                                     effect, refused rather than ignored
%     The engine's own identifiers pass through (geo:runner:*).
%
%   EXAMPLE
%     ok = runTest_geoMap();                              % before a push
%     ok = runTest_geoMap("deep", DataPool = "E:\DATAPOOL");
%
%   LIMITATIONS
%     A FULL RUN DOES NOT FIT IN ONE MATLAB MCP CALL (about 9 minutes
%     against a four-minute reply limit). Drive it from a shell:
%
%       matlab -batch "runTest_geoMap('fast', Exit = true)"
%
%     It runs no Python: the five static gates and the mirror are CI's
%     and tools/gates.sh's.
%
%   See also SETUP_GEOMAP, RUNGEOMAPTESTS, PREFLIGHT, GEOMAPTIER.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 11-Dec-2026 | Claude Fable 5.2 (Anthropic)

arguments
    tier (1,1) string = "fast"
    options.DataPool (1,1) string = ""
    options.Exit (1,1) logical = false
    options.FileID (1,1) double {mustBeInteger} = -1   % R8: where the line goes
    options.ShowOnScreen (1,1) logical = true
end

if ~any(tier == ["fast" "deep"])
    error('geo:runTest:UnknownTier', ...
        ['The tier is "%s"; it is "fast" (every correctness point on ' ...
         'committed data) or "deep" (adds the whole-product and the ' ...
         'speed points).'], tier);
end
pool = options.DataPool;
if strlength(pool) > 0
    if tier == "fast"
        error('geo:runTest:PoolWithFast', ...
            ['DataPool was given with the fast tier, which reads no ' ...
             'data folder. Ask for "deep", or drop DataPool.']);
    end
    if isempty(regexp(pool, '^([A-Za-z]:[\\/]|[\\/])', 'once'))
        error('geo:runTest:PathNotAbsolute', ...
            ['DataPool must be an absolute path; "%s" is relative and ' ...
             'is not resolved against the current folder.'], pool);
    end
    if ~isfolder(pool)
        error('geo:runTest:PoolNotAFolder', ...
            'DataPool "%s" is not an existing folder.', pool);
    end
end

if options.Exit
    % THE STATUS IS THE RUN'S. An error below is printed and is a red
    % run; nothing is owed after EXIT.
    try
        ok = runTest_geoMap(tier, DataPool = pool, FileID = options.FileID, ...
            ShowOnScreen = options.ShowOnScreen);
    catch err
        fprintf(2, '%s\n', getReport(err));
        ok = false;
    end
    exit(double(~ok));
end

% THE PATH AND THE VARIABLE THIS CALL FOUND ARE THE ONES IT LEAVES.
pathBefore = path;
poolBefore = getenv("DATAPOOL");
restore = onCleanup(@() runTest_geoMap_restore(pathBefore, poolBefore)); %#ok<NASGU>

root = fileparts(mfilename('fullpath'));
addpath(root);
folders = setup_geoMap(Save = false);                           %#ok<NASGU>

selector = "default";
if tier == "fast"
    % The fast tier reads the committed excerpts and never the pool.
    setenv("DATAPOOL", "");
else
    selector = "all";
    if strlength(pool) > 0
        setenv("DATAPOOL", pool);
    end
end
geo.internal.logbook(sprintf('runTest_geoMap: tier %s, DATAPOOL "%s"\n', tier, ...
    getenv("DATAPOOL")), options.FileID, options.ShowOnScreen);           % R8

makeManifest;
ok = rungeoMapTests(selector);
if nargout == 0
    clear ok
end
end

% ======================================================================
function runTest_geoMap_restore(pathBefore, poolBefore)
%RUNTEST_GEOMAP_RESTORE  Put the path and DATAPOOL back as found.
path(pathBefore);
setenv("DATAPOOL", poolBefore);
end
