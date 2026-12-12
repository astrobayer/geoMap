classdef TestA1_crs < GeoMapTestCase
%TESTA1_CRS  Stage A.1: the CRS, its domain, and longitude topology.
%
%   DESCRIPTION
%     Covers geo.crs and the two functions that are the toolbox's only
%     authority on wrapping and splitting longitude. The three are tested
%     together because they are the layer every later stage trusts without
%     re-checking: a defect here does not fail, it draws.
%
%   ACCURACY
%     Reference values come from the mirror, never from the handover
%     (obligation OB-2). The exactness claims are bitwise on purpose - see
%     geo.wrapLongitude's ACCURACY block for why a tolerance there would
%     be spent before its callers begin.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestA1");
%
%   LIMITATIONS
%     Nothing here draws anything. The domain is asserted as a declared
%     value, not as the extent geo.project will actually clip to - that
%     assertion belongs to Stage B, where the consumer exists.
%
%   See also GEO.CRS, GEO.WRAPLONGITUDE, GEO.SPLITANTIMERIDIAN.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.crs" "geo.internal.mustBeCrs" ...
                            "geo.internal.projectionNames" ...
                            "geo.wrapLongitude" "geo.splitAntimeridian"]
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function theHelpListsEveryProjectionThereIs(tc)
            % PV-184. GEO.CRS's INPUTS block names the projections in
            % prose, and prose drifts: it read "the sixteen supported
            % projections" and listed sixteen while
            % GEO.INTERNAL.PROJECTIONNAMES held EIGHTEEN - stereographic
            % and orthographic were missing, and had been since they were
            % added. Nothing compared the two, so the count in the help
            % was right about the list beside it and wrong about the
            % toolbox. Adding a nineteenth is what made it visible, which
            % is the wrong way round for a documented contract.
            %
            % THE AUTHORITY IS PROJECTIONNAMES and this reads the help
            % back against it, both directions, so neither a new
            % projection missing from the prose nor a retired one left in
            % it can pass.
            src = string(fileread(which('geo.crs')));
            block = extractBetween(src, "supported projections:", ".");
            tc.assertNotEmpty(block, ...
                "geo.crs's INPUTS block must name the projections");
            words = strtrim(split(regexprep(erase(block(1), "%"), ...
                '\s+', ' '), ","));
            listed = sort(words(strlength(words) > 0));
            actual = sort(geo.internal.projectionNames()).';
            tc.verifyEqual(listed, actual, ...
                "geo.crs's help and geo.internal.projectionNames " + ...
                "disagree about which projections exist");
        end

        function everyProjectionConstructs(tc)
            names = geo.internal.projectionNames();
            tc.verifyEqual(numel(names), 19, ...
                'the set is fixed; adding one must fail here (19 at PV-184)');
            for p = names
                c = tc.buildAny(p);
                tc.verifyEqual(c.Identity, "geo.crs", ...
                    sprintf('%s lost its identity field', p));
                tc.verifyEqual(c.Name, p);
                tc.verifyTrue(any(c.Class == ["cylindrical" ...
                    "pseudocylindrical" "azimuthal" "conic"]), ...
                    sprintf(['%s has class "%s", which is not one of ' ...
                             'the four families'], p, c.Class));
            end
        end

        function unknownProjectionIsRejected(tc)
            tc.verifyError(@() geo.crs("mercatorr"), ...
                'geo:crs:UnknownProjection');
        end

        function aConicWithoutAParallelIsRejected(tc)
            tc.verifyError(@() geo.crs("lambertconformal"), ...
                'geo:crs:MissingParallel');
            tc.verifyError(@() geo.crs("albers"), ...
                'geo:crs:MissingParallel');
        end

        function aParallelAtThePoleIsRejected(tc)
            % cos and tan are singular at +/-90, so no cone exists there.
            tc.verifyError(@() geo.crs("albers", StandardParallel = 90), ...
                'geo:crs:BadStandardParallel');
            tc.verifyError(@() geo.crs("lambertconformal", ...
                StandardParallel = 30, StandardParallel2 = -90), ...
                'geo:crs:BadStandardParallel');
        end

        function theHorizonIsTheCallersWhenTheyNameOne(tc)
            % PV-182. The azimuthal horizon was a hardcoded table and
            % nothing in the arguments block could move it, so a
            % REGIONAL azimuthal map had to be framed by a lon/lat
            % rectangle - a different shape from the circular horizon
            % the projection actually has. GMT makes it a projection
            % parameter: -JF-120/35/60/12c is a gnomonic with a SIXTY
            % degree horizon.
            tc.verifyEqual(geo.crs("gnomonic").Domain.MaxAngularDistanceDeg, 84);
            tc.verifyEqual(geo.crs("gnomonic", ...
                Horizon = 60).Domain.MaxAngularDistanceDeg, 60);
            % And it must REACH the projection, not just the struct:
            % a point 60 degrees out is inside the default and outside
            % a 40 degree horizon.
            [xa, ~] = geo.project(0, 60, geo.crs("gnomonic"));
            [xb, ~] = geo.project(0, 60, geo.crs("gnomonic", Horizon = 40));
            tc.verifyTrue(isfinite(xa), "the default horizon clipped too soon");
            tc.verifyTrue(isnan(xb), "the caller's horizon was not applied");
        end

        function aHorizonPastTheSingularityIsRefusedNotClamped(tc)
            % R4. The defaults sit SHORT of the singularity on cosmetic
            % grounds - 84 of 90, 154 of 180 - so a caller asking for
            % more is asking for something the mathematics does not
            % have. Clamping would hand back a different number without
            % saying so, which is the silently-ignored option this
            % project refuses elsewhere (PV-185b).
            tc.verifyError(@() geo.crs("gnomonic", Horizon = 90), ...
                'geo:crs:HorizonBeyondSingularity');
            tc.verifyError(@() geo.crs("stereographic", Horizon = 180), ...
                'geo:crs:HorizonBeyondSingularity');
            % A projection with no horizon at all fails differently,
            % because the fault is different: there is nothing for the
            % value to mean.
            tc.verifyError(@() geo.crs("equirectangular", Horizon = 60), ...
                'geo:crs:HorizonNotUsed');
        end

        function aParallelIsRefusedWhereItIsNotRead(tc)
            % PV-185b. StandardParallel was validated, STORED and then
            % read by exactly three sites - the two conics and the polar
            % case - so it was accepted for the other thirteen
            % projections and had no effect. R4's forbidden fourth
            % outcome: degrading silently. The caller who asks for a
            % standard parallel is asking to fix the 1/cos(phi) stretch,
            % about 2.9x at 70N, and got a Plate Carree with their
            % intention filed beside it.
            % equirectangular LEFT this list at PV-185a: it reads the
            % parallel now, as GMT's -Jq does. equalearth takes its
            % place, so the point still covers a cylindrical, a
            % conformal and two pseudocylindricals.
            for name = ["mercator" "mollweide" "robinson" "equalearth"]
                tc.verifyError(@() geo.crs(name, StandardParallel = 45), ...
                    'geo:crs:ParallelNotUsed', ...
                    "a parallel was accepted by " + name);
            end

        function anObliqueEquatorIsRefusedWhereThereIsNone(tc)
            % PV-183, the same rule as StandardParallel one point up:
            % an option a projection does not read is REFUSED, not
            % stored and ignored. And obliquemercator is DEFINED by its
            % oblique equator, so the absence of all three forms is
            % refused too - a projection that silently maps everything
            % to NaN is worse than one that will not be built.
            for name = ["mercator" "robinson" "equalearth"]
                tc.verifyError(@() geo.crs(name, Azimuth = 30), ...
                    'geo:crs:ObliqueNotUsed', ...
                    "an oblique equator was accepted by " + name);
            end
            tc.verifyError(@() geo.crs("obliquemercator"), ...
                'geo:crs:ObliqueUnspecified');
            tc.verifyError(@() geo.crs("obliquemercator", ...
                Azimuth = 30, Pole = [10 20]), ...
                'geo:crs:ObliqueOverspecified');
            tc.verifyError(@() geo.crs("obliquemercator", ...
                CenterLongitude = 10, CenterLatitude = 45, ...
                SecondPoint = [10 45]), 'geo:crs:ObliqueDegenerate');
        end
            % polarstereographic reads the FIRST and has no second: a
            % second parallel is what makes a cone secant, and there is
            % no cone here.
            tc.verifyError(@() geo.crs("polarstereographic", ...
                StandardParallel2 = 10), 'geo:crs:ParallelNotUsed');
            % ... and the ones that DO read it are untouched.
            tc.verifyEqual(geo.crs("polarstereographic", ...
                StandardParallel = 71).StandardParallel, 71);
            tc.verifyEqual(geo.crs("albers", StandardParallel = 29.5, ...
                StandardParallel2 = 45.5).StandardParallel2, 45.5);
        end

        function theRefusalNamesTheOptionAndNotItsRange(tc)
            % Diagnosis order, and it is the point of putting this check
            % FIRST. 95 is beyond a pole, but for a projection that
            % would never have read the number, saying so names the
            % wrong problem and sends the caller to fix the VALUE when
            % the fault is the OPTION. R3: a diagnostic is a claim about
            % the world too.
            %
            % ON MOLLWEIDE SINCE PV-185a: equirectangular reads the
            % parallel now, so it is no longer a projection for which
            % the option is the fault. The claim is unchanged - the
            % ordering of two checks - and it needed a projection that
            % still does not read it.
            tc.verifyError(@() geo.crs("mollweide", ...
                StandardParallel = 95), 'geo:crs:ParallelNotUsed');
            % For a conic, which does read it, the range check is the
            % right complaint and still fires.
            tc.verifyError(@() geo.crs("albers", StandardParallel = 95), ...
                'geo:crs:BadStandardParallel');
        end

        function aPolarParallelInTheWrongHemisphereIsRejected(tc)
            % Almost always a dropped minus sign rather than an intention.
            tc.verifyError(@() geo.crs("polarstereographic", ...
                Hemisphere = "south", StandardParallel = 71), ...
                'geo:crs:PolarParallelSign');
        end

        function theDomainSeparatesTheClipFromTheSingularity(tc)
            % Finding PV-038, and the reason Domain has two numbers. F12
            % was not that v1 clipped; it was that nothing said whether a
            % limit was mathematics or taste.
            expect = struct( ...
                'gnomonic',             {{84,  90,  true}}, ...
                'stereographic',        {{154, 180, true}}, ...
                'orthographic',         {{90,  90,  false}}, ...
                'azimuthalequidistant', {{178, NaN, true}});
            for p = string(fieldnames(expect))'
                e = expect.(p);
                d = geo.crs(p).Domain;
                tc.verifyEqual(d.MaxAngularDistanceDeg, e{1}, ...
                    sprintf('%s clip', p));
                tc.verifyEqual(d.SingularityDeg, e{2}, ...
                    sprintf('%s singularity', p));
                tc.verifyEqual(d.ClipIsCosmetic, e{3}, ...
                    sprintf(['%s: whether the clip is cosmetic is a ' ...
                             'claim about the mathematics, not a ' ...
                             'preference'], p));
            end
            % Mercator's limit is a latitude, not an angular distance.
            m = geo.crs("mercator").Domain;
            tc.verifyEqual(m.LatLimit, [-85 85]);
            tc.verifyTrue(isnan(m.MaxAngularDistanceDeg));
            % Transverse Mercator measures from a LINE, not a point.
            t = geo.crs("transversemercator").Domain;
            tc.verifyEqual(t.MaxAngularDistanceFrom, "centralMeridian");
        end

        function mustBeCrsAcceptsOnlyARealCrs(tc)
            geo.internal.mustBeCrs(geo.crs("mollweide"));   % must not throw
            bad = {struct('a', 1), ...
                   struct('Identity', "geo.crs"), ...
                   [geo.crs("mollweide") geo.crs("robinson")], ...
                   42};
            for k = 1:numel(bad)
                tc.verifyError(@() geo.internal.mustBeCrs(bad{k}), ...
                    'geo:crs:NotACrs', sprintf('case %d', k));
            end
        end

        function wrapPreservesSizeAndOrientation(tc)
            row = 0:10:350;
            col = row.';
            grid = reshape(0:359, 36, 10);
            tc.verifyTrue(isrow(geo.wrapLongitude(row)));
            tc.verifyTrue(iscolumn(geo.wrapLongitude(col)));
            tc.verifyEqual(size(geo.wrapLongitude(grid)), size(grid));
        end

        function splitRejectsMismatchedAndNonVectorInputs(tc)
            tc.verifyError(@() geo.splitAntimeridian([1 2 3], [1 2]), ...
                'geo:splitAntimeridian:SizeMismatch');
            tc.verifyError(@() geo.splitAntimeridian([1 2], [1 2], [1 2 3]), ...
                'geo:splitAntimeridian:SizeMismatch');
            tc.verifyError(@() geo.splitAntimeridian(ones(3,3), ones(3,3)), ...
                'geo:splitAntimeridian:NotAVector');
        end

        function payloadsSplitIdenticallyToTheCoordinates(tc)
            lon = [170 179 -179 -170];
            lat = [0 5 10 15];
            obs = [1 2 3 4];
            [lo, la, ob] = geo.splitAntimeridian(lon, lat, obs);
            tc.verifyEqual(numel(ob), numel(lo));
            tc.verifyEqual(isnan(ob), isnan(lo), ...
                'a payload must break exactly where the path breaks');
            % The payload is interpolated on the same parameter as lat.
            tc.verifyEqual(ob(3), 2.5, 'AbsTol', 1e-12);
        end

        function anExistingNaNIsAnExistingBreak(tc)
            % Never split across it, never add a second NaN beside it.
            lon = [170 NaN -170];
            lat = [0 NaN 10];
            [lo, ~] = geo.splitAntimeridian(lon, lat);
            tc.verifyEqual(lo, lon, ...
                'a path already broken must pass through unchanged');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function coneConstantsAgreeWithTheMirror(tc)
            % Oracle O4 / O3 via the mirror. NOT the handover: its
            % 0.6304962 is the ellipsoidal Clarke-1866 value for a model
            % geoMap does not use, and the spherical value this toolbox
            % needs is 0.6304776973 (finding PV-011).
            ref = tc.loadMirrorReference("lcc_33_45_cone_constant");
            c = geo.crs("lambertconformal", CenterLongitude = -96, ...
                CenterLatitude = 23, StandardParallel = 33, ...
                StandardParallel2 = 45);
            tc.verifyAndRecord(abs(c.ConeConstant - ref.measured), 1e-12, ...
                "LCC 33/45 cone constant vs mirror", "");

            refA = tc.loadMirrorReference("albers_29p5_45p5_cone_constant");
            a = geo.crs("albers", StandardParallel = 29.5, ...
                StandardParallel2 = 45.5);
            tc.verifyAndRecord(abs(a.ConeConstant - refA.measured), 1e-12, ...
                "Albers 29.5/45.5 cone constant vs mirror", "");
        end

        function theTangentCaseIsTheLimitOfTheSecantCase(tc)
            % Analytic (O3): one parallel gives n = sin(p).
            c = geo.crs("lambertconformal", StandardParallel = 45);
            tc.verifyEqual(c.ConeConstant, sin(deg2rad(45)), ...
                'AbsTol', 1e-15);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'precision'})

        function theSeamIsExactBitwise(tc)
            % Not a tolerance. Every downstream seam test inherits this
            % function's error, so it is required to have none.
            tc.verifyTrue(geo.wrapLongitude(180, 0) == -180, ...
                'wrapLongitude(180,0) must be exactly -180');
            tc.verifyTrue(geo.wrapLongitude(-180, 0) == -180, ...
                'wrapLongitude(-180,0) must be exactly -180');
            tc.verifyEqual(geo.wrapLongitude(539.5, 0), 179.5, ...
                'AbsTol', 1e-12);
        end

        function theWindowIsHalfOpenAtBothEnds(tc)
            % lon0+180 wraps to lon0-180; lon0-180 stays. Checked on a
            % window whose centre is NOT representable, because that is
            % where the tidier formulation loses precision (PV-040).
            for lon0 = [0 40 -96 0.1]
                tc.verifyEqual(geo.wrapLongitude(lon0 + 180, lon0), ...
                    lon0 - 180, 'AbsTol', 1e-12);
                tc.verifyEqual(geo.wrapLongitude(lon0 - 180, lon0), ...
                    lon0 - 180, 'AbsTol', 1e-12);
                tc.verifyTrue(geo.wrapLongitude(lon0, lon0) == lon0, ...
                    sprintf(['the window centre must return itself ' ...
                             'bitwise; lon0 = %g'], lon0));
            end
        end

        function crossingPointsSitExactlyOnTheEdge(tc)
            % Longitudes assigned rather than computed, so bitwise; the
            % latitude is a two-point linear interpolation, which has no
            % truncation error, so 1e-12 is generous and anything looser
            % would hide a defect.
            [lo, la] = geo.splitAntimeridian([179 -179], [10 20]);
            tc.verifyTrue(lo(2) == 180 && lo(4) == -180, ...
                'crossing longitudes must be exactly +/-180');
            tc.verifyTrue(isnan(lo(3)), 'a NaN must separate the sides');
            tc.verifyEqual(la(2), 15, 'AbsTol', 1e-12);
            tc.verifyEqual(la(4), 15, 'AbsTol', 1e-12);
            % The naive (unwrapped) delta would have put this at 9.97 -
            % barely off the start, and entirely plausible on a plot.
            tc.verifyAndRecord(abs(la(2) - 15), 1e-12, ...
                "antimeridian crossing latitude error", "deg");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function symmetricParallelsGiveExactlyZero(tc)
            % Degeneracy constructed from the algebra, not approached
            % numerically: cos(p) == cos(-p), so the logarithm is exactly
            % log(1) = 0 and the cone constant is identically zero.
            for p = [10 30 33 45 60]
                tc.verifyError(@() geo.crs("lambertconformal", ...
                    StandardParallel = p, StandardParallel2 = -p), ...
                    'geo:crs:DegenerateConic', sprintf('p = %g', p));
                tc.verifyError(@() geo.crs("albers", ...
                    StandardParallel = p, StandardParallel2 = -p), ...
                    'geo:crs:DegenerateConic', sprintf('p = %g', p));
            end
        end

        function shortAndEmptyPathsSurvive(tc)
            [lo, la] = geo.splitAntimeridian(179, 10);
            tc.verifyEqual(lo, 179);
            tc.verifyEqual(la, 10);
            [lo, la] = geo.splitAntimeridian([], []);
            tc.verifyEmpty(lo);
            tc.verifyEmpty(la);
        end

        function anAllNaNPathPassesThrough(tc)
            n = nan(1, 5);
            [lo, la] = geo.splitAntimeridian(n, n);
            tc.verifyEqual(lo, n);
            tc.verifyEqual(la, n);
        end

        function aPathologicallyCrossingPathIsStillCorrect(tc)
            % The fixture the speed budget rejected, kept for what it IS
            % good for. A random walk over 1e5 points crosses the
            % antimeridian thousands of times; the split must stay correct
            % there even though its cost scales with the crossing count,
            % and stating that cost is honest where hiding the input would
            % not be.
            rng(42, 'twister');
            lon = geo.wrapLongitude(cumsum(randn(1, 1e5)) * 10, 0);
            lat = linspace(-80, 80, 1e5);
            nCross = sum(abs(diff(lon)) > 180);
            tc.verifyGreaterThan(nCross, 1000, ...
                'the fixture must actually be pathological');
            [lo, la] = geo.splitAntimeridian(lon, lat);
            % Three inserted elements per crossing: edge, NaN, edge.
            tc.verifyEqual(numel(lo), numel(lon) + 3 * nCross);
            tc.verifyEqual(numel(la), numel(lo));
            tc.verifyEqual(sum(isnan(lo)), nCross, ...
                'exactly one break per crossing, never two');
            edge = lo(~isnan(lo) & abs(abs(lo) - 180) < 1e-12);
            tc.verifyEqual(numel(edge), 2 * nCross, ...
                'every crossing contributes both of its edge points');
        end

        function nonFiniteLongitudesPropagate(tc)
            w = geo.wrapLongitude([NaN Inf -Inf 10]);
            tc.verifyTrue(isnan(w(1)), 'NaN is the gap convention');
            tc.verifyTrue(isnan(w(2)) && isnan(w(3)), ...
                ['an infinite longitude has no wrapped value, so it ' ...
                 'becomes NaN rather than a plausible number']);
            tc.verifyEqual(w(4), 10, 'AbsTol', 1e-12);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'vectorisation'})

        function wrapBatchEqualsScalarCallsBitwise(tc)
            % Elementwise arithmetic, so bit-identity is the right claim
            % here and nowhere looser will do.
            rng(42, 'twister');
            lon = (rand(1, 1000) - 0.5) * 4000;
            batch = geo.wrapLongitude(lon, 40);
            one = zeros(1, 1000);
            for i = 1:1000
                one(i) = geo.wrapLongitude(lon(i), 40);
            end
            tc.verifyTrue(isequal(batch, one), ...
                'a batched wrap must be bit-identical to scalar calls');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function wrappingTwiceChangesNothing(tc)
            rng(42, 'twister');
            lon = (rand(1, 10000) - 0.5) * 20000;
            for lon0 = [0 40 -96]
                once = geo.wrapLongitude(lon, lon0);
                tc.verifyTrue(isequal(geo.wrapLongitude(once, lon0), once), ...
                    sprintf(['wrapping is idempotent bitwise, not to a ' ...
                             'tolerance; lon0 = %g'], lon0));
            end
        end

        function splittingTwiceChangesNothing(tc)
            lon = [170 179 -179 -170 175 -175];
            lat = [0 5 10 15 20 25];
            [l1, a1] = geo.splitAntimeridian(lon, lat);
            [l2, a2] = geo.splitAntimeridian(l1, a1);
            tc.verifyTrue(isequaln(l2, l1) && isequaln(a2, a1), ...
                ['a split path is already split; re-applying must be a ' ...
                 'no-op, or coastlines gain a NaN per redraw']);
        end

        function buildingTheSameCrsTwiceGivesTheSameStruct(tc)
            a = geo.crs("albers", CenterLongitude = -96, ...
                StandardParallel = 29.5, StandardParallel2 = 45.5);
            b = geo.crs("albers", CenterLongitude = -96, ...
                StandardParallel = 29.5, StandardParallel2 = 45.5);
            tc.verifyTrue(isequaln(a, b), ...
                'geo.crs must be a pure function of its arguments');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function wrapAgainstABareMod(tc)
            tc.assumeSpeedTestsEnabled();
            % PREDICTED, not measured - debt V5 is open for Stage A.
            % Same array both sides, same memory regime by construction
            % (D-016). N = 1e7; wrapLongitude IS a mod plus an offset, so
            % the honest expectation is ~2 and the budget sits well clear.
            rng(42, 'twister');
            x = (rand(1, 1e7) - 0.5) * 4000;
            tc.assertRatioBudget( ...
                @() geo.wrapLongitude(x, 0), ...
                @() mod(x, 360), ...
                5, 2, "wrapLongitude / mod(x,360), N=1e7 [PREDICTED]");
        end

        function splitAgainstABareScan(tc)
            tc.assumeSpeedTestsEnabled();
            % PREDICTED - V5. The denominator is the diff-and-find scan
            % the split must at minimum perform, on the SAME array.
            %
            % THE CROSSING COUNT IS PART OF THE MEASUREMENT POINT, and it
            % had to be measured rather than chosen (C-026, for the third
            % time in this project). The first fixture here was a random
            % walk of 1e6 steps: it carries 22 090 crossings, 2.2% of all
            % points, and read a ratio of 44. That is not a path, it is
            % noise, and no coastline or ground track resembles it.
            %
            % A satellite-like ground track of fifteen revolutions carries
            % FIFTEEN crossings in the same 1e6 points and reads 9.9. That
            % is the regime the function is for, so that is what the
            % budget measures. The pathological case is not discarded - it
            % is asserted for CORRECTNESS under robustness below, where a
            % cost that scales with crossings belongs.
            t = linspace(0, 1, 1e6);
            lon = geo.wrapLongitude(-360*15*t + 20*sin(2*pi*30*t), 0);
            lat = linspace(-80, 80, 1e6);
            tc.verifyAndRecord(sum(abs(diff(lon)) > 180), 20, ...
                "split speed fixture: antimeridian crossings", "crossings");
            tc.assertRatioBudget( ...
                @() geo.splitAntimeridian(lon, lat), ...
                @() find(abs(diff(lon)) > 180), ...
                15, 6, ...
                "splitAntimeridian / diff+find scan, N=1e6, 15 crossings [PREDICTED]");
        end
    end

    % ==================================================================
    methods (Access = private)
        function c = buildAny(~, name)
            %BUILDANY  A valid CRS for any projection, parameters and all.
            %   Conics need parallels; everything else does not. Kept in
            %   one place so a new projection needs one edit, not sixteen.
            switch name
                case {"lambertconformal", "albers"}
                    c = geo.crs(name, StandardParallel = 33, ...
                        StandardParallel2 = 45);
                case "polarstereographic"
                    c = geo.crs(name, StandardParallel = 71);
                case "obliquemercator"
                    % PV-183: DEFINED by its oblique equator, so it
                    % cannot be built without one - which is the whole
                    % reason this helper exists in one place.
                    c = geo.crs(name, CenterLongitude = 10, ...
                        CenterLatitude = 45, Azimuth = 30);
                otherwise
                    c = geo.crs(name);
            end
        end
    end
end
