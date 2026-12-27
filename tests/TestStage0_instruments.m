classdef TestStage0_instruments < GeoMapTestCase
%TESTSTAGE0_INSTRUMENTS  Self-tests for the harness itself.
%
%   DESCRIPTION
%     Every instrument ships a fault-injection self-test in the same round
%     it is added: it must be shown to FIRE on a broken fixture and to be
%     SILENT on a healthy one. A check without a fixture proving it fires
%     is not a check, and no count, structure or coverage claim may come
%     from an instrument written in the same session as the change it
%     checks unless that instrument has been shown to fail on a known
%     defect.
%
%     The most important test here is driftIsCaughtByPairedStatistic. It
%     proves the timing instrument computes the statistic it exists for,
%     by constructing the exact failure it is meant to survive.
%
%   See also GEOMAPTESTCASE, RUNGEOMAPTESTS, VERIFYMANIFEST.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 13-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geoMapRepeatRate" ...
                            "GeoMapTestCase" "geoMapTestRecord" ...
                            "verifyManifest" "geo.internal.sha256OfText" ...
                            "setup_geoMap"]
    end

    % ==================================================================
    % The ratio statistic
    % ==================================================================
    methods (Test, TestTags = {'contract'})
        function checkReportsTheInstallationAndChangesNothing(tc)
            % PV-222. CHECK IS A MEASUREMENT, so the thing it must never
            % do is alter what it measures. Both the session path and
            % the SAVED path are compared across the call - the second
            % because it is the one that outlives the session, and the
            % one a reorganisation actually breaks.
            tc.suppressWarning("MATLAB:mpath:UnableToLocatePersonalFolder");
            before = path;
            beforeSaved = pathdef();
            R = setup_geoMap(Check = true);
            tc.verifyEqual(path, before, "Check rewrote the session path");
            tc.verifyEqual(pathdef(), beforeSaved, ...
                "Check rewrote the saved path");
            tc.verifyEqual(string(fieldnames(R))', ...
                ["Root" "Version" "VersionFile" "Shadowed" "Folders" ...
                 "Missing" "OnPath" "Installed" "Developer" ...
                 "SavedStale" "DataPresent" "DocsBuilt"]);
            tc.verifyTrue(R.Installed);
            tc.verifyTrue(R.Developer);
            tc.verifyEqual(numel(R.OnPath), numel(R.Folders));
        end

        function checkAgreesWithWhatAnInstallActuallyAdds(tc)
            % BOTH DIRECTIONS, and against the install rather than
            % against a list. A report that names folders the installer
            % does not add, or omits one it does, is the failure mode a
            % single-direction check cannot see - PV-219's shape, in a
            % different file.
            saved = path;
            % path(saved) and NOT builtin('path', ...): PATH is not a
            % builtin, and a teardown that throws leaves the toolbox
            % OFF the path for every test after it - which is how one
            % wrong word here failed eleven unrelated points.
            tc.addTeardown(@() path(saved));
            added = setup_geoMap(Save = false);
            R = setup_geoMap(Check = true);
            tc.verifyEqual(sort(R.Folders), sort(added), ...
                "Check and install disagree about which folders exist");
        end

        function checkAndUninstallAreRefusedTogether(tc)
            % Two opposite intentions in one call. Resolving them by
            % precedence would mean one of the two silently did not
            % happen and the caller could not tell which.
            tc.verifyError(@() setup_geoMap(Check = true, Uninstall = true), ...
                'geo:setup:ConflictingActions');
            tc.verifyError(@() setup_geoMap(Check = true, Save = true), ...
                'geo:setup:CheckChangesNothing');
        end


        function aSizedFigureBuildsToTheSameGeometryEveryTime(tc)
            % PV-207. Three identical builds of one figure gave plotted
            % widths 406.875, 406.875 and 416.175 - 9.3 points, 2.3% of
            % the map - with nothing changed. The cause was never in the
            % toolbox: a figure created with an explicit pixel Position,
            % after a previous one was closed, alternates on Windows
            % between the inner and the outer size. The harness now sizes
            % AFTER creation, which is immune, and this is the promise:
            % the same sized figure, built, closed and built again, gives
            % the same plotted box to the bit. Five builds, because the
            % flicker was on every SECOND one.
            G = tc.demoGrid();
            w = nan(1, 5);
            for k = 1:5
                f = tc.figureFor([700 460]);
                ax = axes('Parent', f);
                geo.basemap(G, "robinson", Parent = ax);
                pb = geo.internal.plottedBox(ax);
                w(k) = pb(3);
                close(f);
            end
            tc.verifyEqual(w, w(1) * ones(1, 5), ...
                "a sized figure did not build to the same geometry twice");
        end

        function saveFalseLeavesTheSavedPathAlone(tc)
            % D-057, D-078. SETUP_GEOMAP writes the path so it survives a
            % restart - by default since 4.0.0 - and that is a change to
            % the MACHINE, not to the session. Save = false is the call
            % that must leave it alone; the default is pinned on a stub
            % in theDefaultSavesOnceAndSaveFalseNever.
            % `VALIDATION_GUIDE` Part 10 is about tests that
            % reconfigure what they measure, and the same reasoning
            % applies to the library: the quiet call must change nothing
            % outside this session, or the option has created the
            % surprise it was meant to remove.
            %
            % OBSERVE THE SAVED PATH ITSELF, not the file it lives in.
            % The first version of this asked USERPATH where SAVEPATH
            % would write - and a headless runner has no personal
            % folder, so it raised
            % MATLAB:mpath:UnableToLocatePersonalFolder and the warning
            % inventory failed the gate on CI while the bridge stayed
            % green. PATHDEF returns the saved path as a string and asks
            % the environment nothing, so the claim is the same and the
            % probe costs no identifier.
            % OBSERVE THE SAVED PATH, and SUPPRESS THE PROBE'S OWN
            % WARNING. Two attempts failed here and both failed only on
            % CI, which is the point of having two tiers: USERPATH warns
            % on a runner with no personal folder, and PATHDEF turns out
            % to warn for the SAME reason, because the saved path itself
            % contains $documents/MATLAB and reading it resolves that
            % folder. The bridge has one, so neither shows here.
            %
            % MATLAB:mpath:UnableToLocatePersonalFolder is a statement
            % about the MACHINE, not about geoMap, and this test
            % provokes it deliberately by asking where the saved path
            % is. Part 5's remedy applies unchanged: turn the identifier
            % off for the duration through the shared helper, which
            % restores the state and LASTWARN together, so the runner's
            % inventory stays a statement about this toolbox.
            tc.suppressWarning("MATLAB:mpath:UnableToLocatePersonalFolder");
            before = pathdef();
            setup_geoMap(Save = false);
            tc.verifyEqual(pathdef(), before, ...
                "Save = false rewrote the saved path");
        end

        function theDefaultSavesOnceAndSaveFalseNever(tc)
            % D-078. A STUB SAVEPATH, FIRST ON THE PATH, and a fatal
            % assertion that it is the one a call resolves to - so no
            % line below can write the machine's pathdef.m. The stub
            % counts its calls and returns the status it is told to.
            stub = tc.scratchDir();
            key = 'geoMapTestSavepath';
            writelines([
                "function status = savepath(varargin)"
                "s = getappdata(0, '" + key + "');"
                "s.calls = s.calls + 1;"
                "setappdata(0, '" + key + "', s);"
                "status = s.status;"
                "end"], fullfile(stub, "savepath.m"));
            setappdata(0, key, struct('calls', 0, 'status', 0));
            tc.addTeardown(@() rmappdata(0, key));
            saved = path;
            tc.addTeardown(@() path(saved));
            tc.suppressWarning("MATLAB:dispatcher:nameConflict");
            tc.suppressWarning("MATLAB:RMDIR:RemovedFromPath");
            addpath(stub, '-begin');
            tc.fatalAssertEqual(string(fileparts(which('savepath'))), string(stub), ...
                "the stub does not shadow SAVEPATH; nothing below may run");
            calls = @() getappdata(0, key).calls;

            setup = @setup_geoMap;
            a = setup();
            tc.verifyEqual(calls(), 1, "the default install did not save once");
            b = setup(Save = false);
            tc.verifyEqual(calls(), 1, "Save = false saved");
            tc.verifyEqual(b, a);
            R = setup(Check = true);
            tc.verifyEqual(calls(), 1, "Check saved");
            tc.verifyTrue(R.Installed);
            setup(Save = true);
            tc.verifyEqual(calls(), 2, "an explicit Save = true did not save");

            % A refusal is translated, not returned as a status (D-057).
            setappdata(0, key, struct('calls', 0, 'status', 1));
            tc.verifyError(@() setup(), 'geo:setup:PathNotSaved');

            % An uninstall saves by default too, and not with Save = false.
            setappdata(0, key, struct('calls', 0, 'status', 0));
            setup(Uninstall = true, Save = false);
            tc.verifyEqual(calls(), 0);
            setup(Save = false);
            setup(Uninstall = true);
            tc.verifyEqual(calls(), 1, "the default uninstall did not save");
        end

        function theDataFolderIsNamedInspectedAndNeverStored(tc)
            % docs/DATA_POOL.md section 5: DataPool is the absolute path of
            % an EXISTING folder. A relative one is refused, a missing one
            % is refused and not created, and nothing is written to it or
            % to a preference. DATAPOOL is not read.
            pool = tc.scratchDir();
            old = getenv("DATAPOOL");
            tc.addTeardown(@() setenv("DATAPOOL", old));
            setenv("DATAPOOL", fullfile(pool, "elsewhere"));
            hadPref = ispref("astrobayer", "dataPool");
            a = setup_geoMap(Save = false);
            b = setup_geoMap(Save = false, DataPool = pool);
            tc.verifyEqual(b, a, "DataPool changed what an install adds");
            inPool = dir(pool);
            tc.verifyEmpty(setdiff(string({inPool.name}), ["." ".."]), ...
                "the data folder was written to");
            tc.verifyEqual(ispref("astrobayer", "dataPool"), hadPref, ...
                "a data location was stored");
            R = setup_geoMap(Check = true, DataPool = pool);
            tc.verifyTrue(R.Installed);

            none = fullfile(pool, "none");
            tc.verifyError(@() setup_geoMap(Save = false, DataPool = none), ...
                'geo:setup:PoolNotAFolder');
            tc.verifyFalse(isfolder(none), "a missing data folder was created");
            tc.verifyError(@() setup_geoMap(Check = true, DataPool = "pool"), ...
                'geo:setup:PathNotAbsolute');
            src = regexprep(fileread(which('setup_geoMap')), '^\s*%.*$', '', ...
                'lineanchors', 'dotexceptnewline');
            tc.verifyEmpty(regexp(src, '\<(getenv|getpref|ispref|setpref)\s*\(', 'once'), ...
                "the setup reads the environment or a preference");
        end

        function theTestEntryPointRefusesBeforeItRuns(tc)
            % Every refusal is raised ahead of the run, so asking here,
            % inside the suite, starts nothing and leaves the path alone.
            before = path;
            pool = tc.scratchDir();
            tc.verifyError(@() runTest_geoMap("all"), 'geo:runTest:UnknownTier');
            tc.verifyError(@() runTest_geoMap("default"), 'geo:runTest:UnknownTier');
            tc.verifyError(@() runTest_geoMap("fast", DataPool = pool), ...
                'geo:runTest:PoolWithFast');
            tc.verifyError(@() runTest_geoMap("deep", DataPool = "pool"), ...
                'geo:runTest:PathNotAbsolute');
            tc.verifyError(@() runTest_geoMap("deep", DataPool = fullfile(pool, "none")), ...
                'geo:runTest:PoolNotAFolder');
            tc.verifyEqual(path, before);
        end

        function theTwoEntryPointsAreInTheRootAndNowhereElse(tc)
            % One setup and one test entry point, named after the
            % repository (docs/DATA_POOL.md section 5). The setup this
            % replaced is gone, so nothing can call a stale copy.
            root = geoMapRoot();
            tc.verifyTrue(isfile(fullfile(root, "setup_geoMap.m")));
            tc.verifyTrue(isfile(fullfile(root, "runTest_geoMap.m")));
            tc.verifyNumElements(dir(fullfile(root, "setup_*.m")), 1);
            tc.verifyNumElements(dir(fullfile(root, "runTest_*.m")), 1);
            old = "geoMap" + "Setup.m";
            tc.verifyEmpty([dir(fullfile(root, old)); dir(fullfile(root, "docs", "**", old))]);
            src = string(fileread(fullfile(root, "runTest_geoMap.m")));
            tc.verifySubstring(src, "setup_geoMap(Save = false)");
            tc.verifySubstring(src, "path(pathBefore)");
        end

        function saveIsALogicalAndNothingElse(tc)
            % A string "yes" is the plausible wrong call, and it must
            % fail in the ARGUMENTS block before anything is added to
            % the path - so a caller who mistypes gets a rejection
            % rather than a session that half happened.
            tc.verifyError(@() setup_geoMap(Save = "yes"), ...
                'MATLAB:validation:UnableToConvert');
            tc.verifyError(@() setup_geoMap(Save = [true false]), ...
                'MATLAB:validators:mustBeScalarOrEmpty');
        end

        function repeatRateRefusesAnEmptySelector(tc)
            % An empty match is a TYPO, not a rate of zero. Reporting 0%
            % for a selector that matched nothing is the most dangerous
            % thing this function could do, because 0% is exactly the
            % answer a hopeful reader wants.
            tc.verifyError(@() geoMapRepeatRate("no such point anywhere", 2), ...
                'geoMapRepeatRate:NoPointsMatched');
        end

        function itReportsRunsFailuresAndAnInterval(tc)
            % A SELECTOR THAT MATCHES THIS CLASS MATCHES THIS TEST, which
            % calls GEOMAPREPEATRATE again - each invocation spawning N
            % more, exponentially. That is not hypothetical: it wedged a
            % CI run for 17 minutes before it was cancelled. The probe
            % therefore points at a small, fast, unrelated class.
            R = geoMapRepeatRate("TestContentsConsistency/", 2, Quiet = true);
            tc.verifyEqual(string(R.Properties.VariableNames), ...
                ["Name" "Runs" "Failures" "Rate" "CI95Low" "CI95High"]);
            tc.verifyTrue(all(R.Runs == 2));
            tc.verifyTrue(all(R.CI95Low <= R.Rate & R.Rate <= R.CI95High));
        end
    end

    methods (Test, TestTags = {'metamorphic'})
        function installUndoesUninstallExactly(tc)
            % THE PAIR IS AN IDENTITY, and that is the strongest claim
            % available about an uninstaller: what it removes is exactly
            % what an install put there, so the two compose to nothing.
            % Asserted on the SET of path entries, because order after a
            % round trip is not part of the claim.
            saved = path;
            tc.addTeardown(@() path(saved));
            % THE BASELINE IS THE UNINSTALLED PATH, not the path this
            % suite happens to run with. The suite runs INSTALLED, so
            % comparing against its own starting path asserted that an
            % uninstall leaves the toolbox on - which is the opposite of
            % the claim, and it failed exactly as it should have.
            setup = @setup_geoMap;      % bound before the path moves
            setup(Uninstall = true, Save = false);
            clean = sort(string(strsplit(path, pathsep)));
            a = setup(Save = false);
            setup(Uninstall = true, Save = false);
            tc.verifyEqual(sort(string(strsplit(path, pathsep))), clean, ...
                "install then uninstall did not return the path");
            b = setup(Save = false);
            tc.verifyEqual(b, a, "the second install added a different list");
        end


        function settingUpTwiceGivesTheSameFolders(tc)
            % The path is a SET, so a second call must add nothing and
            % report the same list. It is the cheapest guard against a
            % setup that grows the path a little on every call - which
            % is invisible in one session and absurd by the tenth.
            a = setup_geoMap(Save = false);
            n0 = numel(strsplit(path, pathsep));
            b = setup_geoMap(Save = false);
            n1 = numel(strsplit(path, pathsep));
            tc.verifyEqual(b, a);
            tc.verifyEqual(n1, n0, "the second call lengthened the path");
        end
    end

    methods (Test, TestTags = {'precision'})

        function theIntervalIsWilsonAndNotTheNormalApproximation(tc)
            % THE FAULT INJECTION FOR THIS INSTRUMENT, and it is about
            % the one case where the two formulae differ most. With zero
            % failures the normal approximation collapses to [0 0] -
            % certainty from twenty lucky runs. Wilson gives [0 0.161].
            %
            % Asserted through a run whose points all pass, so the zero
            % is real rather than constructed.
            R = geoMapRepeatRate("TestContentsConsistency/", 20, Quiet = true);
            tc.assertTrue(all(R.Failures == 0), ...
                "premise not built: these points must all pass");
            tc.verifyAndRecord(max(abs(R.CI95High - 0.16113)), 1e-4, ...
                "Wilson upper bound at 0 of 20 vs the published value", "");
            tc.verifyGreaterThan(min(R.CI95High), 0.1, ...
                "a zero count must NOT report a zero-width interval");
        end
    end


    methods (Test, TestTags = {'precision'})

        function recoversAConstructedRatio(tc)
            % A ratio that is exactly 4 must read 4.
            tB = [1 1 1 1 1 1];
            tA = 4 * tB;
            [r, band] = GeoMapTestCase.ratioStatistic(tA, tB);
            tc.verifyEqual(r, 4, 'AbsTol', 1e-12);
            tc.verifyEqual(band, [4 4], 'AbsTol', 1e-12);
        end

        function driftIsCaughtByPairedStatistic(tc)
            % THE test that justifies the instrument.
            %
            % Construct a sequence where the true per-repeat ratio is
            % exactly 2 throughout, but the machine slows monotonically
            % across the run (thermal drift, page cache, allocator).
            % Paired inside each repeat, the ratio is immune. Computed as
            % a ratio of medians over UNPAIRED windows - the shape this
            % instrument rejects - it is not.
            n = 16;
            drift = linspace(1, 3, n);        % machine gets 3x slower
            tB = drift;
            tA = 2 * drift;                   % true ratio is 2 everywhere

            [paired, band] = GeoMapTestCase.ratioStatistic(tA, tB);
            tc.verifyEqual(paired, 2, 'AbsTol', 1e-12, ...
                'Paired statistic must be immune to monotone drift.');
            tc.verifyEqual(band, [2 2], 'AbsTol', 1e-12);

            % Now the unpaired shape: A timed to completion first, THEN B.
            % A lands in the fast window, B in the slow one.
            firstHalf = drift(1:n/2);
            secondHalf = drift(n/2+1:end);
            unpaired = median(2 * firstHalf) / median(secondHalf);
            tc.verifyGreaterThan(abs(unpaired - 2), 0.5, ...
                ['The unpaired shape must be visibly wrong here, ' ...
                 'otherwise this fixture does not exercise the defect ' ...
                 'the paired statistic exists to avoid.']);
        end

        function pairingIsLoadBearing(tc)
            % Negative half: with the SAME two multisets of timings, the
            % answer depends on how they are paired. A statistic that did
            % not depend on the pairing would not be measuring a ratio.
            tA = [1 2 3 40];
            tB = [1 1 10 10];
            rGood = GeoMapTestCase.ratioStatistic(tA, tB);
            rPermuted = GeoMapTestCase.ratioStatistic(tA, fliplr(tB));
            tc.verifyNotEqual(rGood, rPermuted, ...
                ['If re-pairing the same timings changes nothing, the ' ...
                 'statistic is not preserving the pairing that removes ' ...
                 'between-window drift.']);
            % And the ratio of medians is blind to that difference, which
            % is exactly why it is the wrong statistic.
            tc.verifyEqual(median(tA) / median(tB), ...
                           median(tA) / median(fliplr(tB)), 'AbsTol', 1e-12);
        end
    end

    methods (Test, TestTags = {'contract'})

        function ratioStatisticRejectsLostPairing(tc)
            tc.verifyError(@() GeoMapTestCase.ratioStatistic([1 2 3], [1 2]), ...
                'geo:test:RatioSizeMismatch');
        end

        function recordStoreRoundTrips(tc)
            % This is the ONLY test that may reset the store,
            % because reset is the thing it proves. It therefore
            % has to put back what it destroys: the store holds the
            % run's measurements, and wiping them made the report
            % read "0 ratio records" while three speed tests passed
            % (finding PV-021). An instrument that erases the
            % evidence it exists to preserve is worse than none.
            saved = geoMapTestRecord('get');
            restore = onCleanup(@() localRestoreRecords(saved));

            geoMapTestRecord('reset');
            tc.verifyEqual(geoMapTestRecord('count'), 0);
            geoMapTestRecord('add', struct('kind', "value", 'x', 1));
            tc.verifyEqual(geoMapTestRecord('count'), 1);
            r = geoMapTestRecord('get');
            tc.verifyEqual(r{1}.x, 1);
            geoMapTestRecord('reset');
            tc.verifyEqual(geoMapTestRecord('count'), 0);
        end

        function recordStoreRejectsBadInput(tc)
            tc.verifyError(@() geoMapTestRecord('nonsense'), ...
                'geo:testRecord:UnknownCommand');
            tc.verifyError(@() geoMapTestRecord('add', struct('x', 1)), ...
                'geo:testRecord:MissingKind');
        end

        function verifyAndRecordLeavesTheNumber(tc)
            % Never reset here: the runner resets once, before the
            % run, and a test that resets erases what every earlier
            % test recorded. Assert on the DELTA instead
            % (finding PV-020).
            n0 = geoMapTestRecord('count');
            tc.verifyAndRecord(0.5, 1.0, "self-test bound", "s");
            r = geoMapTestRecord('get');
            tc.verifyEqual(numel(r), n0 + 1);
            tc.verifyEqual(r{end}.actual, 0.5);
            tc.verifyEqual(r{end}.bound, 1.0);
            tc.verifyNotEmpty(char(r{end}.machine));
        end

        function suppressWarningTurnsTheIdentifierOff(tc)
            % Positive half: inside the test the identifier is off.
            % The restore is a teardown, so it is observable only in a
            % later test; restoreIsObservable below is that half.
            id = 'geo:internal:testProbe';
            tc.suppressWarning(id);
            st = warning('query', id);
            tc.verifyEqual(st.state, 'off');
        end

        function restoreIsObservable(tc)
            % Negative half of the pair above. Alphabetical ordering is
            % not guaranteed, so this asserts only the invariant that
            % matters: no test may leave this identifier off for the
            % suites that follow.
            st = warning('query', 'geo:internal:testProbe');
            tc.verifyEqual(st.state, 'on', ...
                ['A previous test left this identifier suppressed. A ' ...
                 'cluster of unrelated failures sharing one symptom is ' ...
                 'session state, not code.']);
        end

        function parallelPoolIsNeverStarted(tc)
            % canUseParallelPool must not create a pool as a side effect.
            hadPool = false;
            if exist('gcp', 'file') == 2
                hadPool = ~isempty(gcp('nocreate'));
            end
            tf = tc.canUseParallelPool();
            tc.verifyClass(tf, 'logical');
            if exist('gcp', 'file') == 2
                nowPool = ~isempty(gcp('nocreate'));
                tc.verifyEqual(nowPool, hadPool, ...
                    'canUseParallelPool must never start a pool.');
            end
        end

        function unmeasuredToleranceRefusesToGuess(tc)
            % TolMass must error rather than return a plausible default
            % while handover debt V7 is open.
            try
                v = tc.TolMass(); %#ok<NASGU>
                % If it succeeded, the mirror has measured it - then it
                % must be a positive finite number, not a placeholder.
                tc.verifyTrue(isfinite(tc.TolMass()) && tc.TolMass() > 0);
            catch err
                tc.verifyEqual(err.identifier, 'geo:test:ToleranceNotMeasured');
            end
        end
    end

    % ==================================================================
    % Manifest, with fault injection
    % ==================================================================
    % ==================================================================
    % The tiers and the pool (D-077, ci-admin CI_GUIDE D-27)
    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function everyCorrectnessPointIsInTheFastTier(tc)
            % D-077: a point's tier follows from what it protects, not
            % from its time. The fast tier is every correctness point
            % but the realdata ones; no list can take one out of it
            % again, and the speed points stay out.
            s = matlab.unittest.TestSuite.fromFolder( ...
                fullfile(geoMapDevRoot(), 'tests'));
            % the two carried classes of the options standard carry no tag and run
            % whole in the fast tier (ci-admin docs/OPTIONS_STANDARD.md, R7)
            s = s(~startsWith(string({s.Name}), ["tOptionsEngine/" ...
                "tOptionsConformance/" "tLogbook/"]));
            names = string({s.Name});
            tags = @(x) string(x.Tags);
            isCorrect = arrayfun(@(x) any(ismember(tags(x), ["contract" ...
                "reference" "precision" "robustness" "vectorisation" ...
                "metamorphic"])), s);
            isReal = arrayfun(@(x) any(tags(x) == "realdata"), s);
            fast = string({geoMapTier(s, "default").Name});
            tc.verifyEmpty(setdiff(names(isCorrect & ~isReal), fast), ...
                'a correctness point is outside the fast tier');
            tc.verifyEmpty(intersect(names(~isCorrect | isReal), fast), ...
                'a speed or realdata point is inside the fast tier');
            tc.verifyFalse(isfile(fullfile(geoMapDevRoot(), 'tests', ...
                'EXTENDED.md')), 'the extended list is back');
        end

        function pointsThatNeedTheSessionRunThere(tc)
            % D-077: on the pool, a point runs in the runner's own
            % session when it writes the tree, the preferences or the
            % saved path, when it starts or probes a pool, or when its
            % class declares it. Each case below is one rule, reached
            % directly or through two helpers; the two plain points
            % beside them must stay on the pool.
            d = string(tempname); mkdir(d);
            tc.addTeardown(@() rmdir(d, 's'));
            f = fullfile(d, "TFake.m");
            q = char(39);
            writelines([
                "classdef TFake < matlab.unittest.TestCase"
                "methods (Test)"
                "function direct(tc)"
                "setpref(" + q + "g" + q + ", " + q + "n" + q + ", 1);"
                "end"
                "function treeWrite(tc)"
                "fid = fopen(fullfile(geoMapRoot(), " + q + "x" + q + "), " + q + "w" + q + ");"
                "end"
                "function viaHelpers(tc)"
                "TFake.one();"
                "end"
                "function startsAPool(tc)"
                "p = gcp(" + q + "nocreate" + q + ");"
                "end"
                "function tempWrite(tc)"
                "fid = fopen(fullfile(tempdir, " + q + "x" + q + "), " + q + "w" + q + ");"
                "end"
                "function treeRead(tc)"
                "t = fileread(fullfile(geoMapRoot(), " + q + "Contents.m" + q + "));"
                "end"
                "end"
                "methods (Static)"
                "function one()"
                "TFake.two();"
                "end"
                "function two()"
                "delete(fullfile(geoMapDevRoot(), " + q + "y" + q + "));"
                "end"
                "end"
                "end"], f);
            tc.verifyEqual(geoMapRunsInSession(f, ["direct" "treeWrite" ...
                "viaHelpers" "startsAPool" "tempWrite" "treeRead"]), ...
                [true true true true false false]);
            % A class that declares it: every point, whatever its body.
            g = fullfile(d, "TDeclared.m");
            writelines([
                "classdef TDeclared < matlab.unittest.TestCase"
                "properties (Constant)"
                "RunIn" + "Session = " + q + "a worker has no display" + q
                "end"
                "methods (Test)"
                "function plain(tc)"
                "x = 1;"
                "end"
                "end"
                "end"], g);
            % It runs in the session WHILE the pool works, not after it:
            % nothing in its body writes what the workers read.
            [inSession, byBody] = geoMapRunsInSession(g, "plain");
            tc.verifyEqual([inSession byBody], [true false]);
            % The points it names as free of the reason go to the pool; a
            % name that is no point of the class is refused, not ignored.
            code = replace(string(fileread(g)), "properties (Constant)" + newline, ...
                "properties (Constant)" + newline + "OnThe" + "Pool = [""plain""]" + newline);
            writelines(code, g);
            tc.verifyFalse(geoMapRunsInSession(g, "plain"));
            writelines(replace(code, "[""plain""]", "[""plian""]"), g);
            tc.verifyError(@() geoMapRunsInSession(g, "plain"), ...
                'geoMapRunsInSession:UnknownPoint');
            real = string(which("TestF2_docbuild"));
            tc.verifyEqual(geoMapRunsInSession(real, ["theSyncGateCatchesAStalePage" ...
                "theGettingStartedGuideParses"]), [true false], ...
                'the point that corrupts a page of html must be serial');
        end
    end

    methods (Test, TestTags = {'robustness'})
        function uninstallRemovesOnlyThisTree(tc)
            % PV-222. THE DANGEROUS UNINSTALL IS THE OVER-BROAD ONE. A
            % second geoMap clone, or any unrelated folder, must survive
            % - so an unrelated entry is planted on the path and asserted
            % to still be there afterwards.
            % RMDIR WARNS WHEN IT DELETES A FOLDER THAT IS STILL ON THE
            % PATH, and the teardowns run in reverse order, so the
            % scratch folder goes before the path is restored. The
            % warning is a statement about this harness and not about
            % geoMap, and the runner's inventory must stay a statement
            % about geoMap - the same discharge the mpath warning gets.
            tc.suppressWarning("MATLAB:RMDIR:RemovedFromPath");
            saved = path;
            tc.addTeardown(@() path(saved));
            setup_geoMap(Save = false);
            outsider = string(tempname());
            mkdir(outsider);
            tc.addTeardown(@() rmdir(outsider, 's'));
            addpath(outsider);

            % BOTH READ BEFORE THE UNINSTALL. A handle survives the
            % path change; WHICH does not - asked afterwards it returns
            % "" and the assertion below then compares against an empty
            % prefix and passes no matter what happened, which is a test
            % that has quietly stopped testing.
            setup = @setup_geoMap;
            root = string(fileparts(which('setup_geoMap')));
            tc.verifyNotEmpty(root, "the tree is not on the path to begin with");

            removed = setup(Uninstall = true, Save = false);
            tc.verifyNotEmpty(removed, "uninstall removed nothing");
            entries = string(strsplit(path, pathsep));
            tc.verifyTrue(any(entries == outsider), ...
                "uninstall took an unrelated folder off the path");
            tc.verifyFalse(any(startsWith(entries, root + filesep)), ...
                "a folder of this tree is still on the path");
        end

        function uninstallingWhatIsNotThereIsAResultNotAnError(tc)
            % R4: refuse, report or proceed. Nothing to remove is a
            % complete answer - an empty list - and not a failure. A
            % function that errored here would make every uninstall
            % script need a try/catch to be idempotent.
            saved = path;
            tc.addTeardown(@() path(saved));
            % A HANDLE, BOUND BEFORE THE PATH CHANGES. The suite does
            % not run from the repository root, so the moment the root
            % comes off the path setup_geoMap is unreachable by NAME and
            % the second call raises MATLAB:UndefinedFunction - which is
            % a fact about the harness, not about the uninstall.
            setup = @setup_geoMap;
            setup(Uninstall = true, Save = false);
            again = setup(Uninstall = true, Save = false);
            tc.verifyEmpty(again);
        end


        function manifestFiresOnAlteredFile(tc)
            root = tc.makeScratchTree();
            makeManifest(root);

            [ok, msg] = verifyManifest(root);
            tc.verifyTrue(ok, "Healthy tree must verify: " + msg);

            % Fault injection: change one byte.
            f = fullfile(root, 'alpha.m');
            txt = fileread(f);
            fid = fopen(f, 'w'); fprintf(fid, '%s', [txt ' ']); fclose(fid);

            [ok2, msg2] = verifyManifest(root);
            tc.verifyFalse(ok2, 'Altered file must fail verification.');
            tc.verifySubstring(char(msg2), 'alpha.m');
        end

        function manifestFiresOnMissingFile(tc)
            root = tc.makeScratchTree();
            makeManifest(root);
            delete(fullfile(root, 'beta.md'));
            [ok, msg] = verifyManifest(root);
            tc.verifyFalse(ok);
            tc.verifySubstring(char(msg), 'beta.md');
        end

        function manifestFiresWhenAbsent(tc)
            root = tc.makeScratchTree();
            [ok, msg] = verifyManifest(root);
            tc.verifyFalse(ok);
            tc.verifySubstring(char(msg), 'not found');
        end
    end

    methods (Test, TestTags = {'reference'})

        function sha256MatchesKnownVector(tc)
            % NIST empty-string and "abc" vectors: an outside authority,
            % not something built here.
            if ~usejava('jvm')
                tc.filterBecause("geo:filter:noJvm", ...
                    'No JVM: the strong hash path is unavailable.');
            end
            tc.verifyEqual(char(geo.internal.sha256OfText('')), ...
                'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855');
            tc.verifyEqual(char(geo.internal.sha256OfText('abc')), ...
                'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
        end

        function mirrorReferenceIsReadable(tc)
            % The mirror is the authority for every number this project
            % asserts. If it is missing, say so loudly rather than
            % falling back on the handover's unmeasured values.
            try
                v = tc.loadMirrorReference("mercator_y_at_lat35");
            catch err
                tc.filterBecause("geo:filter:mirrorUnavailable", ...
                    ['Mirror reference unavailable (' err.identifier ...
                     '). Run the Python mirror first.']);
                return
            end
            tc.verifyEqual(v.measured, 0.6528365797197981, 'AbsTol', 1e-12);
            tc.verifyTrue(v.agrees);
        end

        function missingMirrorKeyIsAnError(tc)
            try
                tc.loadMirrorReference("mercator_y_at_lat35");
            catch
                tc.filterBecause("geo:filter:mirrorUnavailable", ...
                    'Mirror reference unavailable.');
                return
            end
            tc.verifyError(@() tc.loadMirrorReference("no_such_key_here"), ...
                'geo:test:MirrorKeyMissing');
        end
    end

    % ==================================================================
    % The timing instrument, end to end
    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function timingInstrumentRecoversAKnownRatio(tc)
            tc.assumeSpeedTestsEnabled();
            % Constructed workload with a known cost ratio of 4: the same
            % operation on 4x the elements.
            %
            % N MEASURED, NOT CHOSEN. The first draft used n = 2e5 and
            % would have failed: measured on win64/R2026a/16 threads, a
            % size ladder reads
            %     n=2e5   ratio 1.434   fixed cost 0.52 ms = 85% of the
            %                           small point -- timing call overhead
            %     n=1e6   ratio 3.491   fixed 0.181 ms (17%)
            %     n=4e6   ratio 4.111   fixed ~0
            %     n=1.6e7 ratio 3.942   fixed 0.281 ms (2%)
            % At 2e5 the points are also 1.6 MB and 6.4 MB, straddling L3,
            % so they are not even in one memory regime. Solve f + v and
            % f + 4v from two points and check f before writing a growth
            % budget: that is the whole lesson here (finding PV-016).
            %
            % THE FIXTURE ABOVE WAS THE WRONG SHAPE, and the ladder is the
            % record of how much work went into calibrating around that.
            % Two DIFFERENT arrays, 4N and N, are two different memory
            % regimes as soon as one of them leaves cache - which is
            % exactly what BEST_PRACTICE 3.4.3 says to check first, and
            % exactly what "two sides doing the same work on the same
            % arrays" exists to avoid. Measured on a GitHub 1-core runner:
            % the constructed 4.0 read 5.536 (band 4.70..6.03) and, on a
            % re-run of the identical commit, 4.885 - while the baseline
            % box read 3.84 (band 3.67..4.15). The twin CI triggers
            % disagreed on the same commit, which is what they are for.
            %
            % Estimating the fixed term to calibrate around it did not
            % work either, and the failure is instructive: f is solved as
            % a difference of two nearly equal times, so its RELATIVE size
            % is badly conditioned. It read +0.98% on one local run and
            % -70.3% on the runner, and a first draft happily SELECTED the
            % -70.3% rung because it minimised the signed fraction.
            %
            % The repair is to remove the confound rather than to model
            % it: ONE array, and the numerator does four passes over it
            % where the denominator does one. The true ratio is then
            % exactly 4 by construction, in one memory regime by
            % construction, on any machine. The only thing left to
            % calibrate is that a single pass clears the timer, which is a
            % well-conditioned measurement.
            %
            % The tolerance did not move. A criterion widened until green
            % is an instrument destroyed in place (BEST_PRACTICE 4.6).
            [x, calib] = calibrateGrowthFixture(tc);
            n0 = geoMapTestRecord('count');   % delta, never reset
            rec = tc.assertRatioBudget( ...
                @() localRepeatedSum(x, 4), @() localRepeatedSum(x, 1), ...
                6.0, 4.0, sprintf(...
                    "self-test: 4 passes / 1 pass over one array, N=%.3g", ...
                    numel(x)));
            % The ACCURACY claim: recovery within 10%, because 15 repeats
            % measured 10.2% spread in the source study and a tighter
            % figure would assert below the instrument's own noise.
            tc.verifyEqual(rec.ratio, 4.0, 'RelTol', 0.10, ...
                sprintf(['Constructed ratio not recovered. band %.3g..%.3g, ' ...
                         'batch %d, machine %s\n' ...
                         'CALIBRATION: N=%.3g, one pass measured %.4g s ' ...
                         '(floor %.4g s). Both points read the SAME ' ...
                         'array, so a memory-regime explanation is ' ...
                         'excluded by construction and this is a ' ...
                         'statement about assertRatioBudget itself.'], ...
                         rec.band(1), rec.band(2), rec.innerBatch, ...
                         rec.machine, calib.n, calib.onePass, calib.floor));
            tc.verifyEqual(mod(rec.repeats, 2), 0, ...
                'Repeat count must be even so rotation is balanced.');
            tc.verifyGreaterThanOrEqual(rec.repeats, 15);
            tc.verifyGreaterThanOrEqual(rec.innerBatch, 1);
            tc.verifyEqual(geoMapTestRecord('count'), n0 + 1, ...
                'assertRatioBudget must leave exactly one record.');
        end

        function subMillisecondWorkGetsAnInnerBatch(tc)
            tc.assumeSpeedTestsEnabled();
            % Below about a millisecond you are timing the timer; the cure
            % is an inner batch, not more repeats.
            x = rand(1, 50);
            rec = tc.assertRatioBudget(@() sum(x), @() sum(x), ...
                3.0, 1.0, "self-test: identical tiny workloads");
            tc.verifyGreaterThan(rec.innerBatch, 1, ...
                'A sub-millisecond point must be batched.');
            tc.verifyEqual(rec.ratio, 1.0, 'RelTol', 0.35, ...
                'Identical workloads must read about 1.');
        end

        function speedupDirectionWorks(tc)
            tc.assumeSpeedTestsEnabled();
            % A budget that asserts a SPEEDUP, as the cache test will.
            % Same sizing lesson as above: at 4e5/1e5 the true ratio is
            % about 1.4, so a >= 2.0 budget would fail for reasons that
            % have nothing to do with direction handling.
            a = rand(1, 1.6e7);
            b = rand(1, 4e6);
            rec = tc.assertRatioBudget(@() sum(a.^2), @() sum(b.^2), ...
                2.0, 4.0, "self-test: speedup direction", Direction=">=");
            tc.verifyGreaterThanOrEqual(rec.ratio, 2.0);
        end
    end

    % ==================================================================
    methods (Access = private)
        function root = makeScratchTree(tc)
            %MAKESCRATCHTREE  Disposable tree for manifest fault injection.
            %   A mutator or checker is proved on a scratch copy before it
            %   is pointed at the real tree.
            % tempname is documented and collision-free; feature() is not.
            root = tempname;
            mkdir(root);
            tc.addTeardown(@() rmdir(root, 's'));
            writeText(fullfile(root, 'alpha.m'), ...
                sprintf('function alpha()\n%% scratch\nend\n'));
            writeText(fullfile(root, 'beta.md'), ...
                sprintf('# scratch\n\nbody\n'));
            mkdir(fullfile(root, 'sub'));
            writeText(fullfile(root, 'sub', 'gamma.py'), ...
                sprintf('x = 1\n'));
        end
    end
end

% ----------------------------------------------------------------------
function localRestoreRecords(saved)
%LOCALRESTORERECORDS  Put the run's measurements back.
geoMapTestRecord('reset');
for k = 1:numel(saved)
    geoMapTestRecord('add', saved{k});
end
end

function writeText(f, txt)
fid = fopen(f, 'w');
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s', txt);
end

function s = localRepeatedSum(x, k)
%LOCALREPEATEDSUM  k identical passes over ONE array.
%   The constructed workload whose true cost ratio between k=4 and k=1 is
%   exactly 4, on any machine, because both calls read the same bytes in
%   the same order. That is the property the previous fixture - 4N
%   elements against N elements - did not have.
s = 0;
for i = 1:k
    s = s + sum(x .^ 2);
end
end

function [x, calib] = calibrateGrowthFixture(tc)
%CALIBRATEGROWTHFIXTURE  Size the array so one pass clears the timer.
%
%   This is all the calibration the fixture needs now. With both points
%   reading one array, memory regime cannot differ between them, and the
%   only remaining confound is the per-call overhead the two share: the
%   measured ratio is (f + 4w)/(f + w), which approaches 4 as w grows
%   against f. So the requirement is simply that ONE PASS is large against
%   the call, and that is a well-conditioned thing to measure - unlike the
%   fixed term itself, which is a difference of two nearly equal times and
%   read +0.98% on one machine and -70.3% on another.
%
%   Floor: 200x the timer's own resolution, and at least 2 ms. At 2 ms
%   against a call overhead measured in microseconds, f/w is below 1e-2,
%   which moves the ratio by under 1% - an order inside the instrument's
%   own 10% noise floor, so the accuracy claim is not being asserted
%   against the fixture's arithmetic.
%
%   The ladder stops at 3.2e7 elements, about 256 MB, because a runner
%   that swaps is measuring the page cache. If no size clears the floor,
%   the test FILTERS - loudly, naming the measurement - rather than
%   asserting a number the machine cannot support. A skipped gate that
%   says so is honest; one that passes quietly is not.
floorSec = max(2e-3, 200 * timerResolution());
report = strings(0, 1);
x = [];
calib = struct('n', NaN, 'onePass', NaN, 'floor', floorSec);
for n = [1e6 4e6 1.6e7 3.2e7]
    x = rand(1, n);
    localRepeatedSum(x, 1);               % warm-up, untimed
    t = timeit(@() localRepeatedSum(x, 1));
    report(end+1, 1) = sprintf('      N=%9.3g  one pass %9.3g s', n, t); %#ok<AGROW>
    calib = struct('n', n, 'onePass', t, 'floor', floorSec);
    if t >= floorSec
        break
    end
end

if calib.onePass < floorSec
    tc.filterBecause("geo:filter:machineTooFast", sprintf([ ...
        'No array size up to 3.2e7 elements makes one pass reach the ' ...
        '%.4g s floor on this machine, so the instrument''s 10%%%% ' ...
        'accuracy claim cannot be asserted here. This is a property of ' ...
        'the machine, not a defect in assertRatioBudget, and the ' ...
        'tolerance was NOT widened to make it pass.\n' ...
        '   machine: %s\n   measured:\n%s'], ...
        floorSec, geoMapMachineTag(), strjoin(report, newline)));
end

% The size this test chose is itself a measurement, so it is recorded
% rather than only printed on failure (handover 2.6.3). A calibration
% that leaves no trace is a calibration nobody can question later.
tc.verifyAndRecord(calib.onePass, floorSec, ...
    "growth fixture: one pass over the shared array", "s", ">=");
end

function r = timerResolution()
%TIMERRESOLUTION  Measured, not assumed. Smallest non-zero tic/toc delta.
d = inf;
for k = 1:20
    t0 = tic;
    q = toc(t0); %#ok<NASGU>
    d = min(d, toc(t0));
end
r = max(d, eps);
end

