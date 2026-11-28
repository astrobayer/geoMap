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
                            "geoMapSetup"]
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
            R = geoMapSetup(Check = true);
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
            added = geoMapSetup(Save = false, Fetch = "none");
            R = geoMapSetup(Check = true);
            tc.verifyEqual(sort(R.Folders), sort(added), ...
                "Check and install disagree about which folders exist");
        end

        function checkAndUninstallAreRefusedTogether(tc)
            % Two opposite intentions in one call. Resolving them by
            % precedence would mean one of the two silently did not
            % happen and the caller could not tell which.
            tc.verifyError(@() geoMapSetup(Check = true, Uninstall = true), ...
                'geo:setup:ConflictingActions');
            tc.verifyError(@() geoMapSetup(Check = true, Save = true), ...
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
            % D-057, and since D-073 the other way round: GEOMAPSETUP
            % SAVES by default, as every astrobayer setup does, so the
            % claim the suite can assert is that Save = false - the
            % spelling every suite call uses, checked below in the
            % suite's own source - changes nothing outside the session.
            % `VALIDATION_GUIDE` Part 10: a test may not reconfigure the
            % machine measuring it, so the default itself is not run.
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
            geoMapSetup(Save = false, Fetch = "none");
            tc.verifyEqual(pathdef(), before, ...
                "a call with Save = false rewrote the saved path");
        end

        function saveIsALogicalAndNothingElse(tc)
            % A string "yes" is the plausible wrong call, and it must
            % fail in the ARGUMENTS block before anything is added to
            % the path - so a caller who mistypes gets a rejection
            % rather than a session that half happened.
            tc.verifyError(@() geoMapSetup(Save = "yes", Fetch = "none"), ...
                'MATLAB:validation:UnableToConvert');
            tc.verifyError(@() geoMapSetup(Save = [true false], Fetch = "none"), ...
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
            setup = @geoMapSetup;      % bound before the path moves
            setup(Uninstall = true, Save = false);
            clean = sort(string(strsplit(path, pathsep)));
            a = setup(Save = false, Fetch = "none");
            setup(Uninstall = true, Save = false);
            tc.verifyEqual(sort(string(strsplit(path, pathsep))), clean, ...
                "install then uninstall did not return the path");
            b = setup(Save = false, Fetch = "none");
            tc.verifyEqual(b, a, "the second install added a different list");
        end


        function settingUpTwiceGivesTheSameFolders(tc)
            % The path is a SET, so a second call must add nothing and
            % report the same list. It is the cheapest guard against a
            % setup that grows the path a little on every call - which
            % is invisible in one session and absurd by the tenth.
            a = geoMapSetup(Save = false, Fetch = "none");
            n0 = numel(strsplit(path, pathsep));
            b = geoMapSetup(Save = false, Fetch = "none");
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

    % ==================================================================
    % geoMapSetup's data step (D-073, PV-252). No point downloads: every
    % fetch is given a Downloader, and every pool is a scratch folder.
    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function noSuiteCallOfSetupSavesThePath(tc)
            % THE SUITE MUST NEVER WRITE THE USER'S pathdef.m, and since
            % D-073 a bare geoMapSetup() does. So every call in dev/tests
            % is read and each must say Save = false (or be a Check, or
            % sit inside a verifyError, which the arguments block refuses
            % before anything happens). Fault-injected on planted lines,
            % so the scanner is known to fire.
            d = dir(fullfile(geoMapDevRoot(), "tests", "*.m"));
            bad = strings(0, 1);
            for k = 1:numel(d)
                L = string(splitlines(fileread(fullfile(d(k).folder, d(k).name))));
                hit = unsafeSetupCalls(L);
                bad = [bad; d(k).name + ":" + string(find(hit)) + ": " + ...
                    strtrim(L(hit))];                       %#ok<AGROW>
            end
            tc.verifyEmpty(bad, "a suite call of geoMapSetup may save the path");
            planted = ["            geoMap" + "Setup();"
                       "            a = set" + "up(Fetch = ""none"");"
                       "            geoMap" + "Setup(Save = false, Fetch = ""none"");"];
            tc.verifyEqual(unsafeSetupCalls(planted)', [true true false], ...
                "the scanner did not fire on a planted unsafe call");
        end

        function fetchNoneTouchesNoPool(tc)
            tc.isolatePool();
            pool = tc.scratchDir();
            setenv("DATAPOOL", pool);
            saved = path;
            tc.addTeardown(@() path(saved));
            out = geoMapSetup(Save = false, Fetch = "none", ...
                Downloader = @(~, ~) error("test:called", "downloaded"));
            tc.verifyNotEmpty(out);
            tc.verifyEmpty(setdiff(string({dir(pool).name}), [".", ".."]), ...
                "Fetch = none created something in the pool");
        end

        function theSizesArePrintedBeforeTheDownload(tc)
            % Section 5: "it states the size before it starts". The
            % downloader records the URL it was asked for and refuses, so
            % the plan is printed, the first download is attempted and
            % the refusal surfaces as geoMap's identifier with the cause.
            tc.isolatePool();
            pool = tc.scratchDir();
            setenv("DATAPOOL", pool);
            saved = path;
            tc.addTeardown(@() path(saved));
            log = fullfile(tc.scratchDir(), "urls.txt");
            dl = @(url, ~) recordAndRefuse(log, url);
            caller = @() catching(@() geoMapSetup(Save = false, Downloader = dl));
            err = [];
            txt = evalc("err = caller();");
            tc.assertNotEmpty(err, "the refusing downloader was not reached");
            tc.verifyEqual(string(err.identifier), "geo:fetchData:DownloadFailed");
            tc.verifyEqual(string(err.cause{1}.identifier), "test:offline");
            S = geo.internal.dataProducts();
            for s = S'
                tc.verifySubstring(txt, s.Id);
            end
            tc.verifySubstring(txt, sprintf("fetching %d MB", sum([S.MB])));
            tc.verifyEqual(strtrim(string(fileread(log))), S(1).Url, ...
                "the first download is not the catalogue's first source");
        end

        function dataOptionsAreRefusedWithCheckAndUninstall(tc)
            tc.verifyError(@() geoMapSetup(Check = true, Fetch = "none"), ...
                'geo:setup:CheckChangesNothing');
            tc.verifyError(@() geoMapSetup(Check = true, Save = false), ...
                'geo:setup:CheckChangesNothing');
            tc.verifyError(@() geoMapSetup(Check = true, MovePool = true), ...
                'geo:setup:CheckChangesNothing');
            tc.verifyError(@() geoMapSetup(Uninstall = true, Fetch = "all"), ...
                'geo:setup:ConflictingActions');
            tc.verifyError(@() geoMapSetup(Fetch = "some", Save = false), ...
                'MATLAB:validators:mustBeMember');
        end
    end

    methods (Test, TestTags = {'robustness'})

        function withNoPoolTheFetchIsSkippedWithAWarning(tc)
            % Section 5: a downloading step "refuses when the pool is not
            % set" - and the path is still installed: a warning and a
            % skip, not an error that leaves half an installation.
            tc.isolatePool();
            saved = path;
            tc.addTeardown(@() path(saved));
            out = tc.verifyWarningQuietly(@() geoMapSetup(Save = false, ...
                Downloader = @(~, ~) error("test:called", "downloaded")), ...
                "geo:setup:NoDataPool");
            tc.verifyNotEmpty(out);
        end

        function theOldPreferenceIsNeverWrittenInto(tc)
            % geoMap/DataFolder named a flat folder of files. Fetching
            % into it would make a second pool nobody asked for.
            tc.isolatePool();
            old = tc.scratchDir();
            setpref("geoMap", "DataFolder", char(old));
            saved = path;
            tc.addTeardown(@() path(saved));
            % The pool is found only through the old preference, which
            % warns first; NoDataPool is the claim, and it comes last.
            tc.suppressWarning("geo:dataFolder:Legacy");
            tc.verifyWarningQuietly(@() geoMapSetup(Save = false, ...
                Downloader = @(~, ~) error("test:called", "downloaded")), ...
                "geo:setup:NoDataPool");
            tc.verifyEmpty(setdiff(string({dir(old).name}), [".", ".."]));
        end

        function movePoolMovesProductFilesAndNothingElse(tc)
            % Product files go to their product folders; a file no
            % product claims stays; a file the product folder already
            % has is never overwritten, and its legacy copy stays too.
            tc.isolatePool();
            pool = tc.scratchDir();
            setenv("DATAPOOL", pool);
            saved = path;
            tc.addTeardown(@() path(saved));
            old = fullfile(pool, "geoMap");
            mkdir(old);
            mkdir(fullfile(pool, "NaturalEarth"));
            for f = ["ne_x.shp" "gshhs_x.b" "ETOPO_2022_x.nc" "worldhi.mat" "ne_dup.shp"]
                writeText(fullfile(old, f), 'old');
            end
            writeText(fullfile(pool, "NaturalEarth", "ne_dup.shp"), 'new');
            evalc("geoMapSetup(Save = false, Fetch = ""none"", MovePool = true);");
            tc.verifyTrue(isfile(fullfile(pool, "NaturalEarth", "ne_x.shp")));
            tc.verifyTrue(isfile(fullfile(pool, "GSHHG", "2.3.7", "gshhs_x.b")));
            tc.verifyTrue(isfile(fullfile(pool, "ETOPO", "2022", "ETOPO_2022_x.nc")));
            left = dir(old);
            tc.verifyEqual(sort(string({left(~[left.isdir]).name})), ...
                ["ne_dup.shp" "worldhi.mat"], "what MovePool left behind");
            tc.verifyEqual(string(fileread(fullfile(pool, "NaturalEarth", ...
                "ne_dup.shp"))), "new", "MovePool overwrote a file in place");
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
            geoMapSetup(Save = false, Fetch = "none");
            outsider = string(tempname());
            mkdir(outsider);
            tc.addTeardown(@() rmdir(outsider, 's'));
            addpath(outsider);

            % BOTH READ BEFORE THE UNINSTALL. A handle survives the
            % path change; WHICH does not - asked afterwards it returns
            % "" and the assertion below then compares against an empty
            % prefix and passes no matter what happened, which is a test
            % that has quietly stopped testing.
            setup = @geoMapSetup;
            root = string(fileparts(which('geoMapSetup')));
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
            % comes off the path geoMapSetup is unreachable by NAME and
            % the second call raises MATLAB:UndefinedFunction - which is
            % a fact about the harness, not about the uninstall.
            setup = @geoMapSetup;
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

% ----------------------------------------------------------------------
function hit = unsafeSetupCalls(L)
%UNSAFESETUPCALLS  Code lines calling geoMapSetup that may save the path.
%   A call is geoMapSetup, or a handle named setup, followed by "(" or
%   ";" - not "@geoMapSetup", not 'geoMapSetup' in quotes. It is safe
%   when it says Save = false, is a Check, or sits in a verifyError.
L = string(L(:));
code = ~startsWith(strtrim(L), "%");
call = ~cellfun(@isempty, regexp(cellstr(L), ...
    "(?<![@'\w])(geoMapSetup|setup)\s*[(;]", "once"));
safe = contains(L, "Save = false") | contains(L, "Check = true") ...
    | contains(L, "verifyError(");
hit = code & call & ~safe;
end

function e = catching(fcn)
%CATCHING  Run FCN; return the MException it raised, or [].
e = [];
try
    fcn();
catch e
end
end

function recordAndRefuse(log, url)
fid = fopen(log, 'a');
fprintf(fid, '%s\n', url);
fclose(fid);
error("test:offline", "no network in the suite");
end
