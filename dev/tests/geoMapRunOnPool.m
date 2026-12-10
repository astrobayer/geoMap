function [result, inventory, leaks, records] = geoMapRunOnPool(suite, opts)
%GEOMAPRUNONPOOL  Run test points on a pool of worker processes, in chunks.
%
%   SYNTAX
%     [result, inventory, leaks, records] = geoMapRunOnPool(suite)
%     [...] = geoMapRunOnPool(suite, Verbosity = v)
%
%   DESCRIPTION
%     The pool half of rungeoMapTests (D-077, ci-admin CI_GUIDE D-27). The
%     fast tier holds every correctness point again, about 835 of them;
%     run one after another they take about 15 minutes on A8, against a
%     job budget of 5 (8 the stop). Run on 8 workers they fit.
%
%     The points are packed, in their order, into chunks of at most a
%     target time - a third of an even share per worker of the measured
%     time, at least 20 s - and the longest chunks start first. A chunk
%     never spans two classes, so each chunk's class setup is its own.
%     Durations are those of the last run on this machine (tempdir,
%     geoMapTestDurations.mat, written after every chunk); a point not
%     measured yet counts a quarter of the target.
%
%     Each worker runs its chunk with its own WarningInventoryPlugin and
%     FigureCensusPlugin and its own geoMapTestRecord store, and returns
%     all three with the results; they are merged here, so the runner
%     judges one inventory, one census and one set of records, as in a
%     serial run. Each worker gets this session's path and folder, the
%     variables DATAPOOL, GEOMAP_* and MW_MINGW64_LOC, and
%     MATLAB:graphics:HardwareUnavailable off, as the runner sets it. A
%     pool already open is used as it is; otherwise one worker per two
%     logical processors is started. Points that must run in the
%     runner's session (geoMapRunsInSession) run there: those only their
%     class declares (display-dependent geometry; they write nothing the
%     workers read) WHILE the workers run, the others - writers of the
%     tree, preferences or path, and points that need a pool - AFTER.
%
%   INPUTS
%     suite  (1,N) matlab.unittest.Test  the selected points
%
%   OPTIONS
%     Verbosity  (1,1) double  [2]  matlab.unittest verbosity of the text
%                                    output, printed chunk by chunk
%
%   OUTPUTS
%     result     (1,N) matlab.unittest.TestResult  in the suite's order
%     inventory  (1,1) struct  WarningInventoryPlugin.Inventory, merged:
%                              counts of one identifier are added
%     leaks      (1,K) struct  FigureCensusPlugin.Leaks, concatenated
%     records    (1,R) cell    geoMapTestRecord('get'), concatenated
%
%   ACCURACY
%     Not applicable: no numerical result. A record's value is the
%     worker's measurement; points that measure the machine (speed) are
%     not run here.
%
%   ERRORS
%     none of its own; the Parallel Computing Toolbox's propagate.
%
%   EXAMPLE
%     s = geoMapTier(matlab.unittest.TestSuite.fromFolder(pwd), "default");
%     [r, inv, leaks, recs] = geoMapRunOnPool(s);
%
%   LIMITATIONS
%     Needs the Parallel Computing Toolbox; rungeoMapTests decides whether
%     to call it. Figure review (KeepFigures) is not captured on workers,
%     so the runner runs serially when it is armed.
%
%   See also RUNGEOMAPTESTS, GEOMAPTIER, GEOMAPWRITESTREE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 10-Dec-2026 | Claude Opus 5.5 (Anthropic)

arguments
    suite (1,:) matlab.unittest.Test
    opts.Verbosity (1,1) double = 2
end
names = string({suite.Name});
classes = extractBefore(names + "/", "/");
serial = false(1, numel(suite));      % in this session
after = false(1, numel(suite));       % ... and after the pool
for c = unique(classes)
    in = classes == c;
    file = string(which(char(c)));
    if strlength(file) > 0
        [tf, byBody] = geoMapRunsInSession(file, string({suite(in).ProcedureName}));
        serial(in) = tf;
        after(in) = byBody;
    end
end
during = serial & ~after;   % declared by their class only: they write nothing

pool = gcp('nocreate');
if isempty(pool)
    nLogical = str2double(getenv('NUMBER_OF_PROCESSORS'));   % Windows: logical
    if ~(isfinite(nLogical) && nLogical >= 1)
        nLogical = maxNumCompThreads('automatic');
    end
    pool = parpool('Processes', max(1, floor(nLogical / 2)));
end
try
    envKeys = reshape(keys(getenv()), 1, []);   % every variable (a dictionary)
catch
    envKeys = strings(1, 0);
end
envNames = unique(["DATAPOOL", "MW_MINGW64_LOC", ...
    envKeys(startsWith(envKeys, "GEOMAP_"))], 'stable');
envNames = envNames(arrayfun(@(n) ~isempty(getenv(n)), envNames));
envValues = arrayfun(@(n) string(getenv(n)), envNames);
% DATAPOOL may be set to "" on purpose (every tier but realdata clears it).
clearPool = isempty(getenv('DATAPOOL'));
wait(parfevalOnAll(pool, @prepareWorker, 0, path, pwd, envNames, envValues, clearPool));

store = fullfile(tempdir, 'geoMapTestDurations.mat');
known = dictionary(string.empty, double.empty);
if isfile(store)
    try
        S = load(store, 'known');
        known = S.known;
    catch
    end
end
par = find(~serial);
est = zeros(1, numel(par));
have = isKey(known, names(par));
est(have) = known(names(par(have)));
target = max(20, sum(est) / (3 * pool.NumWorkers));
est(~have) = target / 4;
chunkOf = zeros(1, numel(par));
next = 0;
filled = inf;
for j = 1:numel(par)
    if filled >= target || (j > 1 && classes(par(j)) ~= classes(par(j - 1)))
        next = next + 1;
        filled = 0;
    end
    chunkOf(j) = next;
    filled = filled + est(j);
end
total = accumarray(chunkOf(:), est(:), [max(next, 1) 1]);
[~, order] = sort(total, 'descend');
order = reshape(order(1:next), 1, []);
fprintf(['\n=== %d points in %d chunks on %d workers, the longest first; ' ...
    '%d in this session while they run, %d after ===\n'], numel(par), next, ...
    pool.NumWorkers, nnz(during), nnz(after));

futures = parallel.FevalFuture.empty;
for c = order
    futures(end + 1) = parfeval(pool, @runChunk, 5, suite(par(chunkOf == c)), ...
        opts.Verbosity); %#ok<AGROW>
end
acc.result = matlab.unittest.TestResult.empty;
acc.inventory = struct();
acc.leaks = struct('name', {}, 'delta', {});
acc.records = {};
acc.slot = zeros(1, 0);
% While the workers run, this session runs the points only their class
% declares for it: they write nothing the workers read.
if any(during)
    fprintf('\n=== %d points in this session, while the pool runs ===\n', nnz(during));
    acc = runHere(acc, suite, during, opts.Verbosity, store);
end
for j = 1:numel(futures)
    [i, r, inv, lk, rec, text] = fetchNext(futures);
    fprintf('%s', text);
    acc = addChunk(acc, r, inv, lk, rec, par(chunkOf == order(i)));
    saveDurations(store, acc.result);
end
% After the pool: these write what the workers read, or need a pool.
if any(after)
    fprintf('\n=== %d points in this session, after the pool ===\n', nnz(after));
    acc = runHere(acc, suite, after, opts.Verbosity, store);
end
[~, back] = sort(acc.slot);
result = acc.result(back);
inventory = acc.inventory;
leaks = acc.leaks;
records = acc.records;
end

% ----------------------------------------------------------------------
function acc = runHere(acc, suite, mask, verbosity, store)
%RUNHERE  Run the masked points in this session and add them to ACC.
[r, inv, lk, rec, text] = runChunk(suite(mask), verbosity);
fprintf('%s', text);
acc = addChunk(acc, r, inv, lk, rec, find(mask));
saveDurations(store, acc.result);
end

% ----------------------------------------------------------------------
function acc = addChunk(acc, r, inv, lk, rec, slot)
%ADDCHUNK  One chunk's results, inventory, census and records, merged.
acc.result = [acc.result, reshape(r, 1, [])];
acc.inventory = mergeInventory(acc.inventory, inv);
acc.leaks = [acc.leaks, reshape(lk, 1, [])];
acc.records = [acc.records, reshape(rec, 1, [])];
acc.slot = [acc.slot, slot];
end

% ----------------------------------------------------------------------
function [r, inv, leaks, rec, text] = runChunk(tests, verbosity) %#ok<STOUT,INUSA> both used inside EVALC
%RUNCHUNK  One chunk with the runner's two plugins and a fresh record store.
geoMapTestRecord('reset');
runner = matlab.unittest.TestRunner.withTextOutput('OutputDetail', verbosity);
plugin = WarningInventoryPlugin();
runner.addPlugin(plugin);
census = FigureCensusPlugin();
runner.addPlugin(census);
text = evalc('r = runner.run(tests);');
inv = plugin.Inventory;
leaks = census.Leaks;
rec = geoMapTestRecord('get');
end

% ----------------------------------------------------------------------
function inv = mergeInventory(inv, add)
%MERGEINVENTORY  One inventory: the counts of one identifier are added.
for k = reshape(string(fieldnames(add)), 1, [])
    if isfield(inv, k)
        inv.(k).count = inv.(k).count + add.(k).count;
    else
        inv.(k) = add.(k);
    end
end
end

% ----------------------------------------------------------------------
function saveDurations(store, results)
%SAVEDURATIONS  After every chunk, so an interrupted run still informs the
%   next: the durations measured so far, over those of earlier runs.
known = dictionary(string.empty, double.empty);
if isfile(store)
    try
        S = load(store, 'known');
        known = S.known;
    catch
    end
end
if ~isempty(results)
    known(string({results.Name})) = [results.Duration];
end
try
    save(store, 'known');
catch
end
end

% ----------------------------------------------------------------------
function prepareWorker(p, folder, envNames, envValues, clearPool)
%PREPAREWORKER  A worker's state, the run's own.
path(p);
cd(folder);
for k = 1:numel(envNames)
    setenv(envNames(k), envValues(k));
end
if clearPool
    setenv('DATAPOOL', '');
end
warning('off', 'MATLAB:graphics:HardwareUnavailable');
end
