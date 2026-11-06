classdef TestB1_projection < GeoMapTestCase
%TESTB1_PROJECTION  Stage B.1: the nineteen projections, forward and back.
%
%   DESCRIPTION
%     The stage the toolbox's credibility rests on, and the one where the
%     oracle register does most of its work. Every reference value comes
%     from the mirror, which measured it against pyproj/PROJ (O4), Snyder
%     (O1) or an analytic invariant (O3) - never from the handover, four
%     of whose numbers in this area were refuted before any MATLAB
%     existed.
%
%   ACCURACY
%     Tolerances are per-projection where the projection earns one. The
%     single exception is Lambert azimuthal equal-area at 1e-8 rather than
%     1e-9: asin conditioning at the antipodal rim is inherent to the
%     projection and was measured, not assumed (PV-010).
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestB1");
%
%   LIMITATIONS
%     Nothing here draws. Whether a projected grid renders correctly is
%     Stage D's question, against geometry computed here.
%
%   See also GEO.PROJECT, GEO.UNPROJECT, GEO.SCALEFACTORS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.project" "geo.unproject" ...
                            "geo.scaleFactors" "geo.internal.robinson" ...
                            "geo.internal.mollweideTheta" ...
                            "geo.internal.pairCoordinates"]
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function aRowAndAColumnAutoMeshgrid(tc)
            c = geo.crs("mollweide");
            [x, y] = geo.project(-180:10:180, (-90:10:90).', c);
            tc.verifyEqual(size(x), [19 37], ...
                'lat first, matching geo.grid''s canonical Z orientation');
            tc.verifyEqual(size(y), size(x));
        end

        function theReversePairingIsRejectedNotGuessed(tc)
            c = geo.crs("mollweide");
            tc.verifyError(@() geo.project((-180:10:180).', -90:10:90, c), ...
                'geo:project:SizeMismatch');
            tc.verifyError(@() geo.unproject([1 2 3], [1 2], c), ...
                'geo:unproject:SizeMismatch');
            tc.verifyError(@() geo.scaleFactors([1 2 3], [1 2], c), ...
                'geo:scaleFactors:SizeMismatch');
        end

        function everyProjectionReturnsNaNOutsideItsDomain(tc)
            % F12: the clip is the DECLARED domain's, for all sixteen.
            for p = geo.internal.projectionNames()
                c = tc.crsFor(p);
                D = c.Domain;
                if ~isnan(D.MaxAngularDistanceDeg) && ...
                        D.MaxAngularDistanceFrom == "centre"
                    % A point just beyond the clip, along the meridian.
                    %
                    % NOT clip + 1. Angular distance saturates at 180,
                    % so "one degree beyond" is only reachable while the
                    % clip is at least a degree short of the antipode.
                    % Lambert's is half a degree short (PV-141), and
                    % clip + 1 came back round the far side to 179.5 -
                    % exactly AT the clip, which is not beyond it, so
                    % the projection rightly returned a number and the
                    % test rightly failed. Halfway to the antipode is
                    % beyond the clip for every value it can take, and
                    % leaves the other fifteen probes unchanged.
                    beyond = min(D.MaxAngularDistanceDeg + 1, ...
                        (D.MaxAngularDistanceDeg + 180) / 2);
                    far = c.CenterLatitude + beyond;
                    if far <= 90
                        [x, ~] = geo.project(c.CenterLongitude, far, c);
                    else
                        [x, ~] = geo.project(c.CenterLongitude + 180, ...
                            180 - far, c);
                    end
                    tc.verifyTrue(isnan(x), sprintf( ...
                        '%s must be NaN beyond its declared clip', p));
                end
                if ~isinf(D.LatLimit(2)) && D.LatLimit(2) < 90
                    [~, y] = geo.project(0, D.LatLimit(2) + 1, c);
                    tc.verifyTrue(isnan(y), sprintf( ...
                        '%s must be NaN beyond its latitude limit', p));
                end
            end
        end

        function nanPropagatesAsAGap(tc)
            for p = ["mollweide" "robinson" "lambert" "albers"]
                c = tc.crsFor(p);
                [x, y] = geo.project([10 NaN 30], [10 20 NaN], c);
                tc.verifyTrue(isnan(x(2)) && isnan(y(2)), ...
                    sprintf('%s: NaN longitude', p));
                tc.verifyTrue(isnan(x(3)) && isnan(y(3)), ...
                    sprintf('%s: NaN latitude', p));
            end
        end

        function theRobinsonWrapDefectIsPinned(tc)
            % F2. v1 returned x = +5.29 here, roughly two map widths out,
            % because it passed a raw LON - lon0 to the table.
            x = geo.project(359, 10, geo.crs("robinson"));
            tc.verifyLessThan(x, 0, 'longitude 359 is one degree WEST');
            tc.verifyAndRecord(abs(x), 0.02, ...
                "F2 pinned: |x| at lon 359, robinson", "Earth radii");
        end

        function theMercatorClampDefectIsPinned(tc)
            % F3. v1 clamped to +/-85, so y(87) and y(85) were bit-
            % identical and data 222 km apart drew on the same parallel.
            c = geo.crs("mercator");
            [~, y87] = geo.project(0, 87, c);
            [~, y85] = geo.project(0, 85, c);
            tc.verifyTrue(isnan(y87), 'outside the domain is NaN, not clamped');
            tc.verifyFalse(isnan(y85), 'the limit itself is inside');
        end

        function pointsOutsideTheImageInvertToNaN(tc)
            [lo, la] = geo.unproject(5, 5, geo.crs("mollweide"));
            tc.verifyTrue(isnan(lo) && isnan(la), ...
                'no point of the sphere lies outside the Mollweide ellipse');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function obliqueMercatorAgreesWithProjAndIsConformal(tc)
            % PV-183. Oracle O4: PROJ's omerc through the mirror, which
            % compared five configurations - negative azimuth and a
            % southern centre among them - and both two-point pairs plus
            % one REVERSED, the case that exercises the pole
            % canonicalisation and without which removing it broke
            % nothing. Those numbers are loaded, not restated.
            m = tc.loadMirrorReference("projection_oblique_mercator_pv183");
            tc.verifyLessThan(m.centre_azimuth_vs_O4_max_abs_v, 1e-14);
            tc.verifyLessThan(m.two_points_vs_O4_max_abs_v, 1e-14);
            tc.verifyLessThan(m.defining_points_off_equator_max, 1e-14);
            % HERE, so a MATLAB transcription cannot hide behind a green
            % mirror: the centre lies on its own oblique equator, which
            % is what every definition form is FOR.
            crs = geo.crs("obliquemercator", CenterLongitude = 10, ...
                CenterLatitude = 45, Azimuth = 30);
            [~, v] = geo.project(10, 45, crs);
            tc.verifyEqual(v, 0, 'AbsTol', 1e-14, ...
                "the centre is off its own oblique equator");
            % CONFORMALITY: an oblique Mercator is Mercator rotated, so
            % h = k everywhere. No oracle needed, and it is the property
            % that would survive a wrong pole but not a wrong FORMULA.
            d = 1e-6;
            [LO, LA] = meshgrid(-20:5:40, 25:5:65);
            [u1, v1] = geo.project(LO + d, LA, crs);
            [u0, v0] = geo.project(LO - d, LA, crs);
            [u3, v3] = geo.project(LO, LA + d, crs);
            [u2, v2] = geo.project(LO, LA - d, crs);
            k = hypot((u1 - u0) / (2 * d), (v1 - v0) / (2 * d)) ...
                ./ (deg2rad(1) * cosd(LA));
            h = hypot((u3 - u2) / (2 * d), (v3 - v2) / (2 * d)) / deg2rad(1);
            tc.verifyAndRecord(max(abs(h(:) ./ k(:) - 1)), 1e-6, ...
                "oblique Mercator conformality h/k", "ratio");
        end

        function theCylindricalEqualAreaFamilyAgreesWithItsOracle(tc)
            % PV-184. Oracle O4: PROJ's cea through the mirror, at all
            % THREE named standard parallels - 0 Lambert's, 30
            % Behrmann's, 45 Gall-Peters' - because they are one formula
            % and certifying one would leave the parameter untested.
            % PROJ's cea defaults +lat_ts to 0 when it is absent, so an
            % oracle built without it silently compares Behrmann against
            % Lambert; the mirror passes it explicitly (PV-003).
            m = tc.loadMirrorReference( ...
                "projection_cylindrical_equal_area_pv184");
            tc.verifyLessThan(m.vs_O4_max_abs_x, 1e-14);
            tc.verifyLessThan(m.vs_O4_max_abs_y, 1e-14);
            tc.verifyLessThan(m.round_trip_max_deg, 1e-9);
            tc.verifyEqual(m.standard_parallels_deg(:).', [0 30 45], ...
                'the oracle covered all three named members', AbsTol = 0);
            % HERE, so a MATLAB transcription cannot hide behind a green
            % mirror. The round trip is the one an oracle cannot fake:
            % the inverse is closed form, so a wrong cos(sp) in either
            % direction shows up immediately.
            rng(184, 'twister');
            lon = -180 + 360 * rand(1, 500);
            lat = -89.9 + 179.8 * rand(1, 500);
            worst = 0;
            for sp = [0 30 45]
                crs = geo.crs("cylindricalequalarea", ...
                    StandardParallel = sp);
                [x, y] = geo.project(lon, lat, crs);
                [backLon, backLat] = geo.unproject(x, y, crs);
                worst = max([worst, max(abs(backLon - lon)), ...
                    max(abs(backLat - lat))]);
            end
            % 1e-9 degrees is the ceiling acceptance.json asserts for the
            % mirror's own round trip on this family; MATLAB's inverse is
            % the same closed form, so it answers to the same bound.
            tc.verifyAndRecord(worst, 1e-9, ...
                "cylindrical equal-area round trip, three parallels", ...
                "deg");
        end

        function theEquirectangularParallelSetsWhereScaleIsTrue(tc)
            % PV-185a. GMT's -Jq takes the parallel; this was hardwired
            % to 0 - Plate Carree - and a high-latitude window came out
            % stretched by 1/cos(phi), about 2.9x at 70N, the Greenland
            % case, with no way to say otherwise. The claim is exactly
            % that ratio, against 1/cos of the parallel computed here,
            % so it is the trigonometry and not a recorded number.
            plate = geo.crs("equirectangular");
            at70 = geo.crs("equirectangular", StandardParallel = 70);
            [xp, ~] = geo.project(1, 70, plate);
            [xs, ~] = geo.project(1, 70, at70);
            tc.verifyEqual(xp / xs, 1 / cosd(70), 'RelTol', 1e-12);
            % "The scale is true there" means the linear scale is
            % ISOTROPIC at the parallel - h = k = 1 - not that a degree
            % of longitude is drawn as long as a degree of latitude,
            % which is what the first version of this asserted and is
            % false: the ground distances differ by cos(phi).
            %   k = (dx/dlam) / cos(phi) = cos(sp) / cos(phi),  h = 1
            % so k is 1 exactly at phi = sp, and only there. Measured
            % from the projection rather than restated:
            d = 1e-6;
            kAt = @(phi) (geo.project(d, phi, at70) - geo.project(-d, phi, at70)) ...
                / (2 * deg2rad(d) * cosd(phi));
            tc.verifyEqual(kAt(70), 1, 'RelTol', 1e-8, ...
                "the parallel is not where the scale is true");
            tc.verifyGreaterThan(abs(kAt(0) - 1), 0.3, ...
                "the premise: the scale must vary away from it");
            % Saying nothing is Plate Carree, as it always was.
            tc.verifyEqual(xp, deg2rad(1), 'RelTol', 1e-12);
            lon = geo.unproject(xs, 0, at70);
            tc.verifyEqual(lon, 1, 'RelTol', 1e-12);
            % And a projection that does not read it still refuses it.
            tc.verifyError(@() geo.crs("mollweide", StandardParallel = 30), ...
                'geo:crs:ParallelNotUsed');
        end

        function equalEarthAgreesWithProjAndIsEqualArea(tc)
            % PV-184. Oracle O4: PROJ's own eqearth, through the
            % mirror, which compared 4000 random points and recorded the
            % worst disagreement. That number is loaded rather than
            % restated - no number this project asserts comes from a
            % document - and the same claim is then checked HERE on the
            % published closed form, so a MATLAB-side transcription
            % error cannot hide behind a green mirror.
            m = tc.loadMirrorReference("projection_equal_earth_pv184");
            tc.verifyLessThan(m.vs_O4_max_abs_x, 1e-14);
            tc.verifyLessThan(m.vs_O4_max_abs_y, 1e-14);
            crs = geo.crs("equalearth");
            % theta at the pole is pi/3, so y(90) is a closed form: the
            % polynomial evaluated there, and x(0,0) is exactly 0.
            th = pi / 3;
            a = [1.340264, -0.081106, 0.000893, 0.003796];
            yPole = th * (a(1) + a(2) * th^2 + a(3) * th^6 + a(4) * th^8);
            [x0, y0] = geo.project(0, 0, crs);
            [~, yp] = geo.project(0, 90, crs);
            tc.verifyEqual([x0 y0], [0 0], 'AbsTol', 1e-15);
            tc.verifyEqual(yp, yPole, 'AbsTol', 1e-14);
            % THE PROPERTY IT EXISTS FOR, measured here from the
            % Jacobian and not taken from the paper: area scale 1
            % everywhere. The mirror read 1.3e-6, which is the
            % difference step; the bound is that step, not a taste.
            rng = 1e-6;
            lon = -170:17:170;  lat = -85:11:85;
            [LO, LA] = meshgrid(lon, lat);
            s = tc.areaScale(LO, LA, crs, rng);
            tc.verifyAndRecord(max(abs(s(:) - 1)), 1e-5, ...
                "Equal Earth area scale", "ratio");
            % And the contrast the row exists for, from the mirror:
            % Robinson inflates 1.92x at 80N and shrinks to 0.82 at the
            % equator - a 2.35x swing a mass field would inherit.
            tc.verifyGreaterThan(m.robinson_area_scale_at_80N ...
                / m.robinson_area_scale_at_0N, 2, ...
                "the premise: Robinson's area scale must vary");
        end

        function publishedPointValuesReproduce(tc)
            % Oracle O1, Snyder 1987, via the mirror.
            ref = tc.loadMirrorReference("mercator_y_at_lat35");
            [~, y] = geo.project(0, 35, geo.crs("mercator"));
            tc.verifyAndRecord(abs(y - ref.measured), 1e-12, ...
                "Mercator y(35) vs mirror", "");

            cx = tc.loadMirrorReference("lcc_x_at_35N_75W");
            cy = tc.loadMirrorReference("lcc_y_at_35N_75W");
            [x, y] = geo.project(-75, 35, tc.crsLcc3345);
            tc.verifyAndRecord(max(abs(x - cx.measured), ...
                abs(y - cy.measured)), 1e-12, ...
                "LCC Snyder p.296 point vs mirror", "");
        end

        function thePolarStereographicValueTheHandoverGotWrong(tc)
            % PV-002: the handover said 0.6116372, which matches no
            % evaluation of any formula in either model. The measured
            % value is 0.3430474163 and PROJ confirms it to 1e-10.
            ref = tc.loadMirrorReference("polarstereo_rho_lat70_sp71");
            [x, y] = geo.project(0, 70, tc.crsPolarNorth);
            tc.verifyAndRecord(abs(hypot(x, y) - ref.measured), 1e-12, ...
                "polar stereographic rho(70), SP 71, vs mirror", "");
        end

        function robinsonReproducesItsOwnTableNodes(tc)
            % Robinson IS its table, so the nodes are the reference and
            % PROJ is not: PROJ interpolates the same table differently
            % and agrees only to 8.9e-4 (mirror limit L5).
            T = geo.internal.robinson("table");
            worst = 0;
            for i = 1:size(T, 1)
                worst = max([worst, ...
                    abs(geo.internal.robinson("x", T(i,1)) - T(i,2)), ...
                    abs(geo.internal.robinson("y", T(i,1)) - T(i,3))]);
            end
            tc.verifyAndRecord(worst, 1e-12, ...
                "Robinson PCHIP reproduces its own nodes", "");
        end

        function hammerReachesItsAnalyticLimit(tc)
            % x -> 2*sqrt(2) as lon -> 180 at the equator.
            x = geo.project(179.999, 0, geo.crs("hammer"));
            tc.verifyAndRecord(abs(x - 2*sqrt(2)), 1e-4, ...
                "Hammer x limit at the equator", "");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'precision'})

        function everyProjectionRoundTrips(tc)
            % The suite that exists only because v2 has an inverse at all
            % (F5). 10 000 quasi-random in-domain points per projection.
            rng(42, 'twister');
            for p = geo.internal.projectionNames()
                c = tc.crsFor(p);
                [lon, lat] = tc.samplesFor(p);
                [x, y] = geo.project(lon, lat, c);
                [lo, la] = geo.unproject(x, y, c);
                ok = isfinite(x) & isfinite(y) & isfinite(lo);
                tc.verifyGreaterThan(sum(ok), 1000, sprintf( ...
                    '%s: too few in-domain samples to mean anything', p));
                err = max(max(abs(geo.wrapLongitude(lo(ok) - lon(ok), 0))), ...
                          max(abs(la(ok) - lat(ok))));
                tc.verifyAndRecord(err, tc.roundTripTol(p), ...
                    "round trip, " + p, "deg");
            end
        end

        function mercatorScaleIsSecantOfLatitude(tc)
            % Oracle O3, closed form.
            lat = [0 30 60].';
            s = geo.scaleFactors(zeros(3,1), lat, geo.crs("mercator"));
            tc.verifyAndRecord(max(abs(s.k - secd(lat))), 1e-6, ...
                "Mercator k vs sec(lat)", "");
        end

        function equalAreaProjectionsHaveUnitAreaScale(tc)
            lon = [-120 -30 0 45 100].';
            lat = [-60 -20 0 25 55].';
            worst = 0;
            for p = ["mollweide" "hammer" "sinusoidal" "lambert" "albers"]
                s = geo.scaleFactors(lon, lat, tc.crsFor(p));
                worst = max(worst, max(abs(s.AreaScale - 1)));
            end
            tc.verifyAndRecord(worst, 1e-6, ...
                "equal-area AreaScale vs 1, worst of five", "");
        end

        function conformalProjectionsHaveEqualScaleFactors(tc)
            lon = [-120 -30 0 45 100].';
            lat = [-60 -20 0 25 55].';
            worst = 0;
            for p = ["mercator" "stereographic" "lambertconformal"]
                s = geo.scaleFactors(lon, lat, tc.crsFor(p));
                worst = max(worst, max(abs(s.h - s.k)));
            end
            tc.verifyAndRecord(worst, 1e-6, ...
                "conformal |h - k|, worst of three", "");
        end

        function theConicIsTrueOnBothStandardParallels(tc)
            s = geo.scaleFactors([-96; -96], [33; 45], tc.crsLcc3345);
            tc.verifyAndRecord(max(abs(s.k - 1)), 1e-6, ...
                "LCC k on both standard parallels", "");
        end

        function everyProjectionPreservesOrientation(tc)
            % PV-244. A map must not mirror the Earth: the image of EAST,
            % turned toward the image of NORTH, turns counter-clockwise.
            % The statistic is the sine of that angle, det(J) divided by
            % the two column norms - scale-free, 1 for a conformal map,
            % NEGATIVE for a reflection. Oracle O3 (an analytic invariant,
            % no file). obliquemercator read about -1 here before PV-244:
            % PV-183 had certified it against PROJ's omerc with no_rot,
            % whose skew axes are themselves left-handed, so a SIGNED
            % comparison still could not see it. Every earlier oblique
            % point is sign-blind (v = 0 on the equator, hypot-based
            % conformality, axes compared up to their sign).
            d = 1e-4;     % degrees: J's rounding is ~1e-12 relative, far
                          % below the 1e-3 floor asserted, and d is small
                          % enough that no sample's stencil leaves the domain
            for name = geo.internal.projectionNames()
                c = tc.crsFor(name);
                lat0 = c.CenterLatitude;
                if isnan(lat0), lat0 = 0; end
                lon = c.CenterLongitude + [5 -10 20 -25];
                lat = min(max(lat0 + [5 15 -10 -20], -80), 80);
                [x0, y0] = geo.project(lon, lat, c);
                [xe, ye] = geo.project(lon + d, lat, c);
                [xn, yn] = geo.project(lon, lat + d, c);
                e = [xe - x0; ye - y0];
                n = [xn - x0; yn - y0];
                s = (e(1, :) .* n(2, :) - e(2, :) .* n(1, :)) ...
                    ./ (vecnorm(e) .* vecnorm(n));
                ok = isfinite(s);
                tc.assertGreaterThanOrEqual(nnz(ok), 3, name + ": premise - " ...
                    + "fewer than three samples projected");
                tc.verifyAndRecord(min(s(ok)), 1e-3, ...
                    "orientation sin(east->north), " + name, "", ">");
            end
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function degeneraciesConstructedFromTheAlgebra(tc)
            % Not "near" the singularity: exactly on it, derived rather
            % than approached.
            % Gnomonic at exactly 90 degrees: cosc is identically zero.
            g = geo.crs("gnomonic", CenterLatitude = 0);
            x = geo.project(90, 0, g);
            tc.verifyTrue(isnan(x), 'gnomonic at cosc = 0 exactly');
            % Azimuthal equidistant at the exact antipode.
            a = geo.crs("azimuthalequidistant", CenterLatitude = 40);
            xa = geo.project(180, -40, a);
            tc.verifyTrue(isnan(xa), 'the antipode is a whole circle');
            % Mollweide exactly at the poles: theta is assigned, not solved.
            [xm, ym] = geo.project([0 0], [-90 90], geo.crs("mollweide"));
            tc.verifyTrue(all(isfinite(ym)), 'the poles are on the map');
            tc.verifyEqual(abs(ym), [sqrt(2) sqrt(2)], 'AbsTol', 1e-12);
            tc.verifyEqual(xm, [0 0], 'AbsTol', 1e-12);
        end

        function scaleFactorsReturnNaNOnADomainBoundary(tc)
            % Mirror limit L7, asserted rather than discovered later by
            % geo.scalebar. A central difference at the edge steps
            % outside, geo.project returns NaN there, and NaN propagates.
            % MORE PRECISELY THAN THE MIRROR RECORDED IT: the MERIDIAN
            % scale h is NaN, because its central difference steps in
            % latitude and lands outside the limit. The PARALLEL scale k
            % steps in longitude, stays inside, and is finite. So the
            % boundary yields a HALF-DEFINED result rather than a wholly
            % NaN one, which is worse for a caller that checks only one
            % of them - and is why geo.scalebar must sample strictly
            % inside its extent rather than merely test for NaN.
            s = geo.scaleFactors(0, 85, geo.crs("mercator"));
            tc.verifyTrue(isnan(s.h), ...
                'the meridian difference steps outside the domain');
            tc.verifyTrue(isnan(s.AreaScale) && isnan(s.OmegaDeg), ...
                'anything built from h inherits the NaN');
            tc.verifyTrue(isfinite(s.k), ...
                ['and k does NOT - the boundary is half-defined, which ' ...
                 'is the trap: a caller testing only k sees nothing wrong']);
            sIn = geo.scaleFactors(0, 84.9, geo.crs("mercator"));
            tc.verifyTrue(isfinite(sIn.h) && isfinite(sIn.k), ...
                'and just inside, both are finite');
        end

        function winkelTripelNaNsWhatItCannotInvert(tc)
            % PV-010. Without the residual check the mirror returned
            % errors up to 174 degrees that looked like successes, on
            % about 0.8% of a uniform sample near the antimeridian.
            rng(42, 'twister');
            c = geo.crs("winkeltripel");
            lon = rand(1, 10000) * 358 - 179;
            lat = rand(1, 10000) * 178 - 89;
            [x, y] = geo.project(lon, lat, c);
            [lo, ~] = geo.unproject(x, y, c);
            frac = mean(isnan(lo));
            tc.verifyLessThan(frac, 0.05, ...
                'the divergence band is narrow, not the whole map');
            ok = isfinite(lo);
            err = max(abs(geo.wrapLongitude(lo(ok) - lon(ok), 0)));
            tc.verifyAndRecord(err, 1e-9, ...
                "Winkel Tripel: error among points it CLAIMS to invert", ...
                "deg");
        end

        function anEmptyInputSurvives(tc)
            [x, y] = geo.project([], [], geo.crs("mollweide"));
            tc.verifyEmpty(x);
            tc.verifyEmpty(y);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'vectorisation'})

        function batchedProjectionIsBitIdenticalToScalarCalls(tc)
            % Elementwise arithmetic, so bit-identity is the right claim.
            rng(42, 'twister');
            lon = rand(1, 500) * 358 - 179;
            lat = rand(1, 500) * 178 - 89;
            for p = ["mollweide" "robinson" "lambertconformal"]
                c = tc.crsFor(p);
                [bx, by] = geo.project(lon, lat, c);
                sx = zeros(1, 500);
                sy = zeros(1, 500);
                for i = 1:500
                    [sx(i), sy(i)] = geo.project(lon(i), lat(i), c);
                end
                tc.verifyTrue(isequaln(bx, sx) && isequaln(by, sy), ...
                    sprintf('%s: batched must equal scalar bitwise', p));
            end
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function theStandardParallelNamesTheMemberAndTheScalesReciprocate(tc)
            % PV-184, and the two identities that make this family worth
            % having. Both are exact in the algebra, so neither needs an
            % oracle and neither needs a tolerance beyond the difference
            % step's own roundoff.
            %
            % ONE: h * k = 1 EVERYWHERE. The meridians shrink by cos(sp)
            % and the parallels stretch by its reciprocal, so the product
            % is 1 at every latitude and every standard parallel. That is
            % the equal-area property itself, and it is the whole reason
            % the row exists - robinson, the projection a user reaches
            % for instead, runs an area scale of 0.82 at the equator
            % against 1.92 at 80N, a 2.35x swing across one map that a
            % mass field inherits.
            %
            % TWO: k = 1 AT THE STANDARD PARALLEL, and h is NOT. h is
            % 1/cos(sp) there. A point asserting both scales true at the
            % standard parallel would be asserting the wrong half of the
            % pair, and it would pass on a projection that was not
            % equal-area at all.
            d = 1e-6;
            [LO, LA] = meshgrid(-170:20:170, -80:10:80);
            for sp = [0 30 45]
                crs = geo.crs("cylindricalequalarea", ...
                    StandardParallel = sp);
                [x1, ~] = geo.project(LO + d, LA, crs);
                [x0, ~] = geo.project(LO - d, LA, crs);
                [~, y3] = geo.project(LO, LA + d, crs);
                [~, y2] = geo.project(LO, LA - d, crs);
                k = ((x1 - x0) / (2 * d)) ./ (deg2rad(1) * cosd(LA));
                h = ((y3 - y2) / (2 * d)) / deg2rad(1);
                tag = sprintf('standard parallel %g', sp);
                % 1e-6 bounds the central difference's own roundoff at a
                % 1e-6 step, the ceiling acceptance.json asserts for the
                % mirror's area-scale residual on this family; the
                % product is 1 exactly in the algebra.
                tc.verifyLessThan(max(abs(h(:) .* k(:) - 1)), 1e-6, ...
                    tag + ": h * k is not 1, so it is not equal-area");
                [xa, ~] = geo.project(-d, sp, crs);
                [xb, ~] = geo.project(d, sp, crs);
                kAt = (xb - xa) / (2 * deg2rad(d)) / cosd(sp);
                tc.verifyEqual(kAt, 1, tag + ": the parallel scale " + ...
                    "is not true at the standard parallel", ...
                    AbsTol = 1e-6);
            end
            % AND AN OMITTED PARALLEL IS LAMBERT'S, bit for bit - the
            % same convention equirectangular uses for Plate Carree
            % (PV-185a), so an omission is a documented member of the
            % family rather than a fallback.
            a = geo.crs("cylindricalequalarea");
            b = geo.crs("cylindricalequalarea", StandardParallel = 0);
            [xa2, ya2] = geo.project([-170 0 170], [-80 0 80], a);
            [xb2, yb2] = geo.project([-170 0 170], [-80 0 80], b);
            tc.verifyEqual([xa2 ya2], [xb2 yb2], ...
                "an omitted standard parallel is not Lambert's " + ...
                "variant to the bit", AbsTol = 0);
        end

        function theThreeObliqueFormsNameOneEquator(tc)
            % PV-183's metamorphic half, which needs no oracle and is the
            % claim most likely to be wrong: a centre and an AZIMUTH, a
            % centre and a SECOND POINT, and the POLE outright are one
            % fact said three ways. Asserted BETWEEN THE AXES, because a
            % great circle has two poles and the forms need not pick the
            % same one - comparing the poles read 180 degrees in the
            % mirror, which was that flip and not a disagreement.
            lonc = 10;  latc = 45;  az = 30;
            pA = geo.internal.obliquePole(lonc, latc, Azimuth = az);
            % A second point ON the equator pA defines: walk along it.
            crs = geo.crs("obliquemercator", CenterLongitude = lonc, ...
                CenterLatitude = latc, Azimuth = az);
            [u, ~] = geo.project(lonc, latc, crs);
            [lon2, lat2] = geo.unproject(u + 0.3, 0, crs);
            pB = geo.internal.obliquePole(lonc, latc, SecondPoint = [lon2 lat2]);
            pC = geo.internal.obliquePole(0, 0, Pole = pA);
            axis = @(p) [cosd(p(2)) * cosd(p(1)), cosd(p(2)) * sind(p(1)), sind(p(2))];
            sep = @(p, q) acosd(min(abs(dot(axis(p), axis(q))), 1));
            tc.verifyEqual(sep(pA, pB), 0, 'AbsTol', 1e-5, ...
                "centre+azimuth and two points name different equators");
            tc.verifyEqual(sep(pA, pC), 0, 'AbsTol', 1e-12);
            % And the second point really is ON it.
            [~, vB] = geo.project(lon2, lat2, crs);
            tc.verifyEqual(vB, 0, 'AbsTol', 1e-9);
        end

        function shiftingTheCentralMeridianShiftsTheData(tc)
            % THE PROPERTY F2 VIOLATED, and the reason this test exists.
            % Not bitwise: the two paths wrap at different points, so
            % eps-level it is.
            rng(42, 'twister');
            lon = rand(1, 2000) * 300 - 150;
            lat = rand(1, 2000) * 160 - 80;
            for p = ["robinson" "mollweide" "hammer" "sinusoidal"]
                a = tc.stack(geo.project(lon, lat, geo.crs(p)));
                b = tc.stack(geo.project(lon + 40, lat, ...
                    geo.crs(p, CenterLongitude = 40)));
                tc.verifyAndRecord(max(abs(b - a)), 1e-12, ...
                    "longitude-shift equivariance, " + p, "Earth radii");
            end
        end

        function theInverseIsTheInverseFromTheOtherSide(tc)
            % Round-tripping the IMAGE, not the sphere: start from x,y,
            % go back, and forward again.
            rng(42, 'twister');
            c = geo.crs("mollweide");
            lon = rand(1, 3000) * 358 - 179;
            lat = rand(1, 3000) * 178 - 89;
            [x, y] = geo.project(lon, lat, c);
            [lo, la] = geo.unproject(x, y, c);
            [x2, y2] = geo.project(lo, la, c);
            ok = isfinite(x) & isfinite(lo);
            tc.verifyAndRecord(max(max(abs(x2(ok) - x(ok))), ...
                max(abs(y2(ok) - y(ok)))), 1e-9, ...
                "inverse then forward, mollweide", "Earth radii");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function mollweideAgainstEquirectangular(tc)
            tc.assumeSpeedTestsEnabled();
            % PREDICTED - V5 open. Same arrays both sides, which is the
            % stable shape (D-016): only the projection differs.
            % Mollweide runs a Newton iteration where equirectangular is
            % two multiplications, so the honest expectation is large.
            rng(42, 'twister');
            lon = rand(1, 1e6) * 358 - 179;
            lat = rand(1, 1e6) * 178 - 89;
            tc.assertRatioBudget( ...
                @() geo.project(lon, lat, geo.crs("mollweide")), ...
                @() geo.project(lon, lat, geo.crs("equirectangular")), ...
                90, 30, ...
                "project mollweide / equirectangular, N=1e6 [PREDICTED]");
        end

        function theInverseCostsWhatTheForwardCosts(tc)
            tc.assumeSpeedTestsEnabled();
            % PREDICTED - V5. Closed forms both ways on the same arrays.
            rng(42, 'twister');
            lon = rand(1, 1e6) * 358 - 179;
            lat = rand(1, 1e6) * 178 - 89;
            c = geo.crs("mollweide");
            [x, y] = geo.project(lon, lat, c);
            tc.assertRatioBudget( ...
                @() geo.unproject(x, y, c), ...
                @() geo.project(lon, lat, c), ...
                6, 2, "unproject / project, mollweide, N=1e6 [PREDICTED]");
        end
    end

    % ==================================================================
    methods (Access = private)
        function c = crsFor(~, name)
            %CRSFOR  A valid CRS per projection, in one place.
            switch name
                case "lambertconformal"
                    c = geo.crs(name, CenterLongitude = -96, ...
                        CenterLatitude = 23, StandardParallel = 33, ...
                        StandardParallel2 = 45);
                case "albers"
                    c = geo.crs(name, CenterLongitude = -96, ...
                        CenterLatitude = 23, StandardParallel = 29.5, ...
                        StandardParallel2 = 45.5);
                case "polarstereographic"
                    c = geo.crs(name, StandardParallel = 71);
                case "obliquemercator"
                    % PV-183: defined BY its oblique equator, so it
                    % cannot be built without one.
                    c = geo.crs(name, CenterLongitude = 10, ...
                        CenterLatitude = 45, Azimuth = 30);
                case {"lambert", "stereographic", "orthographic", ...
                      "azimuthalequidistant", "gnomonic"}
                    c = geo.crs(name, CenterLatitude = 40);
                otherwise
                    c = geo.crs(name);
            end
        end

        function [lon, lat] = samplesFor(~, name)
            %SAMPLESFOR  In-domain samples, per projection.
            n = 10000;
            lon = rand(1, n) * 358 - 179;
            lat = rand(1, n) * 178 - 89;
            switch name
                case "mercator"
                    lat = rand(1, n) * 168 - 84;
                case "polarstereographic"
                    lat = rand(1, n) * 79 + 10;
            end
        end

        function t = roundTripTol(tc, name)
            %ROUNDTRIPTOL  1e-9, except where a projection earned better.
            t = tc.TolRoundTrip;
            if name == "lambert"
                % Measured 4.6e-9 in the mirror: asin conditioning at the
                % antipodal rim, inherent to the projection (PV-010).
                t = tc.TolRoundTripLambert;
            end
        end

        function v = stack(~, x)
            v = x(:);
        end
    end
    methods (Static, Access = private)
        function s = areaScale(lon, lat, crs, d)
            %AREASCALE  The Jacobian's area scale, per degree squared.
            [x1, y1] = geo.project(lon + d, lat, crs);
            [x0, y0] = geo.project(lon - d, lat, crs);
            [x3, y3] = geo.project(lon, lat + d, crs);
            [x2, y2] = geo.project(lon, lat - d, crs);
            j = abs(((x1 - x0) / (2 * d)) .* ((y3 - y2) / (2 * d)) ...
                - ((x3 - x2) / (2 * d)) .* ((y1 - y0) / (2 * d)));
            s = j * (180 / pi)^2 ./ cosd(lat);
        end
    end
end
