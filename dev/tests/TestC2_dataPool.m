classdef TestC2_dataPool < GeoMapTestCase
%TESTC2_DATAPOOL  The data pool: where data are looked for, and fetched.
%
%   DESCRIPTION
%     Covers geo.dataFolder (the pool resolver of docs/DATA_POOL.md
%     section 1, the product folders of section 3 and the one-release
%     legacy places), geo.fetchData (download, unpack, SHA-256 check,
%     place) and their helpers. D-073, PV-252.
%
%     NO POINT HERE TOUCHES THE NETWORK. Every fetch is given a
%     Downloader that copies a file built in a scratch folder, and every
%     pool is a scratch folder. The real catalogue's URLs are never
%     opened; what is asserted about them is that SOURCES.json and the
%     catalogue agree.
%
%     THE MACHINE'S OWN SETTING IS PUT BACK, ALWAYS. isolatePool (the
%     base class's) saves
%     the environment variable DATAPOOL and both preferences
%     (astrobayer/dataPool, geoMap/DataFolder), clears them for the test
%     and restores them in teardown, so a failing assertion cannot leave
%     the machine reconfigured (VALIDATION_GUIDE Part 10).
%
%   ACCURACY
%     Exact throughout: a path is right or it is not, a digest equal or
%     not. The SHA-256 of "abc" is the NIST FIPS 180-2 vector.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestC2");
%
%   LIMITATIONS
%     The default downloader (WEBSAVE) is not exercised: that would
%     measure a server. geo:sha256OfFile:NoJvm cannot fire in a session
%     that has the JVM, which the suite always has.
%
%     The preferences are per user and shared by every MATLAB process of
%     that user. A second MATLAB writing astrobayer/dataPool while this
%     class runs can have its write undone by the teardown here.
%
%   See also GEO.DATAFOLDER, GEO.FETCHDATA, GEO.INTERNAL.DATAPRODUCTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 28-Nov-2026 | Claude Opus 5.5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.dataFolder" "geo.fetchData" ...
                            "geo.internal.dataProducts" ...
                            "geo.internal.sha256OfFile" ...
                            "geo.internal.warnOnce"]
        % docs/DATA_POOL.md section 3, the row geoMap owns - copied from
        % the convention, not from the catalogue, so the comparison below
        % is against the convention's text (an authority not built here).
        ConventionFolders = dictionary(["ETOPO" "NaturalEarth" "GSHHG"], ...
            ["ETOPO/2022" "NaturalEarth" "GSHHG/2.3.7"])
        % SHA-256 of "abc", NIST FIPS 180-2 Appendix B.1.
        NistAbc = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    end

    % ==================================================================
    %  geo.dataFolder
    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function dataFolderRejectsEveryDocumentedWay(tc)
            tc.isolatePool();
            p = tc.scratchDir();
            tc.verifyError(@() geo.dataFolder(Set = "no such folder here"), ...
                'geo:dataFolder:NotAFolder');
            tc.verifyError(@() geo.dataFolder(DataPool = "no such folder"), ...
                'geo:dataFolder:NotAFolder');
            tc.verifyError(@() geo.dataFolder(Set = p, Reset = true), ...
                'geo:dataFolder:BothGiven');
            tc.verifyError(@() geo.dataFolder(Set = p, Product = "ETOPO"), ...
                'geo:dataFolder:BothGiven');
            tc.verifyError(@() geo.dataFolder(DataPool = p, ...
                Product = "ETOPO", File = "ne_a.shp"), ...
                'geo:dataFolder:BothGiven');
            tc.verifyError(@() geo.dataFolder(DataPool = p, Product = "SRTM"), ...
                'geo:dataFolder:UnknownProduct');
            tc.verifyError(@() geo.dataFolder(DataPool = p, File = "x.nc"), ...
                'geo:dataFolder:UnknownFile');
            tc.verifyError(@() geo.dataFolder(DataPool = p, ...
                File = "ETOPO/ETOPO_2022_x.nc"), 'geo:dataFolder:UnknownFile');
            tc.verifyError(@() geo.dataFolder(), 'geo:dataFolder:NotConfigured');
        end

        function theRefusalSaysHowToFixItself(tc)
            % R3: a refusal that does not name its own cure sends the
            % reader to the source. Both cures are named: the shared
            % variable and the call.
            tc.isolatePool();
            try
                geo.dataFolder();
                tc.verifyFail("should have refused");
            catch err
                tc.verifySubstring(err.message, "geo.dataFolder(Set");
                tc.verifySubstring(err.message, "DATAPOOL");
                tc.verifySubstring(err.message, "E:\DATAPOOL");
            end
        end

        function aSecondOutputSaysWhereThePoolCameFrom(tc)
            tc.isolatePool();
            p = tc.scratchDir();
            [f, src] = geo.dataFolder(DataPool = p);
            tc.verifyEqual([f src], [p "DataPool"]);
            [~, src] = geo.dataFolder(Set = p);
            tc.verifyEqual(src, "astrobayer/dataPool");
            [f, src] = geo.dataFolder(Reset = true);
            tc.verifyEqual([f src], ["" ""]);
        end
    end

    methods (Test, TestTags = {'reference'})

        function eachProductHasTheFolderTheConventionNames(tc)
            % The convention's section 3 is the authority; the catalogue
            % is what is being checked against it.
            p = tc.scratchDir();
            for product = keys(tc.ConventionFolders)'
                want = fullfile(p, replace(tc.ConventionFolders(product), ...
                    "/", filesep));
                tc.verifyEqual(geo.dataFolder(Product = product, ...
                    DataPool = p), want, product);
            end
            S = geo.internal.dataProducts();
            tc.verifyEqual(sort(unique([S.Product])), ...
                sort(keys(tc.ConventionFolders)'), ...
                "the catalogue owns a product the convention does not give geoMap");
        end

        function aFileDigestIsTheNistVector(tc)
            d = tc.scratchDir();
            f = fullfile(d, "abc.txt");
            writeBytes(f, uint8('abc'));
            tc.verifyEqual(geo.internal.sha256OfFile(f), tc.NistAbc);
            e = fullfile(d, "empty.bin");
            writeBytes(e, uint8([]));
            tc.verifyEqual(geo.internal.sha256OfFile(e), ...
                "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", ...
                "NIST: SHA-256 of the empty message");
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function whatIsSetIsWhatComesBack(tc)
            % Two related calls compared to each other. The claim is the
            % point of the function: one authority, the same answer on
            % every later call.
            tc.isolatePool();
            want = tc.scratchDir();
            geo.dataFolder(Set = want);
            tc.verifyEqual(geo.dataFolder(), want);
            tc.verifyEqual(geo.dataFolder(), geo.dataFolder(), ...
                "bitwise: a query must not depend on how often it is asked");
        end

        function theLastSettingWins(tc)
            tc.isolatePool();
            geo.dataFolder(Set = tc.scratchDir());
            second = tc.scratchDir();
            geo.dataFolder(Set = second);
            tc.verifyEqual(geo.dataFolder(), second);
        end

        function theFourSourcesComeInTheConventionsOrder(tc)
            % Section 1: argument, then DATAPOOL, then the shared
            % preference, then (one release) the old one. All four are set
            % to different folders and peeled off from the top, so each
            % answer is the one that must win among those still set.
            tc.isolatePool();
            [a, e, s, o] = deal(tc.scratchDir(), tc.scratchDir(), ...
                tc.scratchDir(), tc.scratchDir());
            setpref("geoMap", "DataFolder", char(o));
            setpref("astrobayer", "dataPool", char(s));
            setenv("DATAPOOL", e);
            [f, src] = geo.dataFolder(DataPool = a);
            tc.verifyEqual([f src], [a "DataPool"]);
            [f, src] = geo.dataFolder();
            tc.verifyEqual([f src], [e "DATAPOOL"]);
            setenv("DATAPOOL", "");
            [f, src] = geo.dataFolder();
            tc.verifyEqual([f src], [s "astrobayer/dataPool"]);
            rmpref("astrobayer", "dataPool");
            [f, src] = tc.verifyWarningQuietly(@() geo.dataFolder(), ...
                "geo:dataFolder:Legacy");
            tc.verifyEqual([f src], [o "geoMap/DataFolder"]);
        end
    end

    methods (Test, TestTags = {'robustness'})

        function resettingAnUnsetFolderIsNotAnError(tc)
            % Reset means "there is no setting", already true when there
            % is none. Raising here would make a cleanup path fail on
            % exactly the machines that never configured anything.
            tc.isolatePool();
            tc.verifyEqual(geo.dataFolder(Reset = true), "");
            tc.verifyEqual(geo.dataFolder(Reset = true), "");
        end

        function resetClearsTheOldPreferenceToo(tc)
            % Otherwise a Reset would leave the one-release fallback
            % answering, and "no setting" would not be true afterwards.
            tc.isolatePool();
            setpref("geoMap", "DataFolder", char(tc.scratchDir()));
            geo.dataFolder(Reset = true);
            tc.verifyFalse(ispref("geoMap", "DataFolder"));
            tc.verifyError(@() geo.dataFolder(), 'geo:dataFolder:NotConfigured');
        end

        function settingWhileDATAPOOLIsSetSaysItHasNoEffect(tc)
            % R4: a Set that the environment variable outranks would
            % otherwise succeed and change nothing anyone can see.
            tc.isolatePool();
            setenv("DATAPOOL", tc.scratchDir());
            tc.verifyWarningQuietly(@() geo.dataFolder(Set = tc.scratchDir()), ...
                "geo:dataFolder:SetShadowed");
        end

        function aFileInItsProductFolderIsFoundSilently(tc)
            tc.isolatePool();
            p = tc.scratchDir();
            want = tc.plant(p, "GSHHG/2.3.7", "gshhs_x.b");
            tc.plant(p, "geoMap", "gshhs_x.b");      % legacy copy loses
            f = tc.verifyWarningFree(@() geo.dataFolder(File = "gshhs_x.b", ...
                DataPool = p));
            tc.verifyEqual(f, want);
        end

        function aFileInTheOldInstallerLayoutIsFoundWithAWarning(tc)
            tc.isolatePool();
            p = tc.scratchDir();
            old = tc.plant(p, "geoMap", "ne_x.shp");
            f = tc.verifyWarningQuietly(@() geo.dataFolder(File = "ne_x.shp", ...
                DataPool = p), "geo:dataFolder:Legacy");
            tc.verifyEqual(f, old);
            % Legacy = false: where it BELONGS, which MovePool moves to.
            f = tc.verifyWarningFree(@() geo.dataFolder(File = "ne_x.shp", ...
                DataPool = p, Legacy = false));
            tc.verifyEqual(f, fullfile(p, "NaturalEarth", "ne_x.shp"));
        end

        function aFileInTheOldPreferencesFolderIsFoundWithAWarning(tc)
            tc.isolatePool();
            p = tc.scratchDir();
            old = tc.scratchDir();
            setpref("geoMap", "DataFolder", char(old));
            want = tc.plant(old, "", "ETOPO_2022_x.nc");
            f = tc.verifyWarningQuietly(@() geo.dataFolder(File = "ETOPO_2022_x.nc", ...
                DataPool = p), "geo:dataFolder:Legacy");
            tc.verifyEqual(f, want);
        end

        function aFileNowhereIsReportedWhereItBelongs(tc)
            % Not an error: the reader that opens it reports the missing
            % file, with this path in its message.
            tc.isolatePool();
            p = tc.scratchDir();
            f = tc.verifyWarningFree(@() geo.dataFolder(File = "gshhs_y.b", ...
                DataPool = p));
            tc.verifyEqual(f, fullfile(p, "GSHHG", "2.3.7", "gshhs_y.b"));
            tc.verifyFalse(isfile(f));
        end

        function aLegacyWarningComesOncePerFolder(tc)
            % Ten reader points resolving through one legacy folder say
            % so once; a SECOND legacy folder is a different fact and
            % says so too.
            tc.isolatePool();
            p = tc.scratchDir();
            tc.plant(p, "geoMap", "ne_1.shp");
            tc.plant(p, "geoMap", "ne_2.shp");
            tc.verifyWarningQuietly(@() geo.dataFolder(File = "ne_1.shp", ...
                DataPool = p), "geo:dataFolder:Legacy");
            % The identifier is now OFF for this test, and a disabled
            % warning still sets LASTWARN - so LASTWARN, not
            % verifyWarningFree, is what can see a second one.
            lastwarn('', '');
            geo.dataFolder(File = "ne_2.shp", DataPool = p);
            [~, again] = lastwarn();
            tc.verifyEmpty(again, "the same legacy folder warned twice");
            q = tc.scratchDir();
            tc.plant(q, "geoMap", "ne_1.shp");
            tc.verifyWarningQuietly(@() geo.dataFolder(File = "ne_1.shp", ...
                DataPool = q), "geo:dataFolder:Legacy");
        end
    end

    % ==================================================================
    %  The catalogue and SOURCES.json
    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function sourcesJsonIsTheCatalogue(tc)
            % R1: the test-data list (dev/, the convention's file) and the
            % catalogue (+geo, what a user's path reaches) state the same
            % four sources. Every field is compared, in order.
            S = geo.internal.dataProducts();
            J = jsondecode(fileread(fullfile(geoMapDevRoot(), "tests", ...
                "data", "SOURCES.json"), Encoding = "UTF-8"));
            src = J.sources;
            if isstruct(src)
                src = num2cell(src);
            end
            tc.assertEqual(numel(src), numel(S), "number of sources");
            for k = 1:numel(S)
                j = src{k};
                id = S(k).Id;
                tc.verifyEqual(string(j.id), id);
                tc.verifyEqual(string(j.url), S(k).Url, id + ": url");
                tc.verifyEqual(string(j.folder), S(k).Folder, id + ": folder");
                tc.verifyEqual(string(j.archive), S(k).Archive, id + ": archive");
                tc.verifyEqual(string(j.files(:)'), S(k).Files, id + ": files");
                tc.verifyEqual(double(j.bytes(:)'), S(k).Bytes, id + ": bytes");
                tc.verifyEqual(string(j.sha256(:)'), S(k).Sha256, id + ": sha256");
                tc.verifyEqual(double(j.MB), S(k).MB, id + ": MB");
                tc.verifyEqual(string(j.licence), S(k).Licence, id + ": licence");
                tc.verifyEqual(string(j.licenceText), S(k).LicenceText, ...
                    id + ": licenceText");
            end
        end

        function theCatalogueIsWellFormed(tc)
            % Files, sizes and digests align; a digest is 64 lowercase
            % hex; each listed file is claimed by its own product's
            % patterns (or geo.dataFolder would look for it elsewhere).
            S = geo.internal.dataProducts();
            for s = S'
                tc.verifyEqual(numel(s.Bytes), numel(s.Files), s.Id);
                tc.verifyEqual(numel(s.Sha256), numel(s.Files), s.Id);
                tc.verifyTrue(all(matches(s.Sha256, ...
                    regexpPattern("[0-9a-f]{64}"))), s.Id + ": a digest");
                tc.verifyTrue(ismember(s.Archive, ["" "zip"]), s.Id);
                for f = s.Files
                    tc.verifyEqual(fileparts(geo.dataFolder(File = f, ...
                        DataPool = tempdir, Legacy = false)), ...
                        fullfile(string(tempdir), replace(s.Folder, "/", filesep)), ...
                        s.Id + ": " + f);
                end
            end
        end
    end

    % ==================================================================
    %  geo.fetchData
    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function anUnknownIdIsRefused(tc)
            tc.verifyError(@() geo.fetchData(Ids = "no-such-source", ...
                DataPool = tc.scratchDir()), 'geo:fetchData:UnknownId');
        end

        function aFailedDownloadCarriesItsCause(tc)
            p = tc.scratchDir();
            s = tc.zipSource();
            try
                geo.fetchData(Sources = s, DataPool = p, ...
                    Downloader = @(~, ~) error("test:offline", "no network"));
                tc.verifyFail("should have refused");
            catch err
                tc.verifyEqual(string(err.identifier), "geo:fetchData:DownloadFailed");
                tc.verifyEqual(string(err.cause{1}.identifier), "test:offline");
            end
            tc.verifyEmpty(tc.listing(fullfile(p, "Fake", "1")), ...
                "a failed download left something behind");
        end

        function anArchiveWithoutTheListedFileIsRefused(tc)
            p = tc.scratchDir();
            s = tc.zipSource();
            s.Files = "c.txt";
            tc.verifyError(@() geo.fetchData(Sources = s, DataPool = p, ...
                Downloader = tc.copier(s)), 'geo:fetchData:FileMissing');
            tc.verifyError(@() geo.fetchData(Sources = s, DataPool = p, ...
                Downloader = @(~, ~) []), 'geo:fetchData:FileMissing');
        end

        function aDryRunDownloadsNothingAndCreatesNoFolder(tc)
            p = tc.scratchDir();
            s = tc.zipSource();
            r = geo.fetchData(Sources = s, DataPool = p, DryRun = true, ...
                Downloader = @(~, ~) error("test:called", "downloaded"));
            tc.verifyEqual(r.Status, "wanted");
            tc.verifyEqual(r.MB, s.MB);
            tc.verifyFalse(isfolder(fullfile(p, "Fake")));
        end

        function anArchiveIsUnpackedIntoItsFolderAndNotKept(tc)
            p = tc.scratchDir();
            s = tc.zipSource();
            r = geo.fetchData(Sources = s, DataPool = p, Downloader = tc.copier(s));
            dest = fullfile(p, "Fake", "1");
            tc.verifyEqual(r.Status, "fetched");
            tc.verifyEqual(r.Folder, dest);
            % The unlisted b.txt travels too (GSHHG's other resolutions
            % and licence do); the archive and the staging folder do not.
            tc.verifyEqual(sort(tc.listing(dest)), ["a.txt" "b.txt"]);
        end

        function aSingleFileKeepsItsUpstreamName(tc)
            p = tc.scratchDir();
            d = tc.scratchDir();
            writeBytes(fullfile(d, "src.bin"), uint8('abc'));
            s = tc.zipSource();
            s.Archive = "";
            s.Files = "ETOPO_like.nc";
            r = geo.fetchData(Sources = s, DataPool = p, ...
                Downloader = @(~, file) copyfile(fullfile(d, "src.bin"), file));
            tc.verifyEqual(r.Status, "fetched");
            tc.verifyEqual(tc.listing(fullfile(p, "Fake", "1")), "ETOPO_like.nc");
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function fetchingTwiceDownloadsOnce(tc)
            % Idempotence: the second call finds what the first placed,
            % checks its digest and does not download. The count is kept
            % in a file, because a handle cannot count from an anonymous
            % function.
            p = tc.scratchDir();
            s = tc.zipSource();
            log = fullfile(tc.scratchDir(), "calls.txt");
            copy = tc.copier(s);
            counted = @(url, file) countAndCall(log, copy, url, file);
            a = geo.fetchData(Sources = s, DataPool = p, Downloader = counted);
            b = geo.fetchData(Sources = s, DataPool = p, Downloader = counted);
            tc.verifyEqual([a.Status b.Status], ["fetched" "present"]);
            tc.verifyEqual(strlength(string(fileread(log))), 1, "downloads");
            tc.verifyEqual(b.Folder, a.Folder);
        end

        function aFileDigestDoesNotDependOnTheBlock(tc)
            % sha256OfFile reads in 16 MiB blocks; sha256OfText digests in
            % one call. On a file of one block plus 1000 bytes the two
            % paths must agree bitwise.
            % A period of 251 (prime) so no block repeats another.
            bytes = uint8(mod((0:2^24 + 999)', 251));
            f = fullfile(tc.scratchDir(), "two-blocks.bin");
            writeBytes(f, bytes);
            tc.verifyEqual(geo.internal.sha256OfFile(f), ...
                geo.internal.sha256OfText(char(bytes')));
        end
    end

    methods (Test, TestTags = {'robustness'})

        function aWrongDigestPlacesNothing(tc)
            p = tc.scratchDir();
            s = tc.zipSource();
            s.Sha256 = string(repmat('0', 1, 64));
            tc.verifyError(@() geo.fetchData(Sources = s, DataPool = p, ...
                Downloader = tc.copier(s)), 'geo:fetchData:DigestMismatch');
            tc.verifyEmpty(tc.listing(fullfile(p, "Fake", "1")), ...
                "a refused download was placed, or its staging left behind");
        end

        function aWrongSizeIsRefusedBeforeTheDigest(tc)
            p = tc.scratchDir();
            s = tc.zipSource();
            s.Bytes = 4;
            tc.verifyError(@() geo.fetchData(Sources = s, DataPool = p, ...
                Downloader = tc.copier(s)), 'geo:fetchData:DigestMismatch');
        end

        function aCorruptFileInPlaceIsFetchedAgain(tc)
            % "Present" means the recorded digest, not a name.
            p = tc.scratchDir();
            s = tc.zipSource();
            dest = fullfile(p, "Fake", "1");
            mkdir(dest);
            writeBytes(fullfile(dest, "a.txt"), uint8('abd'));
            r = geo.fetchData(Sources = s, DataPool = p, Downloader = tc.copier(s));
            tc.verifyEqual(r.Status, "fetched");
            tc.verifyEqual(geo.internal.sha256OfFile(fullfile(dest, "a.txt")), ...
                tc.NistAbc);
        end

        function aProductFileInALegacyPlaceCountsAsPresent(tc)
            % So a machine whose files are still in <pool>/geoMap does
            % not download 1.1 GB it already has.
            tc.isolatePool();
            p = tc.scratchDir();
            s = tc.zipSource();
            s.Files = "ne_legacy.shp";
            s.Folder = "NaturalEarth";
            old = fullfile(p, "geoMap");
            mkdir(old);
            writeBytes(fullfile(old, "ne_legacy.shp"), uint8('abc'));
            r = tc.verifyWarningQuietly(@() geo.fetchData(Sources = s, DataPool = p, ...
                Downloader = @(~, ~) error("test:called", "downloaded")), ...
                "geo:dataFolder:Legacy");
            tc.verifyEqual(r.Status, "present");
        end

        function anUnreadableFileIsRefusedByName(tc)
            tc.verifyError(@() geo.internal.sha256OfFile( ...
                fullfile(tc.scratchDir(), "absent.bin")), ...
                'geo:sha256OfFile:CannotOpen');
        end
    end

    % ==================================================================
    methods (Access = private)

        function f = plant(~, root, sub, name)
            %PLANT  A one-byte file at ROOT/SUB/NAME; returns its path.
            d = fullfile(root, replace(sub, "/", filesep));
            if ~isfolder(d)
                mkdir(d);
            end
            f = fullfile(d, name);
            writeBytes(f, uint8('x'));
        end

        function s = zipSource(tc)
            %ZIPSOURCE  A catalogue row for a zip of a.txt ("abc") and b.txt.
            d = tc.scratchDir();
            writeBytes(fullfile(d, "a.txt"), uint8('abc'));
            writeBytes(fullfile(d, "b.txt"), uint8('unlisted'));
            zip(fullfile(d, "fake.zip"), ["a.txt" "b.txt"], d);
            s = struct("Id", "fake", "Product", "Fake", "Folder", "Fake/1", ...
                "Url", "https://example.invalid/data/fake.zip", ...
                "Archive", "zip", "Files", "a.txt", "Bytes", 3, ...
                "Sha256", tc.NistAbc, "Patterns", "a*", "MB", 1, ...
                "Licence", "open", "LicenceText", "test fixture", ...
                "Zip", fullfile(d, "fake.zip"));
        end

        function fcn = copier(~, s)
            %COPIER  A Downloader that "fetches" the fixture's zip.
            src = s.Zip;
            fcn = @(~, file) copyfile(src, file);
        end

        function n = listing(~, d)
            %LISTING  Names in D, hidden staging folders included; "" if none.
            n = strings(1, 0);
            if isfolder(d)
                x = dir(d);
                n = string({x(~ismember({x.name}, {'.', '..'})).name});
            end
        end
    end
end

% ======================================================================
function writeBytes(f, b)
fid = fopen(f, 'w');
fwrite(fid, b, 'uint8');
fclose(fid);
end

function countAndCall(log, fcn, url, file)
fid = fopen(log, 'a');
fwrite(fid, 'x');
fclose(fid);
fcn(url, file);
end
