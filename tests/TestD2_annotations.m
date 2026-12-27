classdef TestD2_annotations < GeoMapTestCase
%TESTD2_ANNOTATIONS  Stage D.2a: coastline, scale bar, north arrow.
%
%   DESCRIPTION
%     Covers the three elements that sit on a basemap and say something
%     about it, plus the shared polyline projector they and GEO.GRATICULE
%     all use.
%
%     THE SCALE BAR IS THE ONE ELEMENT HERE WITH A HARD NUMERICAL CLAIM,
%     and it is checked by walking the bar. The length of a bar on the
%     ground is the integral of the local scale along it, so the test
%     unprojects four thousand points across the drawn bar and sums the
%     great-circle steps between them. That is an independent quantity:
%     the bar was built from a single derivative at one point, and the
%     check accumulates a different thing entirely.
%
%   ACCURACY
%     Where a horizontal line in projected space IS a parallel -
%     equirectangular, Mercator, Mollweide, Robinson - the scale along
%     the bar is constant and the walked length equals the label
%     EXACTLY, asserted at 1e-9 relative. On a conic it does not, because
%     a horizontal line is not a parallel there, and the residual is the
%     variation the bar itself reports.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestD2");
%
%   LIMITATIONS
%     Nothing here asserts appearance. The north arrow's bearing is a
%     number and is checked; whether the glyph looks like an arrow is not
%     something this harness can see.
%
%   See also GEO.COASTLINE, GEO.SCALEBAR, GEO.NORTHARROW.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.coastline" "geo.scalebar" ...
                            "geo.northarrow" "geo.internal.projectPolyline"]
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function theBarAndTheArrowDoNotDrawThroughEachOther(tc)
            % PV-169b. Neither published a footprint nor consulted one,
            % so placing both at one corner drew them through each other
            % - measured at 799 square points of overlap. Both now
            % publish to the one registry, in its units, and the last
            % drawn slides away from the edge it hugs until it clears
            % what came before. The bar's footprint is the strip AND its
            % labels: cleared of the strip alone, the arrow landed on
            % the numbers. Three claims: no overlap; the arrow clears the
            % labels, not just the strip; and the PREMISE - alone, the
            % arrow would have overlapped, so the register did something.
            tc.suppressWarning("geo:scalebar:ScaleVaries");
            ov = @(a, b) max(0, min(a(1) + a(3), b(1) + b(3)) - max(a(1), b(1))) ...
                * max(0, min(a(2) + a(4), b(2) + b(4)) - max(a(2), b(2)));
            ax = tc.mapAxes();
            Hs = geo.scalebar(ax, Location = "southwest");
            geo.northarrow(ax, Location = "southwest");
            R = geo.internal.layout("rects", ax, "");
            tc.assertEqual(size(R, 1), 2, "both must publish a footprint");
            tc.verifyEqual(ov(R(1, :), R(2, :)), 0, "the bar and the arrow overlap");
            lab = geo.internal.textRects(Hs.Labels);
            tc.verifyGreaterThan(R(2, 2), max(lab(:, 2) + lab(:, 4)), ...
                "the arrow sits on the bar's labels");
            ax2 = tc.mapAxes();
            geo.northarrow(ax2, Location = "southwest");
            alone = geo.internal.layout("rects", ax2, "");
            tc.verifyGreaterThan(ov(R(1, :), alone), 0, ...
                "the premise: alone, the arrow would not have collided");
        end

        function aRectangleRoundTripsBetweenDataAndPoints(tc)
            % The one conversion both elements publish through. The
            % round trip is the identity to roundoff, and a known rect -
            % the axes' limits - lands on the box the axes draws in. On a
            % letterboxed axes that is not the axes' rectangle, which is
            % what this point asserted until PV-275.
            ax = tc.mapAxes();
            r = [0.1 -0.2 0.5 0.3];
            back = geo.internal.dataRect(ax, geo.internal.dataRect(ax, r, "points"), "data");
            tc.verifyEqual(back, r, 'AbsTol', 1e-12);
            xl = xlim(ax);  yl = ylim(ax);
            whole = geo.internal.dataRect(ax, [xl(1) yl(1) diff(xl) diff(yl)], "points");
            tc.verifyEqual(whole, geo.internal.plotBoxPoints(ax), 'AbsTol', 1e-9);
            given = geo.internal.axesRectPoints(ax);
            tc.verifyGreaterThan(given(4) - whole(4), 1, ...
                "the premise: this axes must be letterboxed");
        end

        function eachCompassWordPutsTheBarInItsOwnCorner(tc)
            % PV-168, second caller. The two duplicated placement switches
            % are one rect through geo.internal.anchorRect, and this
            % guards the eight-word sugar: swap BL for TL and a bar meant
            % for the southwest lands in the northwest, which no scale
            % test would notice. Asserted as the SIDE of the map centre
            % the bar's centre lands on, in data units, so the margin's
            % size does not enter.
            % Corners of a global map are where the scale varies most, and
            % the documented warning says so; this point is about WHERE
            % the bar lands, so the identifier is turned off for its
            % duration through the shared helper (Part 5).
            tc.suppressWarning("geo:scalebar:ScaleVaries");
            want = struct('southwest', [-1 -1], 'south', [0 -1], ...
                'southeast', [1 -1], 'west', [-1 0], 'east', [1 0], ...
                'northwest', [-1 1], 'north', [0 1], 'northeast', [1 1]);
            for loc = string(fieldnames(want)).'
                ax = tc.mapAxes();
                H = geo.scalebar(ax, Location = loc);
                xl = xlim(ax); yl = ylim(ax);
                xs = arrayfun(@(p) mean(get(p, 'XData')), H.Patches);
                ys = arrayfun(@(p) mean(get(p, 'YData')), H.Patches);
                d = [mean(xs) - mean(xl), mean(ys) - mean(yl)];
                s = want.(loc);
                if s(1) ~= 0
                    tc.verifyEqual(sign(d(1)), s(1), loc + " horizontally");
                end
                if s(2) ~= 0
                    tc.verifyEqual(sign(d(2)), s(2), loc + " vertically");
                end
            end
        end

        function eachCompassWordPutsTheArrowInItsOwnCorner(tc)
            % PV-168, third caller. The glyph's centre is H.Anchor, and
            % the eight words must put it on the named side of the map
            % centre - the guard against a swapped code that no bearing
            % test would notice.
            want = struct('southwest', [-1 -1], 'south', [0 -1], ...
                'southeast', [1 -1], 'west', [-1 0], 'east', [1 0], ...
                'northwest', [-1 1], 'north', [0 1], 'northeast', [1 1]);
            for loc = string(fieldnames(want)).'
                ax = tc.mapAxes();
                H = geo.northarrow(ax, Location = loc);
                d = H.Anchor - [mean(xlim(ax)), mean(ylim(ax))];
                s = want.(loc);
                if s(1) ~= 0, tc.verifyEqual(sign(d(1)), s(1), loc); end
                if s(2) ~= 0, tc.verifyEqual(sign(d(2)), s(2), loc); end
            end
        end

        function anArrowOffsetIsAnExactTranslationOfItsCentre(tc)
            % Unlike the scale bar, the glyph's size does not depend on
            % where it sits, so here an Offset IS an exact translation of
            % the centre: twelve points right and up, through the axes,
            % to 1e-9 of a data unit. And two statements of one fact are
            % refused.
            ax = tc.mapAxes();
            H0 = geo.northarrow(ax, Reference = "BL");
            ax2 = tc.mapAxes();
            H1 = geo.northarrow(ax2, Reference = "BL", Offset = [12 12]);
            pos = geo.internal.plotBoxPoints(ax2);
            dpp = diff(xlim(ax2)) / pos(3);
            tc.verifyEqual(H1.Anchor - H0.Anchor, [12 12] * dpp, 'AbsTol', 1e-9);
            tc.verifyError(@() geo.northarrow(tc.mapAxes(), ...
                Location = "northeast", Outside = true), ...
                'geo:northarrow:PlacementOverspecified');
            tc.verifyError(@() geo.northarrow(tc.mapAxes(), Location = "top"), ...
                'geo:northarrow:BadLocation');
        end

        function theGrammarReachesTheBarAndAnOffsetIsATranslation(tc)
            % Reference reaches what Location cannot - and an Offset in
            % points translates the ANCHORED EDGE exactly. Not the whole
            % bar: a scale bar's length is calibrated at its own centre,
            % so moving it moves the calibration and the length changes
            % a little, and the segment centres with it. The first
            % version of this point asserted the centres and failed on
            % CI for that reason. For Reference "TR" the right and top
            % edges are what the anchor fixes, and they must move by
            % twelve points, converted through the axes, to 1e-9.
            tc.suppressWarning("geo:scalebar:ScaleVaries");
            ax = tc.mapAxes();
            H0 = geo.scalebar(ax, Reference = "TR");
            r0 = max(cellfun(@max, get(H0.Patches, 'XData')));
            t0 = max(cellfun(@max, get(H0.Patches, 'YData')));
            ax2 = tc.mapAxes();
            H1 = geo.scalebar(ax2, Reference = "TR", Offset = [12 12]);
            r1 = max(cellfun(@max, get(H1.Patches, 'XData')));
            t1 = max(cellfun(@max, get(H1.Patches, 'YData')));
            pos = geo.internal.plotBoxPoints(ax2);
            dpp = diff(xlim(ax2)) / pos(3);
            tc.verifyEqual(r1 - r0, 12 * dpp, 'AbsTol', 1e-9, "right edge");
            tc.verifyEqual(t1 - t0, 12 * dpp, 'AbsTol', 1e-9, "top edge");
            % Two statements of one fact are refused, not resolved.
            tc.verifyError(@() geo.scalebar(tc.mapAxes(), ...
                Location = "southwest", Reference = "BL"), ...
                'geo:scalebar:PlacementOverspecified');
            tc.verifyError(@() geo.scalebar(tc.mapAxes(), Location = "middle"), ...
                'geo:scalebar:BadLocation');
        end

        function eachElementNeedsAProjectionFromSomewhere(tc)
            ax = tc.axesFor();
            tc.verifyError(@() geo.coastline(ax), 'geo:coastline:NoBasemap');
            tc.verifyError(@() geo.scalebar(ax), 'geo:scalebar:NoBasemap');
            tc.verifyError(@() geo.northarrow(ax), 'geo:northarrow:NoBasemap');
        end

        function theBuiltinCoastlineIsThisToolboxesNotMatlabs(tc)
            % Stage C loaded MATLAB's coastlines.mat, which does not ship
            % with R2026a. Nothing caught it because nothing had asked.
            [xy, meta] = geo.readCoastline("builtin");
            tc.verifyGreaterThan(size(xy, 1), 1000);
            tc.verifyEqual(meta.Provenance, "verified");
            p = fullfile(geoMapRoot(), "data", "coast_110m.mat");
            tc.assertTrue(isfile(p), "The shipped coastline is missing.");
            s = load(p);
            tc.verifySubstring(s.provenance.Producer, "Natural Earth");
            tc.verifySubstring(s.provenance.Licence, "Public domain");
        end

        function kindSelectsDefaultsNotACodePath(tc)
            % v1 had three near-identical drawing loops, one per kind.
            % Here Kind is three numbers; the code they run is the same.
            ax = tc.mapAxes();
            a = geo.coastline(ax, Kind = "coastline");
            colourA = a.Line.Color;
            b = geo.coastline(ax, Kind = "river");
            tc.verifyNotEqual(b.Line.Color, colourA);
            tc.verifyClass(b.Line, class(a.Line));
        end

        function anExplicitStyleBeatsTheKindDefault(tc)
            ax = tc.mapAxes();
            H = geo.coastline(ax, Kind = "river", Color = [0 1 0], ...
                LineWidth = 3);
            tc.verifyEqual(H.Line.Color, [0 1 0]);
            tc.verifyEqual(H.Line.LineWidth, 3);
        end

        function everyElementReplacesRatherThanDuplicates(tc)
            ax = tc.mapAxes();
            geo.coastline(ax);
            tc.suppressWarning('geo:scalebar:ScaleVaries');
            geo.scalebar(ax);
            geo.northarrow(ax);
            before = numel(ax.Children);
            geo.coastline(ax);
            geo.scalebar(ax);
            geo.northarrow(ax);
            tc.verifyEqual(numel(ax.Children), before, ...
                'A redraw must replace every element, not add one.');
        end

        function theZLadderIsWhatTheContractSays(tc)
            ax = tc.mapAxes();
            C = geo.coastline(ax);
            tc.suppressWarning('geo:scalebar:ScaleVaries');
            S = geo.scalebar(ax);
            N = geo.northarrow(ax);
            tc.verifyEqual(unique(C.Line.ZData(isfinite(C.Line.ZData))), 4);
            tc.verifyEqual(unique(S.Patches(1).ZData(:)), 6);
            tc.verifyEqual(unique(N.Patches(1).ZData(:)), 6);
        end

        function anExplicitBarLengthIsHonouredExactly(tc)
            ax = tc.mapAxes();
            tc.suppressWarning('geo:scalebar:ScaleVaries');
            H = geo.scalebar(ax, Length = 1234);
            tc.verifyEqual(H.LengthGround, 1234);
        end

        function theNiceLadderIsOneTwoFiveAcrossEveryDecade(tc)
            % Generated, not tabulated: v1's table clamped below 1 km and
            % above 5000 km, so every regional map and every planetary
            % one was mislabelled.
            ax = tc.mapAxes();
            tc.suppressWarning('geo:scalebar:ScaleVaries');
            seen = zeros(1, 0);
            for frac = [0.02 0.05 0.1 0.25 0.5]
                H = geo.scalebar(ax, TargetFraction = frac);
                seen(end + 1) = H.LengthGround; %#ok<AGROW>
            end
            mantissa = seen ./ 10 .^ floor(log10(seen));
            tc.verifyTrue(all(ismember(round(mantissa, 9), [1 2 5 10])), ...
                sprintf('Lengths were %s', mat2str(seen)));
        end

        function theArrowLabelCanBeOmitted(tc)
            ax = tc.mapAxes();
            H = geo.northarrow(ax, Label = "");
            tc.verifyEmpty(H.Label);
            tc.verifyNumElements(H.Patches, 2);
        end

        function theProjectorRejectsMismatchedInput(tc)
            tc.verifyError(@() geo.internal.projectPolyline([1 2 3], [1 2], ...
                geo.crs("equirectangular")), ...
                'geo:projectPolyline:SizeMismatch');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function theBarMeasuresTheDistanceItClaims(tc)
            % THE ASSERTION v1 COULD NOT HAVE PASSED. Its bar was always
            % 90 points wide and its label was the nearest ladder entry
            % to whatever ground distance those points happened to span -
            % errors approaching 50%. Here the walked length of the drawn
            % bar is compared with its own label.
            %
            % Only projections on which a horizontal line IS a parallel,
            % because only then is the scale constant along the bar and
            % the claim exact. The conic case is the next test.
            worst = 0;
            for name = ["equirectangular" "mercator" "mollweide" "robinson"]
                ax = tc.mapAxes(name);
                tc.suppressWarning('geo:scalebar:ScaleVaries');
                H = geo.scalebar(ax);
                walked = tc.walkBar(H, geo.crs(name));
                worst = max(worst, ...
                    abs(walked - H.LengthGround) / H.LengthGround);
            end
            % 1e-9 is not arbitrary: the calibration is a secant whose
            % error is O(step^2), and the step was set to the floor of
            % that curve - measured 5.3e-12 relative against the closed
            % form R*cos(lat), against 1.3e-6 at the first step tried.
            tc.verifyAndRecord(worst, 1e-9, ...
                "scale bar walked length vs its own label", "relative");
        end

        function onAConicTheBarIsOffByTheVariationItReports(tc)
            % A horizontal line on a conic is not a parallel, so the
            % scale genuinely varies along the bar. The bar does not
            % pretend otherwise - it reports ScaleVariation, and the
            % residual must be inside it rather than unexplained.
            c = geo.crs("lambertconformal", StandardParallel = 33, ...
                StandardParallel2 = 45);
            ax = tc.mapAxes(c);
            tc.suppressWarning('geo:scalebar:ScaleVaries');
            H = geo.scalebar(ax);
            walked = tc.walkBar(H, c);
            residual = abs(walked - H.LengthGround) / H.LengthGround;
            tc.verifyLessThan(residual, H.ScaleVariation - 1, ...
                'The error must be inside the variation the bar reports.');
            tc.verifyGreaterThan(H.ScaleVariation, 1);
        end

        function northIsMeasuredWhereTheArrowIs(tc)
            % On equirectangular north is up everywhere, so every anchor
            % must give exactly zero. A bearing computed once at the map
            % centre would also pass this; the conic test below is what
            % separates them.
            worst = 0;
            for loc = ["northwest" "northeast" "southwest" "southeast"]
                ax = tc.mapAxes();
                H = geo.northarrow(ax, Location = loc);
                worst = max(worst, abs(H.BearingDeg));
            end
            tc.verifyAndRecord(worst, 1e-9, ...
                "north arrow bearing on equirectangular, worst corner", "deg");
        end

        function onAConicNorthDiffersBetweenCorners(tc)
            % This is what v1 got wrong: it computed one bearing at the
            % projection's reference point and used it wherever the arrow
            % sat. On a conic the convergence of the meridians makes that
            % simply false, and the two upper corners must disagree.
            c = geo.crs("lambertconformal", StandardParallel = 33, ...
                StandardParallel2 = 45);
            ax = tc.mapAxes(c);
            w = geo.northarrow(ax, Location = "northwest");
            e = geo.northarrow(ax, Location = "northeast");
            tc.verifyGreaterThan(abs(w.BearingDeg - e.BearingDeg), 10, ...
                'A single map-wide bearing would make these equal.');
            tc.verifyEqual(w.BearingDeg, -e.BearingDeg, AbsTol = 1e-6);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function anAntimeridianCrossingIsBrokenNotDrawnAcross(tc)
            % The coastline's own version of the branch cut. On a
            % cylindrical projection the shoreline wraps; on an
            % orthographic hemisphere the seam is not visible at all, so
            % there is nothing to break.
            axCyl = tc.mapAxes("equirectangular");
            cyl = geo.coastline(axCyl);
            axOrtho = tc.mapAxes(geo.crs("orthographic", CenterLatitude = 30));
            ortho = geo.coastline(axOrtho);
            tc.verifyGreaterThan(cyl.NumCuts, 0, ...
                'A global coastline crosses the antimeridian.');
            tc.verifyEqual(ortho.NumCuts, 0, ...
                'A hemisphere cannot contain the seam.');
        end

        function nothingIsDensifiedIntoTheCoastline(tc)
            % Adding vertices between two survey points invents
            % shoreline. RE-DERIVED, not loosened, when the cut arrived
            % (PV-136): a clip both DROPS vertices that fall outside the
            % extent and INSERTS one at each crossing, so the old
            % identity - drawn == read + branch cuts - became false for
            % an honest reason. It is asserted here in the only place it
            % still holds unchanged, a pole-to-pole global extent where
            % nothing is outside, so that a regression in the no-clip
            % path cannot hide behind the new arithmetic.
            lon = -180:20:180;
            lat = (-90:15:90)';
            G = geo.grid(lon, lat, sind(3 * repmat(lon, numel(lat), 1)) .* ...
                cosd(2 * repmat(lat, 1, numel(lon))));
            ax = tc.axesFor();
            geo.basemap(G, "equirectangular", Parent = ax);
            xy = geo.readCoastline("builtin");
            H = geo.coastline(ax);
            tc.verifyEqual(H.ExtentKept, size(xy, 1) - sum(isnan(xy(:, 1))), ...
                'A global extent excludes nothing.');
            tc.verifyEqual(numel(H.Line.XData), size(xy, 1) + H.NumCuts, ...
                'Points may be broken apart but never invented.');
        end

        function aClipInventsOnePointPerCrossingAndNoMore(tc)
            % The other half of the same contract, on an extent that
            % DOES cut. Every drawn vertex is either one that was read
            % and kept, or one crossing point placed on the extent's own
            % edge. Anything else is invention (PV-136).
            % The limit has to be one the DATA actually crosses: the
            % builtin coastline reaches 83.6 N and -85.6 S, so demoGrid's
            % 87.5 excludes nothing and the first version of this test
            % asserted a crossing that could not happen.
            lon = -180:20:180;
            lat = (-60:15:60)';
            G = geo.grid(lon, lat, sind(3 * repmat(lon, numel(lat), 1)) .* ...
                cosd(2 * repmat(lat, 1, numel(lon))));
            ax = tc.axesFor();
            geo.basemap(G, "equirectangular", Parent = ax);
            H = geo.coastline(ax);
            drawn = nnz(~isnan(H.Line.XData));
            tc.verifyTrue(H.ClippedToExtent, ...
                'An extent short of the pole must cut a global coastline.');
            tc.verifyEqual(drawn, H.ExtentKept + H.ExtentCuts, ...
                'Drawn = kept + one point per crossing, exactly.');
            tc.verifyGreaterThan(H.ExtentCuts, 0, ...
                'A global coastline crosses a 60-degree limit.');
        end

        function anArrayCoastlineIsDrawnAsGiven(tc)
            ax = tc.mapAxes();
            xy = [0 0; 10 10; NaN NaN; 20 20; 30 30];
            H = geo.coastline(ax, Source = xy);
            tc.verifyEqual(H.NumParts, 2);
        end

        function aVaryingScaleWarnsAndStillDraws(tc)
            % D-006. A global map's scale varies enormously; refusing to
            % draw a bar on one would refuse most real maps.
            ax = tc.mapAxes();
            tc.suppressWarning('geo:scalebar:ScaleVaries');
            H = geo.scalebar(ax);
            [~, id] = lastwarn;
            tc.verifyEqual(id, 'geo:scalebar:ScaleVaries');
            tc.verifyNumElements(H.Patches, 4);
            tc.verifyGreaterThan(H.ScaleVariation, 1.05);
        end

        function anArrowWhoseAnchorIsOffTheMapStillDraws(tc)
            % An orthographic hemisphere does not fill its bounding box,
            % so a corner anchor does not unproject. The arrow points up
            % and says so, rather than erroring or drawing nothing.
            ax = tc.mapAxes(geo.crs("orthographic", CenterLatitude = 0));
            H = geo.northarrow(ax, Location = "northwest");
            tc.verifyNumElements(H.Patches, 2);
            tc.verifyTrue(isfinite(H.BearingDeg));
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function drawOrderDoesNotChangeTheResult(tc)
            axA = tc.mapAxes();
            tc.suppressWarning('geo:scalebar:ScaleVaries');
            geo.coastline(axA);
            sA = geo.scalebar(axA);
            nA = geo.northarrow(axA);

            axB = tc.mapAxes();
            nB = geo.northarrow(axB);
            sB = geo.scalebar(axB);
            geo.coastline(axB);

            tc.verifyEqual(sB.LengthGround, sA.LengthGround);
            tc.verifyEqual(sB.LengthData, sA.LengthData, RelTol = 1e-12);
            tc.verifyEqual(nB.BearingDeg, nA.BearingDeg, AbsTol = 1e-12);
        end

        function theCachedCoastlineEqualsTheUncachedOne(tc)
            % The cache is transparent or it is a defect.
            geo.cache("clear");
            ax1 = tc.mapAxes();
            cold = geo.coastline(ax1);
            ax2 = tc.mapAxes();
            warm = geo.coastline(ax2);
            tc.verifyTrue(isequaln(warm.Line.XData, cold.Line.XData));
            tc.verifyTrue(isequaln(warm.Line.YData, cold.Line.YData));
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function theCoastlineCostsLessThanTheRasterItSitsOn(tc)
            tc.assumeSpeedTestsEnabled();
            % PREDICTED, tagged WEAK - a graphics budget measures
            % MATLAB's renderer as much as this code. The property is
            % directional: vector geography over a basemap must not cost
            % more than the basemap, or every figure pays twice for its
            % decoration.
            %
            % THE FIXTURE IS A REPRESENTATIVE RASTER, NOT A TOY, and the
            % first version was not. Against a 36x72 grid the ratio
            % measured 3.29 and the budget failed - correctly, because
            % nobody draws a coastline over 2 592 cells. Against the
            % shipped 10-arc-minute grid it is 0.139. Third time a Stage
            % D fixture has been too small to ask its own question
            % (PV-069, PV-076); the pattern is now named.
            G = geo.readGrid(fullfile(geoMapRoot(), "data", ...
                "etopo_10min_surface.mat"), Stride = 2);
            ax = tc.axesFor();
            geo.basemap(G, "equirectangular", Parent = ax, Hillshade = "off");
            geo.coastline(ax);
            tc.assertRatioBudget( ...
                @() geo.coastline(ax), ...
                @() geo.basemap(G, "equirectangular", Parent = ax, ...
                                Hillshade = "off"), ...
                1.5, 0.5, "coastline draw / basemap draw [PREDICTED]", ...
                Weak = true);
        end
    end

    % ==================================================================
    methods (Access = private)
        function ax = axesFor(tc)
            ax = axes('Parent', tc.figureFor());
        end



        function km = walkBar(~, H, crs)
            %WALKBAR  Ground length of the drawn bar, by walking along it.
            %   The bar was built from ONE derivative at ONE point; this
            %   accumulates four thousand great-circle steps across it,
            %   which is a different quantity computed a different way.
            xs = zeros(0, 1);
            for k = 1:numel(H.Patches)
                xs = [xs; H.Patches(k).XData(:)]; %#ok<AGROW> per patch
            end
            x0 = min(xs);
            x1 = max(xs);
            yb = mean(H.Patches(1).YData(:));
            % SIXTEEN THOUSAND, AND THE NUMBER IS MEASURED. The walk is
            % a polygonal approximation of an arc and converges as
            % O(1/n^2): against the closed form R*cos(lat) its own error
            % runs 3.5e-7 at n=500, 2.2e-8 at 2000, 6.0e-9 at 4000 and
            % 4e-10 at 16000. The bar's own calibration error is 5.3e-12,
            % so below about 16000 this test measures ITS OWN
            % discretisation and not the bar - which is what it did at
            % 4000, reporting 1.24e-8 against a 1e-9 bound. The
            % instrument was sharpened; the bound did not move.
            n = 16000;
            xv = linspace(x0, x1, n);
            [lon, lat] = geo.unproject(xv, repmat(yb, 1, n), crs);
            step = geo.greatCircle([lon(1:end-1).', lat(1:end-1).'], ...
                [lon(2:end).', lat(2:end).']);
            km = sum(step.DistanceKm);
        end
    end
    methods (Test, TestTags = {'robustness'})

        function noLabelOverlapsTheFrame(tc)
            % PV-164. THE CLAIM ITSELF, not a proxy for it. The first
            % version of this test measured the gap of ONE label on the
            % straight bottom edge and inferred the rest; the defect
            % lived on SLANTED edges, where the axis-aligned rectangle
            % reaches a corner into the frame while its anchor sits
            % clear. Nine of ten labels on a polar tile overlapped and
            % the proxy test stayed green.
            %
            % Fault injection, run before this was trusted: with the
            % support term removed, this reports 9 of 10 on the polar
            % case - 80N, 75N, 70N, 65N, 60N, 15W, 30W, 60W, 75W - and
            % 0 of 10 with it. Polygon containment, not bounding boxes:
            % a curved frame segment's box is far larger than the band
            % and reports two phantom hits on Robinson.
            for name = ["robinson" "mercator" "polarstereographic"]
                if name == "polarstereographic"
                    crs = geo.crs(name, CenterLongitude = -45);
                    lon = -75:0.5:-10;
                    lat = (58:0.25:84).';
                else
                    crs = geo.crs(name);
                    lon = -179:2:179;
                    lat = (-85:2:85).';
                end
                f = tc.figureFor([330 260]);      % PV-207: sized after creation
                % (closed on teardown by figureFor)
                ax = axes('Parent', f);
                G = geo.grid(lon, lat, zeros(numel(lat), numel(lon)));
                geo.basemap(G, crs, Parent = ax);
                geo.graticule(ax, crs);
                geo.frame(ax, crs);
                tx = findobj(ax, 'Type', 'text');
                pa = findobj(ax, 'Type', 'patch');
                tc.assertNotEmpty(tx, "no labels drawn for " + name);
                tc.assertNotEmpty(pa, "no frame drawn for " + name);
                bad = strings(1, 0);
                for k = 1:numel(tx)
                    e = get(tx(k), 'Extent');
                    cx = [e(1), e(1) + e(3), e(1) + e(3), e(1)];
                    cy = [e(2), e(2), e(2) + e(4), e(2) + e(4)];
                    for j = 1:numel(pa)
                        X = get(pa(j), 'XData');
                        Y = get(pa(j), 'YData');
                        if any(inpolygon(cx, cy, X(:), Y(:))) || ...
                                any(inpolygon(X(:), Y(:), cx, cy))
                            bad(end + 1) = string(get(tx(k), 'String')); %#ok<AGROW>
                            break
                        end
                    end
                end
                % JOIN OF AN EMPTY STRING ARRAY IS <missing>, and
                % sprintf("%s", <missing>) ERRORS - so this diagnostic
                % threw in exactly the case where the verification would
                % have PASSED, and the test could only ever report an
                % error. Build the list only when there is one.
                if isempty(bad)
                    tc.verifyEmpty(bad);
                else
                    tc.verifyEmpty(bad, sprintf( ...
                        "%s: %d label(s) overlap the frame: %s", ...
                        name, numel(bad), join(bad, ", ")));
                end
            end
        end

        function noMeridianLabelReachesPastItsOwnAnchor(tc)
            % PV-198, and the invariant that ends V17 rather than a
            % tolerance that hides it. A label CENTRED on its tick
            % hangs half its width past the edge of its own map, and
            % in a panel that half points straight at the neighbouring
            % tile's first label across the seam: hosted CI measured
            % '15W'(tile 1) against '75W'(tile 2) overlapping by
            % 1.22 pt and the next pair by 0.48 pt, both HORIZONTAL.
            %
            % ANCHOR-RELATIVE, NOT XLIM-RELATIVE, because the obvious
            % form is unachievable and was tried: the westernmost
            % anchor sits 0.030047 data units OUTSIDE XLim, so no
            % alignment can put its glyphs inside it and the assertion
            % could only ever have been loosened. What the seam needs
            % is that the glyphs reach no further out than the anchor
            % they belong to.
            %
            % THE PREMISE IS BUILT ON THE POLAR CASE ON PURPOSE. In
            % the panel that shows V17, this machine justifies
            % NOTHING - its labels are narrow enough to fit - which is
            % the same reason the collision has never reproduced here.
            % The westernmost meridian of a polar fan anchors AT the
            % map's left extreme, so its centred block hangs half its
            % width past that anchor whatever the font measures, and
            % the premise cannot quietly fail to build on a machine
            % whose text metrics differ.
            worst = -inf;
            for name = ["equirectangular" "robinson" "polarstereographic"]
                if name == "polarstereographic"
                    crs = geo.crs(name, CenterLongitude = -45);
                    lon = -75:0.5:-10;
                    lat = (58:0.25:84).';
                else
                    crs = geo.crs(name);
                    lon = -179:2:179;
                    lat = (-85:2:85).';
                end
                f = tc.figureFor([330 260]);      % PV-207: sized after creation
                % (closed on teardown by figureFor)
                ax = axes('Parent', f);
                G = geo.grid(lon, lat, zeros(numel(lat), numel(lon)));
                geo.basemap(G, crs, Parent = ax);
                H = geo.graticule(ax, crs);
                geo.frame(ax, crs);
                xl = get(ax, 'XLim');
                meridians = find(H.LabelIsMeridian);
                tc.assertNotEmpty(meridians, ...
                    "no meridian label survived on " + name);
                justified = 0;
                bad = strings(1, 0);
                for k = meridians
                    e = get(H.Labels(k), 'Extent');
                    p = get(H.Labels(k), 'Position');
                    if get(H.Labels(k), 'HorizontalAlignment') ~= "center"
                        justified = justified + 1;
                    end
                    % The reach past its OWN anchor, on whichever side
                    % it overhangs; negative when the block is clear.
                    over = max((e(1) + e(3)) - max(xl(2), p(1)), ...
                               min(xl(1), p(1)) - e(1));
                    if over > 0
                        bad(end + 1) = string(get(H.Labels(k), 'String')) ...
                            + " by " + string(over); %#ok<AGROW>
                    end
                    worst = max(worst, over);
                end
                if isempty(bad)
                    tc.verifyEmpty(bad);
                else
                    tc.verifyEmpty(bad, sprintf( ...
                        "%s: %d meridian label(s) reach past their own " + ...
                        "anchor: %s", name, numel(bad), join(bad, ", ")));
                end
                if name == "polarstereographic"
                    tc.assertGreaterThan(justified, 0, "nothing was " + ...
                        "justified on " + name + "; the premise this " + ...
                        "point rests on is not built");
                end
            end
            % EXACTLY ZERO, and measured rather than allowed: a
            % justified block's edge IS its anchor, so the residual is
            % not the rounding of two different numbers. Read
            % +0.000e+00 on the polar case and -2.2e-01 on the global
            % ones, on the bridge, 28-Aug.
            tc.verifyAndRecord(worst, 0, ...
                "meridian label reach past its own anchor", "data units");
        end
    end

end
