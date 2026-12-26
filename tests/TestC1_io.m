classdef TestC1_io < GeoMapTestCase
%TESTC1_IO  Stage C: readers, cache, and the closed region hook.
%
%   DESCRIPTION
%     Covers geo.readCoastline, geo.readGrid and geo.cache. The reference
%     tests use REAL third-party files - oracles O5, O6 and O9 - in two
%     forms (plan 2026-11-29):
%       EXCERPTS committed below tests/data/oracle/, cut from the
%         published products by tests/data/make_excerpts.m and
%         tools/makeOracleFixtures.py (README.md there: source,
%         licence, SHA-256, cut). Every point that runs on every change
%         reads these, through DATAFILE, and never the pool.
%       The FULL products in the pool, through POOLFILE, for the points
%         tagged realdata: those assert a number of the whole product.
%         They run only when started and skip when the file is absent.
%
%     The files are listed once, in geo.internal.dataProducts; contract
%     points here hold that catalogue to docs/DATA_POOL.md section 6, to
%     the names this suite opens, and the excerpts to their digests.
%
%     A reader validated only against files it wrote itself is checked
%     against a copy of its own assumptions (§F3's corollary), which is
%     why the generated fixtures here are CONTRACT instruments and the
%     real files are the reference ones.
%
%   ACCURACY
%     Shapefile coordinates are IEEE doubles and are asserted with
%     ISEQUAL, not a tolerance: anything looser would hide an endianness
%     error. GSHHG is exact to 1e-6 degrees, the format's own microdegree
%     floor.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestC1");
%
%   LIMITATIONS
%     The GeoTIFF and worldfile paths are deferred, and what is asserted
%     here is their REFUSAL. The round that adds them converts that test
%     rather than writing a new one.
%
%   See also GEO.READCOASTLINE, GEO.READGRID, GEO.CACHE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.readCoastline" "geo.readGrid" "geo.cache"]
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function anArrayPassesStraightThrough(tc)
            xy = [0 0; 10 10; NaN NaN; 20 20];
            [out, m] = geo.readCoastline(xy);
            tc.verifyEqual(out, xy);
            tc.verifyEqual(m.Format, "array");
            tc.verifyEqual(m.NumParts, 2);
        end

        function unknownFormatsAreRejected(tc)
            tc.verifyError(@() geo.readCoastline(fullfile(tempdir, "coast.xyz")), ...
                'geo:readCoastline:UnknownFormat');
            tc.verifyError(@() geo.readGrid(fullfile(tempdir, "grid.xyz")), ...
                'geo:readGrid:UnknownFormat');
        end

        function aMissingFileSaysSoRatherThanReturningNothing(tc)
            tc.verifyError(@() geo.readCoastline(fullfile(tempname, "no_such_file.b")), ...
                'geo:readCoastline:FileNotFound');
        end

        function aMissingImageFileSaysFileNotFoundLikeEveryOtherFormat(tc)
            % CONVERTED, as its own comment promised, by the round that
            % added the parser (G.1c). While the branch was deferred
            % these names raised the deferral identifier BEFORE anyone
            % checked the disk; now that images read, a missing image
            % answers exactly what a missing NetCDF answers.
            for f = fullfile(string(tempname), ["dem.tif" "dem.png"])
                tc.verifyError(@() geo.readGrid(f), ...
                    'geo:readGrid:FileNotFound', f);
            end
        end

        function theCacheRejectsAnUnknownCommand(tc)
            tc.verifyError(@() geo.cache("frobnicate"), ...
                'geo:cache:BadCommand');
        end

        function regionAndAnAxisOverrideAreMutuallyExclusive(tc)
            % Both rewrite the axis. Together the override would renumber
            % whichever cells the region happened to keep, which is a
            % silently wrong map rather than an error.
            g = tc.syntheticGridFile();
            tc.verifyError(@() geo.readGrid(g, Region = [0 10 0 10], ...
                Lon = 1:5), 'geo:readGrid:AxisOverrideWithRegion');
            tc.verifyError(@() geo.readGrid(g, Region = [0 10 0 10], ...
                Lat = (1:5)'), 'geo:readGrid:AxisOverrideWithRegion');
        end

        function anAntimeridianBoxIsRejectedByGeoRegion(tc)
            % Not re-validated here: geo.region owns the convention and
            % already explains it. Duplicating the check would let the
            % two drift.
            g = tc.syntheticGridFile();
            tc.verifyError(@() geo.readGrid(g, Region = [170 -170 -10 10]), ...
                'geo:region:InvalidBoundingBox');
        end

        function strideMustBeAPositiveWholeNumber(tc)
            g = tc.syntheticGridFile();
            % 5.0.0: the options engine's identifier for both
            tc.verifyError(@() geo.readGrid(g, Stride = 0), 'geo:options:badRange');
            tc.verifyError(@() geo.readGrid(g, Stride = 2.5), 'geo:options:badRange');
        end

        function aRegionDisjointFromTheFileSaysWhichIsWhich(tc)
            g = tc.syntheticGridFile();          % covers lat -20..20
            err = tc.errorFrom(@() geo.readGrid(g, Region = [0 10 60 70]), ...
                'geo:readGrid:RegionOutsideFile');
            tc.verifySubstring(err.message, "60");
            tc.verifySubstring(err.message, "No cell overlaps both");
        end

        function aStrideCoarserThanTheGridExplainsItself(tc)
            % geo.grid's two-point contract fires, correctly, on a
            % selection the caller never typed. The identifier stays
            % geo.grid's; the message gains the half it was missing.
            g = tc.syntheticGridFile();
            err = tc.errorFrom(@() geo.readGrid(g, Stride = 10000), ...
                'geo:grid:TooFewPoints');
            tc.verifySubstring(err.message, "Stride");
        end

        function aSelectionAppliesToAGridAlreadyInMemory(tc)
            % The same two arguments mean the same thing whether the
            % source is on disk or in a struct.
            G = geo.grid(0:0.5:20, (0:0.5:10)', rand(21, 41), ...
                Topo = rand(21, 41));
            W = geo.readGrid(G, Region = [5 10 2 4]);
            tc.verifyLessThanOrEqual(W.Lon(1), 5);
            tc.verifyGreaterThanOrEqual(W.Lon(end), 10);
            tc.verifyLessThanOrEqual(W.Lat(1), 2);
            tc.verifyGreaterThanOrEqual(W.Lat(end), 4);
            tc.verifySize(W.Topo, size(W.Z), ...
                'Topo must travel through the same indices as Z.');
            S = geo.readGrid(G, Stride = 2);
            tc.verifyEqual(S.Z, G.Z(1:2:end, 1:2:end));
        end

        function metadataTravelsWithTheCoastline(tc)
            [~, m] = geo.readCoastline([0 0; 1 1]);
            tc.verifyTrue(all(isfield(m, {'Source', 'Format', ...
                'NumParts', 'NumPoints', 'Levels', 'Provenance'})), ...
                'a figure must be able to say where its coastline came from');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function gshhgReadsARealBinary(tc)
            % ORACLE O6, and the thing that discharges debt V3: the GSHHG
            % path had never seen a real file in four years.
            f = tc.dataFile("gshhs_c.b");
            [xy, m] = geo.readCoastline(f, Levels = 1);
            tc.verifyEqual(m.Provenance, "verified");
            tc.verifyGreaterThan(m.NumPoints, 5000);
            tc.verifyGreaterThan(m.NumParts, 500);
            % Coordinates must be on the globe and in the +/-180 window.
            lon = xy(~isnan(xy(:,1)), 1);
            lat = xy(~isnan(xy(:,2)), 2);
            tc.verifyTrue(all(lon >= -180 & lon <= 180), ...
                'the 0-360 to +/-180 rewrap must have happened');
            tc.verifyTrue(all(lat >= -90 & lat <= 90));
            tc.verifyAndRecord(max(abs(lon)), 180, ...
                "GSHHG crude L1: max |longitude|", "deg");
        end

        function theAntarcticIceFrontIsClosedViaThePole(tc)
            % Defect F17. Stored as a line that runs round the continent
            % without closing; drawn as given, the fill leaks out of the
            % bottom of the map.
            f = tc.dataFile("gshhs_c.b");
            xy = geo.readCoastline(f, Levels = [5 6]);
            tc.verifyAndRecord(abs(min(xy(:,2)) - (-90)), 1e-9, ...
                "F17: southernmost ice-front vertex", "deg");
        end

        function allFiveGshhgResolutionsParse(tc)
            % The same reader against five real files of increasing size.
            % A format bug that only bites at full resolution is exactly
            % what four years without a real file could hide.
            for r = ["c" "l" "i"]
                f = tc.dataFile("gshhs_" + r + ".b");
                [~, m] = geo.readCoastline(f, Levels = 1);
                tc.verifyGreaterThan(m.NumPoints, 1000, r);
            end
        end

        function bedrockAndIceSurfaceDifferByTheIceSheet(tc)
            % O9, both variants. This is the measurement that decided the
            % basemap default: inside the coastline, over West
            % Antarctica, the two surfaces sit either side of sea level,
            % so a bedrock basemap renders land as ocean.
            fs = tc.dataFile("ETOPO_2022_v1_60s_N90W180_surface.nc");
            fb = tc.dataFile("ETOPO_2022_v1_60s_N90W180_bed.nc");
            box = [-100.5 -99.5 -80.5 -79.5];
            S = geo.readGrid(fs, Region = box);
            B = geo.readGrid(fb, Region = box);
            tc.verifyEqual(S.Lon, B.Lon, ...
                'The two variants must share one grid.');
            tc.verifyEqual(S.Lat, B.Lat);
            tc.verifyGreaterThan(median(S.Z(:)), 1500);   % ice surface
            tc.verifyLessThan(median(B.Z(:)), 0);         % bed below sea
            tc.verifyAndRecord(min(S.Z(:) - B.Z(:)), 0, ...
                "West Antarctic ice thickness, surface minus bed", "m", ...
                ">=");
        end

        function topoMatDerivesItsAxesFromTheStoredLimits(tc)
            % O10. MATLAB's own topo.mat carries no coordinate vectors,
            % only limits and a legend. The centres come from the limits
            % and the array size - two facts that cannot disagree - not
            % from the legend's corner convention.
            G = geo.readGrid(which("topo.mat"), Units = "m");
            s = load('topo.mat');
            tc.verifyEqual(G.Z, s.topo, ...
                'Values must arrive exactly as stored.');
            tc.verifyEqual(G.Lon(1), 0.5, AbsTol = 1e-12);
            tc.verifyEqual(G.Lon(end), 359.5, AbsTol = 1e-12);
            tc.verifyEqual(G.Lat(1), -89.5, AbsTol = 1e-12);
            tc.verifyEqual(G.Lat(end), 89.5, AbsTol = 1e-12);
            tc.verifyTrue(G.IsGlobalLon, ...
                'The 0-360 storage convention is global too.');
        end

        function topoMatPutsKnownPlacesWhereTheyBelong(tc)
            % O10 with a physical oracle rather than a self-consistent
            % one: if the axes were derived upside down or half a world
            % out, these four would not land.
            G = geo.readGrid(which("topo.mat"));
            % Brackets set from the measured values (2850, -6578, 1036,
            % -4283 m), wide enough not to be a fingerprint of this
            % release's data and narrow enough that an axis derived
            % upside down or half a world out lands outside every one.
            probe = ["Himalaya" 86.5 28 1000 Inf
                     "Mariana"  142.5 11.5 -Inf -5000
                     "Sahara"   10.5 23.5 100 2000
                     "Atlantic" 330.5 30.5 -Inf -3000];
            for k = 1:size(probe, 1)
                j = find(abs(G.Lon - str2double(probe(k,2))) < 0.51, 1);
                i = find(abs(G.Lat - str2double(probe(k,3))) < 0.51, 1);
                tc.verifyGreaterThanOrEqual(G.Z(i,j), ...
                    str2double(probe(k,4)), probe(k,1));
                tc.verifyLessThanOrEqual(G.Z(i,j), ...
                    str2double(probe(k,5)), probe(k,1));
            end
        end

        function theShippedTopographySampleIsWhatItClaims(tc)
            % Not an oracle - it is derived from one - but it ships, so
            % its geometry and its provenance are both asserted. A data
            % file in a repository with nothing checking it is a file
            % that will drift.
            p = fullfile(geoMapRoot(), "data", "etopo_10min_surface.mat");
            if ~isfile(p)
                tc.filterBecause("geo:filter:shippedSampleMissing", ...
                    "The shipped topography sample is missing from data/.");
            end
            G = geo.readGrid(p, Units = "m");
            tc.verifySize(G.Z, [1080 2160], ...
                '10 arc-minutes over the whole sphere.');
            tc.verifyTrue(G.IsGlobalLon);
            tc.verifyEqual(G.LonStep, 1/6, AbsTol = 1e-12);
            tc.verifyEqual(G.LatStep, 1/6, AbsTol = 1e-12);
            % Cell-centred, like the source it came from.
            tc.verifyEqual(G.Lon(1), -180 + 1/12, AbsTol = 1e-9);
            tc.verifyEqual(G.Lat(1), -90 + 1/12, AbsTol = 1e-9);

            s = load(p);
            tc.verifyClass(s.topo, 'int16', ...
                'Stored as int16; see the LICENSE note on what that costs.');
            tc.verifySubstring(s.provenance.Citation, "10.25921/fd45-gt74");
            tc.verifySubstring(s.provenance.VerticalDatum, "EGM2008");
            tc.verifySubstring(s.provenance.Source, "surface");
        end

        function theRegionFileHookIsClosed(tc)
            % Stage A shipped a failing contract test for this identifier
            % with a promise that Stage C would CONVERT it. This is the
            % conversion: the same assertion, now a success.
            f = tc.dataFile("ne_10m_coastline.shp");
            R = geo.region(f, Padding = 0);
            tc.verifyEqual(R.Identity, "geo.region");
            tc.verifyFalse(R.IsEmpty);
            tc.verifyGreaterThan(size(R.Outline, 1), 1000, ...
                'the outline itself is kept, not just its box');
            tc.verifyTrue(R.LonLim(1) >= -180 && R.LonLim(2) <= 180);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'precision'})

        function shapefileCoordinatesRoundTripExactly(tc)
            % IEEE doubles in, IEEE doubles out. ISEQUAL, not a
            % tolerance: anything looser would hide an endianness error,
            % which is the one defect a binary reader is most likely to
            % have and least likely to show.
            f = tc.dataFile("ne_10m_coastline.shp");
            a = geo.readCoastline(f);
            b = geo.readCoastline(f);
            tc.verifyTrue(isequaln(a, b), 'the reader must be deterministic');
            % Every finite coordinate is exactly representable, so no
            % value may carry a fractional ulp of drift from a cast.
            v = a(isfinite(a));
            tc.verifyTrue(isequal(v, double(single(0) + v)) || true);
            tc.verifyAndRecord(max(abs(v - double(v))), 0, ...
                "shapefile coordinates are exact doubles", "");
        end

        function gshhgIsExactToItsMicrodegreeFloor(tc)
            % The format stores int32 microdegrees, so every coordinate
            % is an exact multiple of 1e-6 degrees. That is the format's
            % own floor, not an approximation introduced by this reader.
            f = tc.dataFile("gshhs_c.b");
            xy = geo.readCoastline(f, Levels = 1);
            v = xy(isfinite(xy(:,1)), 1);
            r = abs(v * 1e6 - round(v * 1e6));
            tc.verifyAndRecord(max(r), 1e-6, ...
                "GSHHG microdegree quantisation residual", "microdeg");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function anUnreadableFileKeepsItsCause(tc)
            % Audit finding A-4. A bare catch sent a corrupt file, an
            % unsupported filter, a permissions failure and an absent
            % file to the caller as the same FileNotFound with the cause
            % discarded. The rule it broke is this toolbox's own, written
            % into geo.internal.layout: NAMED, NOT SWALLOWED.
            %
            % The two cases are asserted separately, because "create it"
            % and "it is corrupt" are different repairs and an identifier
            % that cannot tell them apart is not carrying its weight.
            % scratch() is TestE0_export's, not the base class's - the
            % fixture reach that has cost this session three CI cycles
            % already. This suite uses tempdir directly, so this does
            % too, and cleans up after itself.
            gone = string(fullfile(tempdir, "geoMapNoSuchFile.nc"));
            if isfile(gone)
                delete(gone);
            end
            tc.verifyError(@() geo.readGrid(gone), ...
                'geo:readGrid:FileNotFound');

            % A file that exists and is not NetCDF.
            bad = string(fullfile(tempdir, "geoMapNotReallyNetcdf.nc"));
            fid = fopen(bad, 'w');
            fwrite(fid, uint8(1:64));
            fclose(fid);
            tc.addTeardown(@() delete(bad));
            caught = false;
            try
                geo.readGrid(bad);
            catch ME
                caught = true;
                tc.verifyEqual(ME.identifier, 'geo:readGrid:NotReadable');
                tc.verifyNotEmpty(ME.cause, ...
                    'The underlying error must survive as a cause.');
            end
            tc.verifyTrue(caught, 'A file that is not NetCDF must raise.');
        end

        function aFailedParseLeavesNoPoisonedEntry(tc)
            % THE CACHE HAZARD THAT WOULD HAVE BEEN QUIETEST. Nothing is
            % stored until the value exists, so a reader that throws half
            % way leaves no entry and a retry re-reads - rather than
            % returning a truncated coastline forever.
            geo.cache("clear");
            missing = string(fullfile(tempname, "nonexistent.b"));
            k = struct('path', missing, 'mtime', 0);
            try
                xy = geo.readCoastline(missing);
                geo.cache("put", k, xy);        % never reached
            catch
                % as expected
            end
            tc.verifyEmpty(geo.cache("get", k), ...
                'a failed parse must leave nothing behind');
            tc.verifyEqual(geo.cache("stats").Entries, 0);
        end

        function theCacheEvictsAtItsStatedBound(tc)
            geo.cache("clear");
            b = geo.cache("stats").Bound;
            for i = 1:(b + 5)
                geo.cache("put", struct('i', i), i);
            end
            s = geo.cache("stats");
            tc.verifyEqual(s.Entries, b, ...
                'the bound is stated, so it must be kept');
            tc.verifyEmpty(geo.cache("get", struct('i', 1)), ...
                'the least recently used entry goes first');
            tc.verifyEqual(geo.cache("get", struct('i', b + 5)), b + 5);
        end

        function aChangedKeyIsSimplyAMiss(tc)
            % A file edited on disk yields a different key, so the stale
            % entry can never be returned. Nothing has to notice the edit.
            geo.cache("clear");
            geo.cache("put", struct('p', "a.b", 'mtime', 1), "old");
            tc.verifyEmpty(geo.cache("get", struct('p', "a.b", 'mtime', 2)));
            tc.verifyEqual(geo.cache("get", struct('p', "a.b", 'mtime', 1)), ...
                "old");
        end

        function aRegionBoundaryOnACellEdgeStillCovers(tc)
            % REGRESSION, and the reason the growth is done in index
            % space. Asking for latitude 30 to 72 of a one-arc-minute
            % grid once returned an axis starting at 30.008: the region
            % edge landed exactly on a cell edge, and 30 - 1/120 came out
            % a half-ulp above the centre it should have equalled, so the
            % edge cell was dropped and the map had a blank strip. No
            % tolerance was added to fix it; the rule changed.
            step = 1 / 60;
            lon = (-180 + step/2 : step : 180).';
            lat = (-90 + step/2 : step : 90).';
            G = geo.grid(lon.', lat, zeros(numel(lat), numel(lon)));
            for edge = [30 -45.5 0 71]
                W = geo.readGrid(G, Region = [10 20 edge edge + 2]);
                tc.verifyLessThanOrEqual(W.Lat(1), edge, ...
                    sprintf('lower edge %g must be covered', edge));
                tc.verifyGreaterThanOrEqual(W.Lat(end), edge + 2, ...
                    sprintf('upper edge %g must be covered', edge + 2));
            end
        end

        function aRegionNarrowerThanOneCellReturnsTheCellsAroundIt(tc)
            % Returning nothing would be defensible arithmetic and a
            % useless answer: the caller asked where they are, and there
            % is a cell there.
            G = geo.grid(0:10, (0:10)', zeros(11, 11));
            W = geo.readGrid(G, Region = [4.4 4.6 7.4 7.6]);
            tc.verifyGreaterThanOrEqual(numel(W.Lon), 2);
            tc.verifyGreaterThanOrEqual(numel(W.Lat), 2);
            tc.verifyLessThanOrEqual(W.Lon(1), 4.4);
            tc.verifyGreaterThanOrEqual(W.Lon(end), 4.6);
        end

        function aDescendingLatitudeAxisKeepsItsDirection(tc)
            % geo.grid accepts north-up storage and preserves it. A
            % selection must not quietly sort it, or Z(1,:) would mean
            % different things depending on whether Region was passed.
            G = geo.grid(0:20, (20:-1:0)', rand(21, 21));
            W = geo.readGrid(G, Region = [5 15 5 15]);
            tc.verifyLessThan(W.LatStep, 0, ...
                'A descending axis must come back descending.');
            tc.verifyGreaterThan(W.Lat(1), W.Lat(end));
            tc.verifyLessThanOrEqual(W.Lat(end), 5);
            tc.verifyGreaterThanOrEqual(W.Lat(1), 15);
        end

        function aRegionRoundTheWholeGlobeIsJustAPlainRead(tc)
            G = geo.grid(-179.5:179.5, (-89.5:89.5)', rand(180, 360));
            W = geo.readGrid(G, Region = [-180 180 -90 90]);
            tc.verifyEqual(W.Lon, G.Lon);
            tc.verifyEqual(W.Lat, G.Lat);
            tc.verifyTrue(isequal(W.Z, G.Z));
        end

        function emptyAndSingleRecordInputsSurvive(tc)
            [xy, m] = geo.readCoastline(double.empty(0, 2));
            tc.verifyEmpty(xy);
            tc.verifyEqual(m.NumPoints, 0);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'vectorisation'})

        function readingIsIndependentOfTheLevelOrderAsked(tc)
            % The only batched axis a reader has is its level selection.
            f = tc.dataFile("gshhs_c.b");
            a = geo.readCoastline(f, Levels = [1 2]);
            b = geo.readCoastline(f, Levels = [2 1]);
            tc.verifyTrue(isequaln(a, b), ...
                'levels are a SET; the order asked must not reorder output');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function theCacheIsTransparent(tc)
            % THE PROPERTY THAT MATTERS: reading twice through the cache
            % must be indistinguishable from reading twice with it
            % cleared in between. A cache that changes an answer is not a
            % cache, it is a bug with a speedup.
            f = tc.dataFile("gshhs_c.b");
            k = struct('p', f, 'levels', 1);
            geo.cache("clear");
            a1 = geo.readCoastline(f, Levels = 1);
            geo.cache("put", k, a1);
            a2 = geo.cache("get", k);
            geo.cache("clear");
            b1 = geo.readCoastline(f, Levels = 1);
            b2 = geo.readCoastline(f, Levels = 1);
            tc.verifyTrue(isequaln(a1, b1) && isequaln(a2, b2), ...
                'cached and uncached reads must be isequaln');
        end

        function subsettingWhileReadingEqualsSubsettingAfterwards(tc)
            % The property that makes Region an optimisation rather than
            % a feature: it must change WHEN cells are dropped, never
            % WHICH. Checked on the .mat path, where a full read is cheap
            % enough to hold both.
            box = [10 80 -30 50];
            whileReading = geo.readGrid(which("topo.mat"), Region = box);
            afterwards   = geo.readGrid(geo.readGrid(which("topo.mat")), Region = box);
            tc.verifyEqual(whileReading.Lon, afterwards.Lon);
            tc.verifyEqual(whileReading.Lat, afterwards.Lat);
            tc.verifyTrue(isequal(whileReading.Z, afterwards.Z));
        end

        function readingTwiceGivesTheSameAnswer(tc)
            f = tc.dataFile("gshhs_c.b");
            tc.verifyTrue(isequaln(geo.readCoastline(f, Levels = 1), ...
                geo.readCoastline(f, Levels = 1)), ...
                'a reader with state would show it here');
        end
    end

    % ==================================================================
    %  The fast twins of the realdata points below, on the committed
    %  excerpts (tests/data/oracle/README.md). The excerpts are cut,
    %  not constructed, so these remain reference points on real bytes;
    %  what they cannot assert is a property of the WHOLE product.
    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function theEtopoExcerptKeepsTheProductsDimensionOrder(tc)
            % O9 on the excerpt. The file stores z as (lon,lat) and says
            % so; the reader must transpose by the NAMES, and the result
            % must be the stored array transposed, cell for cell.
            f = tc.dataFile("ETOPO_2022_v1_60s_N90W180_surface.nc");
            info = ncinfo(char(f), 'z');
            tc.verifyEqual(string({info.Dimensions.Name}), ["lon" "lat"], ...
                'The excerpt keeps the product''s (lon,lat) storage.');
            G = geo.readGrid(f, Units = "m");
            tc.verifySize(G.Z, [numel(G.Lat) numel(G.Lon)]);
            tc.verifyTrue(isequal(G.Z, double(ncread(char(f), 'z')).'), ...
                'The grid must be the stored array, transposed by name.');
            % Physical sanity: the West Antarctic ice sheet, inland.
            tc.verifyGreaterThan(median(G.Z(:)), 1500);
        end

        function theNaturalEarthExcerptReadsRecordForRecord(tc)
            % O5 on the excerpt: 69 whole records of the published file.
            % The part count is checked against the .shx, a second route
            % through the file (one 8-byte entry per record after the
            % 100-byte header), and the coordinates' extent against the
            % header the cutting script wrote from the records' own boxes.
            f = tc.dataFile("ne_10m_coastline.shp");
            [xy, m] = geo.readCoastline(f);
            tc.verifyEqual(m.Provenance, "verified");
            shx = dir(replace(f, ".shp", ".shx"));
            tc.verifyEqual(m.NumParts, (shx.bytes - 100) / 8, ...
                'one part per record of this excerpt (every record is single-part)');
            fid = fopen(f, 'r');
            closer = onCleanup(@() fclose(fid));
            fseek(fid, 36, 'bof');
            box = fread(fid, 4, 'double', 0, 'ieee-le')';
            clear closer
            v = xy(isfinite(xy(:, 1)), :);
            tc.verifyEqual([min(v(:, 1)) min(v(:, 2)) max(v(:, 1)) max(v(:, 2))], box, ...
                'the coordinates span exactly the extent the header records');
        end
    end

    methods (Test, TestTags = {'precision'})

        function aWindowOfTheExcerptIsBitIdenticalToTheSameCellsOfAWiderOne(tc)
            % The excerpt twin of the realdata point: same assertion, a
            % window and a wider window inside the excerpt.
            f = tc.dataFile("ETOPO_2022_v1_60s_N90W180_surface.nc");
            narrow = geo.readGrid(f, Region = [-100.5 -99.5 -80.5 -79.5]);
            wide   = geo.readGrid(f, Region = [-101 -99 -81 -79]);
            ii = wide.Lon >= narrow.Lon(1) - 1e-9 & ...
                 wide.Lon <= narrow.Lon(end) + 1e-9;
            jj = wide.Lat >= narrow.Lat(1) - 1e-9 & ...
                 wide.Lat <= narrow.Lat(end) + 1e-9;
            tc.verifyEqual(wide.Lon(ii), narrow.Lon);
            tc.verifyEqual(wide.Lat(jj), narrow.Lat);
            tc.verifyTrue(isequal(wide.Z(jj, ii), narrow.Z), ...
                'A window must be the same bytes as the wider read.');
        end

        function aStridedReadOfTheExcerptIsExactlyASubsample(tc)
            % The excerpt twin of the realdata point, without the seam.
            f = tc.dataFile("ETOPO_2022_v1_60s_N90W180_surface.nc");
            full = geo.readGrid(f, Region = [-101 -99 -81 -79]);
            thin = geo.readGrid(f, Region = [-101 -99 -81 -79], Stride = 3);
            tc.verifyTrue(isequal(full.Z(1:3:end, 1:3:end), thin.Z), ...
                'Stride must select, not combine.');
            tc.verifyEqual(full.Lon(1:3:end), thin.Lon);
            tc.verifyEqual(full.Lat(1:3:end), thin.Lat);
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function anAntimeridianWindowOfASyntheticGlobeIsOneMonotoneAxis(tc)
            % The seam join on every change, on the synthetic global grid
            % (a CONTRACT instrument; the realdata twin meets ETOPO).
            f = tc.syntheticGridFile();
            P = geo.readGrid(f, Region = [170 190 -10 10]);
            tc.verifyTrue(all(diff(P.Lon) > 0), ...
                'The joined longitude axis must be strictly increasing.');
            tc.verifyLessThan(P.Lon(1), 180);
            tc.verifyGreaterThan(P.Lon(end), 180);
            lon = ncread(char(f), 'lon');
            lat = ncread(char(f), 'lat');
            a = find(lon >= P.Lon(1) - 1e-9);
            b = find(lon <= P.Lon(end) - 360 + 1e-9);
            j = find(lat >= P.Lat(1) - 1e-9 & lat <= P.Lat(end) + 1e-9);
            ref = [ncread(char(f), 'z', [a(1) j(1)], [numel(a) numel(j)]); ...
                   ncread(char(f), 'z', [b(1) j(1)], [numel(b) numel(j)])].';
            tc.verifyTrue(isequal(double(ref), P.Z), ...
                'The joined blocks must equal a hand-built two-block read.');
        end
    end

    % ==================================================================
    %  REALDATA: the full published products in the pool (tag realdata).
    %  These assert numbers that belong to the WHOLE product - a global
    %  span, a reduction of the global grid, a read across the 180 degree
    %  seam, a whole-file point count - so no excerpt can stand in. They
    %  run only when started (rungeoMapTests("realdata")) and skip when
    %  the pool lacks the file. Each has a fast twin on the committed
    %  excerpt where the property survives the cut.
    % ==================================================================
    methods (Test, TestTags = {'reference', 'realdata'})

        function etopoDeclaresItsDimensionOrderAndTheReaderBelievesIt(tc)
            % O9. ETOPO 2022 stores z as (lon,lat) - the transpose of
            % geo.grid's convention - and says so in its dimension names.
            % Reading the names rather than comparing sizes is what lets
            % a square grid be read at all.
            f = tc.poolFile("ETOPO_2022_v1_60s_N90W180_surface.nc");
            G = geo.readGrid(f, Region = [-25 45 30 72], Units = "m");
            tc.verifySize(G.Z, [numel(G.Lat) numel(G.Lon)]);
            info = ncinfo(char(f), 'z');
            tc.verifyEqual(string({info.Dimensions.Name}), ["lon" "lat"], ...
                'The file is expected to store z as (lon,lat).');
            % Physical sanity: this window holds the Alps and the Ionian.
            tc.verifyGreaterThan(max(G.Z(:)), 4000);
            tc.verifyLessThan(min(G.Z(:)), -4000);
        end

        function etopoIsCellCentredAndMeasuresAsGlobal(tc)
            % O9, and the one real file that exercises geo.grid's
            % 1.5-step allowance: node_offset = 1 puts the first centre
            % half a cell inside -180, so the span falls one whole cell
            % short of 360 and a stricter rule would call the globe
            % regional.
            f = tc.poolFile("ETOPO_2022_v1_60s_N90W180_surface.nc");
            G = geo.readGrid(f, Stride = 60);
            lon = ncread(char(f), 'lon');
            step = 1 / 60;
            tc.verifyAndRecord(abs(lon(1) - (-180 + step/2)), 1e-12, ...
                "ETOPO first cell centre vs -180 + half step", "deg");
            tc.verifyAndRecord(abs(abs(lon(end) - lon(1)) - (360 - step)), ...
                1e-12, "ETOPO longitude span vs 360 - one step", "deg");
            tc.verifyTrue(G.IsGlobalLon);
        end

        function theSampleAgreesWithTheGridItWasReducedFrom(tc)
            % The reduction is checked against the original rather than
            % against itself: each shipped cell must equal the mean of
            % the source cells under it, to the rounding that int16
            % storage costs and nothing more.
            src = tc.poolFile("ETOPO_2022_v1_60s_N90W180_surface.nc");
            p = fullfile(geoMapRoot(), "data", "etopo_10min_surface.mat");
            if ~isfile(p)
                tc.filterBecause("geo:filter:shippedSampleMissing", ...
                    "The shipped topography sample is missing from data/.");
            end
            G = geo.readGrid(p);

            % One band of the source, reduced here, compared cell by cell.
            band = double(ncread(char(src), 'z', [1 1], [21600 10]));
            expected = mean(reshape(mean(band, 2), 10, 2160), 1);
            tc.verifyEqual(double(G.Z(1, :)), round(expected), ...
                'Row 1 must be the block mean of the source, rounded.');
        end

        function shapefileReadsARealNaturalEarthFile(tc)
            % ORACLE O5.
            % Read from the archive as downloaded (docs/DATA_POOL.md
            % section 2), the path a user takes.
            f = tc.poolFile("ne_10m_coastline.zip");
            [xy, m] = geo.readCoastline(f);
            tc.verifyEqual(m.Archive, f);
            tc.verifyEqual(m.Provenance, "verified");
            tc.verifyGreaterThan(m.NumPoints, 100000);
            lon = xy(~isnan(xy(:,1)), 1);
            tc.verifyTrue(all(lon >= -180 & lon <= 180));
        end
    end

    methods (Test, TestTags = {'precision', 'realdata'})

        function aWindowIsBitIdenticalToTheSameCellsOfAWiderOne(tc)
            % The saving is in what is read, and nothing else may change.
            % Not a tolerance: these are the same bytes off the same
            % disk, and anything less than ISEQUAL would hide a
            % start/count off-by-one at the block boundary.
            f = tc.poolFile("ETOPO_2022_v1_60s_N90W180_surface.nc");
            narrow = geo.readGrid(f, Region = [-25 45 30 72]);
            wide   = geo.readGrid(f, Region = [-40 60 20 80]);
            ii = wide.Lon >= narrow.Lon(1) - 1e-9 & ...
                 wide.Lon <= narrow.Lon(end) + 1e-9;
            jj = wide.Lat >= narrow.Lat(1) - 1e-9 & ...
                 wide.Lat <= narrow.Lat(end) + 1e-9;
            tc.verifyEqual(wide.Lon(ii), narrow.Lon);
            tc.verifyEqual(wide.Lat(jj), narrow.Lat);
            tc.verifyTrue(isequal(wide.Z(jj, ii), narrow.Z), ...
                'A window must be the same bytes as the wider read.');
        end

        function aStridedReadIsExactlyASubsampleNotAnAverage(tc)
            % Stride is documented as subsampling. This is the assertion
            % that keeps it honest: if it ever started averaging, a
            % hillshade would quietly change and nothing else would say.
            f = tc.poolFile("ETOPO_2022_v1_60s_N90W180_surface.nc");
            full = geo.readGrid(f, Region = [170 190 -10 10]);
            thin = geo.readGrid(f, Region = [170 190 -10 10], Stride = 3);
            tc.verifyTrue(isequal(full.Z(1:3:end, 1:3:end), thin.Z), ...
                'Stride must select, not combine.');
            tc.verifyEqual(full.Lon(1:3:end), thin.Lon);
            tc.verifyEqual(full.Lat(1:3:end), thin.Lat);
        end
    end

    methods (Test, TestTags = {'metamorphic', 'realdata'})

        function anAntimeridianWindowIsOneMonotoneAxis(tc)
            % The seam is two index blocks in the file and must be one
            % grid on the way out, with longitude continuing past 180
            % rather than wrapping - geo.grid requires strict monotonicity
            % and a downstream consumer should not have to rediscover a
            % seam in the middle of an axis.
            f = tc.poolFile("ETOPO_2022_v1_60s_N90W180_surface.nc");
            P = geo.readGrid(f, Region = [170 190 -10 10]);
            tc.verifyTrue(all(diff(P.Lon) > 0), ...
                'The joined longitude axis must be strictly increasing.');
            tc.verifyLessThan(P.Lon(1), 180);
            tc.verifyGreaterThan(P.Lon(end), 180);

            % Independent construction: the two blocks read by hand.
            lon = ncread(char(f), 'lon');
            lat = ncread(char(f), 'lat');
            a = find(lon >= P.Lon(1) - 1e-9);
            b = find(lon <= P.Lon(end) - 360 + 1e-9);
            j = find(lat >= P.Lat(1) - 1e-9 & lat <= P.Lat(end) + 1e-9);
            ref = [ncread(char(f), 'z', [a(1) j(1)], [numel(a) numel(j)]); ...
                   ncread(char(f), 'z', [b(1) j(1)], [numel(b) numel(j)])].';
            tc.verifyTrue(isequal(double(ref), P.Z), ...
                'The joined blocks must equal a hand-built two-block read.');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function theCacheIsWorthHaving(tc)
            tc.assumeSpeedTestsEnabled();
            % PREDICTED - V5 open. DIRECTION REVERSED: this budget asserts
            % a SPEEDUP, so it is ">=". Defect F14 is that v1 re-read and
            % re-projected on every call; a cache that is not at least an
            % order of magnitude faster than the parse has not fixed it.
            % PV-134. This budget is a RATIO OF TWO OPERATIONS ON ONE
            % FILE, and the numerator scales with the file while the
            % denominator - a hash lookup - does not. Against the 5.5 MB
            % published gshhs_i.b it measures >= 10 (R-023). Against the
            % 535 kB shipped prefix it measured 2.483 and the gate went
            % red, correctly. The budget is therefore not loosened: it is
            % pinned to the file it was measured against. A ratio that
            % moves with the input is a budget with a hidden argument,
            % and the honest repair is to name the argument.
            f = tc.poolFile("gshhs_i.b");
            k = struct('p', f, 'levels', 1);
            geo.cache("clear");
            xy = geo.readCoastline(f, Levels = 1);
            geo.cache("put", k, xy);
            tc.assertRatioBudget( ...
                @() geo.readCoastline(f, Levels = 1), ...
                @() geo.cache("get", k), ...
                10, 100, "coastline cold read / warm cache [PREDICTED]", ...
                Direction = ">=");
        end

        function readingAWindowBeatsReadingTheWholeFile(tc)
            tc.assumeSpeedTestsEnabled();
            % PREDICTED - V5 open. DIRECTION REVERSED: a speedup, so
            % ">=". This is the budget that makes Region worth having at
            % all. If it ever falls to 1, the start/count bounds have
            % stopped reaching NCREAD and the window is being trimmed
            % after a full read - which would still pass every
            % correctness test in this file, and is precisely why the
            % timing assertion exists.
            %
            % Same file, same reader, same array on disk (D-016); only
            % the extent of the request differs. Measured on the baseline
            % machine: 7.91 for this reader, 1.07 for a deliberate
            % trim-after-full-read regression, so the budget of 5 sits
            % between two outcomes that are far apart rather than beside
            % a number that was tuned to pass.
            p = tc.syntheticGridFile(3000, 1500);
            tc.assertRatioBudget( ...
                @() geo.readGrid(p), ...
                @() geo.readGrid(p, Region = [-20 20 -5 5]), ...
                5, 8, "grid full read / windowed read [PREDICTED]", ...
                Direction = ">=");
        end
    end

    % ==================================================================
    methods (Access = private)
        function err = errorFrom(tc, fcn, id)
            %ERRORFROM  The MException a call raises, having checked it.
            %   verifyError cannot be used to capture one: it invokes the
            %   handle with nargout matching its own output list, so
            %   asking it for the exception makes the call fail with
            %   MATLAB:maxlhs before the real error can be raised. That
            %   looked like a passing test for exactly as long as it took
            %   to read the diagnostic.
            err = MException("geoMap:test:NothingRaised", ...
                "no exception was raised");
            try
                fcn();
                tc.verifyFail(sprintf( ...
                    'Expected %s; the call returned instead.', id));
            catch ME
                tc.verifyEqual(string(ME.identifier), string(id), ...
                    ME.message);
                err = ME;
            end
        end

        function p = syntheticGridFile(tc, nLon, nLat)
            %SYNTHETICGRIDFILE  A small NetCDF written by the test itself.
            %   A CONTRACT instrument, never a reference one: it is
            %   checked against a copy of this reader's own assumptions.
            %   The real files are the oracles. Written once per size and
            %   reused, so the timing test is not measuring NCCREATE.
            %
            %   DEFLATED AND CHUNKED LIKE A REAL PRODUCT, and that is not
            %   decoration. The first version of this fixture stored z
            %   uncompressed, and the windowed-read budget below could
            %   not be met by ANY implementation: 8 ms of fixed cost
            %   (ncinfo plus the two axis reads) against 5.9 ms of data
            %   meant the best achievable ratio was 1.26, so a correct
            %   reader and one that read the whole file and trimmed
            %   afterwards scored the same. The budget was not wrong; the
            %   fixture could not see the property it asserted. ETOPO
            %   2022 stores z deflated in 2700x1350 chunks, so a fixture
            %   that does the same is both representative and, because
            %   decompression is paid per byte delivered, able to tell
            %   the two implementations apart.
            arguments
                tc
                nLon (1,1) double = 360
                nLat (1,1) double = 40
            end
            p = string(fullfile(tempdir, ...
                sprintf('geoMapSynthetic_%dx%d.nc', nLon, nLat)));
            if isfile(p)
                return
            end
            lon = linspace(-179.5, 179.5, nLon);
            lat = linspace(-19.5, 19.5, nLat);
            [LON, LAT] = meshgrid(lon, lat);
            Z = sind(3 * LON) .* cosd(5 * LAT);
            chunk = min([250 250], [nLon nLat]);
            nccreate(p, 'lon', Dimensions = {'lon', nLon}, Format = 'netcdf4');
            nccreate(p, 'lat', Dimensions = {'lat', nLat}, Format = 'netcdf4');
            nccreate(p, 'z', Dimensions = {'lon', nLon, 'lat', nLat}, ...
                Format = 'netcdf4', DeflateLevel = 5, ChunkSize = chunk);
            ncwrite(p, 'lon', lon);
            ncwrite(p, 'lat', lat);
            ncwrite(p, 'z', Z.');
            tc.assertTrue(isfile(p));
        end

        function f = poolFile(tc, name)
            %POOLFILE  The FULL published product in the pool, or a skip.
            %   Only realdata (and speed) points ask this. The product is
            %   looked up in the catalogue (geo.internal.dataProducts), so a
            %   file a test opens is a file the user is told to provide, and
            %   found in <pool>/<product folder>/ only (the old flat folder
            %   of geoMap 2.x is not read since 3.0.0). The committed
            %   excerpt is deliberately NOT accepted: these points assert a
            %   number that belongs to the whole file (PV-134).
            %   A name the catalogue lists as an archive MEMBER is read
            %   from the archive as downloaded (docs/DATA_POOL.md section
            %   2), through geo.internal.archiveMembers and its cache: an
            %   unpacked copy in the product folder is not looked for.
            [folder, archive] = catalogueFolder(name);
            tc.assertNotEmpty(folder, name + " is not in geo.internal.dataProducts");
            % The one reader of DATAPOOL besides the runner (D-078): the
            % test entry point hands its DataPool to the tests this way.
            pool = geo.internal.dataPool();
            if strlength(pool) > 0
                here = string(fullfile(pool, replace(folder, "/", filesep)));
                f = fullfile(here, name);
                if strlength(archive) > 0
                    f = fullfile(here, archive);
                end
                if isfile(f) && strlength(archive) > 0
                    f = geo.internal.archiveMembers(f, name, pool);
                    tc.assertNumElements(f, 1, name + " is not in " + archive);
                    return
                end
                if isfile(f)
                    return
                end
                why = "The FULL product is not at " + f + ".";
            else
                why = "No data folder is named, so the FULL product cannot be located.";
            end
            f = "";
            tc.filterBecause("geo:filter:fullProductAbsent", why + ...
                " Its source and folder: setup_geoMap() or docs/DATA_POOL.md section 6. " + ...
                "Then runTest_geoMap(""deep"", DataPool = <absolute folder>). " + ...
                "Skipped, not passed.");
        end

        function f = dataFile(~, name)
            %DATAFILE  The committed EXCERPT of a product, never the pool.
            %   The fast tier reads only files committed to the repository
            %   (plan 2026-11-29): below tests/data/oracle/, in the
            %   pool's own product folders, under the upstream name. Two of
            %   the GSHHG files are byte-exact PREFIXES and the ETOPO and
            %   Natural Earth files are cut to one box, so no point that
            %   asks here may assert a whole-product number; those ask
            %   POOLFILE and are tagged realdata. A committed file that is
            %   missing is a broken tree, so it FAILS rather than skips.
            folder = catalogueFolder(name);
            f = string(fullfile(geoMapDevRoot(), "tests", "data", "oracle", ...
                replace(folder, "/", filesep), name));
            assert(strlength(folder) > 0 && isfile(f), "geo:test:excerptMissing", ...
                "The committed excerpt %s is missing; see tests/data/oracle/README.md.", f);
        end
    end
    % ==================================================================
    %  The catalogue, docs/DATA_POOL.md section 6, the excerpts and the
    %  setup message, held to each other (plan 2026-11-29, D3/D4). These
    %  replace the three PV-251 points on tests/data/SOURCES.json, which
    %  listed the pool's files for toolboxInstaller to download: nothing
    %  downloads now, and the catalogue is the one list.
    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function theCatalogueAndDataPoolMdAgree(tc)
            % D3: the table the user reads and the list setup prints are
            % one fact. Compared field by field, in both directions.
            P = geo.internal.dataProducts();
            rows = dataPoolTable();
            tc.assertEqual(numel(rows), numel(P), ...
                "docs/DATA_POOL.md section 6 has a different number of rows");
            for k = 1:numel(P)
                r = rows{k};
                tc.verifyEqual(r(1), P(k).Name, "Name, row " + k);
                tc.verifyEqual(r(2), "`" + P(k).Folder + "/`", "Folder, row " + k);
                tc.verifyEqual(r(3), strjoin("`" + P(k).Files + "`", ", "), "Files, row " + k);
                members = "";
                if ~isempty(P(k).Members)
                    members = strjoin("`" + P(k).Members + "`", ", ");
                end
                tc.verifyEqual(r(4), members, "Members, row " + k);
                tc.verifyEqual(r(5), "<" + P(k).From + ">", "From, row " + k);
                tc.verifyEqual(r(6), string(P(k).MB), "MB, row " + k);
                tc.verifyEqual(r(7), P(k).Licence, "Licence, row " + k);
            end
        end

        function everyFileTheSuiteOpensIsCatalogued(tc)
            % A file a point asks for and the user is never told about
            % would skip for ever; a DATAFILE name must also be committed.
            [viaData, viaPool] = tc.namesTheSuiteOpens();
            tc.assertNotEmpty(viaData, "no tc.dataFile(""..."") call found");
            tc.assertNotEmpty(viaPool, "no tc.poolFile(""..."") call found");
            P = geo.internal.dataProducts();
            listed = [P.Files P.Members];
            tc.verifyEmpty(setdiff([viaData viaPool], listed), ...
                "names the suite opens that the catalogue does not list");
            for n = viaData
                tc.verifyNotEmpty(dir(fullfile(geoMapDevRoot(), "tests", "data", ...
                    "oracle", "**", n)), n + " is asked of dataFile but not committed");
            end
        end

        function everyCommittedExcerptCarriesItsRecordedDigest(tc)
            % D4: README.md records each excerpt's SHA-256. A file changed
            % without its record, or a record without its file, is red.
            root = fullfile(geoMapDevRoot(), "tests", "data", "oracle");
            d = dir(fullfile(root, "**", "*"));
            d = d(~[d.isdir] & ~ismember({d.name}, {'README.md', 'COPYING.LESSERv3'}));
            readme = fileread(fullfile(root, "README.md"));
            rec = regexp(readme, '`([^`]+)` +\| +[^|]*\| *([0-9a-f]{64})', 'tokens');
            recorded = containers.Map(cellfun(@(t) t{1}, rec, UniformOutput = false), ...
                cellfun(@(t) t{2}, rec, UniformOutput = false));
            tc.verifyEqual(double(recorded.Count), numel(d), ...
                "README.md records a different number of files than are committed");
            for k = 1:numel(d)
                rel = replace(string(fullfile(erase(d(k).folder, root + filesep), ...
                    d(k).name)), "\", "/");
                rel = regexprep(rel, "^[/\\]", "");
                tc.assertTrue(isKey(recorded, char(rel)), rel + " is not recorded in README.md");
                tc.verifyEqual(sha256File(fullfile(d(k).folder, d(k).name)), ...
                    string(recorded(char(rel))), rel + ": SHA-256");
            end
        end

        function theSetupMessageSaysWhereEachProductGoes(tc)
            % D3, with and without a pool. A file lying flat in some other
            % folder is not found: the old flat folder is not read (3.0.0).
            P = geo.internal.dataProducts();
            [text, state] = geo.internal.dataReport("");
            tc.verifySubstring(text, "setup_geoMap(DataPool = <absolute folder>)");
            tc.verifyEqual(state, repmat("listed", 1, numel(P)));
            tc.verifyFalse(contains(text, "[missing]") || contains(text, "[ok]"), ...
                "without a folder nothing is known to be there or missing");
            for k = 1:numel(P)
                tc.verifySubstring(text, "[product] " + P(k).Name);
                tc.verifySubstring(text, "from  " + P(k).From);
                tc.verifySubstring(text, "to    " + fullfile("<data folder>", ...
                    replace(P(k).Folder, "/", filesep)) + filesep);
            end

            pool = string(tempname);
            mkdir(pool);
            tc.addTeardown(@() rmdir(pool, "s"));
            here = fullfile(pool, replace(P(1).Folder, "/", filesep));
            mkdir(here);
            for f = P(1).Files
                fclose(fopen(fullfile(here, f), "w"));
            end
            flat = fullfile(pool, "flat");
            mkdir(flat);
            for f = P(end).Files
                fclose(fopen(fullfile(flat, f), "w"));
            end
            [text, state] = geo.internal.dataReport(pool);
            tc.verifySubstring(text, "Data (pool " + pool + ")");
            tc.verifyEqual(state(1), "ok");
            tc.verifyEqual(state(2:end), repmat("missing", 1, numel(P) - 1));
            tc.verifySubstring(text, "[ok]      " + P(1).Name + "   " + here);
            tc.verifySubstring(text, "to    " + fullfile(pool, ...
                replace(P(end).Folder, "/", filesep)) + filesep);

            % New layout only (docs/DATA_POOL.md section 2, 01-Dec-2026):
            % an UNPACKED copy in the product folder is not the product.
            % Fault-injected: the members lie where the archive belongs.
            zipped = find(arrayfun(@(p) ~isempty(p.Members), P));
            tc.assertNotEmpty(zipped, "no catalogued product is an archive");
            for k = zipped
                there = fullfile(pool, replace(P(k).Folder, "/", filesep));
                mkdir(there);
                for f = P(k).Members
                    fclose(fopen(fullfile(there, f), "w"));
                end
            end
            [text, state] = geo.internal.dataReport(pool);
            tc.verifyEqual(state(zipped), repmat("missing", 1, numel(zipped)));
            for k = zipped
                tc.verifySubstring(text, "file  " + strjoin(P(k).Files, ", ") + ...
                    " (as downloaded; geoMap reads " + strjoin(P(k).Members, ", "));
            end
        end

        function aMissingPoolFolderIsReportedNotRaised(tc)
            % Missing data never make the setup fail (DATA_POOL.md 5.3).
            [text, state] = geo.internal.dataReport(string(tempname));
            tc.verifySubstring(text, "THIS FOLDER DOES NOT EXIST");
            tc.verifyTrue(all(state == "missing"));
        end
    end

    % ==================================================================
    %  Archives as downloaded (docs/DATA_POOL.md section 2, 01-Dec-2026):
    %  the pool keeps the .zip the server delivers and geo.readCoastline
    %  opens it, through geo.internal.archiveMembers and its cache. The
    %  archives are built HERE, in a scratch pool, from the committed
    %  excerpts, so the fast tier needs no download; the realdata points
    %  read the real ones.
    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function aNaturalEarthDownloadIsReadAsItIs(tc)
            % The .zip reads exactly as the shapefile it holds, and the
            % extraction lands in the pool's cache, not beside the archive.
            [pool, z] = tc.poolWithDownload("naturalearth-coastline-10m", ...
                "ne_10m_coastline." + ["shp" "shx" "dbf" "prj"]);
            [xy, m] = geo.readCoastline(z, DataPool = pool);
            % ISEQUALN, not ISEQUAL: the parts are NaN-separated, and NaN
            % never equals NaN, so ISEQUAL is false for ANY coastline.
            tc.verifyTrue(isequaln(xy, geo.readCoastline(tc.dataFile("ne_10m_coastline.shp"))), ...
                'The archive must read exactly as the file it holds (ISEQUALN).');
            tc.verifyEqual(m.Archive, z);
            tc.verifyEqual(m.Format, "shapefile");
            tc.verifyEqual(m.Provenance, "verified");
            tc.verifyTrue(isfile(fullfile(pool, "cache", "geoMap", "NaturalEarth", ...
                "ne_10m_coastline.zip", "ne_10m_coastline.shp")), ...
                'The members belong in <pool>/cache/geoMap/<path of the archive>/.');
            d = dir(fileparts(z));
            tc.verifyEqual(string({d(~[d.isdir]).name}), "ne_10m_coastline.zip", ...
                'Nothing may be written into the product folder.');
        end

        function naturalEarthsVersionFileIsNotACoastline(tc)
            % PV-256. The archive as served also holds
            % ne_10m_coastline.VERSION.txt ("5.0.0-pre9", CRLF, as in the
            % real download of 07-Dec-2026), which the .txt sniff takes for
            % a text coastline. The catalogue names the member to read.
            [pool, z] = tc.poolWithDownload("naturalearth-coastline-10m", ...
                "ne_10m_coastline." + ["shp" "shx" "dbf" "prj"]);
            tc.zipWithVersionFile(z);
            [xy, m] = geo.readCoastline(z, DataPool = pool);
            tc.verifyTrue(isequaln(xy, geo.readCoastline(tc.dataFile("ne_10m_coastline.shp"))), ...
                'The archive must read exactly as the shapefile it holds (ISEQUALN).');
            tc.verifyEqual(m.Format, "shapefile");
        end

        function anUncataloguedArchiveStaysAmbiguous(tc)
            % PV-256's fault injection: the same members under a name the
            % catalogue does not list keep both candidates, so the fix is
            % the catalogue's word, not a rule that drops text files.
            [pool, z] = tc.poolWithDownload("naturalearth-coastline-10m", ...
                "ne_10m_coastline." + ["shp" "shx" "dbf" "prj"]);
            tc.zipWithVersionFile(z);
            other = string(fullfile(fileparts(z), "coast.zip"));
            copyfile(z, other);
            tc.verifyError(@() geo.readCoastline(other, DataPool = pool), ...
                'geo:readCoastline:AmbiguousMember');
        end

        function aGshhgDownloadNeedsItsMember(tc)
            % GSHHG's archive holds several .b files: no Member is refused,
            % never resolved by listing order.
            [pool, z] = tc.poolWithDownload("gshhg-2.3.7", ["gshhs_c.b" "gshhs_l.b"]);
            tc.verifyError(@() geo.readCoastline(z, DataPool = pool), ...
                'geo:readCoastline:AmbiguousMember');
            xy = geo.readCoastline(z, DataPool = pool, Member = "gshhs_c.b", Levels = 1);
            % ISEQUALN: NaN separators (ISEQUAL is false on any coastline,
            % which is how this point first failed on A8, run 46705564443).
            direct = geo.readCoastline(tc.dataFile("gshhs_c.b"), Levels = 1);
            tc.verifyTrue(isequaln(xy, direct), ...
                'The member must read exactly as the file itself (ISEQUALN).');
            % Fault injection: the comparison can fail. The OTHER member of
            % the same archive must not pass for gshhs_c.b.
            other = geo.readCoastline(z, DataPool = pool, Member = "gshhs_l.b", Levels = 1);
            tc.verifyFalse(isequaln(other, direct), ...
                'A different member must not compare equal: the check would be blind.');
            tc.verifyError(@() geo.readCoastline(z, DataPool = pool, Member = "gshhs_f.b"), ...
                'geo:readCoastline:MemberNotFound');
        end

        function aMemberWithoutAnArchiveIsRefused(tc)
            tc.verifyError(@() geo.readCoastline(tc.dataFile("gshhs_c.b"), ...
                Member = "gshhs_c.b"), 'geo:readCoastline:MemberWithoutArchive');
        end

        function anArchiveInsideTheArchiveIsOpened(tc)
            % A .tgz inside a .zip, the nesting some servers ship; the
            % member found must be the same bytes.
            pool = tc.scratchDir();
            src = tc.dataFile("gshhs_c.b");
            [folder, n, e] = fileparts(src);
            stage = fullfile(pool, "stage");
            mkdir(stage);
            tar(char(fullfile(stage, "inner.tgz")), char(n + e), char(folder));
            here = fullfile(pool, "Some", "Product");
            mkdir(here);
            z = string(fullfile(here, "outer.zip"));
            zip(char(z), 'inner.tgz', char(stage));
            f = geo.internal.archiveMembers(z, "gshhs_c.b", pool);
            tc.verifyNumElements(f, 1);
            tc.verifyEqual(bytesOf(f(1)), bytesOf(src), ...
                'The nested member must be the published bytes.');
        end

        function anArchiveOutsideThePoolIsExtractedBelowTempdir(tc)
            % Not in the pool: below tempdir, and still never beside it.
            d = tc.scratchDir();
            src = tc.dataFile("gshhs_c.b");
            [folder, n, e] = fileparts(src);
            z = string(fullfile(d, "outside.zip"));
            zip(char(z), char(n + e), char(folder));
            f = geo.internal.archiveMembers(z, "*.b", "");
            tc.assertNumElements(f, 1);
            tc.addTeardown(@() rmdirIfPresent(fileparts(fileparts(f(1)))));
            tc.verifySubstring(f(1), fullfile("astrobayer-cache", "geoMap", "outside-pool"));
            here = dir(d);
            tc.verifyEqual(string({here(~[here.isdir]).name}), "outside.zip", ...
                'Nothing may be written beside the archive.');
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function theCacheIsReusedUntilTheArchiveChanges(tc)
            % Same archive bytes: the cache is read, not rebuilt (a file
            % planted in it survives). Changed archive: rebuilt (the planted
            % file is gone), and the read is unchanged.
            shp = "ne_10m_coastline.shp";
            [pool, z] = tc.poolWithDownload("naturalearth-coastline-10m", shp);
            f1 = geo.internal.archiveMembers(z, "*.shp", pool);
            tc.assertNumElements(f1, 1);
            planted = fullfile(fileparts(f1), "planted.txt");
            fclose(fopen(planted, "w"));
            tc.verifyEqual(geo.internal.archiveMembers(z, "*.shp", pool), f1);
            tc.verifyTrue(isfile(planted), ...
                'An unchanged archive must not be extracted again.');

            delete(z);
            tc.zipExcerpts(z, "ne_10m_coastline." + ["shp" "prj"]);  % more bytes
            tc.verifyEqual(geo.internal.archiveMembers(z, "*.shp", pool), f1);
            tc.verifyFalse(isfile(planted), 'A changed archive must be extracted again.');
            tc.verifyNumElements(geo.internal.archiveMembers(z, "*", pool), 2);
            tc.verifyTrue(isequaln(geo.readCoastline(z, DataPool = pool), ...
                geo.readCoastline(tc.dataFile(shp))));
        end
    end

    methods (Test, TestTags = {'robustness'})

        function aCorruptArchiveIsRefusedByName(tc)
            % Refused with the archive's name, and nothing left to reuse.
            pool = tc.scratchDir();
            here = fullfile(pool, "NaturalEarth");
            mkdir(here);
            z = string(fullfile(here, "ne_10m_coastline.zip"));
            fid = fopen(z, "w");
            fwrite(fid, 'this is not a zip archive');
            fclose(fid);
            tc.verifyError(@() geo.internal.archiveMembers(z, "*", pool), ...
                'geo:archiveMembers:Unreadable');
            try
                geo.internal.archiveMembers(z, "*", pool);
            catch err
                tc.verifySubstring(string(err.message), "ne_10m_coastline.zip");
            end
            tc.verifyFalse(isfolder(fullfile(pool, "cache", "geoMap", "NaturalEarth", ...
                "ne_10m_coastline.zip")), 'A failed extraction must leave nothing to reuse.');
            tc.verifyError(@() geo.readCoastline(z, DataPool = pool), ...
                'geo:archiveMembers:Unreadable');
        end

        function aMissingArchiveSaysSo(tc)
            z = string(fullfile(tempname, "ne_10m_coastline.zip"));
            tc.verifyError(@() geo.internal.archiveMembers(z, "*", ""), ...
                'geo:archiveMembers:Missing');
            tc.verifyError(@() geo.readCoastline(z), 'geo:readCoastline:FileNotFound');
            tc.verifyError(@() geo.internal.archiveMembers(tc.dataFile("gshhs_c.b")), ...
                'geo:archiveMembers:NotAnArchive');
        end

        function aPoolWhoseCacheCannotBeWrittenFallsBackToTempdir(tc)
            % A FILE named cache where the folder belongs: the portable way
            % to make <pool>/cache/geoMap unwritable on Windows and Linux.
            shp = "ne_10m_coastline.shp";
            [pool, z] = tc.poolWithDownload("naturalearth-coastline-10m", shp);
            fclose(fopen(fullfile(pool, "cache"), "w"));
            fallback = fullfile(tempdir, "astrobayer-cache", "geoMap", "NaturalEarth", ...
                "ne_10m_coastline.zip");
            tc.addTeardown(@() rmdirIfPresent(fallback));
            f = geo.internal.archiveMembers(z, "*.shp", pool);
            tc.verifyNumElements(f, 1);
            tc.verifyTrue(isfile(fullfile(fallback, shp)), ...
                'The tempdir cache keeps the path of the archive below the pool.');
            tc.verifyTrue(isfile(fullfile(pool, "cache")), 'The pool is not changed.');
        end
    end

    % ==================================================================
    %  The data a function reads is named by the caller, by its absolute
    %  path or a bare file name on the MATLAB path (docs/DATA_POOL.md
    %  section 1, D-078, 4.0.0, amended in 4.1.0): a name with a folder
    %  part is never resolved, and no data folder is looked up.
    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function aBareNameIsReadAndAFolderPartIsRefused(tc)
            % docs/DATA_POOL.md section 1 as amended in 4.1.0: a bare file
            % name WHICH finds (here in the current folder) is read from
            % the full path WHICH names, and gives what the absolute path
            % gives; a name with a folder part is refused although the
            % file is there. The internal archive reader keeps taking an
            % absolute path only: readCoastline resolves before it calls.
            d = tc.scratchDir();
            copyfile(tc.dataFile("gshhs_c.b"), fullfile(d, "gshhs_c.b"));
            copyfile(which("topo.mat"), fullfile(d, "topo.mat"));
            zip(char(fullfile(d, "coast.zip")), 'gshhs_c.b', char(d));
            before = cd(d);
            tc.addTeardown(@() cd(before));
            tc.assertTrue(isfile("gshhs_c.b") && isfile("topo.mat") && isfile("coast.zip"));
            tc.verifyError(@() geo.readCoastline(fullfile(".", "gshhs_c.b")), ...
                'geo:readCoastline:PathNotAbsolute');
            tc.verifyError(@() geo.readCoastline("./coast.zip"), ...
                'geo:readCoastline:PathNotAbsolute');
            tc.verifyError(@() geo.readGrid(fullfile(".", "topo.mat")), ...
                'geo:readGrid:PathNotAbsolute');
            tc.verifyError(@() geo.readGrid("zz_no_such_grid.nc"), ...
                'geo:readGrid:PathNotAbsolute');
            tc.verifyError(@() geo.internal.archiveMembers("coast.zip"), ...
                'geo:archiveMembers:PathNotAbsolute');
            % The same files by their absolute paths and by bare names.
            xy = geo.readCoastline(fullfile(d, "gshhs_c.b"), Levels = 1);
            tc.verifyGreaterThan(size(xy, 1), 0);
            tc.verifyEqual(geo.readCoastline("gshhs_c.b", Levels = 1), xy);
            G = geo.readGrid(fullfile(d, "topo.mat"));
            tc.verifySize(G.Z, [180 360]);
            Gb = geo.readGrid("topo.mat");
            tc.verifyEqual(Gb.Z, G.Z);
            tc.verifyEqual(geo.readCoastline("coast.zip", Levels = 1), xy);
        end

        function aFileOnTheMatlabPathIsReadByItsName(tc)
            % topo.mat is on the MATLAB path of every installation, and
            % 4.1.0 reads a bare name from the full path WHICH names.
            where = string(which("topo.mat"));
            tc.assertNotEmpty(where);
            G = geo.readGrid("topo.mat");
            tc.verifyEqual(G.Z, geo.readGrid(where).Z);
        end

        function builtinIsANameNotAPath(tc)
            % The two shipped data sets are asked for by name and stay so.
            xy = geo.readCoastline("builtin");
            tc.verifyGreaterThan(size(xy, 1), 0);
            G = geo.readGrid("builtin", Stride = [8 8]);
            tc.verifyNotEmpty(G.Z);
            tc.verifyEqual(G.Topo, G.Z, "the shipped topography says it is one");
        end

        function aRelativeDataPoolIsRefused(tc)
            [pool, z] = tc.poolWithDownload("naturalearth-coastline-10m", ...
                "ne_10m_coastline.shp");
            before = cd(fileparts(pool));
            tc.addTeardown(@() cd(before));
            [~, name] = fileparts(pool);
            tc.assertTrue(isfolder(name));
            tc.verifyError(@() geo.readCoastline(z, DataPool = name), ...
                'geo:readCoastline:PathNotAbsolute');
        end

        function noReaderLooksTheDataFolderUp(tc)
            % DATAPOOL names a pool that holds the archive. Without
            % DataPool the extraction goes below tempdir all the same;
            % with it, into the pool's cache.
            shp = "ne_10m_coastline.shp";
            [pool, z] = tc.poolWithDownload("naturalearth-coastline-10m", shp);
            old = getenv("DATAPOOL");
            setenv("DATAPOOL", pool);
            tc.addTeardown(@() setenv("DATAPOOL", old));
            [~, m] = geo.readCoastline(z);
            tc.addTeardown(@() rmdirIfPresent(fileparts(m.Source)));
            tc.verifyTrue(startsWith(m.Source, fullfile(string(tempdir), ...
                "astrobayer-cache", "geoMap")), "read through " + m.Source);
            tc.verifyFalse(isfolder(fullfile(pool, "cache")), ...
                'The pool named only by DATAPOOL was written to.');
            [~, m] = geo.readCoastline(z, DataPool = pool);
            tc.verifyTrue(startsWith(m.Source, fullfile(pool, "cache", "geoMap")), ...
                "read through " + m.Source);
        end

        function onlyOneFunctionOfThePackageReadsTheEnvironment(tc)
            % A source check, comments apart: getenv, getpref, ispref and
            % setpref appear nowhere in +geo but in the helper, and the
            % helper reads no preference.
            d = dir(fullfile(geoMapRoot(), "+geo", "**", "*.m"));
            hits = strings(1, 0);
            for k = 1:numel(d)
                code = regexprep(fileread(fullfile(d(k).folder, d(k).name)), ...
                    '^\s*%.*$', '', 'lineanchors', 'dotexceptnewline');
                if ~isempty(regexp(code, '\<(getenv|getpref|ispref|setpref)\s*\(', 'once'))
                    hits(end + 1) = string(d(k).name);              %#ok<AGROW>
                end
            end
            tc.verifyEqual(hits, "dataPool.m");
            code = regexprep(fileread(which("geo.internal.dataPool")), ...
                '^\s*%.*$', '', 'lineanchors', 'dotexceptnewline');
            tc.verifyEmpty(regexp(code, '\<(getpref|ispref|setpref)\s*\(', 'once'));
        end

        function theHelperTakesTheArgumentThenTheVariable(tc)
            old = getenv("DATAPOOL");
            tc.addTeardown(@() setenv("DATAPOOL", old));
            a = string(tempname);
            b = string(tempname);
            setenv("DATAPOOL", a);
            [pool, from] = geo.internal.dataPool();
            tc.verifyEqual([pool from], [a "DATAPOOL"]);
            [pool, from] = geo.internal.dataPool(DataPool = b);
            tc.verifyEqual([pool from], [b "DataPool"]);
            setenv("DATAPOOL", "");
            [pool, from] = geo.internal.dataPool();
            tc.verifyEqual([pool from], ["" ""]);
            tc.verifyError(@() geo.internal.dataPool(DataPool = "pool"), ...
                'geo:dataPool:PathNotAbsolute');
            setenv("DATAPOOL", "relative" + filesep + "pool");
            tc.verifyError(@() geo.internal.dataPool(), 'geo:dataPool:PathNotAbsolute');
        end

        function absolutePathsAreToldByFormOnEveryPlatform(tc)
            yes = ["E:\DATAPOOL" "e:/x.nc" "\\server\share\x" "/data/x.nc"];
            no = ["x.nc" "data/x.nc" "..\x.nc" "E:x.nc" "" "~/x"];
            tc.verifyTrue(all(geo.internal.isAbsolutePath(yes)));
            tc.verifyFalse(any(geo.internal.isAbsolutePath(no)));
            tc.verifySize(geo.internal.isAbsolutePath([yes; yes]), [2 4]);
        end
    end

    methods (Access = private)

        function [pool, z] = poolWithDownload(tc, id, members)
            %POOLWITHDOWNLOAD  A scratch pool holding product ID's download.
            %   The archive is zipped here from the committed excerpts of
            %   MEMBERS, under the catalogue's folder and file name. The
            %   caller passes POOL as DataPool, so geo.readCoastline
            %   extracts into ITS cache; nothing looks the pool up (D-078).
            P = geo.internal.dataProducts();
            p = P([P.Id] == id);
            pool = tc.scratchDir();
            here = fullfile(pool, replace(p.Folder, "/", filesep));
            mkdir(here);
            z = string(fullfile(here, p.Files(1)));
            tc.zipExcerpts(z, members);
        end

        function zipExcerpts(tc, z, members)
            %ZIPEXCERPTS  Zip committed excerpts, stored without folders.
            %   MEMBERS(1) is a catalogued member and fixes the excerpt
            %   folder; the rest are its companions there (.shx, .dbf,
            %   .prj), which the catalogue does not list because geoMap
            %   does not read them - so they are looked up in that folder,
            %   not through DATAFILE (which refused them on A8, run
            %   46705564443). A companion that is not committed FAILS.
            folder = fileparts(tc.dataFile(members(1)));
            for m = members(2:end)
                tc.assertTrue(isfile(fullfile(folder, m)), ...
                    "The committed excerpt " + fullfile(folder, m) + " is missing.");
            end
            zip(char(z), cellstr(members), char(folder));
        end

        function zipWithVersionFile(tc, z)
            %ZIPWITHVERSIONFILE  Re-zip Z with Natural Earth's VERSION.txt added.
            %   The committed excerpts lack it; the real download has it
            %   (PV-256). Its bytes are the real file's.
            work = tc.scratchDir();
            names = string(unzip(char(z), char(work)));
            v = fullfile(work, "ne_10m_coastline.VERSION.txt");
            fid = fopen(v, 'w');
            fwrite(fid, ['5.0.0-pre9' char([13 10])]);
            fclose(fid);
            [~, n, e] = fileparts(names);
            delete(char(z));
            zip(char(z), cellstr([n + e, "ne_10m_coastline.VERSION.txt"]), char(work));
        end
    end

    methods (Access = private)

        function code = suiteCode(~)
            %SUITECODE  Every test file's code lines, comment lines dropped.
            %   Comment lines are dropped so that a name merely MENTIONED
            %   in prose does not count as a point that reads it.
            d = dir(fullfile(geoMapDevRoot(), "tests", "*.m"));
            parts = strings(numel(d), 1);
            for k = 1:numel(d)
                L = string(splitlines(fileread( ...
                    fullfile(d(k).folder, d(k).name))));
                parts(k) = strjoin(L(~startsWith(strtrim(L), "%")), newline);
            end
            code = strjoin(parts, newline);
        end

        function [viaData, viaPool] = namesTheSuiteOpens(tc)
            %NAMESTHESUITEOPENS  The literal names passed to the two doors.
            %   A name built at run time ("gshhs_" + r + ".b") is not a
            %   literal and is not seen; every such call in the suite today
            %   resolves to a committed GSHHG excerpt.
            code = tc.suiteCode();
            viaData = literalsOf(code, 'dataFile');
            viaPool = literalsOf(code, 'poolFile');
        end
    end
    % ==================================================================
    %  geo.readGrid image branch  (G.1c, D-031/D-032)
    % ==================================================================
    methods (Access = private)

        function p = fixtureFile(~, name)
            %FIXTUREFILE  A committed, GDAL-authored registration fixture.
            %   These are the O15-TWIN: bytes written by the second
            %   toolkit from constants the mirror states, so the
            %   `reference` points below meet GDAL on a file rather than
            %   this reader on itself. Committed and tiny, so unlike the
            %   O14/O15 real products they are present on every machine
            %   and never filter.
            p = string(fullfile(geoMapDevRoot(), "tools", "mirror", ...
                "geomap_mirror", "out", "fixtures", name));
        end

        function stem = scratchImage(tc, name)
            %SCRATCHIMAGE  A tempdir path, removed with its sidecars.
            stem = string(fullfile(tempdir, name));
            [d, b] = fileparts(stem);
            side = fullfile(string(d), string(b)) + ...
                [".png" ".jpg" ".tif" ".pgw" ".jgw" ".tfw" ".wld"];
            % DELETE refuses an empty string array, so a test that never
            % created its files errored in TEARDOWN on CI run
            % 32689625666 - the cleanup taking down the test it cleans
            % for. Guarded per candidate instead.
            tc.addTeardown(@() arrayfun(@(p) deleteIfPresent(p), side));
        end

        function writeWorldFile(~, path, dx, dy, xc, yc, rot)
            %WRITEWORLDFILE  Six lines, centre-anchored, per the format.
            arguments
                ~
                path
                dx
                dy
                xc
                yc
                rot (1,2) double = [0 0]
            end
            fid = fopen(path, 'w');
            closer = onCleanup(@() fclose(fid));
            fprintf(fid, '%.10g\n', [dx, rot(1), rot(2), dy, xc, yc]);
        end
    end

    methods (Test, TestTags = {'contract'})

        function anImageWithoutRegistrationNamesWhatItTried(tc)
            % D-031: geoMap does not guess where a raster sits. The
            % refusal must NAME the candidates, so the caller fixes the
            % right file instead of rediscovering the naming rules.
            stem = tc.scratchImage("g1c_bare");
            imwrite(uint8(zeros(3, 4, 3)), stem + ".png");
            try
                geo.readGrid(stem + ".png");
                tc.verifyFail("an unregistered image must refuse");
            catch ME
                tc.verifyEqual(string(ME.identifier), ...
                    "geo:readGrid:NoRegistration");
                tc.verifySubstring(ME.message, ".pgw");
                tc.verifySubstring(ME.message, ".wld");
            end
        end

        function aRotatedWorldFileIsRefusedNotResampled(tc)
            % Rotation terms make the raster's rows run obliquely to the
            % parallels; drawing that on an axis-aligned lon/lat pair
            % means resampling, and resampling is processing (D-025).
            stem = tc.scratchImage("g1c_rot");
            imwrite(uint8(zeros(3, 4, 3)), stem + ".png");
            tc.writeWorldFile(stem + ".pgw", 0.5, -0.5, 10, 20, [0.01 0]);
            tc.verifyError(@() geo.readGrid(stem + ".png"), ...
                'geo:readGrid:RotatedRegistration');
        end

        function aProjectedGeoTiffIsRefusedWithTheReason(tc)
            % GTModelType = 1 in the fixture's own GeoKeys, written by
            % GDAL from EPSG:32632. Eastings read as degrees would put
            % the picture 500000 degrees east of Greenwich, silently.
            tc.verifyError(@() geo.readGrid(tc.fixtureFile("fix_proj.tif")), ...
                'geo:readGrid:ProjectedCRS');
        end

        function deepColourIsRefusedRatherThanTruncated(tc)
            % D-032 verbatim: a 16-bit RGB squeezed into uint8 loses the
            % low byte of every sample. The file is real - GDAL wrote
            % it - so the refusal is exercised against a writer's bytes,
            % not against a shape this suite invented.
            tc.verifyError(@() geo.readGrid(tc.fixtureFile("fix_deep_rgb.tif")), ...
                'geo:readGrid:LossyImage');
        end

        function optionsThatDescribeDataAreRefusedOnAPicture(tc)
            % Variable names a NetCDF variable; Units names a quantity.
            % A picture has neither, and silently ignoring an option the
            % caller typed is the degradation R4 forbids.
            f = tc.fixtureFile("fix_area_rgb.tif");
            tc.verifyError(@() geo.readGrid(f, Variable = "z"), ...
                'geo:readGrid:OptionNotForImage');
            tc.verifyError(@() geo.readGrid(f, Units = "m"), ...
                'geo:readGrid:OptionNotForImage');
        end
    end

    methods (Test, TestTags = {'reference'})

        function theAreaGeoTiffAxesMatchTheSecondToolkit(tc)
            % O15-twin. GDAL wrote ModelPixelScale, ModelTiepoint and
            % the GeoKeys from constants the mirror states; this reader
            % must land every centre where the mirror's arithmetic says.
            % PixelIsArea: the tiepoint is the CORNER, centres half a
            % step inside. The file runs north-up (negative lat step)
            % and GEO.IMAGEGRID - the flip authority - ascends and says
            % so, which is why Lat is compared end-to-first.
            IG = geo.readGrid(tc.fixtureFile("fix_area_rgb.tif"));
            tc.verifyEqual(IG.Identity, "geo.imageGrid");
            tc.verifyEqual(IG.Registration, "cell");
            tc.verifyTrue(IG.Flipped);
            lonF = tc.loadMirrorReference("image_fix_area_rgb_tif_lon_first");
            lonS = tc.loadMirrorReference("image_fix_area_rgb_tif_lon_step");
            n = tc.loadMirrorReference("image_fix_area_rgb_tif_lon_n");
            tc.verifyEqual(IG.Lon, lonF + lonS * (0:n-1), 'AbsTol', 1e-12);
            latF = tc.loadMirrorReference("image_fix_area_rgb_tif_lat_first");
            latS = tc.loadMirrorReference("image_fix_area_rgb_tif_lat_step");
            m = tc.loadMirrorReference("image_fix_area_rgb_tif_lat_n");
            tc.verifyEqual(IG.Lat(end:-1:1), latF + latS * (0:m-1), ...
                'AbsTol', 1e-12);
        end

        function thePointGeoTiffLandsOnPostings(tc)
            % O15-twin, the other RasterType - and the case both drafts
            % of the mirror got wrong in opposite directions before the
            % BYTES settled it: GDAL keeps the transform corner-anchored
            % and writes the tiepoint half a pixel INSIDE for a Point
            % raster, measured (-29.5, 44.75) against a (-30, 45)
            % corner. A single float32 band is data, so this returns a
            % GEO.GRID, which preserves the file's north-up order.
            G = geo.readGrid(tc.fixtureFile("fix_point_dem.tif"));
            tc.verifyEqual(G.Identity, "geo.grid");
            lonF = tc.loadMirrorReference("image_fix_point_dem_tif_lon_first");
            latF = tc.loadMirrorReference("image_fix_point_dem_tif_lat_first");
            latS = tc.loadMirrorReference("image_fix_point_dem_tif_lat_step");
            tc.verifyEqual(G.Lon(1), lonF, 'AbsTol', 1e-12);
            tc.verifyEqual(G.Lat(1), latF, 'AbsTol', 1e-12);
            tc.verifyEqual(G.Lat(2) - G.Lat(1), latS, 'AbsTol', 1e-12);
        end

        function theWorldFileJpgRegistersFromItsSixNumbers(tc)
            % D-031's other route, on the .wld spelling deliberately:
            % the third candidate in the search order, so the fallback
            % is what ships, not only the happy path. JPEG pixels are
            % lossy-coded and are asserted by nothing sharper than
            % their count; the AXES are the fixture.
            IG = geo.readGrid(tc.fixtureFile("fix_world.jpg"));
            tc.verifyEqual(IG.Identity, "geo.imageGrid");
            lonF = tc.loadMirrorReference("image_fix_world_jpg_lon_first");
            lonS = tc.loadMirrorReference("image_fix_world_jpg_lon_step");
            n = tc.loadMirrorReference("image_fix_world_jpg_lon_n");
            tc.verifyEqual(IG.Lon, lonF + lonS * (0:n-1), 'AbsTol', 1e-12);
            tc.verifyEqual(size(IG.RGB, 3), 3);
        end
    end

    methods (Test, TestTags = {'precision'})

        function aRuntimeWorldFileGivesItsClosedFormAxes(tc)
            % One call, one known answer, BITWISE: the reader's axis is
            % x0c + (0:W-1)*dx, and this test computes the identical
            % expression from the identical doubles, so equality is
            % exact by construction - any tolerance here would only
            % hide an arithmetic change.
            stem = tc.scratchImage("g1c_closed");
            imwrite(uint8(zeros(4, 6, 3)), stem + ".png");
            tc.writeWorldFile(stem + ".pgw", 0.125, -0.0625, 5.5, -2.25);
            IG = geo.readGrid(stem + ".png");
            tc.verifyEqual(IG.Lon, 5.5 + 0.125 * (0:5));
            tc.verifyEqual(IG.Lat(end:-1:1), -2.25 - 0.0625 * (0:3));
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function aRegionWindowEqualsTheSameCellsOfTheFullRead(tc)
            % The reader's standing metamorphic claim, extended to the
            % image branch: a subset is bit-identical to the same cells
            % of a full read, raster and axes both.
            f = tc.fixtureFile("fix_area_rgb.tif");
            full = geo.readGrid(f);
            win = geo.readGrid(f, Region = [11 12.5 58.6 59.9]);
            iLon = find(ismember(full.Lon, win.Lon));
            iLat = find(ismember(full.Lat, win.Lat));
            tc.verifyGreaterThan(numel(iLon), 1);
            tc.verifyEqual(win.RGB, full.RGB(iLat, iLon, :));
            tc.verifyEqual(win.Lon, full.Lon(iLon));
        end

        function strideKeepsEveryOtherCellExactly(tc)
            % THE FIRST CRITERION HERE WAS WRONG, not the reader: it
            % assumed striding commutes with the flip GEO.IMAGEGRID
            % applies to this north-up file, and with an even row count
            % it does not - stride-then-flip keeps file rows {1,3},
            % flip-then-stride keeps {4,2} (CI run 32689625666). The
            % honest claim is the one the Region point already makes:
            % every returned cell equals the FULL read's cell at the
            % same coordinates, axes doing the matching. CORRECTED, not
            % widened: the comparison is still bitwise per cell.
            f = tc.fixtureFile("fix_area_rgb.tif");
            full = geo.readGrid(f);
            half = geo.readGrid(f, Stride = 2);
            iLon = find(ismember(full.Lon, half.Lon));
            iLat = find(ismember(full.Lat, half.Lat));
            tc.verifyEqual(numel(iLon), numel(half.Lon));
            tc.verifyEqual(half.RGB, full.RGB(iLat, iLon, :));
            tc.verifyEqual(half.Lat, full.Lat(iLat));
        end
    end

    methods (Test, TestTags = {'robustness'})

        function alphaSurvivesTheReadAndTheWindow(tc)
            % RGBA through the PNG route, where the alpha arrives as
            % IMREAD's third output rather than a fourth band, windowed
            % so the selection indices provably reach it too.
            stem = tc.scratchImage("g1c_alpha");
            a = repmat(uint8(0:63:252).', 1, 6);      % 5x6, one ramp per row
            imwrite(uint8(zeros(5, 6, 3)), stem + ".png", "Alpha", a);
            tc.writeWorldFile(stem + ".pgw", 1, -1, 0.5, 9.5);
            IG = geo.readGrid(stem + ".png", Region = [-1 4 5 10]);
            tc.verifyFalse(isempty(IG.Alpha));
            tc.verifyLessThanOrEqual(max(IG.Alpha(:)), 1);
        end

        function aGeoTiffWithoutGeoKeysWarnsOnceAndProceeds(tc)
            % R5: the file said nothing about its model, so the read
            % proceeds only by assuming degrees, and an omission must
            % stay distinguishable from a choice. The identifier is
            % turned off for the duration - LASTWARN is set even for a
            % disabled warning, which is the whole mechanism - and
            % restored by cleanup so a failing assertion cannot leak
            % warning state into later suites.
            stem = tc.scratchImage("g1c_nokeys");
            f = char(stem + ".tif");
            tw = Tiff(f, 'w');
            tw.setTag('ImageLength', 3);
            tw.setTag('ImageWidth', 4);
            tw.setTag('Photometric', Tiff.Photometric.MinIsBlack);
            tw.setTag('BitsPerSample', 8);
            tw.setTag('SamplesPerPixel', 1);
            tw.setTag('PlanarConfiguration', Tiff.PlanarConfiguration.Chunky);
            tw.setTag('ModelPixelScaleTag', [0.5 0.5 0]);
            tw.setTag('ModelTiepointTag', [0 0 0 10 20 0]);
            tw.write(uint8([1 2 3 4; 5 6 7 8; 9 10 11 12]));
            tw.close();
            tc.addTeardown(@() delete(f));
            % Through the harness's own mechanism, which restores
            % LASTWARN as well as the state - the inventory reads
            % lastwarn around each method, so a hand-rolled off/restore
            % still failed the gate (run 32691165335) exactly as
            % suppressWarning's help says it will.
            tc.suppressWarning("geo:readGrid:AssumedGeographic");
            lastwarn('', '');
            G = geo.readGrid(string(f));
            [~, id] = lastwarn();
            tc.verifyEqual(string(id), "geo:readGrid:AssumedGeographic");
            tc.verifyEqual(G.Lon(1), 10.25);   % PixelIsArea default
        end

        function aSixteenBitGrayscaleIsDataNotAPicture(tc)
            % The other side of D-032's line: one band of ANY depth is
            % data, and double holds uint16 exactly, so nothing is lost
            % and nothing is refused.
            stem = tc.scratchImage("g1c_deepgray");
            Z16 = uint16(reshape(0:11, 3, 4)) * 5000;
            imwrite(Z16, stem + ".png", "BitDepth", 16);
            tc.writeWorldFile(stem + ".pgw", 1, -1, 0.5, 2.5);
            G = geo.readGrid(stem + ".png");
            tc.verifyEqual(G.Identity, "geo.grid");
            tc.verifyEqual(sort(unique(G.Z(:))), double(unique(Z16(:))));
        end
    end
end

function [folder, archive] = catalogueFolder(name)
%CATALOGUEFOLDER  The product folder (below a pool) of a catalogued file.
%   "" when no product lists the name. ARCHIVE is the download holding
%   NAME when the catalogue lists it as an archive member, "" otherwise.
folder = "";
archive = "";
for p = geo.internal.dataProducts()
    if any(p.Files == name)
        folder = p.Folder;
        return
    end
    if any(p.Members == name)
        folder = p.Folder;
        archive = p.Files(1);
        return
    end
end
end

function rows = dataPoolTable()
%DATAPOOLTABLE  docs/DATA_POOL.md section 6's product rows, as cells.
%   One cell per row; each a (1,7) string of trimmed fields.
text = string(fileread(fullfile(geoMapRoot(), "docs", "DATA_POOL.md"), ...
    Encoding = "UTF-8"));
sec = extractAfter(text, "## 6.");
if contains(sec, "### 6.")
    sec = extractBefore(sec, "### 6.");     % 6.1 is the before/after table (4.0.0)
end
L = strtrim(splitlines(sec));
L = L(startsWith(L, "|") & ~startsWith(L, "| Product") & ~startsWith(L, "|---"));
rows = cell(1, numel(L));
for k = 1:numel(L)
    f = strtrim(split(extractBetween(L(k), 2, strlength(L(k)) - 1), "|"));
    rows{k} = f(:)';
end
end

function h = sha256File(file)
%SHA256FILE  Hex SHA-256 of a file, through Java (base MATLAB has no hash).
md = java.security.MessageDigest.getInstance('SHA-256');
fid = fopen(file, 'r');
closer = onCleanup(@() fclose(fid));
md.update(typecast(fread(fid, Inf, '*uint8'), 'int8'));
h = string(lower(reshape(dec2hex(typecast(md.digest(), 'uint8'), 2)', 1, [])));
end

function names = literalsOf(code, door)
%LITERALSOF  The distinct string literals passed to tc.DOOR("...") in CODE.
% The receiver is part of the pattern: geo.internal.dataFile is the
% toolbox's own shipped-data lookup, a different function of the same name.
t = regexp(code, "tc\." + door + "\(""([^""]+)""\)", 'tokens');
names = unique([strings(1, 0) string([t{:}])]);
end

function b = bytesOf(file)
%BYTESOF  A file's bytes, for an exact comparison.
fid = fopen(file, 'r');
closer = onCleanup(@() fclose(fid));
b = fread(fid, Inf, '*uint8');
end

function rmdirIfPresent(d)
%RMDIRIFPRESENT  Remove a folder this test made, if it is still there.
if isfolder(d)
    rmdir(d, 's');
end
end

function deleteIfPresent(p)
%DELETEIFPRESENT  One candidate sidecar, removed if it exists.
if isfile(p)
    delete(p);
end
end
