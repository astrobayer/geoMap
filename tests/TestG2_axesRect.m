classdef TestG2_axesRect < GeoMapTestCase
%TESTG2_AXESRECT  GEO.INTERNAL.AXESRECTPOINTS, and the PV-157 regression.
%
%   DESCRIPTION
%     The function under test replaces seven hand-rolled copies of "read
%     an axes rectangle in points" that each did it by setting Units and
%     putting them back. On a TILEDLAYOUT-managed axes that read is not
%     free: it flushes a pending relayout and the axes being read keeps
%     the stale rectangle. See the function's own DESCRIPTION for the
%     measurements.
%
%     THE VECTORISATION POINT IS THE REGRESSION TEST, deliberately. "A
%     batched call equals the same inputs one at a time" is exactly the
%     property PV-157 broke: whichever tile was read first came back
%     different from its siblings. Asserting it bitwise, on real panel
%     tiles, is a stronger statement than any tolerance on plotted
%     heights, and it fails on the old implementation.
%
%   See also GEO.INTERNAL.AXESRECTPOINTS, GEO.INTERNAL.PLOTTEDBOX, GEO.PANEL.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 23-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.internal.axesRectPoints" ...
                            "geo.internal.plotBoxPoints"]
    end

    methods (Access = private)

        function ax = plainAxes(tc, pos)
            %PLAINAXES  An axes parented straight to a figure.
            %   No layout manager, so MATLAB's own Units conversion is
            %   safe to call here and can serve as the oracle.
            arguments
                tc
                pos (1,4) double = [0.3 0.4 0.25 0.35]
            end
            ax = axes('Parent', tc.figureFor(), 'Units', 'normalized', ...
                'Position', pos);
        end

        function r = byUnitsToggle(~, axH)
            %BYUNITSTOGGLE  The idiom this function replaces.
            %   Kept HERE and nowhere in the toolbox: it is the oracle for
            %   the unmanaged case and the baseline for the speed budget,
            %   and it must not be reachable from library code again.
            u = get(axH, 'Units');
            set(axH, 'Units', 'points');
            r = get(axH, 'Position');
            set(axH, 'Units', u);
        end

        function b = halfPixelPoints(~)
            %HALFPIXELPOINTS  The bound between the two units conventions.
            %   MATLAB converts a CHILD's units against the figure's pixel
            %   size rounded to an integer; GETPIXELPOSITION uses the
            %   unrounded value. A normalized coordinate is at most 1, so
            %   the two can differ by at most half a pixel. DERIVED, not
            %   fitted - see AXESRECTPOINTS ACCURACY for the four
            %   measurements that established the rounding rule.
            b = 0.5 * 72 / get(groot, 'ScreenPixelsPerInch');
        end

        function pt = figureSizePoints(~, figH)
            %FIGURESIZEPOINTS  The figure's own size, in points.
            %   A figure is not managed by a layout, so toggling ITS units
            %   is safe - which is the whole distinction this round drew.
            u = get(figH, 'Units');
            set(figH, 'Units', 'points');
            p = get(figH, 'Position');
            set(figH, 'Units', u);
            pt = p(3:4);
        end

        function H = threeMapPanel(tc)
            %THREEMAPPANEL  The PV-157 fixture, at the size it was measured.
            lon = -180:4:180;
            lat = -90:4:90;
            fld = @(amp) geo.grid(lon, lat, ...
                amp * repmat(sind(lat(:)), 1, numel(lon)));
            spec = struct('Type', {"map", "map", "map"}, ...
                'Data', {fld(50), fld(30), fld(10)});
            H = tc.keep(geo.panel(spec, Layout = [1 3]));
            drawnow
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function aFreeAspectAxesIsItsOwnPlotBox(tc)
            % PV-215, the half that was wrong in the OTHER direction.
            % GEO.INTERNAL.PLOTTEDBOX letterboxed unconditionally, from
            % diff(xlim)/diff(ylim), which is right on a map - where the
            % axes holds exactly that aspect - and wrong on an axes
            % holding none. Measured on a colorbar-shaped axes, 300 by
            % 14 points with limits 0..1 both ways: it came back 14 by
            % 14, a rectangle the axes does not occupy in either
            % dimension. The function's own LIMITATIONS said the
            % opposite - "on an axes with a free aspect ratio the
            % plotted box IS the axes box, and that is what comes back"
            % - which is how it survived: true of the intent, false of
            % the code, and every caller passed a map.
            f = tc.figureFor([500 300]);
            ax = axes('Parent', f, 'Units', 'points', ...
                'Position', [60 40 300 14]);
            set(ax, 'XLim', [0 1], 'YLim', [0 1]);
            tc.assertEqual(string(ax.DataAspectRatioMode), "auto", ...
                "the premise: this axes must hold no aspect");
            box = geo.internal.plotBoxPoints(ax);
            tc.verifyEqual(box, [60 40 300 14], ...
                'an axes holding no aspect draws in all of itself', ...
                AbsTol = tc.TolGeom);
            tc.verifyEqual(box, geo.internal.plottedBox(ax), ...
                'and the two authorities agree', AbsTol = tc.TolGeom);
        end

        function thePlotBoxIsRightBeforeTheFirstDrawnow(tc)
            % PV-215's second finding, and the reason this function does
            % not read PlotBoxAspectRatio. MATLAB derives that property
            % from the data aspect LAZILY: on a square axes carrying a
            % 2:1 map it reads [400 400 200] - the FIGURE's pixel size -
            % until the next DRAWNOW, and [3.14159 1.5708 1] after.
            % PlotBoxAspectRatioMode says "manual" the whole time, so the
            % mode is no guard, and the stale ratio is 1.0: plausible,
            % and it letterboxes a 2:1 map into a square. The first
            % version of PLOTBOXPOINTS read it and did exactly that.
            %
            % No DRAWNOW here, deliberately. A point that settled the
            % graphics first would pass on the implementation this one
            % exists to refuse.
            f = tc.figureFor([400 400]);
            ax = axes('Parent', f, 'Units', 'points', ...
                'Position', [50 50 300 300]);
            geo.basemap(tc.demoGrid(), "equirectangular", Parent = ax, ...
                Hillshade = "off");
            box = geo.internal.plotBoxPoints(ax);
            tc.verifyEqual(box(3), 300, ...
                'a 2:1 map in a square axes is width-limited', ...
                AbsTol = tc.TolGeom);
            tc.verifyEqual(box(4), 150, ...
                'and half as tall, before any drawnow', RelTol = 0.02);
        end

        function oneRowPerHandleOfDoubles(tc)
            ax = [tc.plainAxes(), tc.plainAxes([0 0 0.5 0.5])];
            r = geo.internal.axesRectPoints(ax);
            tc.verifySize(r, [2 4]);
            tc.verifyClass(r, 'double');
        end

        function theAxesIsNotChangedByBeingMeasured(tc)
            % THE CONTRACT THE FUNCTION EXISTS FOR. Not just this axes:
            % its SIBLINGS too, because the defect this replaces showed
            % up on the tiles that were not the one being read.
            H = tc.threeMapPanel();
            before = arrayfun(@(a) string(a.Units), H.Axes);
            posBefore = arrayfun(@(a) getpixelposition(a, true), ...
                H.Axes, 'UniformOutput', false);
            geo.internal.axesRectPoints(H.Axes(1));
            after = arrayfun(@(a) string(a.Units), H.Axes);
            posAfter = arrayfun(@(a) getpixelposition(a, true), ...
                H.Axes, 'UniformOutput', false);
            tc.verifyEqual(after, before, 'Units must survive a read');
            tc.verifyEqual(posAfter, posBefore, ...
                'measuring one axes must not move any of them');
        end

        function aHandleThatIsNotAnAxesIsRejected(tc)
            % Validation runs before the body, so this is refutable in
            % microseconds however expensive a real read is.
            tc.verifyError(@() geo.internal.axesRectPoints(tc.figureFor()), ...
                'MATLAB:validation:UnableToConvert');
        end

        function aDeletedHandleGivesANaNRowRatherThanAnError(tc)
            % Lines up with the input the way TEXTRECTS does, so a caller
            % never has to track which handles survived.
            ax = [tc.plainAxes(), tc.plainAxes([0 0 0.5 0.5])];
            delete(ax(1));
            r = geo.internal.axesRectPoints(ax);
            tc.verifyTrue(all(isnan(r(1, :))));
            tc.verifyTrue(all(isfinite(r(2, :))));
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function anAxesInAReFractionedTiledLayoutIsWhereItIsRendered(tc)
            % PV-211. GETPIXELPOSITION(ax, true) does not walk a
            % TiledChartLayout: it returns the axes' fraction OF THE
            % LAYOUT multiplied by the FIGURE, so it is right only while
            % the layout fills the page. Every shared-bar panel puts the
            % layout on a fraction (PV-203), and on the five-tile
            % Greenland panel the tiles then read 41.7 pt below where
            % they were drawn. The oracle here is the RENDER (O23): the
            % axes is painted pure red on a white page, the red region's
            % edges are read back from the raster at the screen's own
            % dpi, and the reading must agree with them. A title sits on
            % the layout so that its outer box is not its inner one - the
            % composition is against the OUTER box, and this is where
            % that claim is checked.
            figH = tc.figureFor([800 600]);         % 600 x 450 pt exactly
            tl = tiledlayout(figH, 1, 1, 'Padding', 'compact', ...
                'TileSpacing', 'compact');
            tl.Title.String = 'a title, so outer is not inner';
            ax = nexttile(tl);
            set(ax, 'Color', [1 0 0], 'XTick', [], 'YTick', [], ...
                'Box', 'off', 'XColor', 'none', 'YColor', 'none');
            tl.Units = 'normalized';
            tl.OuterPosition = [0.1 0.25 0.8 0.6];
            drawnow
            ppi = get(groot, 'ScreenPixelsPerInch');
            s = 72 / ppi;
            im = print(figH, '-RGBImage', "-r" + ppi);
            red = im(:, :, 1) > 200 & im(:, :, 2) < 60 & im(:, :, 3) < 60;
            rows = find(any(red, 2));
            cols = find(any(red, 1));
            tc.assertNotEmpty(rows, "the axes did not render");
            nRows = size(im, 1);
            rendered = [(cols(1) - 1) * s, (nRows - rows(end)) * s, ...
                        (cols(end) - cols(1) + 1) * s, ...
                        (rows(end) - rows(1) + 1) * s];
            edges = @(q) [q(1), q(2), q(1) + q(3), q(2) + q(4)];
            r = geo.internal.axesRectPoints(ax);
            % 1.5 device pixels: an edge rasterises to a pixel boundary
            % (1 px, and an anti-aliased partial pixel fails the red
            % test and shrinks the region by up to that), plus the
            % half-pixel units convention the reference point above
            % derives. The defect this must catch is the layout's
            % offset, 0.25 x 450 = 112.5 pt, seventy times this bound.
            tc.verifyAndRecord(max(abs(edges(r) - edges(rendered))), ...
                3 * tc.halfPixelPoints(), ...
                "tiled axes rectangle vs its rendered pixels, layout on a fraction", ...
                "points");
            % THE PREMISE, so the point cannot go vacuous: MATLAB's own
            % recursive read must still be off by about the layout's
            % offset. The naive route loses 0.25 H and regains 0.4 of the
            % axes' own padding fraction, which is under 0.1 H, so more
            % than 0.15 H = 67.5 pt is guaranteed by construction.
            naive = (getpixelposition(ax, true) - [1 1 0 0]) * s;
            tc.verifyGreaterThan(abs(naive(2) - rendered(2)), 0.15 * 450, ...
                "premise: getpixelposition now honours the layout box, " + ...
                "so this point no longer tests the composition");
        end

        function agreesWithMatlabsOwnUnitsConversion(tc)
            % ORACLE O21: MATLAB's units conversion, on an axes with NO
            % layout manager - the one configuration where the toggle
            % cannot perturb anything and is therefore an authority
            % rather than a participant.
            %
            % NOT bitwise, and the reason is measured rather than
            % assumed: MATLAB converts a child's units against the
            % figure's pixel size ROUNDED TO AN INTEGER while this
            % function uses the unrounded value, so the two conventions
            % differ by at most half a pixel. The bound is that half
            % pixel expressed in points - a derivation, not a number
            % chosen to make today's run pass (R6).
            ax = tc.plainAxes();
            drawnow
            d = max(abs(geo.internal.axesRectPoints(ax) - tc.byUnitsToggle(ax)));
            tc.verifyAndRecord(d, tc.halfPixelPoints(), ...
                "axesRectPoints vs MATLAB's own units conversion, plain axes", ...
                "points");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'precision'})

        function aKnownNormalizedPositionGivesItsClosedFormRectangle(tc)
            % ORACLE O22, one call and one known answer: an axes at
            % normalized [0.25 0.25 0.5 0.5] of a figure W x H points
            % must occupy [0.25W 0.25H 0.5W 0.5H]. The figure's OWN
            % points conversion is used for W and H because a figure is
            % not a child and is not subject to the child rounding above,
            % so this comparison is exact. Nothing fitted, nothing
            % measured on the object under test.
            ax = tc.plainAxes([0.25 0.25 0.5 0.5]);
            drawnow
            wh = tc.figureSizePoints(ancestor(ax, 'figure'));
            want = [0.25 * wh(1), 0.25 * wh(2), 0.5 * wh(1), 0.5 * wh(2)];
            r = geo.internal.axesRectPoints(ax);
            tc.verifyAndRecord(max(abs(r - want)), tc.TolGeom, ...
                "axes rectangle vs its closed form at normalized 0.25/0.5", ...
                "points");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'vectorisation'})

        function oneBatchedCallEqualsThreeSingleCalls(tc)
            % PV-157 REGRESSION, and it is bitwise on purpose. Read the
            % three tiles in one call, then one at a time in REVERSE
            % order. Under the Units toggle these disagree: the first
            % handle READ came back 62.214 pt against 52.679 for its
            % siblings, 7 to 8 times in 12, and reversing the order moved
            % the odd one to the far end. A pure read cannot care about
            % order or about how many handles it was given, so bitwise
            % equality is the honest expectation.
            H = tc.threeMapPanel();
            batched = geo.internal.axesRectPoints(H.Axes);
            singly = nan(3, 4);
            for k = 3:-1:1
                singly(k, :) = geo.internal.axesRectPoints(H.Axes(k));
            end
            tc.verifyEqual(singly, batched, ...
                'a read must not depend on how many handles it was given');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function theAnswerDoesNotDependOnTheAxesCurrentUnits(tc)
            % Two calls on one axes wearing different Units. A caller
            % must never have to normalise the axes before asking where
            % it is.
            %
            % NOT BITWISE, and the first version of this test asserted
            % that it was and FAILED - correctly. Changing an axes'
            % Units is not a no-op: MATLAB converts the stored value
            % using the figure's pixel size rounded to an integer, so
            % the axes physically MOVES by up to half a pixel. The
            % premise was wrong, not the function, and the honest
            % assertion is the same half-pixel bound the reference test
            % derives. 'characters' is excluded: it quantises to a font
            % cell, which is a much coarser move and a different claim.
            ax = tc.plainAxes();
            drawnow
            a = geo.internal.axesRectPoints(ax);
            ax.Units = 'inches';
            b = geo.internal.axesRectPoints(ax);
            tc.verifyAndRecord(max(abs(b - a)), tc.halfPixelPoints(), ...
                "axes rectangle read through normalized vs inches", ...
                "points");
        end

        function resizingTheFigureScalesTheRectangle(tc)
            % Equivariance, not invariance: a normalized axes in a figure
            % of twice the width occupies twice the points. Eps-level and
            % not bitwise, because the figure size round-trips through the
            % window manager, which may not honour a request exactly - so
            % the assertion is against the size actually obtained.
            ax = tc.plainAxes();
            figH = ancestor(ax, 'figure');
            drawnow
            before = geo.internal.axesRectPoints(ax);
            w0 = tc.figureSizePoints(figH);
            figH.Position(3) = figH.Position(3) * 2;
            drawnow
            w1 = tc.figureSizePoints(figH);
            after = geo.internal.axesRectPoints(ax);
            k = w1(1) / w0(1);
            tc.verifyAndRecord( ...
                max(abs(after([1 3]) - before([1 3]) * k)), tc.TolGeom, ...
                "axes rectangle under a figure width change, x and w", ...
                "points");
        end

        function aLayoutFillingThePageReadsAsItAlwaysDid(tc)
            % PV-211, the other half. The tiled composition and MATLAB's
            % recursive read coincide exactly while the layout's
            % OuterPosition is [0 0 1 1], which is every panel without a
            % shared bar; so the repair may move nothing there. Two
            % readings of one axes through the two routes, on a
            % full-page layout. The bound is the half-pixel units
            % convention the reference point derives, not a geometric
            % allowance: the routes differ by that or by nothing.
            figH = tc.figureFor([800 600]);
            tl = tiledlayout(figH, 2, 2, 'Padding', 'compact');
            ax = nexttile(tl);
            nexttile(tl);
            drawnow
            s = 72 / get(groot, 'ScreenPixelsPerInch');
            naive = (getpixelposition(ax, true) - [1 1 0 0]) * s;
            tc.verifyAndRecord( ...
                max(abs(geo.internal.axesRectPoints(ax) - naive)), ...
                tc.halfPixelPoints(), ...
                "tiled axes on a full-page layout, composed vs getpixelposition", ...
                "points");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function anAxesInsideAUipanelIsMeasuredAgainstTheFigure(tc)
            % THE CASE THAT RULES OUT THE NAIVE ARITHMETIC. Multiplying a
            % normalized Position by the FIGURE size is right for an axes
            % in a figure and wrong here, because the reference container
            % is the panel. (It is wrong under a tiledlayout too, once the
            % layout is off the full page - PV-211, the reference point
            % above - and that is where GETPIXELPOSITION itself is wrong.) Measured on this
            % geometry: the naive route says x = 105 pt where the truth is
            % 126. The assertion is against the panel-composed truth,
            % which is arithmetic this test does itself (O22), with the
            % half-pixel bound because the panel is a child too.
            figH = tc.figureFor();
            wh = tc.figureSizePoints(figH);
            p = uipanel(figH, 'Position', [0.1 0.1 0.8 0.8]);
            axes('Parent', p, 'Units', 'normalized', ...
                'Position', [0.25 0.25 0.5 0.5]);
            ax = findobj(p, 'Type', 'axes');
            drawnow
            want = [(0.1 + 0.8 * 0.25) * wh(1), (0.1 + 0.8 * 0.25) * wh(2), ...
                    0.8 * 0.5 * wh(1), 0.8 * 0.5 * wh(2)];
            r = geo.internal.axesRectPoints(ax);
            tc.verifyAndRecord(max(abs(r - want)), 2 * tc.halfPixelPoints(), ...
                "axes rectangle through a uipanel, vs the composed truth", ...
                "points");
        end

        function aFigureThatHasNotBeenDrawnIsStillMeasurable(tc)
            % No DRAWNOW anywhere above. Library code must be able to ask
            % where an axes is during construction without forcing a
            % render - forcing one is what lets a layout manager act on a
            % half-built figure (R-038).
            ax = tc.plainAxes();
            r = geo.internal.axesRectPoints(ax);
            tc.verifyTrue(all(isfinite(r)));
            tc.verifyGreaterThan(r(3), 0);
        end

        function aZeroSizedAxesReportsZeroRatherThanFailing(tc)
            % Degeneracy constructed from the geometry, not stumbled on.
            ax = tc.plainAxes([0.5 0.5 0 0]);
            drawnow
            r = geo.internal.axesRectPoints(ax);
            tc.verifyTrue(all(isfinite(r)));
            tc.verifyLessThanOrEqual(r(3), tc.TolGeom);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function theNonMutatingReadCostsNoMoreThanTheToggle(tc)
            tc.assumeSpeedTestsEnabled();
            % The pair is the two ways of answering ONE question about
            % ONE axes, so both sides do the same work on the same
            % object. Unmanaged axes deliberately: the toggle must be
            % safe to call here, and a budget must not be measured on a
            % figure the numerator is repairing.
            %
            % N = 1 axes, inner batch 20; expected 3.9, budget 12.
            % MEASURED on the baseline machine (win64 | R2026a | 16
            % threads), not predicted: four trials read 3.373, 4.064,
            % 3.867 and 3.917, at 190-246 us against 38-70 us absolute.
            % This row is therefore NOT part of debt V11.
            %
            % THE FIRST VERSION OF THIS BUDGET SAID expected 1.0, budget
            % 3, AND FAILED AT 3.147. The repair is a rebaseline against
            % the first real measurement, which is what V11 asks for -
            % not a widening to make today's run pass. A validated
            % threshold is never moved that way; a PREDICTED one is
            % replaced by its measurement the moment one exists.
            %
            % The non-mutating read really is ~4x the toggle, and that
            % is the price of not moving the object being measured. It
            % is 0.2 ms on a call made a handful of times per draw.
            % What the budget is FOR is an order-of-magnitude regression
            % if GETPIXELPOSITION is ever replaced by something that
            % walks the container chain the expensive way.
            %
            % InnerBatch is fixed rather than auto: the automatic choice
            % was 2, which put each sample under a millisecond and gave
            % a band of 0.898 .. 3.826 - timing the timer, not the work.
            ax = tc.plainAxes();
            drawnow
            tc.assertRatioBudget( ...
                @() geo.internal.axesRectPoints(ax), ...
                @() tc.byUnitsToggle(ax), ...
                12, 3.9, ...
                "axesRectPoints / Units-toggle idiom, one axes", ...
                InnerBatch = 20, Weak = true);
        end
    end
end
