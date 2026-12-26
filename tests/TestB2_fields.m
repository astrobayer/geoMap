classdef TestB2_fields < GeoMapTestCase
%TESTB2_FIELDS  Stage B.2: statistics, ticks, regridding, hillshading.
%
%   DESCRIPTION
%     The five L1 functions that operate on fields rather than
%     coordinates. Three of them carry a v1 defect repair with a pinned
%     regression: F10 (biased percentile), F16 (nearest-snap ticks) and
%     F4 (non-periodic regrid).
%
%   ACCURACY
%     TolMass is READ FROM THE MIRROR, never written here: handover debt
%     V7 forbade asserting the document's 1e-12 guess, and the measured
%     floor at production size sets the number instead.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestB2");
%
%   LIMITATIONS
%     Conservative regridding is asserted at a reduced grid size for
%     runtime; the production-size floor is the mirror's measurement, and
%     this suite asserts against that number rather than re-measuring it.
%
%   See also GEO.QUANTILE, GEO.REGRID, GEO.HILLSHADE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.quantile" "geo.symmetricLimits" ...
                            "geo.niceTicks" "geo.regrid" "geo.hillshade"]
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function aSignedShadeLeavesFlatGroundAlone(tc)
            % PV-188, and it is the whole of what this pair repairs. The
            % shipped one-sided shade cannot rise above the unshaded
            % colour, so LEVEL ground is darkened before any relief is
            % drawn: 0.8096 at the default light elevation, 0.6750 at 30
            % degrees. Every colour in the map is that far down, which is
            % why the colormap's promise is not kept and why raising
            % Ambient to 0.85 appeared to help in the G.6 reading.
            lon = -5:0.25:5;
            lat = (40:0.25:50).';
            flat = zeros(numel(lat), numel(lon));
            for el = [30 45 60]
                s = geo.hillshade(lon, lat, flat, Elevation = el);
                tc.verifyEqual(s(5, 5), 0.35 + 0.65 * sind(el), 'RelTol', 1e-12, ...
                    sprintf("the one-sided pedestal moved at elevation %d", el));
                z = geo.hillshade(lon, lat, flat, Elevation = el, Range = "signed");
                tc.verifyEqual(z(5, 5), 0, 'AbsTol', 1e-15, ...
                    "a signed shade must be zero on flat ground");
            end
            [LON, LAT] = meshgrid(lon, lat);
            topo = 300 * exp(-(LON.^2 / 4 + (LAT - 45).^2 / 4));
            r = geo.hillshade(lon, lat, topo, Range = "signed");
            tc.verifyLessThan(min(r(:)), 0, "a signed shade must darken somewhere");
            tc.verifyGreaterThan(max(r(:)), 0, "and lighten somewhere");
            tc.verifyGreaterThanOrEqual(min(r(:)), -1);
            tc.verifyLessThanOrEqual(max(r(:)), 1);
        end

        function illuminationMovesSaturationAndValueButNeverHue(tc)
            % PV-187. The row said the multiply shifts hue where GMT does
            % not; the mirror measured the multiply preserving hue to
            % 1.5e-12 degrees AND saturation to 1.4e-16 - it scales V
            % alone - so the row was amended. Asserted here is what is
            % true of the new path: hue untouched, GMT's limits reached
            % exactly, zero the identity, and the move invertible given
            % the intensity, which is the property the multiply was
            % chosen for and which had to survive.
            m = tc.loadMirrorReference("hillshade_illumination_pv187_pv188");
            tc.verifyLessThan(m.multiply_max_hue_shift_deg, 1e-9);
            tc.verifyLessThan(m.hsv_invertible_max_abs_error, 1e-10);
            rng(7);
            rgb = rand(4000, 3);
            inten = rand(4000, 1) * 2 - 1;
            lit = geo.internal.illuminate(rgb, inten);
            hue = @(c) rgb2hsv(c) * [360; 0; 0];
            tc.verifyLessThan(max(abs(mod(hue(lit) - hue(rgb) + 180, 360) - 180)), ...
                1e-9, "illumination moved the hue");
            tc.verifyEqual(geo.internal.illuminate(rgb, zeros(4000, 1)), rgb, ...
                'AbsTol', 1e-14, "zero intensity is not the identity");
            dark = rgb2hsv(geo.internal.illuminate([0.2 0.4 0.8], -1));
            bright = rgb2hsv(geo.internal.illuminate([0.2 0.4 0.8], 1));
            tc.verifyEqual(dark(2:3), [1 0.3], 'AbsTol', 1e-12);
            tc.verifyEqual(bright(2:3), [0.1 1], 'AbsTol', 1e-12);
            tc.verifyError(@() geo.internal.illuminate(rgb, [1 2 3]), ...
                'geo:illuminate:SizeMismatch');
        end

        function theBiasedPercentileIsPinned(tc)
            % F10. v1 used round(p/100*n) as an INDEX, so it could not
            % return a value between two samples at all: the median of
            % [1 2] came back as 1.
            tc.verifyEqual(geo.quantile([1 2], 50), 1.5, 'AbsTol', 0);
            tc.verifyEqual(geo.quantile([1 2 3 4], [0 100]), [1 4]);
        end

        function quantileIgnoresGapsAndRejectsBadPercentages(tc)
            tc.verifyEqual(geo.quantile([1 NaN 2 Inf], 50), 1.5, ...
                'AbsTol', 1e-12);
            tc.verifyTrue(isnan(geo.quantile([NaN NaN], 50)), ...
                'no finite element means no quantile, not zero');
            tc.verifyError(@() geo.quantile([1 2], 101), ...
                'geo:quantile:PercentOutOfRange');
            tc.verifyError(@() geo.quantile([1 2], -1), ...
                'geo:quantile:PercentOutOfRange');
        end

        function symmetricLimitsStraddleZero(tc)
            L = geo.symmetricLimits([-3 1 2 50], 98);
            tc.verifyEqual(L(1), -L(2), 'AbsTol', 0, ...
                'zero must sit exactly in the middle of a diverging ramp');
            tc.verifyEqual(geo.symmetricLimits(zeros(1, 10)), [-0.5 0.5], ...
                'a degenerate field gets a visibly arbitrary range');
        end

        function theNearestSnapIsPinned(tc)
            % F16, at the span the probe measured as v1's worst: 45
            % degrees, where nearest-snap gives step 5 and TEN lines
            % against a target of six. The ceiling policy gives 10.
            t = geo.niceTicks(0, 45, Mode = "graticule");
            tc.verifyEqual(min(diff(t)), 10, 'AbsTol', 1e-12);
            tc.verifyLessThanOrEqual(numel(t) - 1, 6, ...
                'the ceiling policy can undershoot the target, never overshoot');
        end

        function bothRejectedNeighboursAreAsserted(tc)
            % The step below would overshoot the count; the step above
            % would undershoot it more than necessary. Asserting only the
            % chosen value would pass for a table with the wrong contents.
            set = [0.1 0.2 0.25 0.5 1 2 3 5 10 15 20 30 45 60 90];
            step = min(diff(geo.niceTicks(0, 45, Mode = "graticule")));
            k = find(set == step, 1);
            tc.verifyLessThan(set(k-1), 45/6, ...
                'the next step down is below the ideal, so it is rejected');
            tc.verifyGreaterThanOrEqual(step, 45/6, ...
                'the chosen step is at or above the ideal');
        end

        function anEmptyRangeIsRejected(tc)
            tc.verifyError(@() geo.niceTicks(5, 5), ...
                'geo:niceTicks:EmptyRange');
            tc.verifyError(@() geo.niceTicks(5, 1), ...
                'geo:niceTicks:EmptyRange');
        end

        function regridRefusesWhatItCannotHandle(tc)
            G = tc.simpleGrid();
            tc.verifyError(@() geo.regrid(geo.track([1 2], [1 2]), ...
                1:3, (1:3).'), 'geo:regrid:NotAGrid');
            % A non-uniform axis cannot yield cell edges by bisection.
            Gnu = geo.grid([0 1 2 5], (0:3).', zeros(4, 4));
            tc.verifyError(@() geo.regrid(Gnu, 0:2, (0:2).', ...
                Method = "conservative"), 'geo:regrid:NonUniformAxis');
        end

        function theAuxDerivativeIsWhatTheStatisticsAreDerivedFrom(tc)
            % PV-190b's contract on the hillshade side. AUX.Derivative is
            % what a panel pools; the statistics the single call derives
            % for itself must be those of that same array through the
            % one authority, or the panel would share numbers the tiles
            % never used.
            lat = (-10:1:10).'; lon = -10:1:10;
            z = 300 * peaks(numel(lat));
            for kind = ["laplace" "cauchy"]
                [~, aux] = geo.hillshade(lon, lat, z, ZFactor = 1, Normalize = kind);
                [o, s] = geo.internal.normalizeStatistics(aux.Derivative, kind);
                explicit = geo.hillshade(lon, lat, z, ZFactor = 1, ...
                    Normalize = kind, NormalizeOffset = o, NormalizeSigma = s);
                derived = geo.hillshade(lon, lat, z, ZFactor = 1, Normalize = kind);
                tc.verifyEqual(explicit, derived, ...
                    "handing back the derived statistics changed the shade, " + kind);
            end
        end

        function normalisationIsOffByDefaultAndTouchesNothingWhenOff(tc)
            % D-063. The default is "none", and under "none" the other
            % three options must be INERT: a call that sets them with
            % Normalize left at its default is bit-identical to a call
            % that never mentions them. An option that changed the answer
            % while nominally off would be the silently-applied cousin of
            % the silently-ignored option PV-185b removed.
            lat = (-5:1:5).'; lon = -5:1:5;
            z = 300 * peaks(numel(lat));
            a = geo.hillshade(lon, lat, z);
            b = geo.hillshade(lon, lat, z, NormalizeAmplitude = 0.6, ...
                NormalizeOffset = 0.1, NormalizeSigma = 2);
            tc.verifyEqual(b, a, "the normalisation options acted while off");
            c = geo.hillshade(lon, lat, z, Normalize = "laplace", ...
                NormalizeAmplitude = 0.6);
            tc.verifyGreaterThan(max(abs(c(:) - a(:))), 1e-6, ...
                "Normalize was accepted and then dropped");
        end

        function hillshadeRejectsAMismatchedTopography(tc)
            tc.verifyError(@() geo.hillshade(1:5, (1:3).', zeros(5, 3)), ...
                'geo:hillshade:SizeMismatch');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function theGraticuleLadderIsGMTs(tc)
            % PV-170. The oracle is GMT's documented ladder, not a
            % computation: below a degree the steps are minutes and
            % seconds - 1, 2, 3, 5, 10, 15, 20, 30 of each - then the
            % degree rungs that divide a circle and a right angle. Two
            % claims: the two-degree window that IS the regional GRACE
            % case steps in 20 minutes, not 0.5 degrees; and every step
            % chosen across five decades of span is a member of that list.
            gmt = [[1 2 3 5 10 15 20 30] / 3600, [1 2 3 5 10 15 20 30] / 60, ...
                   1 2 3 5 10 15 20 30 45 60 90];
            t = geo.niceTicks(0, 2, Mode = "graticule");
            tc.verifyEqual((t(2) - t(1)) * 60, 20, 'AbsTol', 1e-9, "a 2-degree window");
            for span = [0.01 0.05 0.3 1 4 25 120 360]
                t = geo.niceTicks(0, span, Mode = "graticule");
                step = t(2) - t(1);
                tc.verifyTrue(any(abs(gmt - step) < 1e-12), ...
                    sprintf("span %g chose %g, not on GMT's ladder", span, step));
            end
        end

        function conservativeRegriddingConservesMass(tc)
            % V7's number, read from the mirror rather than written here.
            rng(42, 'twister');
            ls = -179.5:179.5;
            as = (-89.5:89.5).';
            Z = 30 * sin(3*as*pi/180) .* cos(2*ls*pi/180) + randn(180, 360);
            G = geo.grid(ls, as, Z);
            ld = -177:6:177;
            ad = (-87:6:87).';
            G2 = geo.regrid(G, ld, ad, Method = "conservative");
            rel = abs(tc.mass(G2) - tc.mass(G)) / abs(tc.mass(G));
            tc.verifyAndRecord(rel, tc.TolMass, ...
                "conservative regrid mass closure", "relative");
        end

        function theSeamDefectIsPinnedAtBothEnds(tc)
            % F4. v1 returned the value AT the hull edge for a query past
            % it - silently, with no NaN. Measured on the installed v1 at
            % longitude 179.5, which is the end the obvious test misses.
            lon = 0:359;
            Z = repmat(cosd(lon), 3, 1);
            G = geo.grid(lon, (-1:1).', Z);
            G2 = geo.regrid(G, [-0.5 179.5], (-0.5:1:0.5).');
            tc.verifyAndRecord(abs(G2.Z(1,1) - (cosd(359)+cosd(0))/2), ...
                1e-12, "F4 seam at lon -0.5", "");
            tc.verifyAndRecord(abs(G2.Z(1,2) - (cosd(179)+cosd(180))/2), ...
                1e-12, "F4 seam at lon 179.5", "");
        end

        function percentileLimitsAreThePercentilesNamed(tc)
            % PV-273. [2 98] gave the 0.02th and 0.98th percentiles. The
            % two renderers agreed with each other all along, which is
            % why nothing noticed; 0:100 has its percentiles by eye.
            o = struct('CLim', [NaN NaN], 'Divergent', false, ...
                'CLimMode', "percentile", 'CLimPercentile', [2 98]);
            Z = [0:100, NaN];
            tc.verifyEqual(geo.internal.resolveCLim(o, Z), [2 98]);
            o.CLimPercentile = [25 50];
            tc.verifyEqual(geo.internal.resolveCLim(o, Z), [25 50]);
        end

        function topographyIsRegriddedWithItsField(tc)
            % PV-272. geo.regrid dropped Topo, so a map of the result
            % lost its relief. Affine in lon and lat, bilinear is exact.
            lon = 0:2:20;
            lat = (-10:2:10).';
            topo = 3 * lon + 2 * lat;
            G = geo.grid(lon, lat, lon - lat, Topo = topo);
            lonQ = 1:3:19;
            latQ = (-9:3:9).';
            R = geo.regrid(G, lonQ, latQ, Method = "bilinear");
            % 1e-12: a few ulp of values up to 80.
            tc.verifyEqual(R.Topo, 3 * lonQ + 2 * latQ, AbsTol = 1e-12);
            tc.verifyEqual(R.Z, lonQ - latQ, AbsTol = 1e-12);
            G.Topo = [];
            tc.verifyEmpty(geo.regrid(G, lonQ, latQ).Topo);
        end

        function flatTerrainShadesAnalytically(tc)
            % Exact closed form, so machine precision is the tolerance.
            s = geo.hillshade(linspace(-10,10,21), (-1:1).', zeros(3,21), ...
                Elevation = 45, Ambient = 0.35);
            want = 0.35 + 0.65 * sind(45);
            tc.verifyAndRecord(max(abs(s(:) - want)), 1e-14, ...
                "flat-terrain shade vs analytic", "");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'precision'})

        function theSphericalMetricIsPresent(tc)
            % THE TEST THAT CATCHES A MISSING cos(lat). The same east-west
            % ramp is physically steeper near the pole because a degree of
            % longitude is shorter there. No oracle supplies this - GDAL
            % has no per-row spacing (mirror limit L10) - so it is checked
            % analytically.
            r = tc.metricSlope(60) / tc.metricSlope(0);
            tc.verifyAndRecord(abs(r - 2) / 2, 1e-5, ...
                "hillshade metric ratio, lat 60 / lat 0", "relative");
        end

        function normalisationMatchesItsClosedFormsAtOneSigma(tc)
            % PV-189. A ramp rising to the north, lit from the south, has
            % a directional derivative that is CONSTANT in the interior
            % and known exactly: the Horn kernel is exact on a plane and
            % dy = R*dlat is the same on every row. With the offset fixed
            % at 0 and the sigma fixed at that value, d/sigma = 1
            % everywhere, and the shade is the closed form the mirror
            % froze (mirror/geomap_mirror/hillshade.py, check_normalisation
            % -> value_at_one_sigma_expected):
            %   laplace  amp*(1 - exp(-sqrt(2)))   = 0.454129959 at amp 0.6
            %   cauchy   (2*amp/pi)*atan(1)        = 0.3 exactly
            % ZFactor is given explicitly: "auto" would rescale the ramp
            % and the known gradient with it.
            lat = (0:0.5:10).';
            lon = 0:0.5:10;
            R = 6371.0072;
            dy = R * 1000 * (0.5 * pi / 180);
            k = 25;                                   % metres per row
            z = k * (0:numel(lat) - 1).' * ones(1, numel(lon));
            g = k / dy;                               % the derivative, exact
            amp = 0.6;
            A = 0.35;
            for kind = ["laplace" "cauchy"]
                if kind == "laplace"
                    gn = amp * (1 - exp(-sqrt(2)));
                else
                    gn = (2 * amp / pi) * atan(1);
                end
                want = A + (1 - A) * (0.5 + 0.5 * gn / amp);
                s = geo.hillshade(lon, lat, z, Azimuth = 180, ZFactor = 1, ...
                    Ambient = A, Normalize = kind, NormalizeAmplitude = amp, ...
                    NormalizeOffset = 0, NormalizeSigma = g);
                interior = s(2:end - 1, 2:end - 1);
                tc.verifyAndRecord(max(abs(interior(:) - want)), 1e-12, ...
                    "normalised shade at one sigma, " + kind, "shade");
            end
        end

        function theDefaultSigmaIsTheNormTheManualNames(tc)
            % THE NORM CHOICE, PINNED - because every other property
            % survives a swapped norm. The mirror found that first: its
            % invariants (zero at the offset, odd, bounded, monotone, the
            % one-sigma closed form) all held with L1 and L2 exchanged,
            % and the swap was caught only by a tone bound at a 5% margin.
            % So the sigma the code ACTUALLY used is read back by
            % inverting the formula at every interior cell and comparing
            % with the norm it should have used. On the mirror's field L2
            % is 4.8x L1, so a swap cannot pass 1e-9.
            lat = (-30:1:30).';
            lon = -30:1:30;
            z = 400 * peaks(numel(lat));
            R = 6371.0072;
            dy = R * 1000 * (pi / 180);
            dx = R * 1000 * cos(lat * pi / 180) * (pi / 180);
            % the same Horn gradient this function computes, on the same
            % metric, so the directional derivative can be reconstructed
            p = [z(1, :); z; z(end, :)]; p = [p(:, 1), p, p(:, end)];
            kx = [-1 0 1; -2 0 2; -1 0 1] / 8; ky = [-1 -2 -1; 0 0 0; 1 2 1] / 8;
            gx = conv2(p, rot90(kx, 2), 'valid') ./ dx;
            gy = conv2(p, rot90(ky, 2), 'valid') / dy;
            az = 315;
            g = -(gx * sind(az) + gy * cosd(az));
            d = g - mean(g(:));
            amp = 1; A = 0.35;
            l1 = mean(abs(d(:)));
            l2 = sqrt(mean(d(:).^2));
            for kind = ["laplace" "cauchy"]
                s = geo.hillshade(lon, lat, z, Azimuth = az, ZFactor = 1, ...
                    Ambient = A, Normalize = kind, NormalizeAmplitude = amp);
                gn = ((s - A) / (1 - A) - 0.5) * 2 * amp;     % shade -> intensity
                ok = abs(gn) > 0.05 * amp & abs(gn) < 0.95 * amp;
                if kind == "laplace"
                    implied = -sqrt(2) * abs(d(ok)) ./ log(1 - abs(gn(ok)) / amp);
                    want = l1;
                else
                    implied = d(ok) ./ tan(gn(ok) * pi / (2 * amp));
                    want = l2;
                end
                tc.verifyAndRecord(abs(median(implied) - want) / want, 1e-9, ...
                    "implied sigma against the manual's norm, " + kind, "relative");
            end
        end

        function quantileMatchesItsClosedForm(tc)
            % Type 7: h = (n-1)p/100 + 1, interpolated between the
            % neighbouring order statistics.
            v = 1:11;
            for p = [0 10 25 50 75 90 100]
                h = (numel(v) - 1) * p / 100 + 1;
                want = interp1(1:numel(v), v, h);
                tc.verifyEqual(geo.quantile(v, p), want, 'AbsTol', 1e-12, ...
                    sprintf('p = %g', p));
            end
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function aConstantFieldSurvivesBothRegridMethods(tc)
            G = geo.grid(-179.5:179.5, (-89.5:89.5).', 7*ones(180,360));
            for m = ["bilinear" "conservative" "nearest"]
                G2 = geo.regrid(G, -177:6:177, (-87:6:87).', Method = m);
                tc.verifyAndRecord(max(abs(G2.Z(:) - 7)), 1e-12, ...
                    "constant field preserved, " + m, "");
            end
        end

        function anAllNaNSourceGivesAnAllNaNTarget(tc)
            G = geo.grid(-179.5:179.5, (-89.5:89.5).', nan(180,360));
            G2 = geo.regrid(G, -177:6:177, (-87:6:87).', ...
                Method = "conservative");
            tc.verifyTrue(all(isnan(G2.Z(:))), ...
                'no valid overlap must give NaN, never zero');
        end

        function partialGapsRenormaliseRatherThanDilute(tc)
            % A target cell seeing half its sources masked must report the
            % mean of what it saw, not a value pulled towards zero.
            G = geo.grid(-179.5:179.5, (-89.5:89.5).', 5*ones(180,360));
            Z = G.Z;
            Z(1:2:end, :) = NaN;
            G = geo.grid(G.Lon, G.Lat, Z);
            G2 = geo.regrid(G, -177:6:177, (-87:6:87).', ...
                Method = "conservative");
            ok = isfinite(G2.Z);
            tc.verifyAndRecord(max(abs(G2.Z(ok) - 5)), 1e-12, ...
                "masked-source renormalisation", "");
        end

        function lightStraightDownAndFlatGroundAgree(tc)
            s = geo.hillshade(linspace(-5,5,11), (-1:1).', zeros(3,11), ...
                Elevation = 90, Ambient = 0);
            tc.verifyAndRecord(max(abs(s(:) - 1)), 1e-14, ...
                "shade with the light at the zenith", "");
        end

        function aGapInTopographyIsNotAShadow(tc)
            z = zeros(5, 5);
            z(3, 3) = NaN;
            s = geo.hillshade(1:5, (1:5).', z);
            tc.verifyEqual(s(3,3), 1, 'AbsTol', 0, ...
                'unlit data would read as a dark feature that is not there');
        end

        function aDescendingLatitudeAxisRegridsTheSameWay(tc)
            lon = -179.5:179.5;
            asc = (-89.5:89.5).';
            Z = repmat(sind(asc), 1, 360);
            up = geo.regrid(geo.grid(lon, asc, Z), -177:6:177, (-87:6:87).');
            dn = geo.regrid(geo.grid(lon, flipud(asc), flipud(Z)), ...
                -177:6:177, (-87:6:87).');
            tc.verifyAndRecord(max(abs(up.Z(:) - dn.Z(:))), 1e-12, ...
                "regrid invariant to source latitude direction", "");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'vectorisation'})

        function quantileHandlesManyPercentagesAtOnce(tc)
            rng(42, 'twister');
            v = randn(1, 5000);
            p = [1 2 5 25 50 75 95 98 99];
            batch = geo.quantile(v, p);
            one = arrayfun(@(pp) geo.quantile(v, pp), p);
            tc.verifyTrue(isequal(batch, one), ...
                'a batch of percentages must equal one call each, bitwise');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function aNormalisedShadeIsOddAboutTheMidTone(tc)
            % Both distributions are odd about the offset, so the same
            % ramp lit from opposite sides gives intensities of opposite
            % sign and shades that mirror about the mid-tone:
            %   s(+g) + s(-g) = 2A + (1-A) = 1 + A, exactly.
            % No oracle needed, and it is the property a dropped sign
            % cannot pass - the mirror's fault injection broke oddness
            % by 1.2 and monotonicity outright on that mistake.
            lat = (0:0.5:10).'; lon = 0:0.5:10;
            z = 25 * (0:numel(lat) - 1).' * ones(1, numel(lon));
            A = 0.35;
            for kind = ["laplace" "cauchy"]
                up = geo.hillshade(lon, lat, z, Azimuth = 180, ZFactor = 1, ...
                    Ambient = A, Normalize = kind, NormalizeOffset = 0, ...
                    NormalizeSigma = 1e-3);
                dn = geo.hillshade(lon, lat, z, Azimuth = 0, ZFactor = 1, ...
                    Ambient = A, Normalize = kind, NormalizeOffset = 0, ...
                    NormalizeSigma = 1e-3);
                both = up(2:end - 1, :) + dn(2:end - 1, :);
                tc.verifyAndRecord(max(abs(both(:) - (1 + A))), 1e-12, ...
                    "s(+g) + s(-g) - (1 + Ambient), " + kind, "shade");
            end
        end

        function quantileIgnoresTheOrderItWasGiven(tc)
            rng(42, 'twister');
            v = randn(1, 2000);
            tc.verifyTrue(isequal(geo.quantile(v, [10 50 90]), ...
                geo.quantile(v(randperm(2000)), [10 50 90])), ...
                'a quantile is a property of the multiset, bitwise');
        end

        function niceTicksScaleWithTheirRange(tc)
            % Multiplying the range by a power of ten must multiply the
            % ticks by the same factor: the 1-2-5 family is decade-scaled
            % by construction, and if it is not, the decade logic is wrong.
            a = geo.niceTicks(0, 8);
            b = geo.niceTicks(0, 800);
            tc.verifyEqual(b, a * 100, 'RelTol', 1e-12);
        end

        function hillshadeMirrorsWhenTheLightDoes(tc)
            % Reflecting the terrain east-west and the azimuth about north
            % must give the mirrored shade. Guards the aspect convention,
            % which is where a sign error hides and still looks plausible.
            rng(42, 'twister');
            lon = linspace(-5, 5, 41);
            lat = (-2:2).';
            z = cumsum(randn(5, 41), 2);
            a = geo.hillshade(lon, lat, z, Azimuth = 315, ZFactor = 1);
            b = geo.hillshade(lon, lat, fliplr(z), Azimuth = 45, ...
                ZFactor = 1);
            tc.verifyAndRecord(max(max(abs(a - fliplr(b)))), 1e-12, ...
                "hillshade E-W mirror symmetry", "");
        end

        function regriddingInTwoStepsMatchesOne(tc)
            % Conservative remapping composes: coarsening twice equals
            % coarsening once, at eps level, when the intermediate grid
            % refines the target exactly.
            rng(42, 'twister');
            lon = -179.5:179.5;
            lat = (-89.5:89.5).';
            G = geo.grid(lon, lat, randn(180, 360));
            mid = geo.regrid(G, -177:6:177, (-87:6:87).', ...
                Method = "conservative");
            two = geo.regrid(mid, -168:24:168, (-78:24:78).', ...
                Method = "conservative");
            one = geo.regrid(G, -168:24:168, (-78:24:78).', ...
                Method = "conservative");
            tc.verifyAndRecord(max(abs(two.Z(:) - one.Z(:))), 1e-12, ...
                "conservative regrid split/merge", "");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function conservativeAgainstBilinear(tc)
            tc.assumeSpeedTestsEnabled();
            % PREDICTED - V5 open. Same source and same target both sides,
            % so only the method differs (D-016).
            rng(42, 'twister');
            G = geo.grid(-179.5:179.5, (-89.5:89.5).', randn(180, 360));
            ld = -179.5:179.5;
            ad = (-89.5:89.5).';
            tc.assertRatioBudget( ...
                @() geo.regrid(G, ld, ad, Method = "conservative"), ...
                @() geo.regrid(G, ld, ad, Method = "bilinear"), ...
                60, 20, "regrid conservative / bilinear [PREDICTED]");
        end

        function multidirectionalAgainstSingle(tc)
            tc.assumeSpeedTestsEnabled();
            % PREDICTED - V5. Guards the four-azimuth BLEND, not the
            % kernel: the gradients are computed once either way.
            rng(42, 'twister');
            lon = linspace(-180, 180, 1200);
            lat = linspace(-89, 89, 600).';
            z = cumsum(randn(600, 1200), 2);
            tc.assertRatioBudget( ...
                @() geo.hillshade(lon, lat, z, Multi = true, ZFactor = 1), ...
                @() geo.hillshade(lon, lat, z, Multi = false, ZFactor = 1), ...
                6, 4, "hillshade multi / single [PREDICTED]");
        end
    end

    % ==================================================================
    methods (Access = private)
        function G = simpleGrid(~)
            G = geo.grid(-179.5:179.5, (-89.5:89.5).', zeros(180, 360));
        end

        function m = mass(~, G)
            %MASS  Area-weighted total, in sin-latitude measure.
            e = @(c) [c(1) - (c(2)-c(1))/2, c(:).' + (c(2)-c(1))/2];
            m = sum(sum(G.Z .* (diff(sind(e(G.Lat))).' * diff(e(G.Lon)))));
        end

        function s = metricSlope(~, latCentre)
            %METRICSLOPE  Median |dz/deast| of a fixed ramp at a latitude.
            lon = linspace(-10, 10, 201);
            lat = (latCentre + linspace(-0.5, 0.5, 21)).';
            z = repmat(100 * lon, 21, 1);
            rm = 6371.0072 * 1000;
            d2r = pi / 180;
            dx = abs(rm * cos(lat*d2r) * (median(diff(lon)) * d2r));
            p = [z(1,:); z; z(end,:)];
            p = [p(:,1), p, p(:,end)];
            gx = conv2(p, rot90([-1 0 1; -2 0 2; -1 0 1]/8, 2), 'valid') ./ dx;
            s = median(abs(gx(3:end-2, 3:end-2)), 'all');
        end
    end
    methods (Test, TestTags = {'contract'})

        function symmetricLimitsWarnsOnAFullFieldAndStillAnswers(tc)
            % The 1.16e7 m case from 10.8: a full field under symmetric
            % limits is one flat colour. The warning names it; the
            % limits are still returned, because refusing a lawful
            % computation is not this function's call.
            G = geo.grid(-179.5:179.5, (-89.5:89.5).', ...
                1.16e7 + rand(180, 360), Units = "m");
            G.FieldKind = "full";
            tc.suppressWarning("geo:symmetricLimits:FullField");
            lastwarn('', '');
            lim = geo.symmetricLimits(G);
            [~, id] = lastwarn();
            tc.verifyEqual(string(id), "geo:symmetricLimits:FullField");
            tc.verifyEqual(numel(lim), 2);
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function theGridFormOfSymmetricLimitsEqualsTheArrayForm(tc)
            % Accepting the struct is unwrapping, not arithmetic, so
            % the two forms are BITWISE equal - any tolerance here
            % would hide a change in what the function reads.
            G = geo.grid(0:2:20, (0:2:10).', randn(6, 11) * 0.4);
            tc.verifyEqual(geo.symmetricLimits(G), ...
                geo.symmetricLimits(G.Z));
        end
    end

    % ==================================================================
    %  geo.sample  (G.3, D-035)
    % ==================================================================
    methods (Access = private)

        function G = analyticSurface(~)
            %ANALYTICSURFACE  The O17 surface, regional so nothing pads.
            lon = -30:30;
            lat = (-20:20).';
            G = geo.grid(lon, lat, cosd(lat) .* sind(lon), ...
                Units = "1", Source = "cos(lat)sin(lon), analytic");
        end
    end

    methods (Test, TestTags = {'contract'})

        function sampleRefusesWhatItCannotRead(tc)
            % An imageGrid's colours are not a quantity a profile can
            % read; a non-grid struct is not a grid; and the track
            % identity is judged by GEO.TRACK itself - one authority
            % per verdict, three verdicts.
            IG = geo.imageGrid(0:2, 0:2, ...
                repmat(reshape(uint8([10 20 30]), 1, 1, 3), 3, 3));
            tc.verifyError(@() geo.sample(IG, 1, 1), ...
                'geo:sample:NotAGrid');
            tc.verifyError(@() geo.sample(struct('Z', 1), 1, 1), ...
                'geo:sample:NotAGrid');
            G = tc.analyticSurface();
            tc.verifyError(@() geo.sample(G, struct('Lon', 1)), ...
                'geo:track:NotATrack');
        end

        function queryShapeAndRangeAreEnforced(tc)
            G = tc.analyticSurface();
            tc.verifyError(@() geo.sample(G, [1 2 3], [1 2]), ...
                'geo:sample:SizeMismatch');
            tc.verifyError(@() geo.sample(G, 0, 91), ...
                'geo:sample:LatOutOfRange');
        end

        function aTrackIsAcceptedWholeAndAnswersInItsShape(tc)
            G = tc.analyticSurface();
            T = geo.track([-25 -5 15], [4 -8 12]);
            V = geo.sample(G, T);
            tc.verifyEqual(size(V), size(T.Lon));
            tc.verifyEqual(V, geo.sample(G, T.Lon, T.Lat));
        end
    end

    methods (Test, TestTags = {'reference'})

        function sampleAgreesWithTheMirrorOnTheAnalyticSurface(tc)
            % O17. The mirror derives these values from the closed form
            % by its OWN bilinear, and GMT grdtrack - forced to
            % bilinear with -nl, because its default is bicubic and the
            % first mirror run proved it by sitting CLOSER to the
            % closed form than the expectation - confirms them at
            % 3.7e-8, the float32 level GMT stores grids at. Here the
            % same weights run in doubles on both sides, so 1e-12 is
            % generous and any drift past it is an arithmetic change.
            G = tc.analyticSurface();
            n = tc.loadMirrorReference("sample_track_n");
            for k = 0:n-1
                lonQ = tc.loadMirrorReference("sample_track_lon_" + k);
                latQ = tc.loadMirrorReference("sample_track_lat_" + k);
                vRef = tc.loadMirrorReference("sample_track_v_" + k);
                tc.verifyEqual(geo.sample(G, lonQ, latQ), vRef, ...
                    'AbsTol', 1e-12, "track point " + k);
            end
        end
    end

    methods (Test, TestTags = {'precision'})

        function samplingANodeReturnsItsStoredValueBitwise(tc)
            % The interpolant's weights collapse on a node, so this is
            % an identity, not an approximation - bitwise, BOTH
            % methods, every node.
            G = tc.analyticSurface();
            [LQ, AQ] = meshgrid(G.Lon, G.Lat);
            for m = ["bilinear" "nearest"]
                V = geo.sample(G, LQ, AQ, Method = m);
                tc.verifyEqual(V, G.Z, "method " + m);
            end
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function sampleAndRegridAgreeByConstruction(tc)
            % D-035's whole point: one kernel, two evaluation shapes.
            % The same query axes through both paths must agree
            % BITWISE - a tolerance here would hide the second
            % implementation this decision exists to forbid.
            G = tc.analyticSurface();
            lonQ = -28.5:2:28.5;
            latQ = (-18.25:2:18.25).';
            H = geo.regrid(G, lonQ, latQ);
            [LQ, AQ] = meshgrid(lonQ, latQ);
            tc.verifyEqual(geo.sample(G, LQ, AQ), H.Z);
        end

        function aFullTurnDoesNotChangeTheAnswer(tc)
            % Wrap equivariance on a GLOBAL grid, bitwise: +-360 in
            % these doubles is exact, and the wrap lands both queries
            % on identical coordinates inside the padded hull.
            lon = 0:359;
            lat = (-89.5:89.5).';
            G = geo.grid(lon, lat, cosd(lat) .* sind(lon));
            q = [-170.25, -0.5, 12.75, 200.5];
            a = geo.sample(G, q, 10.5 + zeros(size(q)));
            b = geo.sample(G, q + 360, 10.5 + zeros(size(q)));
            tc.verifyEqual(a, b);
        end
    end

    methods (Test, TestTags = {'vectorisation'})

        function aBatchOfPointsEqualsThePointsOneAtATime(tc)
            G = tc.analyticSurface();
            rng(4, "twister");
            lonQ = -29 + 58 * rand(1, 40);
            latQ = -19 + 38 * rand(1, 40);
            V = geo.sample(G, lonQ, latQ);
            one = arrayfun(@(x, y) geo.sample(G, x, y), lonQ, latQ);
            tc.verifyEqual(V, one);
        end
    end

    methods (Test, TestTags = {'robustness'})

        function outsideAndNaNQueriesAnswerNaNNotInvention(tc)
            G = tc.analyticSurface();
            V = geo.sample(G, [-31, 0, NaN, 45], [0, NaN, 5, 0]);
            tc.verifyEqual(isnan(V), [true true true true]);
            tc.verifyFalse(isnan(geo.sample(G, -30, 0)));  % edge is IN
        end

        function theSeamOfAGlobalGridSamplesStraightThrough(tc)
            % F4 through the shared kernel: -0.5 on a 0:359 source is
            % the padded seam column, and it equals 359.5 bitwise.
            lon = 0:359;
            lat = (-89.5:89.5).';
            G = geo.grid(lon, lat, cosd(lat) .* sind(lon));
            tc.verifyEqual(geo.sample(G, -0.5, 20.5), ...
                geo.sample(G, 359.5, 20.5));
        end
    end

    methods (Test, TestTags = {'speed'})

        function sampleCostsLittleMoreThanTheKernelItWraps(tc)
            tc.assumeSpeedTestsEnabled();
            % PREDICTED, not baselined: expected 2 is a guess at the
            % cost of validation + build over a prebuilt evaluation,
            % and V11 says first guesses here have missed by 15x.
            % Budget 10 = wide on purpose; the first bridge measurement
            % rebaselines this row exactly as TestA2's was.
            G = tc.analyticSurface();
            rng(7, "twister");
            lonQ = -29 + 58 * rand(1, 2e4);
            latQ = -19 + 38 * rand(1, 2e4);
            F = geo.internal.gridInterpolant(G, "bilinear");
            tc.assertRatioBudget( ...
                @() geo.sample(G, lonQ, latQ), ...
                @() F(latQ, lonQ), ...
                10, 2, "geo.sample / prebuilt kernel eval, N=2e4 [PREDICTED]", ...
                InnerBatch = 5);
        end
    end

    % ==================================================================
    %  geo.particles  (G.4b(ii), D-039)
    % ==================================================================
    methods (Access = private)

        function [G, U, V, omega] = solidBody(~, stepDeg)
            %SOLIDBODY  O19's field: rotation about the equatorial
            %   x-axis. U = -omega R sin(lat) cos(lon), V = omega R
            %   sin(lon); every tracer rides a great circle and returns
            %   after T = 2 pi / omega. omega is chosen so one period
            %   is exactly 200 steps of 1 day.
            R = 6371000;
            omega = 2 * pi / (200 * 86400);
            % Cell-centre style on BOTH axes: geo.grid MEASURES the
            % registration and refuses a lon that looks cell-centred
            % beside a lat that includes both poles (run 32812170280,
            % RegistrationAmbiguous - the constructor doing its job).
            lon = (-180 + stepDeg/2):stepDeg:(180 - stepDeg/2);
            lat = ((-90 + stepDeg/2):stepDeg:(90 - stepDeg/2)).';
            U = -omega * R * sind(lat) .* cosd(lon);
            V =  omega * R * sind(lon) .* ones(size(lat));
            G = geo.grid(lon, lat, hypot(U, V));
        end
    end

    methods (Test, TestTags = {'contract'})

        function particlesRefuseWhatTheyCannotAdvect(tc)
            [G, U, V] = tc.solidBody(2);
            tc.verifyError(@() geo.particles(struct('Z', 1), U = U, ...
                V = V, SeedLon = 0, SeedLat = 0), ...
                'geo:particles:NotAGrid');
            tc.verifyError(@() geo.particles(G, V = V, ...
                SeedLon = 0, SeedLat = 0), ...
                'geo:particles:MissingComponent');
            tc.verifyError(@() geo.particles(G, U = U(2:end, :), ...
                V = V, SeedLon = 0, SeedLat = 0), ...
                'geo:particles:SizeMismatch');
            tc.verifyError(@() geo.particles(G, U = U, V = V, ...
                SeedLon = 200, SeedLat = 95), ...
                'geo:particles:AllDead');
        end
    end

    methods (Test, TestTags = {'precision'})

        function aTracerClosesAfterOneSolidBodyPeriod(tc)
            % O19. Two derived error terms bound the closure:
            % (1) RK4, global O(h^4) with h = 2*pi/200 rad of phase per
            %     step: (2*pi/200)^4 * period-count ~ 1e-6 rad ~ 1e-4
            %     deg - negligible here.
            % (2) The bilinear floor: the field is read from a
            %     1-degree grid, curvature error ~ (1*pi/180)^2 / 8
            %     ~ 3.8e-5 relative per evaluation, accumulated over
            %     one period of path ~ 90 deg of arc: ~ 3.4e-3 deg,
            %     the DOMINANT term.
            % Tolerance 0.05 deg = 10x the summed estimate: closure at
            % a twentieth of a grid cell, and any second bilinear or
            % sign slip lands kilometres away, not inside it.
            [G, U, V] = tc.solidBody(1);
            P = geo.particles(G, U = U, V = V, ...
                SeedLon = [20 -60 110], SeedLat = [10 35 -25], ...
                NSteps = 200, TimeStep = 1);
            tc.verifyEqual(P.NumAlive, 3);
            tc.verifyEqual(P.Lon(:, end), P.Lon(:, 1), 'AbsTol', 0.05);
            tc.verifyEqual(P.Lat(:, end), P.Lat(:, 1), 'AbsTol', 0.05);
        end
    end

    % PRECISION AS WELL AS CONVERGENCE: the runner's tiers select by the seven
    % categories, and 'convergence' alone is none of them, so until
    % 29-Nov-2026 only rungeoMapTests("all") ran this point (R-090). It
    % asserts the integrator's order of accuracy, which is a precision claim.
    methods (Test, TestTags = {'precision', 'convergence'})

        function halvingTheStepShowsRk4UntilTheBilinearFloor(tc)
            % Run 32812893377 MEASURED where the two regimes live:
            % closure at 50/100/200/400 steps read 5.71e-3, 5.32e-3,
            % 5.36e-3, 5.35e-3 deg - constant, so that whole range is
            % already the bilinear floor of the 1-degree grid (the
            % precision point's derived ~3.4e-3 was the right order),
            % and no RK4 slope is observable there. The order is
            % therefore asserted where it IS observable - coarse steps,
            % 10 vs 20 per period, where h^4 towers over the floor -
            % and the floor where it was measured: 200 vs 400, ratio
            % 1.002. The threshold moved because the CLAIM was mislaid,
            % not to let a miss pass: 4 separates order-4-mixed-with-
            % floor from order 1 (2x), and the floor bound is 2 against
            % a measured 1.002.
            [G, U, V] = tc.solidBody(1);
            err = zeros(1, 4);
            steps = [10 20 200 400];
            for i = 1:4
                P = geo.particles(G, U = U, V = V, ...
                    SeedLon = 20, SeedLat = 10, ...
                    NSteps = steps(i), TimeStep = 200 / steps(i));
                err(i) = hypot(P.Lon(1, end) - 20, P.Lat(1, end) - 10);
            end
            tc.verifyGreaterThan(err(1) / err(2), 4, ...
                "coarse halving should show RK4, got " + ...
                join(string(err), ", "));
            tc.verifyLessThan(err(3) / err(4), 2, ...
                "the bilinear floor should hold, got " + ...
                join(string(err), ", "));
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function reversingTheFieldRetracesTheTrajectory(tc)
            % Advect forward N steps through (U, V), then advect the
            % endpoint through (-U, -V): the tracer retraces to its
            % seed within the same two error terms - RK4 is symmetric
            % enough for this bound, and a wrap or sign defect is
            % kilometres, not millidegrees.
            [G, U, V] = tc.solidBody(1);
            F = geo.particles(G, U = U, V = V, SeedLon = 40, ...
                SeedLat = 15, NSteps = 60, TimeStep = 1);
            B = geo.particles(G, U = -U, V = -V, ...
                SeedLon = F.Lon(1, end), SeedLat = F.Lat(1, end), ...
                NSteps = 60, TimeStep = 1);
            tc.verifyEqual(B.Lon(1, end), 40, 'AbsTol', 0.05);
            tc.verifyEqual(B.Lat(1, end), 15, 'AbsTol', 0.05);
        end
    end

    methods (Test, TestTags = {'vectorisation'})

        function aBatchOfSeedsEqualsTheSeedsOneAtATime(tc)
            % Bitwise: the batch evaluates the same interpolant at the
            % same points; only the array shape differs.
            [G, U, V] = tc.solidBody(2);
            sl = [20 -60 110 5];
            sa = [10 35 -25 -50];
            B = geo.particles(G, U = U, V = V, SeedLon = sl, ...
                SeedLat = sa, NSteps = 25);
            for p = 1:4
                S = geo.particles(G, U = U, V = V, ...
                    SeedLon = sl(p), SeedLat = sa(p), NSteps = 25);
                tc.verifyEqual(S.Lon, B.Lon(p, :), "seed " + p);
                tc.verifyEqual(S.Lat, B.Lat(p, :), "seed " + p);
            end
        end
    end

    methods (Test, TestTags = {'robustness'})

        function deathIsExplicitAndFinal(tc)
            % A seed advected off a REGIONAL grid dies - NaN from that
            % step on, never a silent freeze - and a live neighbour is
            % untouched. Eastward flow on a lon-bounded grid does it.
            R = 6371000;
            lon = -30:30;
            lat = (-20:20).';
            % 2 m/s at 1-day steps is 1.55 deg per step: seed 28
            % walks off the 30-deg edge within a few steps, seed 0
            % ends near 23 deg, alive. The first spelling used 10-day
            % steps at 20 m/s - 155 deg per step - and the RK4
            % midpoint left the window immediately, killing BOTH seeds
            % at step 1 (run 32812170280): the AllDead refusal doing
            % its job on a bad test, not a bad function.
            U = 2 * ones(41, 61);            % m/s eastward everywhere
            V = zeros(41, 61);
            G = geo.grid(lon, lat, U);
            P = geo.particles(G, U = U, V = V, ...
                SeedLon = [28 0], SeedLat = [0 0], ...
                NSteps = 15, TimeStep = 1);
            tc.verifyEqual(P.NumAlive, 1);
            tc.verifyTrue(any(isnan(P.Lon(1, :))));
            k = find(isnan(P.Lon(1, :)), 1);
            tc.verifyTrue(all(isnan(P.Lon(1, k:end))), "final");
            tc.verifyFalse(any(isnan(P.Lon(2, :))), "neighbour lives");
        end
    end

end
