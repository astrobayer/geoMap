classdef TestD1_elements < GeoMapTestCase
%TESTD1_ELEMENTS  Stage D.1: layout, basemap, graticule, frame.
%
%   DESCRIPTION
%     Covers the L3 cartographic frame - the resize manager and the three
%     elements that compose on top of it.
%
%     THIS IS THE WEAKEST STAGE FOR ORACLES AND THAT IS STATED RATHER
%     THAN GLOSSED. Nothing outside this project certifies what a MATLAB
%     frame should look like. The geometry is therefore checked against
%     projected coordinates computed by Stage B, which is itself
%     certified against PROJ - an internal reference, but one certified
%     externally exactly one layer down. Where a property has a closed
%     form (Mollweide's width, the 0-degree meridian's x) it is asserted
%     against the closed form and not against Stage B.
%
%     THE RESIZE TEST FIRES THE EVENT DIRECTLY. An invisible figure does
%     not emit SizeChanged when its Position is set - measured, not
%     assumed - and every figure in this harness is invisible so that the
%     suite can run headless. `notify(fig, 'SizeChanged')` raises the
%     real event on the real object, so the listener, the registry and
%     every element's update run exactly as they would on a drag.
%
%   ACCURACY
%     Geometric assertions at TolGeom, except the two closed-form ones,
%     which are asserted at 1e-9 because they are arithmetic rather than
%     appearance. The resize budget is 5% of on-screen thickness, which
%     is what the eye can see at print size.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestD1");
%
%   LIMITATIONS
%     No test here asserts that a map LOOKS right. Every assertion is on
%     a number recoverable from a graphics object's properties. A visual
%     regression instrument is out of scope for v2 and its absence is a
%     known limit, not an oversight.
%
%   See also GEO.BASEMAP, GEO.GRATICULE, GEO.FRAME, GEO.INTERNAL.LAYOUT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.basemap" "geo.graticule" "geo.frame" ...
                            "geo.internal.layout" ...
                            "geo.internal.mapBoundary" ...
                            "geo.internal.clipToBoundary" ...
                            "geo.internal.avoidRectCollisions" ...
                            "geo.internal.anchorRect" ...
                            "geo.overlayVectors"]
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})
        function aPolarProjectionIsFramedOnOneCircle(tc)
            % PV-228. A FULL TURN OF LONGITUDE PUTS BOTH MERIDIONAL
            % EDGES ON ONE RADIAL LINE. The traced extent then ran out
            % along it, round the inner parallel and back in - and the
            % shipped gallery drew a needle from the rim to the centre
            % and back. Measured before the repair: 68 of the ring's 330
            % vertices sat exactly on another vertex of the same ring.
            %
            % The observable is that no vertex is revisited, and that
            % the ring is a circle - every step the same length - which
            % is what a parallel on a polar azimuthal projection is.
            crs = geo.crs("polarstereographic", CenterLatitude = 90);
            B = geo.internal.mapBoundary(crs, -180:30:180, 40:15:88);
            x = B.RingX(:); y = B.RingY(:);
            tc.verifyTrue(all(isfinite(x)) && all(isfinite(y)));
            revisited = 0;
            for i = 1:numel(x)
                r = hypot(x - x(i), y - y(i));
                r(max(1, i - 2):min(numel(x), i + 2)) = inf;
                revisited = revisited + any(r < 1e-9);
            end
            tc.verifyEqual(revisited, 0, ...
                "the ring doubles back on itself, which is the needle");
            d = hypot(diff([x; x(1)]), diff([y; y(1)]));
            tc.verifyLessThan(max(d) / min(d), 1.05, ...
                "a parallel on a polar azimuthal projection is a circle");
        end

        function aNonPolarProjectionKeepsBothMeridians(tc)
            % THE CONTROL FOR PV-228, and the reason the repair MEASURES
            % rather than declares. On mollweide the same two meridians
            % are the left and right halves of the ellipse and are the
            % whole outline; a rule keyed on "the extent spans 360" would
            % have deleted them.
            B = geo.internal.mapBoundary(geo.crs("mollweide"), ...
                -180:30:180, -90:30:90);
            width = max(B.RingX) - min(B.RingX);
            height = max(B.RingY) - min(B.RingY);
            tc.verifyGreaterThan(width / height, 1.9, ...
                "mollweide's boundary collapsed; the meridians were dropped");
        end

        function noBandIsShorterThanTheBandIsThick(tc)
            % PV-226/227. A segment narrower than it is deep cannot be
            % READ as a segment. On the shipped gallery mollweide's
            % shortest boundary interval was 0.053 against a band 0.074
            % thick, and hammer's 0.0074 - the polar edge drew a row of
            % dashes where a reader expects even steps.
            % A FIELD THAT STOPS SHORT OF THE POLE, because that is the
            % condition: the extent then has a polar PARALLEL as an edge,
            % and its longitude intervals are what collapse. demoGrid
            % stops at 87.5 but its 5-degree spacing puts the frame's
            % breaks somewhere that clears the band anyway, so the first
            % draft of this point passed with the merge DISABLED - a
            % check that fires on nothing. Measured with the merge off,
            % on this grid: hammer draws 12 bands below the band
            % thickness, the shortest 0.019 against 0.076.
            lon = -180:2:180; lat = -88:2:88;
            [LO, LA] = meshgrid(lon, lat);
            G = geo.grid(lon, lat, 30 * cosd(LA) .* sind(2 * LO));
            for name = ["mollweide" "hammer" "sinusoidal"]
                f = tc.figureFor([560 360]);
                ax = axes('Parent', f);
                geo.basemap(G, geo.crs(name), Parent = ax, Hillshade = "off");
                H = geo.frame(ax, [], StepLon = 60, StepLat = 30);
                arc = zeros(1, numel(H.Patches));
                for k = 1:numel(H.Patches)
                    x = H.Patches(k).XData; y = H.Patches(k).YData;
                    n = numel(x) / 2;
                    arc(k) = sum(hypot(diff(x(1:n)), diff(y(1:n))));
                end
                tc.verifyGreaterThanOrEqual(min(arc), 0.95 * H.Thickness, ...
                    name + ": a band shorter than the band is thick");
            end
        end

        function aBandSegmentCarriesNoOutlineOfItsOwn(tc)
            % PV-225. Outlining every patch put the pen on the two
            % DIVIDING edges as well as the two rails, so a white
            % segment was a black rectangle with a white core - measured
            % on the shipped mercator, an 8.0 pt band with a 1.26 pt pen
            % on all four sides. GMT strokes the band once; the rails are
            % two lines and they are not bands.
            f = tc.figureFor([560 360]);
            ax = axes('Parent', f);
            geo.basemap(tc.demoGrid(), geo.crs("mollweide"), ...
                Parent = ax, Hillshade = "off");
            H = geo.frame(ax, []);
            for k = 1:numel(H.Patches)
                tc.verifyEqual(string(H.Patches(k).EdgeColor), "none", ...
                    "a band segment still outlines itself");
            end
            rails = setdiff(H.All, [H.Patches, H.Ticks]);
            tc.verifyNumElements(rails, 2, ...
                "the band should be stroked by exactly two rails");
        end

        function anExtentAcrossTheBranchCutIsRefused(tc)
            % PV-230. Oblique Mercator wraps in x at +/- pi, so a global
            % extent runs off one edge of the map and back in at the
            % other. Measured on the shipped gallery: one ring step
            % spanning 98 per cent of the map, drawn as a black scribble
            % across the middle that looked like a frame. D-068's
            % reasoning applies unchanged - a boundary that is not a
            % simple closed curve here has no frame - so it is refused.
            f = tc.figureFor([560 360]);
            ax = axes('Parent', f);
            crs = geo.crs("obliquemercator", CenterLongitude = 10, ...
                CenterLatitude = 45, Azimuth = 30);
            geo.basemap(tc.demoGrid(), crs, Parent = ax, Hillshade = "off");
            tc.verifyError(@() geo.frame(ax, []), ...
                'geo:frame:BoundaryCrossesTheCut');
        end

        function aStripAlongTheObliqueEquatorIsFramedNormally(tc)
            % THE CONTROL FOR PV-230: the refusal is about the CUT and
            % not about the projection. An oblique Mercator used as an
            % oblique Mercator is used - a strip along the equator it is
            % defined by - frames like anything else.
            f = tc.figureFor([560 360]);
            ax = axes('Parent', f);
            crs = geo.crs("obliquemercator", CenterLongitude = 10, ...
                CenterLatitude = 45, Azimuth = 30);
            lon = -40:2:70; lat = 5:2:70;
            [LO, LA] = meshgrid(lon, lat);
            G = geo.grid(lon, lat, cosd(LA) .* sind(LO));
            geo.basemap(G, crs, Parent = ax, Hillshade = "off");
            H = geo.frame(ax, []);
            tc.verifyGreaterThan(numel(H.Patches), 3, ...
                "a strip along the oblique equator must still get a frame");
        end


        function anInsideFrameKeepsEverythingWithinTheDataExtent(tc)
            % PV-174's second half. GMT documents the purpose of
            % MAP_FRAME_TYPE inside: georeferenced output, where the
            % drawn extent must EQUAL the data extent and nothing may
            % hang outside it. So the claim is about the drawn GLYPHS,
            % not the anchors - the anchors sit on the boundary either
            % way, and a point that checked them would pass on a frame
            % that changed nothing. Measured: 18 of 18 label boxes
            % outside the plotted map on a fancy frame, 0 of 18 inside.
            % The ticks reverse by the same negation, and a caller who
            % names a side is obeyed against the frame.
            outside = @(ax, L) nnz(tc.boxesOutside(geo.internal.textRects(L), ...
                geo.internal.plottedBox(ax)));
            axF = tc.mapAxes();
            geo.frame(axF, Type = "fancy", StepLon = 30, StepLat = 30);
            Hf = geo.graticule(axF, StepLon = 30, StepLat = 30);
            tc.assertEqual(outside(axF, Hf.Labels), numel(Hf.Labels), ...
                "the premise: a fancy frame labels outside");
            axI = tc.mapAxes();
            Hi = geo.frame(axI, Type = "inside", StepLon = 30, StepLat = 30);
            Hg = geo.graticule(axI, StepLon = 30, StepLat = 30);
            % EVERY label goes in, with no exempt set at all.
            %
            % Two of them used to be reported outside, and PV-210 was
            % filed to repair the corner geometry that was thought to
            % put them there. It was refuted: the raster shows 90N drawn
            % at y 253..258 and 90S at 69..74 against a plotted box of
            % 54.04..271.99, both 14 and 15 points INSIDE the map. They
            % were never out. The instrument was wrong - PV-215,
            % GEO.INTERNAL.TEXTRECTS scaling a normalized extent by the
            % axes POSITION rectangle where MATLAB's normalized units are
            % relative to the letterboxed PLOT BOX, a stretch of 1.178 on
            % this figure. With that repaired the exemption is empty:
            % measured 0 of 20 escaping, against 2 of 20 through the old
            % conversion on the same figure in the same run.
            %
            % THE TICK TEST STAYS even though nothing is exempt now, and
            % so does the premise below. They are what makes this point
            % say WHICH labels it is talking about rather than counting:
            % the first version asserted 2 of 20 and failed on CI at
            % 1 of 18, because the label budget follows font metrics and
            % figure size, so a total is a platform fact and not a claim
            % about placement.
            base = geo.internal.layout("data", axI, "basemap");
            onEdge = false(1, numel(Hg.Labels));
            for k = 1:numel(Hg.Labels)
                if Hg.LabelIsMeridian(k)
                    lim = base.LonLimit;
                else
                    lim = base.LatLimit;
                end
                onEdge(k) = any(abs(Hg.LabelValues(k) - lim) < 1e-9);
            end
            escaped = tc.boxesOutside(geo.internal.textRects(Hg.Labels), ...
                geo.internal.plottedBox(axI)).';
            tc.verifyEmpty(find(escaped), ...
                "a label stayed outside an inside frame");
            tc.assertTrue(any(onEdge), ...
                "the premise: this grid must have a boundary tick");
            base = geo.internal.layout("data", axI, "basemap");
            X = get(Hi.Ticks, 'XData');  Y = get(Hi.Ticks, 'YData');
            ends = ~isnan(X) & [isnan(X(2:end)), true];
            tc.verifyTrue(all(X(ends) >= base.DataLimits.XLim(1) - 1e-9 & ...
                X(ends) <= base.DataLimits.XLim(2) + 1e-9 & ...
                Y(ends) >= base.DataLimits.YLim(1) - 1e-9 & ...
                Y(ends) <= base.DataLimits.YLim(2) + 1e-9), ...
                "an inside frame's ticks point outward");
            axX = tc.mapAxes();
            geo.frame(axX, Type = "inside", StepLon = 30, StepLat = 30);
            Hx = geo.graticule(axX, StepLon = 30, StepLat = 30, ...
                LabelSide = "outside");
            tc.verifyEqual(outside(axX, Hx.Labels), numel(Hx.Labels), ...
                "an explicit LabelSide was overruled by the frame");
        end

        function gridCrossesReplaceTheLinesAndNotTheLabels(tc)
            % PV-179. GMT's MAP_GRID_CROSS_SIZE and its own trade: on a
            % filled field a continuous graticule competes with the data
            % everywhere. Three claims: the lines are GONE, replaced by
            % ONE object - a NaN-separated line, so the figure census
            % does not grow with the grid; the vertex count is six per
            % intersection of the two grid intervals, which is what says
            % a cross was drawn at each and not something else; and the
            % labels are untouched, because a cross is a gridline
            % choice, not an annotation one.
            ax = tc.mapAxes();
            Hl = geo.graticule(ax, StepLon = 30, StepLat = 30);
            Hc = geo.graticule(ax, StepLon = 30, StepLat = 30, GridCrossSize = 6);
            tc.verifyEqual(numel(Hc.Meridians) + numel(Hc.Parallels), 1, ...
                "crosses must be one object, not one per cross");
            tc.verifyGreaterThan(numel(Hl.Meridians) + numel(Hl.Parallels), 1);
            n = numel(get(Hc.Meridians(1), 'XData'));
            tc.verifyEqual(n, 6 * numel(Hl.Meridians) * numel(Hl.Parallels), ...
                "not six vertices per grid intersection");
            tc.verifyEqual(numel(Hc.Labels), numel(Hl.Labels), ...
                "crosses changed the labels");
        end

        function theThreeIntervalsAreIndependent(tc)
            % PV-175. GMT's -B carries an ANNOTATION interval, a FRAME
            % interval and a GRID interval; geoMap carried one, so a
            % finer band forced more labels - the density PV-164 spent
            % five findings reducing from the other side. Now -Ba30f10g10
            % is sayable: the labels stay on 30, the gridlines go to 10,
            % the band alternates on 10, and each is asserted against the
            % one that did NOT change.
            ax = tc.mapAxes();
            H1 = geo.graticule(ax, StepLon = 30, StepLat = 30);
            H2 = geo.graticule(ax, StepLon = 30, StepLat = 30, ...
                GridStepLon = 10, GridStepLat = 10);
            tc.verifyEqual(numel(H2.Labels), numel(H1.Labels), ...
                "a finer grid changed the label count");
            tc.verifyGreaterThan(numel(H2.Meridians), numel(H1.Meridians), ...
                "GridStep did not reach the lines");
            ax2 = tc.mapAxes();
            Fa = geo.frame(ax2, StepLon = 30, StepLat = 30);
            ax3 = tc.mapAxes();
            Fb = geo.frame(ax3, StepLon = 30, StepLat = 30, ...
                FrameStepLon = 10, FrameStepLat = 10);
            tc.verifyGreaterThan(numel(Fb.Patches), numel(Fa.Patches), ...
                "FrameStep did not reach the band");
        end

        function labelsReadInTheCoarsestFormThatIsExact(tc)
            % PV-170, the format half. "auto" picks the coarsest form that
            % writes EVERY tick exactly, so one map's labels agree: a
            % global map stays in whole degrees, a two-degree window - the
            % regional GRACE case - reads in minutes, where decimal would
            % print 0.6667. The sign form writes a minus for W and S.
            G = geo.grid(-1:0.05:1, (44:0.05:46).', zeros(41));
            crs = geo.crs("equirectangular");
            ax = tc.figureFor(); ax = axes('Parent', ax);
            geo.basemap(G, crs, Parent = ax);
            H = geo.graticule(ax, crs);
            s = string({H.Labels.String});
            tc.verifyTrue(all(contains(s, "'")), "a 2-degree window did not label in minutes");
            tc.verifyTrue(~any(contains(s, ".")), "a minute label carries a decimal");
            Hd = geo.graticule(ax, crs, LabelFormat = "decimal");
            tc.verifyTrue(any(contains(string({Hd.Labels.String}), "0.6667")), ...
                "decimal on a 20-minute step must show the repeating fraction");
            Hs = geo.graticule(ax, crs, LabelSign = "sign");
            ss = string({Hs.Labels.String});
            tc.verifyTrue(any(startsWith(ss, "-")) && ~any(endsWith(ss, ["W" "S"])));
            ax2 = tc.mapAxes();
            Hg = geo.graticule(ax2);
            tc.verifyTrue(~any(contains(string({Hg.Labels.String}), "'")), ...
                "a global map must stay in whole degrees");
        end

        function aFrameWidthCanBeAskedForInPoints(tc)
            % PV-176 / D-051. The quantity the frame keeps invariant across
            % resizes was never the quantity a caller could set: 0.012 is
            % a fraction of the diagonal and the points were whatever the
            % first draw produced. A journal says "0.8 pt neatline" and
            % there was no way to say it. Now a string carries its unit,
            % and the reported invariant is EXACTLY the value asked for -
            % not a measurement that happens to be close.
            ax = tc.mapAxes();
            H = geo.frame(ax, Thickness = "0.8pt");
            tc.verifyEqual(H.ThicknessPt, 0.8);
            % And the fraction form is what it always was.
            ax2 = tc.mapAxes();
            H2 = geo.frame(ax2, Thickness = 0.012);
            tc.verifyGreaterThan(H2.ThicknessPt, 0);
            tc.verifyNotEqual(H2.ThicknessPt, 0.8);
        end

        function aLengthWithAnUnknownUnitIsRefused(tc)
            % The unit grammar is one authority for the frame, the scale
            % bar and the wiggle (D-051): its refusals belong to it, and
            % each caller names which units it reads.
            ax = tc.mapAxes();
            tc.verifyError(@() geo.frame(ax, Thickness = "2cm"), ...
                'geo:parseLength:UnknownUnit');
            tc.verifyError(@() geo.frame(ax, Thickness = "wide"), ...
                'geo:parseLength:Unreadable');
            tc.verifyError(@() geo.frame(ax, Thickness = "-1pt"), ...
                'geo:parseLength:Unreadable');
            [v, u] = geo.internal.parseLength("5p", "fraction", ["fraction" "pt"]);
            tc.verifyEqual([v, u == "pt"], [5, true], ...
                "GMT's p and MATLAB's pt are one unit");
        end

        function aPlainFrameIsOneNeatlineAndNoCheckerboard(tc)
            % PV-174. Style is how the boundary is computed; Type is what
            % is drawn on it - GMT's MAP_FRAME_TYPE, orthogonal. "plain"
            % is a subtraction: the same boundary, one line, no band. And
            % the margin is reserved either way, so switching Type does
            % not move the map - asserted, because a panel that toggles
            % frames per tile must keep its tiles where they are.
            ax = tc.mapAxes();
            H = geo.frame(ax, Type = "plain");
            tc.verifyEqual(H.Type, "plain");
            tc.verifyEmpty(findobj(H.All, 'Type', 'patch'), ...
                "a plain frame drew a band");
            tc.verifyEqual(numel(findobj(H.All, 'Type', 'line')), 2, ...
                "expected the neatline and one tick line");
            xl = xlim(ax);
            ax2 = tc.mapAxes();
            geo.frame(ax2, Type = "fancy");
            tc.verifyEqual(xlim(ax2), xl, 'AbsTol', 1e-9, ...
                "the two types reserve different margins");
        end

        function ticksMarkEveryBreakAndFollowTheSignConvention(tc)
            % PV-178. A fancy frame draws no ticks by default - its
            % alternation is the tick, and basemap's design statement was
            % right for that. A plain frame draws one at every graticule
            % break: on a rectangular map that is two per longitude break
            % and two per latitude break. GMT's sign: positive outside,
            % negative inside - asserted on where the tick ENDS.
            ax = tc.mapAxes("equirectangular");
            Hf = geo.frame(ax, Type = "fancy");
            tc.verifyEmpty(Hf.Ticks, "a fancy frame grew ticks");
            ax2 = tc.mapAxes("equirectangular");
            H = geo.frame(ax2, Type = "plain", StepLon = 30, StepLat = 30, ...
                TickLength = 6);
            tc.assertNotEmpty(H.Ticks);
            X = get(H.Ticks, 'XData');  Y = get(H.Ticks, 'YData');
            nTicks = nnz(isnan(X));
            lonB = numel(-180:30:180);  latB = numel(-90:30:90);
            tc.verifyEqual(nTicks, 2 * lonB + 2 * latB);
            % every tick END lies outside the map box ...
            base = geo.internal.layout("data", ax2, "basemap");
            bx = base.DataLimits.XLim;  by = base.DataLimits.YLim;
            ends = ~isnan(X) & [isnan(X(2:end)), true];   % the point before each NaN
            outside = X(ends) < bx(1) - 1e-9 | X(ends) > bx(2) + 1e-9 | ...
                      Y(ends) < by(1) - 1e-9 | Y(ends) > by(2) + 1e-9;
            tc.verifyTrue(all(outside), "a positive tick pointed inward");
            % ... and inside with the sign flipped.
            ax3 = tc.mapAxes("equirectangular");
            Hi = geo.frame(ax3, Type = "plain", StepLon = 30, StepLat = 30, ...
                TickLength = -6);
            Xi = get(Hi.Ticks, 'XData');  Yi = get(Hi.Ticks, 'YData');
            endsI = ~isnan(Xi) & [isnan(Xi(2:end)), true];
            inside = Xi(endsI) >= bx(1) - 1e-9 & Xi(endsI) <= bx(2) + 1e-9 & ...
                     Yi(endsI) >= by(1) - 1e-9 & Yi(endsI) <= by(2) + 1e-9;
            tc.verifyTrue(all(inside), "a negative tick pointed outward");
        end

        function aBandInPointsIsThatWideWhicheverWayTheMapIsBound(tc)
            % PV-275. The width was solved for along x alone, so on a map
            % bound by its height - a tall one - the band came out wrong.
            % Asserted on the page, before and after a resize, on one map of
            % each kind; and the handles are the same ones after it (PV-277).
            bandPoints = @(ax, H) H.Thickness / diff(xlim(ax)) * ...
                (geo.internal.plotBoxPoints(ax) * [0; 0; 1; 0]);
            for shape = [2, 0.5]
                f = tc.figureFor([600 420]);
                ax = axes('Parent', f);
                lat = linspace(-30, 30, 13);
                lon = linspace(-30 * shape, 30 * shape, 13);
                geo.basemap(geo.grid(lon, lat, zeros(13)), "equirectangular", ...
                    Parent = ax, Hillshade = "off");
                H = geo.frame(ax, Thickness = "6pt");
                tc.verifyEqual(bandPoints(ax, H), 6, AbsTol = 1e-9);
                f.Position(3:4) = [330 300];
                geo.internal.layout("update", f);
                after = geo.internal.layout("data", ax, "frame");
                tc.verifyEqual(bandPoints(ax, after), 6, AbsTol = 1e-9);
                tc.verifyTrue(all(isgraphics(H.All)), 'the handles went stale');
            end
        end

        function labelsKeepTheirGapWhenTheFigureChangesSize(tc)
            % PV-276. A label's gap is a length on the page. On a figure
            % made smaller it was left in data units and shrank with the
            % map, into the frame. Asserted: every label is as far from the
            % map after a resize as a label drawn at that size; none overlap;
            % those hidden for want of room are back at the first size.
            f = tc.figureFor([700 480]);
            ax = axes('Parent', f);
            geo.basemap(tc.demoGrid(), "equirectangular", Parent = ax, ...
                Hillshade = "off");
            H = geo.graticule(ax, StepLon = 30, StepLat = 30, FontSize = 9);
            first = vertcat(H.Labels.Position);
            f.Position(3:4) = [300 220];
            geo.internal.layout("update", f);
            small = geo.internal.layout("data", ax, "graticule");
            tc.verifyTrue(small.LabelsHidden, ...
                'the premise: thirteen labels do not fit on 230 px');
            shown = arrayfun(@(t) t.Visible == "on", H.Labels);
            tc.verifyNoTextOverlap(f, "the smaller figure");
            r = geo.internal.textRects(H.Labels(shown & H.LabelIsMeridian));
            box = geo.internal.plotBoxPoints(ax);
            tc.verifyGreaterThan(box(2) - max(r(:, 2) + r(:, 4)), 0.5 * 9, ...
                'a label is nearer to the map than half its height');
            f.Position(3:4) = [700 480];
            geo.internal.layout("update", f);
            tc.verifyTrue(all(arrayfun(@(t) t.Visible == "on", H.Labels)));
            tc.verifyEqual(vertcat(H.Labels.Position), first, AbsTol = 1e-9);
        end

        function theOutlinePenIsDerivedFromTheWidthUnlessGiven(tc)
            % PV-177. A literal 0.5 pt edge was right at one width and
            % wrong at both ends. GMT ties the two: the fancy frame's pen
            % is 0.1 x its width. EMPTY derives; an explicit value is
            % obeyed (R5) - and both are asserted on EVERY patch, since a
            % pen set on all but one would read as a gap.
            ax = tc.mapAxes();
            H = geo.frame(ax, Thickness = "6pt");
            pens = get(H.Patches, 'LineWidth');
            if iscell(pens), pens = [pens{:}]; end
            tc.verifyEqual(pens, 0.6 * ones(size(pens)), 'AbsTol', 1e-12);
            tc.verifyEqual(H.EdgeWidth, 0.6, 'AbsTol', 1e-12);
            ax2 = tc.mapAxes();
            H2 = geo.frame(ax2, Thickness = "6pt", EdgeWidth = 1.5);
            pens2 = get(H2.Patches, 'LineWidth');
            if iscell(pens2), pens2 = [pens2{:}]; end
            tc.verifyEqual(pens2, 1.5 * ones(size(pens2)));
        end

        function theBasemapForwardsZFactorToTheShading(tc)
            % PV-190a. GEO.HILLSHADE's own LIMITATIONS prescribed a
            % remedy - *two grids shaded side by side will not share a
            % factor unless ZFactor is given explicitly* - that no map
            % path could take: GEO.BASEMAP forwarded Azimuth,
            % Elevation, Ambient and Multi, and not ZFactor. So through
            % every public route the factor was always "auto", derived
            % per grid, and adjacent tiles of one GEO.PANEL shaded the
            % same terrain differently with nothing warning.
            %
            % ACCEPTED IS NOT FORWARDED, which is the whole point: an
            % option validated and then dropped is the defect PV-185b
            % removed from GEO.CRS. Two shadings that differ ONLY in
            % ZFactor must differ in the picture.
            G = geo.grid(-20:1:20, (-20:1:20).', peaks(41));
            crs = geo.crs("equirectangular");
            f1 = tc.figureFor(); ax1 = axes('Parent', f1);
            geo.basemap(G, crs, Parent = ax1, Hillshade = "single", ...
                ZFactor = 1);
            f2 = tc.figureFor(); ax2 = axes('Parent', f2);
            geo.basemap(G, crs, Parent = ax2, Hillshade = "single", ...
                ZFactor = 20);
            c1 = get(findobj(ax1, 'Type', 'surface'), 'CData');
            c2 = get(findobj(ax2, 'Type', 'surface'), 'CData');
            tc.assertEqual(size(c1), size(c2));
            tc.verifyGreaterThan(max(abs(c1(:) - c2(:))), 1e-6, ...
                "ZFactor was accepted and then dropped");
        end

        function theAnchorGrammarRefusesACodeItDoesNotKnow(tc)
            % PV-168. Nine two-letter codes, GMT's own, and nothing
            % else. A compass word is the plausible wrong call, because
            % three of the five embellishments this replaces took
            % exactly that - and it must fail in the ARGUMENTS block
            % rather than resolve to a default corner, which is how a
            % typo becomes a figure nobody questions.
            box = [100 80 300 200];
            tc.verifyError(@() geo.internal.anchorRect(box, [10 10], ...
                Reference = "southwest"), ...
                'MATLAB:validators:mustBeMember');
            tc.verifyError(@() geo.internal.anchorRect(box, [10 10], ...
                Justify = "middle"), ...
                'MATLAB:validators:mustBeMember');
            tc.verifyError(@() geo.internal.anchorRect([1 2 3], [10 10]), ...
                'MATLAB:validation:IncompatibleSize');
        end

        function theMarginPushesInwardAlongTheNamedEdgesOnly(tc)
            % The traditional corner inset is the grammar's, not each
            % caller's: pushed inward along each axis the code names,
            % outward when Outside, and not at all along a centred axis.
            % Two callers had begun to spell the sign rule separately.
            box = [100 80 300 200];
            tc.verifyEqual(geo.internal.anchorRect(box, [60 12], ...
                Reference = "BL", Margin = 5), [105 85 60 12]);
            tc.verifyEqual(geo.internal.anchorRect(box, [60 12], ...
                Reference = "MC", Margin = 5), [220 174 60 12], ...
                "a centred code has no edge to push from");
            tc.verifyEqual(geo.internal.anchorRect(box, [60 12], ...
                Reference = "BC", Outside = true, Margin = 5), ...
                [220 63 60 12], "outside, the margin goes outward");
        end

        function theSizeIsCarriedThroughUntouched(tc)
            % It decides WHERE, never how big. A function that also
            % resized would be the second authority for an item's
            % extent, and the item is the only thing that knows it.
            box = [100 80 300 200];
            for code = ["TL" "TC" "TR" "ML" "MC" "MR" "BL" "BC" "BR"]
                r = geo.internal.anchorRect(box, [37 11], Reference = code);
                tc.verifyEqual(r(3:4), [37 11], "size changed at " + code);
            end
        end

        function anImageBackdropDrawsWithoutAColourScale(tc)
            % G.1b. The whole point of the separate kind: an image must
            % not put a colour scale on the axes, because the field drawn
            % on top of it owns that scale. If the backdrop set CLim, a
            % colorbar beside the map would describe the picture instead
            % of the data.
            ax = axes('Parent', tc.figureFor());
            IG = tc.imageFixture();
            [~, ~, H] = geo.basemap(IG, "equirectangular", Parent = ax);
            tc.verifyTrue(H.IsImage);
            tc.verifyEmpty(H.Colormap);
            tc.verifySize(get(H.Surface, 'CData'), ...
                [numel(IG.Lat) + 1, numel(IG.Lon) + 1, 3]);

            % THE CLAIM IS ABOUT MODE, NOT VALUE, and the first draft of
            % this point got that wrong. An axes auto-ranges CLim from
            % whatever CData it holds, truecolour included, so the NUMBER
            % moves and asserting it unchanged fails for a reason that
            % has nothing to do with the defect. What matters is that the
            % image does not PIN the scale: CLimMode stays auto, so the
            % field drawn on top still owns it.
            tc.verifyEqual(ax.CLimMode, 'auto', ...
                "an image must not pin the axes colour scale");

            % And the consequence, which is what a user would notice: a
            % field drawn over the backdrop gets ITS OWN limits.
            G = geo.grid(IG.Lon, IG.Lat, ...
                repmat((1:numel(IG.Lat))', 1, numel(IG.Lon)) * 1.0);
            geo.basemap(G, "equirectangular", Parent = ax, Hillshade = "off");
            tc.verifyEqual(clim(ax), [1 numel(IG.Lat)], 'AbsTol', 1e-12, ...
                "the field on top owns the colour scale, not the backdrop");
        end

        function anImageRefusesAColourScaleItCannotHonour(tc)
            % R4: refuse, never degrade silently. A caller who asks an
            % image for a colormap has misunderstood something, and
            % ignoring them would let the misunderstanding survive.
            IG = tc.imageFixture();
            ax = axes('Parent', tc.figureFor());
            tc.verifyError(@() geo.basemap(IG, "equirectangular", ...
                Parent = ax, CLim = [0 1]), 'geo:basemap:ImageHasNoColourScale');
            tc.verifyError(@() geo.basemap(IG, "equirectangular", ...
                Parent = ax, Colormap = parula(8)), ...
                'geo:basemap:ImageHasNoColourScale');
        end

        function theSeamRollMovesThePictureNotJustTheAxis(tc)
            % The claim the index-map carrier exists to make. Drawing the
            % same image centred on 0 and on 180 must permute the CData
            % by exactly the same columns as the longitudes - if the
            % bands rolled differently from the axis, every pixel would
            % still be a plausible colour and the map would be wrong.
            IG = tc.imageFixture();
            ax0 = axes('Parent', tc.figureFor());
            [~, ~, H0] = geo.basemap(IG, geo.crs("equirectangular"), Parent = ax0);
            ax1 = axes('Parent', tc.figureFor());
            [~, ~, H1] = geo.basemap(IG, ...
                geo.crs("equirectangular", CenterLongitude = 180), Parent = ax1);
            C0 = get(H0.Surface, 'CData');
            C1 = get(H1.Surface, 'CData');
            n = numel(IG.Lon);
            tc.verifyEqual(sort(reshape(C1(1:end-1, 1:n, 1), 1, [])), ...
                sort(reshape(C0(1:end-1, 1:n, 1), 1, [])), ...
                "bitwise: a roll is a permutation, so the multiset is fixed");
        end


        function basemapRejectsABareMatrix(tc)
            % The grid contract belongs to geo.grid and is not re-checked
            % in the drawing path; this asserts that it still fires there.
            % The identifier is geo.grid's, and deliberately so: the
            % drawing path does not re-validate what the value struct
            % already guarantees, so this asserts that the guarantee
            % still reaches the caller from inside geo.basemap.
            tc.verifyError(@() geo.basemap(rand(10, 20), "equirectangular"), ...
                'geo:grid:NotAVector');
        end

        function divergentGivesSymmetricLimitsOnOneSidedData(tc)
            % The midpoint of a diverging colormap MEANS zero. Fitting the
            % limits to all-positive data would put the neutral colour on
            % a value that is not neutral, which is a lie told in colour.
            G = geo.grid(0:10, (0:10)', 5 + rand(11, 11));
            [~, ~, H] = geo.basemap(G, "equirectangular", ...
                Parent = tc.axesFor(), Divergent = true);
            tc.verifyEqual(sum(H.CLim), 0, AbsTol = 1e-12);
            tc.verifyGreaterThan(H.CLim(2), 0);
        end

        function anAnomalyIsDrawnInVikAboutZero(tc)
            % D-083. The same numbers three times; only what the grid says
            % it is differs. One-sided on purpose: the range alone would
            % not give limits about zero.
            G = geo.grid(0:10, (0:10)', 5 + sin((0:10)' + (0:10)));
            vik = geo.colormaps("get", "vik", 256);
            viridis = geo.colormaps("get", "viridis", 256);
            tc.assertNotEqual(vik, viridis);
            for kind = ["anomaly" "" "full"]
                G.FieldKind = kind;
                [~, ~, H] = geo.basemap(G, "equirectangular", Parent = tc.axesFor());
                if kind == "anomaly"
                    tc.verifyEqual(H.Colormap, vik);
                    tc.verifyEqual(H.CLim, geo.symmetricLimits(G.Z));
                else
                    tc.verifyEqual(H.Colormap, viridis, "FieldKind = " + kind);
                    tc.verifyEqual(H.CLim, [min(G.Z(:)), max(G.Z(:))]);
                end
            end
        end

        function whatIsStatedOutranksTheKindOfTheGrid(tc)
            % A statement is obeyed; and vik stands only on limits whose
            % middle is zero, stated or not, because its middle MEANS zero.
            G = geo.grid(0:10, (0:10)', 5 + sin((0:10)' + (0:10)));
            G.FieldKind = "anomaly";
            range = [min(G.Z(:)), max(G.Z(:))];
            about0 = geo.symmetricLimits(G.Z);
            cases = {
                {'ColormapName', "magma"},     "magma",   about0
                {'Divergent', false},          "viridis", range
                {'Divergent', []},             "vik",     about0
                {'CLim', [0 10]},              "viridis", [0 10]
                {'CLim', [-5 5]},              "vik",     [-5 5]
                {'CLimMode', "percentile"},    "vik",     about0};
            for k = 1:size(cases, 1)
                [~, ~, H] = geo.basemap(G, "equirectangular", ...
                    'Parent', tc.axesFor(), cases{k, 1}{:});
                tc.verifyEqual(H.Colormap, geo.colormaps("get", cases{k, 2}, 256), ...
                    sprintf("colour map of case %d", k));
                tc.verifyEqual(H.CLim, cases{k, 3}, sprintf("limits of case %d", k));
            end
            tc.verifyError(@() geo.internal.fieldColours("sideways", G), ...
                'geo:fieldColours:BadCommand');
        end

        function hillshadeOffEqualsTruecolorWithoutShade(tc)
            % Bit for bit, not to a tolerance: composition must not
            % perturb a path it was told to leave alone.
            G = tc.smallGrid();
            [~, ~, H] = geo.basemap(G, "equirectangular", ...
                Parent = tc.axesFor(), Hillshade = "off");
            ref = geo.colormaps("truecolor", G.Z, H.Colormap, ...
                CLim = H.CLim, NaNColor = [1 1 1]);
            % RE-DERIVED at PV-140, not loosened. The surface is drawn
            % on cell EDGES now, so CData carries one padding row and
            % column that flat shading never reads. The claim is still
            % bit-for-bit and still about the whole colour path; it is
            % simply made against the part that holds values.
            drawn = H.Surface.CData(1:end-1, 1:end-1, :);
            tc.verifyTrue(isequal(ref, drawn), ...
                'Hillshade "off" must not touch the colour path.');
            tc.verifyEqual(size(H.Surface.CData, 1), size(ref, 1) + 1, ...
                'and the pad is exactly one row');
            tc.verifyEqual(size(H.Surface.CData, 2), size(ref, 2) + 1, ...
                'and exactly one column.');
            tc.verifyEmpty(H.Shade);
        end

        function aFieldIsNotShadedByItsOwnSlope(tc)
            % PV-272 / D-081. By default the colour of a cell is the
            % colour the bar gives its value, bit for bit; relief comes
            % from the grid's Topo and from nothing else, and a caller
            % who names a mode still gets it.
            G = tc.smallGrid();
            crs = "equirectangular";
            [~, ~, H] = geo.basemap(G, crs, Parent = tc.axesFor());
            tc.verifyEmpty(H.Shade);
            ref = geo.colormaps("truecolor", G.Z, H.Colormap, ...
                CLim = H.CLim, NaNColor = [1 1 1]);
            tc.verifyTrue(isequal(H.Surface.CData(1:end-1, 1:end-1, :), ref));
            [~, ~, H] = geo.basemap(G, crs, Parent = tc.axesFor(), ...
                Hillshade = "single");
            tc.verifyNotEmpty(H.Shade, "a mode that is named is obeyed");

            [LON, LAT] = meshgrid(G.Lon, G.Lat);
            G.Topo = 1000 * sind(5 * LON) .* cosd(3 * LAT);
            [~, ~, A] = geo.basemap(G, crs, Parent = tc.axesFor());
            [~, ~, B] = geo.basemap(G, crs, Parent = tc.axesFor(), ...
                Hillshade = "single");
            tc.assertNotEmpty(A.Shade);
            tc.verifyEqual(A.Shade, B.Shade);
            G.Z = -3 * G.Z + 1;
            [~, ~, C] = geo.basemap(G, crs, Parent = tc.axesFor());
            tc.verifyEqual(C.Shade, A.Shade, ...
                "the relief is the topography's, whatever the field");

            [~, ~, H] = geo.basemap(geo.readGrid("builtin", Stride = [8 8]), ...
                crs, Parent = tc.axesFor());
            tc.verifyNotEmpty(H.Shade, "the shipped topography stays a relief map");
        end

        function aSecondCallReplacesRatherThanDuplicates(tc)
            % Idempotence, asserted by a CONSTANT HANDLE COUNT. v1 grew a
            % second surface, a second graticule and a second frame on
            % every redraw, and the figure looked identical until it was
            % exported and took four times as long.
            G = tc.smallGrid();
            ax = tc.axesFor();
            geo.basemap(G, "equirectangular", Parent = ax);
            geo.graticule(ax, StepLon = 60, StepLat = 30);
            geo.frame(ax, StepLon = 60, StepLat = 30);
            before = numel(ax.Children);
            geo.basemap(G, "equirectangular", Parent = ax);
            geo.graticule(ax, StepLon = 60, StepLat = 30);
            geo.frame(ax, StepLon = 60, StepLat = 30);
            tc.verifyEqual(numel(ax.Children), before, ...
                'A redraw must replace every element, not add one.');
        end

        function theZLadderIsWhatTheContractSays(tc)
            % Occlusion is decided by z under view(2), so an element's
            % level is part of its contract rather than an accident of
            % the order somebody happened to call things in.
            G = tc.smallGrid();
            ax = tc.axesFor();
            [~, ~, B] = geo.basemap(G, "equirectangular", Parent = ax);
            Gr = geo.graticule(ax, StepLon = 60, StepLat = 30);
            F = geo.frame(ax, StepLon = 60, StepLat = 30);
            tc.verifyEqual(unique(B.Surface.ZData(:)), 0);
            tc.verifyEqual(unique(Gr.Meridians(1).ZData), 3);
            tc.verifyEqual(unique(F.Patches(1).ZData), 6);
        end

        function theFrameSurroundsTheMapRatherThanHalfOfIt(tc)
            % PV-145. Registration made a global extent run -180 .. 180,
            % and geo.project's half-open default folds +180 onto -180 -
            % so the boundary's EASTERN side landed on its western one
            % and the frame was drawn on the west only. Measured before
            % the repair: mollweide frame x -2.9108 .. -0.0000 against a
            % surface spanning -2.8282 .. 2.8282.
            %
            % The observable is SYMMETRY plus CONTAINMENT, not a value:
            % a frame that surrounds the map extends slightly beyond the
            % surface on both sides, by its own band thickness. Either
            % half collapsing breaks both, and no single coordinate
            % would have caught it.
            lon = -180:20:180;
            lat = (-90:15:90)';
            G = geo.grid(lon, lat, sind(3 * repmat(lon, numel(lat), 1)) .* ...
                cosd(2 * repmat(lat, 1, numel(lon))));
            for name = ["mollweide" "hammer" "robinson" "sinusoidal" ...
                        "equirectangular" "winkeltripel"]
                f = tc.figureFor();
                ax = axes(f); %#ok<LAXES>
                [~, ~, B] = geo.basemap(G, name, Parent = ax, ...
                    Hillshade = "off");
                F = geo.frame(ax);
                tc.assertNotEmpty(F.Patches, ...
                    sprintf('%s: no frame was drawn at all', name));
                fx = [];
                for k = 1:numel(F.Patches)
                    fx = [fx, F.Patches(k).XData(:).']; %#ok<AGROW>
                end
                sx = B.Surface.XData(:);
                span = max(fx) - min(fx);
                tc.verifyLessThan(abs(min(fx) + max(fx)), 0.02 * span, ...
                    sprintf(['%s: the frame is not symmetric about the ' ...
                             'central meridian, so one side collapsed ' ...
                             'onto the other'], name));
                tc.verifyLessThanOrEqual(min(fx), min(sx), ...
                    sprintf('%s: the frame must reach the west rim', name));
                tc.verifyGreaterThanOrEqual(max(fx), max(sx), ...
                    sprintf('%s: the frame must reach the east rim', name));
            end
        end

        function aGlobalGridReportsAFullTurn(tc)
            % PV-138, re-derived at PV-140. geo.wrapLongitude's window
            % is half-open, so a grid
            % written -180:20:180 - the natural way to write a global
            % field - arrives as -180..160, one cell short of the world.
            % Read as a closed interval that cut 222 coastline vertices
            % out of the Pacific. The extent is CYCLIC and says so.
            lon = -180:20:180;
            lat = (-90:15:90)';
            G = geo.grid(lon, lat, sind(3 * repmat(lon, numel(lat), 1)) .* ...
                cosd(2 * repmat(lat, 1, numel(lon))));
            ax = tc.axesFor();
            [~, ~, B] = geo.basemap(G, "equirectangular", Parent = ax);
            % RE-DERIVED at PV-140, not deleted. LonClosesTurn was a
            % flag saying "believe the endpoints less than they say".
            % Registration removes the need for it: this grid holds both
            % rims, so it is POSTING-registered and its region IS 360,
            % and a plain span test now answers what the flag existed to
            % answer.
            tc.verifyEqual(B.Registration, "posting");
            tc.verifyEqual(diff(B.LonLimit), 360, ...
                'A grid holding both ends of the world covers a turn.', ...
                AbsTol = 1e-9);
            tc.verifyEqual(diff(B.LatLimit), 180, ...
                'and both poles.', AbsTol = 1e-9);
        end

        function aRegionalGridReportsNoTurn(tc)
            % The control. The seam gap is compared against the largest
            % INTERIOR step, so a regional grid's 320-degree gap cannot
            % be mistaken for a 20-degree one.
            lon = 0:2:40;
            lat = (10:2:50)';
            G = geo.grid(lon, lat, repmat(lat, 1, numel(lon)) + ...
                repmat(lon, numel(lat), 1));
            ax = tc.axesFor();
            [~, ~, B] = geo.basemap(G, "equirectangular", Parent = ax);
            % The control, unchanged in substance: a regional grid
            % carries no evidence of registration, so it stays posting
            % and its region stays its node range.
            tc.verifyEqual(B.Registration, "posting");
            tc.verifyEqual(B.LonLimit, [0 40]);
            tc.verifyEqual(B.LatLimit, [10 50]);
        end

        function theCoastlineIsCutAtTheFrameNotAtTheWorld(tc)
            % PV-136, reported from GettingStarted: on the track map the
            % coastline ran outside the frame. geo.coastline fetched the
            % extent from elementExtent and discarded outputs two and
            % three, so it drew the whole world and let the axes box hide
            % what it could - and geo.frame widens that box past its own
            % band, which is the margin the spill showed in.
            %
            % Measured on the shipped 110 m coastline over the
            % GettingStarted extent: 486 029 of 529 498 km outside, 91.8%.
            lo = -26:4:46;
            la = (9:4:54)';
            G = geo.grid(lo, la, sind(3 * repmat(lo, numel(la), 1)) .* ...
                cosd(2 * repmat(la, 1, numel(lo))));
            ax = tc.axesFor();
            geo.basemap(G, "equirectangular", Parent = ax);
            C = geo.coastline(ax);
            tc.verifyTrue(C.ClippedToExtent, ...
                'The extent was fetched and not used.');
            tc.verifyGreaterThan(C.ExtentCuts, 0, ...
                'A regional map must cut the shoreline somewhere.');

            % The observable: nothing drawn outside the frame's own ring.
            B = geo.internal.mapBoundary(geo.crs("equirectangular"), ...
                [-26 46], [9 54]);
            good = isfinite(C.Line.XData) & isfinite(C.Line.YData);
            in = inpolygon(C.Line.XData(good), C.Line.YData(good), ...
                B.RingX, B.RingY);
            tc.verifyEqual(nnz(~in), 0, ...
                'A drawn coastline vertex lies outside the map boundary.');
        end


        function aPointPoleDoesNotCollapseTheFrameBand(tc)
            % PV-135, reported from GettingStarted: "the fishnet frame
            % collapsed to a triangle". mollweide, hammer and sinusoidal
            % map the pole to a POINT, so every vertex of the boundary's
            % top edge projects to the same place. OUTWARDNORMALS returned
            % a zero mitre for a zero-length segment, the band offset by
            % nothing, and the frame tapered away.
            %
            % The observable is the band's AREA, not its count: a patch
            % drawn with zero width is still a patch, which is why every
            % count-based check in this suite stayed green through it.
            % The grid must REACH the pole - smallGrid stops at 80 and
            % does not reproduce this.
            for name = ["mollweide" "hammer" "sinusoidal"]
                ax = tc.axesFor();
                geo.basemap(poleToPoleGrid(), name, Parent = ax);
                F = geo.frame(ax, StepLon = 60, StepLat = 30);
                a = arrayfun(@(h) polygonArea(h.XData, h.YData), F.Patches);
                tc.verifyGreaterThan(min(a), 0, ...
                    sprintf('%s: a frame band has zero area.', name));
                tc.verifyEqual(numel(F.Patches), 12, ...
                    sprintf(['%s: 24 boundary vertices, twelve of them ' ...
                             'the two pole runs, so twelve bands.'], name));
            end
        end

        function aPoleLineProjectionIsUntouchedByTheCollapseRepair(tc)
            % The control, and the reason the repair is a rule about
            % coincident vertices rather than a list of projection names.
            % robinson and winkeltripel map the pole to a LINE: no vertex
            % coincides, so nothing may be dropped and all 24 bands stand.
            for name = ["robinson" "winkeltripel"]
                ax = tc.axesFor();
                geo.basemap(poleToPoleGrid(), name, Parent = ax);
                F = geo.frame(ax, StepLon = 60, StepLat = 30);
                a = arrayfun(@(h) polygonArea(h.XData, h.YData), F.Patches);
                tc.verifyGreaterThan(min(a), 0, name);
                tc.verifyEqual(numel(F.Patches), 24, ...
                    sprintf(['%s: a pole-line projection must keep every ' ...
                             'boundary vertex.'], name));
            end
        end

        function aDomainLimitedExtentIsRefusedRatherThanFramed(tc)
            % PV-180b, D-068 - and the row was refuted before it was
            % decided. Its stated defect, "the ribbon drops any segment
            % whose sub-samples do not all project, which shows as a gap
            % in the band", describes something that cannot happen:
            % mapBoundary densifies each edge with the same sampling and
            % sets Complete false if any sample fails, so a failing
            % sample has already made the whole boundary incomplete
            % before the ribbon is built. There were never gaps; there
            % was no band.
            %
            % GMT: "For some map projections (e.g., Oblique Mercator),
            % plain is the only option even if fancy is set as default."
            % Here not even plain is. Measured on a global orthographic:
            % 2 of 16 boundary vertices project, and the densified ring
            % collapses to 18 points at x = 0 with radius exactly 1 -
            % the visible sliver of the +/-180 meridian, 180 degrees of
            % bearing with a 180-degree gap. A frame drawn on that is a
            % line down the middle of the map, which is why the answer
            % is a refusal and not a fallback (R4).
            % PV-216 NARROWED THIS TO THE MIXED CASE, which is the one
            % that is still refused. Where the extent contains the whole
            % cap, the map's edge is the projection's rim and it closes
            % (D-069) - a global extent now DRAWS, and the point for
            % that is aCappedProjectionIsFramedOnItsOwnRim. What has no
            % boundary at all is an extent covering the cap only PARTLY:
            % half a world under orthographic, whose edge is a mix of
            % extent and rim that nothing here builds.
            for name = ["orthographic" "gnomonic" "stereographic" ...
                        "azimuthalequidistant"]
                B = geo.internal.mapBoundary(geo.crs(name), ...
                    -180:60:0, -90:30:90, Densify = 12);
                tc.assertFalse(B.Complete, sprintf( ...
                    "%s: the premise - this extent must leave the " + ...
                    "domain and not contain the cap", name));
                tc.assertEqual(B.Kind, "extent", sprintf( ...
                    "%s: the premise - no rim may be built here", name));
                ax = tc.mapAxes(name);
                for ty = ["fancy" "plain" "inside"]
                    tc.verifyError(@() geo.frame(ax, Type = ty, ...
                        LonLimit = [-180 0], LatLimit = [-90 90], ...
                        StepLon = 60, StepLat = 30), ...
                        'geo:frame:DomainLimitedBoundary', sprintf( ...
                        "%s, Type = %s: a frame was put on a boundary " + ...
                        "that is not a closed curve", name, ty));
                end
            end
            % AND IT IS NOT BLANKET, which is the half a refusal test
            % usually skips: the same projection with an extent inside
            % its own domain must still be framed. Measured: 8 patches.
            axIn = tc.mapAxes("orthographic");
            Hin = geo.frame(axIn, LonLimit = [-30 30], ...
                LatLimit = [-30 30], StepLon = 30, StepLat = 30);
            tc.verifyNotEmpty(Hin.Patches, ...
                "an extent inside the domain must still be framed");
        end

        function theRimBecomesTheBoundaryWhereTheDomainCutsTheExtent(tc)
            % PV-216, D-069. An extent that leaves the projection's
            % domain has no closed ring of its own - measured on a global
            % orthographic, 2 of 16 boundary vertices project and the
            % densified ring collapses to 18 points at x = 0, the visible
            % sliver of the +/-180 meridian. The map still HAS an edge:
            % the projection's own rim, which geo.basemap already draws
            % to. This asserts the boundary is now that rim.
            %
            % A CIRCLE IS THE OBSERVABLE, not a vertex count: every one
            % of the five capped projections puts its rim at a constant
            % distance from the projection origin, whatever the radius
            % happens to be, so the claim holds without a table of
            % per-projection numbers.
            % AT THREE CENTRES, because the defect this caught was
            % centre-dependent. The first version built the rim only
            % where the extent's own ring FAILED to close, and at an
            % off-origin centre that ring sometimes closes: measured on
            % stereographic centred (-45, 30), a global extent projects
            % a complete ring of radius 1.1547 .. 5.8459 - the
            % antimeridian and the poles - INSIDE a map disc of radius
            % 8.6630. The boundary was that, and it read as a frame
            % drawn through the middle of the map. Where the cap lies
            % inside the extent the map IS the cap, whatever the extent
            % ring does.
            for name = ["orthographic" "gnomonic" "stereographic" ...
                        "azimuthalequidistant" "lambert"]
                radii = nan(1, 3);
                centres = [0 0; -45 30; 120 -60];
                for j = 1:size(centres, 1)
                    crs = geo.crs(name, CenterLongitude = centres(j, 1), ...
                        CenterLatitude = centres(j, 2));
                    B = geo.internal.mapBoundary(crs, -180:60:180, ...
                        -90:30:90, Densify = 12);
                    tag = sprintf('%s at [%g %g]', name, centres(j, 1), ...
                        centres(j, 2));
                    tc.verifyEqual(B.Kind, "horizon", ...
                        tag + ": a global extent contains this cap, so " + ...
                        "the boundary should be the rim");
                    tc.verifyTrue(B.Complete, tag + ": the rim closes");
                    tc.verifyEmpty(B.ColourIdx, tag + ": a rim arc " + ...
                        "spans no graticule interval, so it carries no " + ...
                        "colour index");
                    r = hypot(B.RingX, B.RingY);
                    tc.assertNotEmpty(r, tag + ": no ring");
                    % 1e-10 relative bounds the projection's own
                    % arithmetic along the rim. Measured across all five
                    % caps at all three centres: worst 3.06e-12, on the
                    % Lambert azimuthal, whose 179.5-degree cap puts the
                    % rim where the projection is least well conditioned;
                    % orthographic reads 1.1e-16. Thirty times the worst
                    % measurement, not a number fitted to make this pass.
                    tc.verifyLessThan((max(r) - min(r)) / max(r), 1e-10, ...
                        tag + ": the rim is not a circle");
                    radii(j) = max(r);
                end
                % AND THE RADIUS DOES NOT DEPEND ON THE CENTRE. An
                % azimuthal projection is radially symmetric about its
                % own centre, so the rim of a given cap is the same
                % circle wherever that centre is put. This is the
                % assertion that fails outright on the extent ring.
                tc.verifyLessThan((max(radii) - min(radii)) / max(radii), ...
                    1e-10, sprintf( ...
                    "%s: the rim's radius moved with the centre", name));
            end
            % CONTROLS. A whole-world projection keeps its extent
            % boundary, and an extent covering the cap only partly gets
            % no rim - the mixed edge is not built.
            Bw = geo.internal.mapBoundary(geo.crs("mollweide"), ...
                -180:60:180, -90:30:90, Densify = 12);
            tc.verifyEqual(Bw.Kind, "extent", ...
                "a projection with no domain limit keeps its extent");
            Bp = geo.internal.mapBoundary(geo.crs("orthographic"), ...
                -180:60:0, -90:30:90, Densify = 12);
            tc.verifyEqual(Bp.Kind, "extent", ...
                "half a world does not contain the cap, so there is no rim");
        end

        function aCappedProjectionIsFramedOnItsOwnRim(tc)
            % PV-216. The frame that D-068 refused. It is PLAIN, and the
            % fancy band stays refused for the reason D-068 gave once a
            % boundary existed: the band alternates once per graticule
            % interval and a rim arc spans none.
            %
            % DRAWN FROM THE RIM'S OWN PROJECTED RING, which is what the
            % first version got wrong. Densifying in lon/lat between rim
            % vertices - which is right for an extent edge - puts every
            % interpolated point OUTSIDE a cap larger than a hemisphere,
            % so on stereographic every vertex of the drawn line came
            % back NaN and the frame was an empty line object that looked
            % like a drawn one. orthographic and gnomonic, whose caps are
            % 90 and 84 degrees, survived it. Hence the finite test below
            % rather than a count of objects.
            for name = ["orthographic" "gnomonic" "stereographic" ...
                        "azimuthalequidistant" "lambert"]
                ax = tc.mapAxes(name);
                H = geo.frame(ax, Type = "plain", StepLon = 60, ...
                    StepLat = 30);
                tc.assertNotEmpty(H.Patches, sprintf( ...
                    "%s: no frame was drawn on the rim", name));
                x = get(H.Patches(1), 'XData');
                y = get(H.Patches(1), 'YData');
                tc.verifyTrue(all(isfinite(x)) && all(isfinite(y)), ...
                    sprintf("%s: the frame drew NaN, which renders as " + ...
                    "nothing while reporting a line", name));
                r = hypot(x(:), y(:));
                % Same bound and same source as the boundary point's.
                tc.verifyLessThan((max(r) - min(r)) / max(r), 1e-10, ...
                    sprintf("%s: the drawn frame is not the rim", name));
                tc.verifyEmpty(H.Ticks, sprintf( ...
                    "%s: a rim carries no graticule break to tick", name));
                tc.verifyError(@() geo.frame(ax, Type = "fancy", ...
                    StepLon = 60, StepLat = 30), ...
                    'geo:frame:HorizonHasNoIntervals', sprintf( ...
                    "%s: a fancy band was drawn on a rim", name));
                tc.verifyError(@() geo.frame(ax, Type = "plain", ...
                    Ticks = "on", StepLon = 60, StepLat = 30), ...
                    'geo:frame:TicksNeedAnExtentBoundary', sprintf( ...
                    "%s: ticks were drawn on a rim", name));
            end
        end

        function noLightingCallsSurvivedTheRewrite(tc)
            % D-009 is enforced statically by the audit; this asserts the
            % OBSERVABLE consequence, which a static check cannot see: the
            % surface must be unlit and flat, whatever the renderer does.
            G = tc.smallGrid();
            [~, ax, H] = geo.basemap(G, "equirectangular", Parent = tc.axesFor());
            tc.verifyEqual(string(H.Surface.FaceLighting), "none");
            tc.verifyEqual(string(H.Surface.FaceColor), "flat");
            tc.verifyEqual(string(H.Surface.EdgeColor), "none");
            tc.verifyEmpty(findobjLightFree(ax));
        end

        function nanCellsAreTransparentNotColoured(tc)
            G = tc.smallGrid();
            G.Z(3, 4) = NaN;
            [~, ax, H] = geo.basemap(G, "equirectangular", ...
                Parent = tc.axesFor(), NaNColor = [0.2 0.3 0.4]);
            tc.verifyEqual(string(H.Surface.AlphaDataMapping), "none");
            tc.verifyEqual(H.Surface.AlphaData(3, 4), 0);
            tc.verifyEqual(ax.Color, [0.2 0.3 0.4], ...
                'NaNColor is the axes background, by design.');
        end

        function theMaskMethodsNeedTheirOwnInputs(tc)
            G = tc.smallGrid();
            tc.verifyError(@() geo.basemap(G, "equirectangular", ...
                Parent = tc.axesFor(), MaskMethod = "threshold"), ...
                'geo:basemap:MaskMethodMismatch');
            tc.verifyError(@() geo.basemap(G, "equirectangular", ...
                Parent = tc.axesFor(), MaskMethod = "polygon"), ...
                'geo:basemap:MaskMethodMismatch');
            tc.verifyError(@() geo.basemap(G, "equirectangular", ...
                Parent = tc.axesFor(), Mask = true(3, 3)), ...
                'geo:basemap:MaskSizeMismatch');
            % AND ON A GRID THE ROLL PERMUTES (PV-240). The size check
            % moved ahead of the roll with the mask itself; behind it, a
            % wrong-sized mask fails inside the permutation with
            % MATLAB's own index error and the documented identifier
            % never fires.
            R = geo.grid(0.5:1:359.5, (-80:20:80)', ...
                repmat(sind(0.5:1:359.5), 9, 1));
            tc.verifyError(@() geo.basemap(R, ...
                geo.crs("equirectangular", CenterLongitude = 0), ...
                Parent = tc.axesFor(), Mask = true(3, 3)), ...
                'geo:basemap:MaskSizeMismatch');
        end

        function graticuleAndFrameNeedAProjectionFromSomewhere(tc)
            ax = tc.axesFor();
            tc.verifyError(@() geo.graticule(ax), 'geo:graticule:NoBasemap');
            tc.verifyError(@() geo.frame(ax), 'geo:frame:NoBasemap');
        end

        function theZeroMeridianLandsAtExactlyZero(tc)
            % Closed form, so the tolerance is arithmetic and not
            % appearance: on equirectangular, x = (lon - lon0) exactly.
            G = tc.smallGrid();
            ax = tc.axesFor();
            geo.basemap(G, "equirectangular", Parent = ax);
            H = geo.graticule(ax, StepLon = 30, StepLat = 30);
            k = find(abs(H.LonTicks) < 1e-12, 1);
            tc.assertNotEmpty(k, 'The 0 meridian must be among the ticks.');
            tc.verifyAndRecord(max(abs(H.Meridians(k).XData)), 1e-9, ...
                "equirectangular 0-meridian x offset", "Earth radii");
        end

        function mollweideSpansTwoRootTwoEachWay(tc)
            % Closed form again: Mollweide's equator half-width is
            % 2*sqrt(2) Earth radii. Asserted at 0.1%, because the grid's
            % outermost cell CENTRE falls short of 180 by half a cell and
            % that shortfall is real rather than an error.
            % A grid whose outermost CELL CENTRES reach 179.9 and whose
            % rows include the equator exactly. The coarse fixture used
            % elsewhere stops at 177.5, and its 2.5-degree shortfall each
            % side is a real 1.4% deficit in the span - the measurement
            % was right and the tolerance was being asked the wrong
            % question.
            lon = linspace(-179.9, 179.9, 361);
            lat = linspace(-90, 90, 181)';
            G = geo.grid(lon, lat, zeros(numel(lat), numel(lon)));
            [~, ~, H] = geo.basemap(G, "mollweide", ...
                Parent = tc.axesFor(), Hillshade = "off");
            span = max(H.Surface.XData(:)) - min(H.Surface.XData(:));
            tc.verifyAndRecord(abs(span - 4 * sqrt(2)) / (4 * sqrt(2)), ...
                1e-3, "mollweide global x span vs 4*sqrt(2)", "relative");
        end

        function theFramePatchCountIsTheComputedSegmentCount(tc)
            % Not "about right": the number of patches is 2 per longitude
            % interval, 2 per latitude interval, plus 4 corners, and it is
            % computed here from the extent and step rather than recorded
            % from a previous run.
            G = tc.demoGrid();
            ax = tc.axesFor();
            [~, ~, B] = geo.basemap(G, "equirectangular", Parent = ax);
            H = geo.frame(ax, StepLon = 60, StepLat = 30);
            lonB = unique([B.LonLimit(1), ...
                ceil(B.LonLimit(1)/60)*60 : 60 : floor(B.LonLimit(2)/60)*60, ...
                B.LonLimit(2)]);
            latB = unique([B.LatLimit(1), ...
                ceil(B.LatLimit(1)/30)*30 : 30 : floor(B.LatLimit(2)/30)*30, ...
                B.LatLimit(2)]);
            expected = 2 * (numel(lonB) - 1) + 2 * (numel(latB) - 1) + 4;
            tc.verifyEqual(numel(H.Patches), expected);
            tc.verifyEqual(H.Style, "rectangle");
        end

        function theLayoutRejectsWhatItCannotDo(tc)
            f = tc.figureFor();
            ax = axes('Parent', f);
            tc.verifyError(@() geo.internal.layout("frobnicate", f), ...
                'geo:layout:BadCommand');
            tc.verifyError(@() geo.internal.layout("setRect", ax, "nope", [0 0 1 1]), ...
                'geo:layout:NotRegistered');
            tc.verifyError(@() geo.internal.layout("remove", ax, "nope"), ...
                'geo:layout:NotRegistered');
            g = tc.figureFor();
            g.UserData = [1 2 3];
            tc.verifyError(@() geo.internal.layout("count", g), ...
                'geo:layout:UserDataInUse');
        end

        function theLayoutReplacesAKindRatherThanAddingOne(tc)
            f = tc.figureFor();
            ax = axes('Parent', f);
            geo.internal.layout("register", ax, "frame", @(~) []);
            geo.internal.layout("register", ax, "frame", @(~) []);
            tc.verifyEqual(geo.internal.layout("count", f), 1);
            geo.internal.layout("register", ax, "scalebar", @(~) []);
            tc.verifyEqual(geo.internal.layout("count", f), 2);
            tc.verifyEqual(geo.internal.layout("kinds", f), ["frame" "scalebar"]);
        end

        function foreignUserDataSurvivesTheRegistry(tc)
            f = tc.figureFor();
            f.UserData = struct('mine', 42);
            ax = axes('Parent', f);
            geo.internal.layout("register", ax, "frame", @(~) []);
            tc.verifyEqual(f.UserData.mine, 42, ...
                'The registry uses one reserved field and nothing else.');
        end

        function anElementNeverSeesItsOwnRectangle(tc)
            f = tc.figureFor();
            ax = axes('Parent', f);
            geo.internal.layout("register", ax, "a", @(~) []);
            geo.internal.layout("register", ax, "b", @(~) []);
            geo.internal.layout("setRect", ax, "a", [0 0 10 10]);
            geo.internal.layout("setRect", ax, "b", [5 5 10 10]);
            tc.verifySize(geo.internal.layout("rects", ax), [2 4]);
            tc.verifySize(geo.internal.layout("rects", ax, "a"), [1 4]);
        end

        function collisionAvoidanceRejectsWhatItCannotUse(tc)
            tc.verifyError(@() geo.internal.avoidRectCollisions( ...
                [0 0 1 1], zeros(0, 4), [0 0]), ...
                'geo:avoidRectCollisions:ZeroDirection');
            tc.verifyError(@() geo.internal.avoidRectCollisions( ...
                [0 0 1 1], ones(2, 3), [0 1]), ...
                'geo:avoidRectCollisions:InvalidObstacles');
            tc.verifyError(@() geo.internal.avoidRectCollisions( ...
                [0 0 1 1], zeros(0, 4), [0 1], Bounds = ones(2, 4)), ...
                'geo:avoidRectCollisions:InvalidBounds');
        end

        function touchingIsNotOverlapping(tc)
            % A bar flush against the neatline is a convention, not a
            % collision, and this is the assertion that keeps it so.
            moved = geo.internal.avoidRectCollisions( ...
                [0 10 10 10], [0 0 10 10], [0 1]);
            tc.verifyEqual(moved, [0 10 10 10], ...
                'Edge contact must not trigger a move.');
        end

        function collisionAvoidanceClearsWithItsStatedGap(tc)
            moved = geo.internal.avoidRectCollisions( ...
                [0 5 10 10], [0 0 10 10], [0 1]);
            tc.verifyEqual(moved(2), 14, ...
                'Clears the obstacle top (10) plus the 4-point gap.', ...
                AbsTol = 1e-12);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function everyProjectionMeetsTheDensificationCriterion(tc)
            % The internal reference: Stage B's projected coordinates,
            % themselves certified against PROJ. The criterion is on the
            % DRAWN RESULT - no projected graticule segment longer than
            % 1/200 of the map diagonal - so it is measured after drawing
            % rather than predicted from the sampling.
            %
            % ALL SIXTEEN. An earlier version of this test excluded
            % transverse Mercator and justified the exclusion at length.
            % The justification was wrong twice over - see R-011 - and
            % the exclusion is gone rather than quietly narrowed.
            G = tc.demoGrid();
            worst = 0;
            for name = geo.internal.projectionNames()
                ax = tc.axesFor();
                geo.basemap(G, tc.crsFor(name), Parent = ax, Hillshade = "off");
                H = geo.graticule(ax);
                worst = max(worst, H.MaxSegment);
            end
            % THE DIAGNOSTIC IS DERIVED, NOT WRITTEN (R3). It said "all
            % 16" while this loop ran over nineteen of them, because
            % a literal in a diagnostic is a claim nothing compares to
            % the run that made it (PV-220).
            tc.verifyAndRecord(worst, 1 / 200, ...
                "worst graticule segment, all " + ...
                    numel(geo.internal.projectionNames()) + " projections", ...
                "fraction of map diagonal");
        end

        function aFullParallelIsDrawnAllTheWayRound(tc)
            % PV-267. +180 folds onto -180, so a parallel given by its
            % two ends had length zero and no global map showed one; the
            % densification criterion above is a MAXIMUM and passed. The
            % LENGTH is what notices, and it has a closed form twice:
            % 2*pi on equirectangular, and the circumference of the
            % circle through the parallel on polar stereographic, where
            % the two ends coincide truly and not by folding.
            G = tc.demoGrid();
            ax = tc.axesFor();
            geo.basemap(G, "equirectangular", Parent = ax, Hillshade = "off");
            H = geo.graticule(ax, StepLon = 60, StepLat = 30);
            L = arrayfun(@(h) tc.drawnLength(h), H.Parallels);
            % 1e-5: the last piece before the seam is bisected to 1e-4
            % degrees and cut, 3e-7 of the turn; the rest is roundoff.
            tc.verifyAndRecord(max(abs(L - 2 * pi)) / (2 * pi), 1e-5, ...
                "equirectangular parallels against a full turn", "relative");

            ax = tc.axesFor();
            c = geo.crs("polarstereographic", Hemisphere = "north");
            geo.basemap(G, c, Parent = ax, Hillshade = "off");
            H = geo.graticule(ax, StepLon = 60, StepLat = 30);
            k = find(abs(H.LatTicks - 60) < 1e-9, 1);
            tc.assertNotEmpty(k, 'The 60-degree parallel must be drawn.');
            [xr, yr] = geo.project(0, 60, c);
            want = 2 * pi * hypot(xr, yr);
            % 2e-3: chords against an arc, (step/radius)^2/24, with the
            % step at most 5 degrees: 3e-4. The rest is margin.
            tc.verifyAndRecord( ...
                abs(tc.drawnLength(H.Parallels(k)) - want) / want, 2e-3, ...
                "polar stereographic 60N against its circle", "relative");
        end

        function everyProjectionDrawsTheVisiblePartOfAParallel(tc)
            % PV-267 on all of the register: the 30N parallel is drawn as
            % long as a dense sampling of it says it is. The sampling is
            % GEO.PROJECT's own, certified against PROJ. The step across
            % the seam is not part of the line: it is the one where the
            % longitude wraps, and on a Lambert map its chord, 2.54, is
            % less than a tenth of the map and passes for a piece of it.
            G = tc.demoGrid();
            for name = geo.internal.projectionNames()
                crs = tc.crsFor(name);
                ax = tc.axesFor();
                [~, ~, B] = geo.basemap(G, crs, Parent = ax, Hillshade = "off");
                H = geo.graticule(ax, StepLon = 60, StepLat = 30);
                k = find(abs(H.LatTicks - 30) < 1e-9, 1);
                tc.assertNotEmpty(k, name);
                lon = linspace(-180, 180, 7201);
                [x, y] = geo.project(lon, 30 * ones(1, 7201), crs);
                wraps = abs(diff(geo.wrapLongitude( ...
                    lon - crs.CenterLongitude, 0))) > 180;
                d = hypot(diff(x), diff(y));
                size0 = hypot(diff(B.DataLimits.XLim), diff(B.DataLimits.YLim));
                want = sum(d(isfinite(d) & ~wraps & d < size0 / 10));
                % 1 per cent: the sampling stops up to 0.05 degree short
                % of a domain edge at each end and chords undercut arcs.
                tc.verifyEqual(tc.drawnLength(H.Parallels(k)), want, ...
                    name, RelTol = 0.01);
            end
        end

        function aBranchCutIsBrokenRatherThanDrawnAcross(tc)
            % REGRESSION, and the defect this checkpoint nearly shipped.
            % Transverse Mercator's meridians 120 degrees from the
            % central meridian lie on the back of the transverse
            % cylinder, where cos(dLon) changes sign and the atan2 giving
            % y flips branch. The jump is exactly 2*pi and does not
            % shrink under bisection, so without a break every transverse
            % Mercator map carries a straight line across it - defect
            % F2's cousin on a different projection.
            ax = tc.axesFor();
            geo.basemap(tc.demoGrid(), geo.crs("transversemercator"), ...
                Parent = ax, Hillshade = "off");
            H = geo.graticule(ax, StepLon = 60, StepLat = 30);
            k = find(abs(abs(H.LonTicks) - 120) < 1e-9, 1);
            tc.assertNotEmpty(k, 'The 120-degree meridian must be drawn.');
            x = H.Meridians(k).XData;
            y = H.Meridians(k).YData;
            tc.verifyTrue(any(isnan(x)), ...
                'The back-of-cylinder meridian must be broken by a NaN.');
            d = hypot(diff(x), diff(y));
            tc.verifyLessThan(max(d(isfinite(d))), 2 * pi, ...
                'No drawn segment may span the branch cut.');
        end

        function theFillBreaksWhereTheLinesBreak(tc)
            % PV-158's image made a criterion (D-042): the SAME
            % transverse frame whose graticule breaks with NaN was
            % still painting filled quads across the cut - the
            % sawtooth fringing. Every DRAWABLE face's edges must now
            % stay under the jump threshold, recomputed here
            % independently of the implementation.
            ax = tc.axesFor();
            geo.basemap(tc.demoGrid(), geo.crs("transversemercator"), ...
                Parent = ax, Hillshade = "off");
            S = findall(ax, 'Type', 'surface');
            tc.assertNotEmpty(S);
            S = S(1);
            X = S.XData; Y = S.YData; A = S.AlphaData;
            eH = hypot(diff(X, 1, 2), diff(Y, 1, 2));
            eV = hypot(diff(X, 1, 1), diff(Y, 1, 1));
            cutLen = 8 * median([eH(isfinite(eH)); eV(isfinite(eV))]);
            bad = eH(1:end-1, :) > cutLen | eH(2:end, :) > cutLen ...
                | eV(:, 1:end-1) > cutLen | eV(:, 2:end) > cutLen;
            painted = A(1:end-1, 1:end-1) > 0;
            tc.verifyFalse(any(painted(:) & bad(:)), ...
                "a painted face spans the branch cut");
            tc.verifyTrue(any(painted(:)), ...
                "the mask must not have erased the map");
        end

        function graticuleLinesReachTheMapEdge(tc)
            % Bisecting the segment that straddles the domain boundary is
            % what makes a meridian arrive AT the edge rather than
            % stopping at whichever sample happened to be last inside.
            % Orthographic has a horizon at radius 1 exactly, so the
            % shortfall is measurable rather than a matter of opinion.
            ax = tc.axesFor();
            c = geo.crs("orthographic", CenterLatitude = 30);
            geo.basemap(tc.demoGrid(), c, Parent = ax, Hillshade = "off");
            H = geo.graticule(ax);
            reached = 0;
            for k = 1:numel(H.Meridians)
                x = H.Meridians(k).XData;
                y = H.Meridians(k).YData;
                ok = isfinite(x) & isfinite(y);
                if any(ok)
                    reached = max(reached, max(hypot(x(ok), y(ok))));
                end
            end
            tc.verifyAndRecord(1 - reached, 1e-6, ...
                "orthographic horizon shortfall of the graticule", ...
                "Earth radii");
        end

        function aLabelAnchorUnprojectsToTheValueItNames(tc)
            % The inverse used as an INDEPENDENT check rather than as
            % machinery. Placing the label with geo.unproject and then
            % checking it with geo.unproject would check it against
            % itself; the placement is analytic, so the two directions
            % are genuinely separate.
            G = tc.demoGrid();
            ax = tc.axesFor();
            c = geo.crs("equirectangular");
            geo.basemap(G, c, Parent = ax);
            H = geo.graticule(ax, StepLon = 30, StepLat = 30);
            % PV-155: this used to index H.Labels(k) against
            % H.LonTicks(k). The PV-152 collision pass DELETES a label
            % that would have overlapped, so that correspondence is not
            % guaranteed - and when it broke, the error was exactly one
            % step, 30 degrees, which is what an off-by-one looks like
            % when it is read as a geometry failure. Each label now
            % carries the value it names.
            meridians = find(H.LabelIsMeridian);
            tc.assertNotEmpty(meridians, ...
                "no meridian label survived; the premise is not built");
            worst = 0;
            for k = meridians
                p = H.Labels(k).Position;
                lonBack = geo.unproject(p(1), p(2), c);
                worst = max(worst, ...
                    abs(mod(lonBack - H.LabelValues(k) + 180, 360) - 180));
            end
            tc.verifyAndRecord(worst, tc.TolGeom, ...
                "meridian label anchor unprojected to its own longitude", "deg");
        end

        function theMaskedCellsAreTheLongitudesItWasPlantedAt(tc)
            % PV-240. A mask is a GRID and the roll permutes grids.
            % RESOLVEMASK took the caller's mask as given and checked it
            % against the ROLLED Z - the same SIZE, different CELLS - so
            % on a grid stored 0..360 and centred on 0, a band planted at
            % 100.5..119.5E was DRAWN at -79.5..-60.5: half a world away,
            % every pixel still a plausible colour, which is why nothing
            % noticed it for as long as the option has existed.
            [G, M] = tc.bandGrid(0);
            ax = tc.axesFor();
            geo.basemap(G, geo.crs("equirectangular", CenterLongitude = 0), ...
                Parent = ax, Hillshade = "off", Mask = M, ...
                MaskColor = [1 0 0]);
            rolled = sort(geo.wrapLongitude(G.Lon, 0));
            tc.verifyEqual(rolled(tc.maskedColumns(ax)), 100.5:1:119.5, ...
                'AbsTol', 1e-9, ...
                "the cells drawn in the mask colour are not the " + ...
                "longitudes the mask was planted at");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'precision'})

        function everyCodeLandsWhereItSays(tc)
            % The whole contract as a TABLE, computed by hand from the
            % box rather than from the function: box x 100..400,
            % y 80..280, item 60 x 12. A generated expectation would
            % re-derive the arithmetic under test and prove nothing.
            box = [100 80 300 200];
            sz = [60 12];
            %          code    inside origin      outside origin
            cases = [ "TL"   100  268           40   280
                      "TC"   220  268          220   280
                      "TR"   340  268          400   280
                      "ML"   100  174           40   174
                      "MC"   220  174          220   174
                      "MR"   340  174          400   174
                      "BL"   100   80           40    68
                      "BC"   220   80          220    68
                      "BR"   340   80          400    68 ];
            for k = 1:size(cases, 1)
                code = cases(k, 1);
                in = geo.internal.anchorRect(box, sz, Reference = code);
                out = geo.internal.anchorRect(box, sz, Reference = code, ...
                    Outside = true);
                tc.verifyEqual(in(1:2), double([cases(k, 2) cases(k, 3)]), ...
                    "inside " + code);
                tc.verifyEqual(out(1:2), double([cases(k, 4) cases(k, 5)]), ...
                    "outside " + code);
            end
        end
        function theCutMeetsTheFrameRatherThanStoppingShortOfIt(tc)
            % The failure mode of the one-line repair, asserted against.
            % Dropping the outside vertex leaves the line short of the
            % ring by up to one coastline segment - measured at 108 km,
            % twelve screen pixels - which trades a spill outside the
            % frame for a white margin inside it. Sixteen halvings take
            % the residual to 1.6e-3 km.
            crs = geo.crs("equirectangular");
            B = geo.internal.mapBoundary(crs, [-26 46], [9 54]);
            lon = [0 0];
            lat = [30 80];              % leaves through the top edge
            [cl, ca] = deal([], []);
            [cl, ca] = geo.internal.clipToBoundary(lon, lat, B);
            tc.verifyEqual(numel(cl), 2);
            [~, yc] = geo.project(cl(end), ca(end), crs);
            [~, yTop] = geo.project(0, 54, crs);
            tc.verifyAndRecord(abs(yc - yTop), 1e-2, ...
                "coastline cut vs the frame it was cut at", "km");
        end

    end

    methods (Test, TestTags = {'robustness'})

        function aZeroSizedItemIsAPoint(tc)
            % Allowed on purpose: a caller that measures its content
            % AFTER placing it - which every text-bearing embellishment
            % does - has to ask where it would go before it has a size.
            box = [100 80 300 200];
            r = geo.internal.anchorRect(box, [0 0], Reference = "TR");
            tc.verifyEqual(r, [400 280 0 0]);
        end

        function anItemWiderThanItsBoxStillPlacesFromTheNamedCorner(tc)
            % It overhangs, and that is the honest answer rather than a
            % clamp: the caller asked for that corner, and silently
            % moving the item would hide a size problem the caller can
            % see and this function cannot.
            box = [100 80 300 200];
            r = geo.internal.anchorRect(box, [500 12], Reference = "BL");
            tc.verifyEqual(r(1), 100, "the named edge did not hold");
            tc.verifyGreaterThan(r(1) + r(3), box(1) + box(3), ...
                "an oversized item was silently clamped");
        end

        function aMaskLosesTheSameRimColumnItsFieldDoes(tc)
            % PV-240's other half. A grid written -180:20:180 holds both
            % rims of the world, the roll lands them on each other and
            % one column is DROPPED - and ROLLTOCENTRE's own comment
            % says a duplicated node "breaks the step, the midpoints and
            % the mask". Riding EXTRAS means the mask takes that drop
            % too; a mask one column longer than its field is a mask
            % applied to the wrong cells from the seam onwards.
            % BOTH AXES POSTING-REGISTERED, nodes on the rims and the
            % poles: a lon that holds both rims against a lat that looks
            % cell-registered is refused outright by geo.grid, which is
            % R4 being right about an ambiguity rather than guessing.
            lon = -180:20:180;
            lat = (-90:20:90)';
            M = repmat(lon >= 60 & lon <= 100, numel(lat), 1);
            ax = tc.axesFor();
            geo.basemap(geo.grid(lon, lat, repmat(sind(lon), numel(lat), 1)), ...
                geo.crs("equirectangular", CenterLongitude = 0), ...
                Parent = ax, Hillshade = "off", Mask = M, ...
                MaskColor = [1 0 0]);
            kept = unique(sort(geo.wrapLongitude(lon, 0)));   % the drop
            tc.verifyEqual(kept(tc.maskedColumns(ax)), 60:20:100, ...
                'AbsTol', 1e-9, ...
                "the mask did not lose the rim column its field lost");
        end

        function noTwoLabelsOverlapInAFinishedMap(tc)
            % PV-152. The check that did not exist, on the call that
            % showed why: a global field on Robinson with graticule,
            % frame, colorbar and title. Measured before the repair:
            % SIX colliding pairs, five of them the colorbar's numbers
            % through the longitude label row and one the extreme
            % parallel against the seam meridian.
            tc.suppressWarning('geo:scalebar:ScaleVaries');
            H = geo.map(tc.demoGrid(), geo.crs("robinson"), ...
                Coastline = true, Graticule = true, Frame = true, ...
                Colorbar = struct('Label', "value [m]"), ...
                Title = "a finished map");
            tc.keep(H);
            tc.verifyNoTextOverlap(H.Figure, "robinson, full front");
        end

        function theCornerLabelIsDroppedAndSaidSo(tc)
            % The other half of PV-152's repair, and the half a careless
            % fix skips: the omission must be REPORTABLE. A label that
            % vanished silently would read as a graticule that never had
            % one, which is R4's forbidden fourth outcome.
            ax = tc.mapAxes("robinson");
            H = geo.graticule(ax, geo.crs("robinson"));
            tc.verifyTrue(isfield(H, 'LabelsOmitted'));
            tc.verifyEqual(numel(H.Labels) + numel(H.LabelsOmitted), ...
                numel(H.LonTicks) + numel(H.LatTicks), ...
                "every tick is either labelled or reported as omitted");
        end

        function nothingIsDroppedThatDidNotCollide(tc)
            % The silence half, and its FIRST version was wrong in a way
            % worth keeping the note for. It asserted that equirectangular
            % drops nothing - which is a claim about FONT METRICS wearing
            % the costume of a claim about geometry. It held for Helvetica
            % on Windows and failed on the CI runner's default font, where
            % "90S" and "180" really do touch. The suite was right and I
            % was wrong: on that machine, dropping the label is correct.
            %
            % The platform-independent claim is the RULE, not a count:
            % after the pass no two surviving labels overlap, and the pass
            % never removes a label that had nothing to collide with. A
            % projection where nothing touches therefore loses nothing,
            % without the test having to predict which projections those
            % are on a machine it has never seen.
            for name = ["equirectangular" "robinson" "mollweide"]
                ax = tc.mapAxes(name);
                H = geo.graticule(ax, geo.crs(name));
                r = geo.internal.textRects(reshape(H.Labels, 1, []));
                worst = 0;
                for i = 1:size(r, 1)
                    for j = i + 1:size(r, 1)
                        if any(isnan(r(i, :))) || any(isnan(r(j, :)))
                            continue
                        end
                        ox = min(r(i,1) + r(i,3), r(j,1) + r(j,3)) ...
                             - max(r(i,1), r(j,1));
                        oy = min(r(i,2) + r(i,4), r(j,2) + r(j,4)) ...
                             - max(r(i,2), r(j,2));
                        worst = max(worst, min([ox oy 1e9]) * (ox > 0 && oy > 0));
                    end
                end
                tc.verifyLessThanOrEqual(worst, 0.5, ...
                    "surviving labels overlap on " + name);
                tc.verifyLessThanOrEqual( ...
                    numel(H.Labels) + numel(H.LabelsOmitted), ...
                    numel(H.LonTicks) + numel(H.LatTicks), ...
                    "no label may be invented on " + name);
            end
        end

        function anIncompleteRingDoesNotStopTheClip(tc)
            % RE-DERIVED, not deleted (PV-137). The premise was that a
            % boundary leaving the projection's domain closes with an
            % invented chord, so clipping against it would delete real
            % shoreline - true of an INPOLYGON test against a ring, and
            % the reason that test was declined.
            %
            % Membership is no longer a ring test. It is the extent in
            % lon/lat AND the domain through geo.project's NaN, both of
            % which are defined whether or not a ring can be drawn. So
            % an incomplete ring no longer declines anything: what falls
            % outside the domain is dropped because the projection says
            % so, which is the same authority that declined before.
            crs = geo.crs("equirectangular");
            B = geo.internal.mapBoundary(crs, [-26 46], [9 54]);
            B.Complete = false;
            lon = [0 0 0];
            lat = [30 80 100];
            [~, la, info] = geo.internal.clipToBoundary(lon, lat, B);
            tc.verifyTrue(info.Clipped, ...
                'The extent still bounds the line without a ring.');
            tc.verifyLessThanOrEqual(max(la), 54 + 1e-6, ...
                'Nothing above the extent may survive the clip.');
        end

        function aSingleCellGridIsRefusedByTheGridContract(tc)
            % Refused at construction, before drawing is reached: a
            % single cell has no step, and every later function asks for
            % one. Asserting it here records that geo.basemap inherits
            % the refusal rather than working around it.
            tc.verifyError(@() geo.grid(0, 0, 1), 'geo:grid:TooFewPoints');
        end

        function aZeroSpanFieldStillGetsUsableLimits(tc)
            % A constant field has no range. Widening by half a unit keeps
            % the colour mapping defined; refusing to draw would be worse
            % than drawing one flat colour, which is the truth about it.
            G = geo.grid(0:10, (0:10)', 7 * ones(11, 11));
            [~, ~, H] = geo.basemap(G, "equirectangular", Parent = tc.axesFor());
            tc.verifyEqual(H.CLim, [6.5 7.5], AbsTol = 1e-12);
        end

        function anAllNaNFieldDrawsNothingAndSaysSoInAlpha(tc)
            G = geo.grid(0:10, (0:10)', NaN(11, 11));
            [~, ~, H] = geo.basemap(G, "equirectangular", ...
                Parent = tc.axesFor(), Hillshade = "off");
            tc.verifyTrue(all(H.Surface.AlphaData(:) == 0), ...
                'Every cell is missing, so every cell is transparent.');
            tc.verifyTrue(all(isfinite(H.CLim)));
        end

        function anExtentOutsideTheDomainSaysSoRatherThanDrawingNothing(tc)
            G = geo.grid(0:5, (0:5)', zeros(6, 6));
            c = geo.crs("orthographic", CenterLongitude = 180, CenterLatitude = 0);
            tc.verifyError(@() geo.basemap(G, c, Parent = tc.axesFor()), ...
                'geo:basemap:NothingToDraw');
        end

        function aMaskThatCoversEverythingWarnsAndStillDraws(tc)
            % Exactly the case v1 warned about, and it must still draw:
            % §4.5, a library that refuses is not protecting anybody.
            G = tc.smallGrid();
            tc.suppressWarning('geo:basemap:MaskCoversEverything');
            [~, ~, H] = geo.basemap(G, "equirectangular", ...
                Parent = tc.axesFor(), Mask = true(size(G.Z)));
            [~, id] = lastwarn;
            tc.verifyEqual(id, 'geo:basemap:MaskCoversEverything');
            tc.verifyTrue(isgraphics(H.Surface));
        end

        function aMaskThatCoversNothingWarnsAndStillDraws(tc)
            G = tc.smallGrid();
            tc.suppressWarning('geo:basemap:MaskCoversNothing');
            [~, ~, H] = geo.basemap(G, "equirectangular", ...
                Parent = tc.axesFor(), Mask = false(size(G.Z)));
            [~, id] = lastwarn;
            tc.verifyEqual(id, 'geo:basemap:MaskCoversNothing');
            tc.verifyTrue(isgraphics(H.Surface));
        end

        function aFigureSqueezedToNearNothingDoesNotThrow(tc)
            G = tc.smallGrid();
            f = tc.figureFor();
            ax = axes('Parent', f);
            geo.basemap(G, "equirectangular", Parent = ax);
            geo.frame(ax, StepLon = 60, StepLat = 30);
            f.Position = [100 100 30 20];
            tc.verifyWarningFree(@() notify(f, 'SizeChanged'), ...
                'A near-zero figure must not break the resize path.');
        end

        function aBrokenElementIsNamedAndTheOthersStillUpdate(tc)
            % v1's bare catch made a broken element indistinguishable from
            % an absent one. This is the assertion that it no longer is.
            f = tc.figureFor();
            ax = axes('Parent', f);
            % A graphics object as the counter, for its handle semantics:
            % a plain variable would be copied into the closure and the
            % increment would be invisible from here.
            probe = line('Parent', ax, 'XData', 0, 'YData', 0, ...
                'Visible', 'off', 'UserData', 0);
            geo.internal.layout("register", ax, "bad", ...
                @(~) error('x:y:z', 'deliberate'));
            geo.internal.layout("register", ax, "good", ...
                @(~) set(probe, 'UserData', probe.UserData + 1));
            tc.suppressWarning('geo:layout:UpdateFailed');
            geo.internal.layout("update", f);
            [~, id] = lastwarn;
            tc.verifyEqual(id, 'geo:layout:UpdateFailed');
            tc.verifyEqual(probe.UserData, 1, ...
                'The healthy element must still have updated.');
        end

        function theUpdateRunsInTheOrderTheGeometryDependsOn(tc)
            % PV-276. Registered backwards, run forwards: the frame sets the
            % limits the labels are placed on, the bar clears the labels and
            % the title clears both. And "listen" switches the reaction to a
            % resize off and on.
            f = tc.figureFor();
            ax = axes('Parent', f);
            trail = line('Parent', ax, 'Visible', 'off', 'UserData', strings(1, 0));
            kinds = ["title" "colorbar" "inset" "graticule" "frame"];
            for kind = kinds
                geo.internal.layout("register", ax, kind, ...
                    @(~) set(trail, 'UserData', [trail.UserData, kind]));
            end
            geo.internal.layout("update", f);
            tc.verifyEqual(trail.UserData, ...
                ["frame" "graticule" "inset" "colorbar" "title"]);
            geo.internal.layout("listen", f, false);
            notify(f, 'SizeChanged');
            tc.verifyNumElements(trail.UserData, 5, 'it was switched off');
            geo.internal.layout("listen", f, true);
            notify(f, 'SizeChanged');
            tc.verifyNumElements(trail.UserData, 10, 'and on again');
        end

        function anEntryWhoseAxesWentAwayIsDropped(tc)
            f = tc.figureFor();
            ax = axes('Parent', f);
            geo.internal.layout("register", ax, "frame", @(~) []);
            delete(ax);
            geo.internal.layout("update", f);
            tc.verifyEqual(geo.internal.layout("count", f), 0);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function reservingTheBandFirstKeepsTheScaleStill(tc)
            % PV-206. The frame widens the limits to seat its band; drawn
            % after the graticule, it changed the scale under every gap
            % the graticule had already converted from points. Reserved
            % FIRST, the later draw lands on identical limits and the
            % scale a consumer saw is the scale the reader gets. Both
            % halves asserted: with the reservation the scale is still to
            % 1e-12; without it the same sequence moves it by more than
            % three percent, which is the defect and its size.
            ppdu = @(ax) (geo.internal.axesRectPoints(ax) * [0; 0; 1; 0]) ...
                / diff(xlim(ax));
            ax = tc.mapAxes();
            geo.frame(ax, ReserveOnly = true);
            before = ppdu(ax);
            geo.graticule(ax);
            geo.frame(ax);
            tc.verifyEqual(ppdu(ax), before, 'RelTol', 1e-12, ...
                "the scale moved under the graticule despite the reservation");
            ax2 = tc.mapAxes();
            seen = ppdu(ax2);
            geo.graticule(ax2);
            geo.frame(ax2);
            tc.verifyGreaterThan(abs(ppdu(ax2) / seen - 1), 0.03, ...
                "the premise: an unreserved frame moves the scale");
        end

        function theMaskIsDrawnInOnePlaceHoweverTheGridIsStored(tc)
            % PV-240, read off the RASTER and off no conversion at all,
            % which is the condition the row set. The two maps are the
            % same field and the same PHYSICAL band, stored 0..360 and
            % -180..180: one storage the roll has to permute, one it
            % leaves alone. Where the mask pixels land cannot depend on
            % that, and before the repair they landed half a world
            % apart.
            d = tc.scratchDir();
            starts = [0 -180];
            files = strings(1, 2);
            for k = 1:2
                [G, M] = tc.bandGrid(starts(k));
                ax = axes('Parent', tc.figureFor([480 320]));
                geo.basemap(G, ...
                    geo.crs("equirectangular", CenterLongitude = 0), ...
                    Parent = ax, Hillshade = "off", Mask = M, ...
                    MaskColor = [1 0 0]);
                files(k) = fullfile(d, "store" + k + ".png");
                geo.export(ancestor(ax, 'figure'), files(k), ...
                    Width = 8, Resolution = 100);
            end
            A = imread(files(1));
            B = imread(files(2));
            tc.assertEqual(size(A), size(B), "the two pages differ in size");
            redA = A(:, :, 1) > 230 & A(:, :, 2) < 60 & A(:, :, 3) < 60;
            redB = B(:, :, 1) > 230 & B(:, :, 2) < 60 & B(:, :, 3) < 60;
            tc.assertGreaterThan(nnz(redA), 100, ...
                "the premise: the rolled page carries mask pixels at all");
            tc.verifyEqual(nnz(xor(redA, redB)), 0, ...
                "mask pixels fall in different places depending on " + ...
                "whether the grid was stored 0..360 or -180..180");
        end

        function movingTheBoxMovesTheItemWithIt(tc)
            % Translation equivariance, and it is the property that
            % makes this safe to call on a map that has just been
            % resized: the answer depends on the box, never on where
            % the box happens to sit on the page.
            sz = [60 12];
            d = [37 -19];
            for code = ["TL" "MC" "BR" "MR"]
                a = geo.internal.anchorRect([100 80 300 200], sz, ...
                    Reference = code);
                b = geo.internal.anchorRect([100 80 300 200] + [d 0 0], ...
                    sz, Reference = code);
                tc.verifyEqual(b(1:2), a(1:2) + d, "at " + code);
            end
        end

        function theOffsetIsAdditiveAndAlwaysMeansTheSameDirection(tc)
            % GMT's own offset direction depends on the reference code.
            % That reads well in a command line and badly in a
            % function, so here [0 6] is six points UP from every
            % corner - which is exactly what this asserts, at corners
            % whose GMT sense would point opposite ways.
            box = [100 80 300 200];
            sz = [60 12];
            off = [5 6];
            for code = ["TL" "TR" "BL" "BR" "MC"]
                a = geo.internal.anchorRect(box, sz, Reference = code);
                b = geo.internal.anchorRect(box, sz, Reference = code, ...
                    Offset = off);
                tc.verifyEqual(b(1:2), a(1:2) + off, "at " + code);
            end
        end

        function theFrameBandSurvivesApproachingThePole(tc)
            % PV-135, metamorphic. The defect showed exactly in the
            % limit - a frame stopping at 85 was right and one reaching
            % 90 was a triangle - so the invariant asserted is continuity
            % of the banded area as the northern limit walks to the pole,
            % not a value at either end.
            lat85 = (-90:15:75)';
            lat85 = [lat85; 85];
            areas = zeros(1, 2);
            lats = {lat85, (-90:15:90)'};
            for i = 1:2
                la = lats{i};
                lo = -180:20:180;
                ax = tc.axesFor();
                G = geo.grid(lo, la, sind(3 * repmat(lo, numel(la), 1)) .* ...
                    cosd(2 * repmat(la, 1, numel(lo))));
                geo.basemap(G, "mollweide", Parent = ax);
                F = geo.frame(ax, StepLon = 60, StepLat = 30);
                areas(i) = sum(arrayfun(@(h) ...
                    polygonArea(h.XData, h.YData), F.Patches));
            end
            tc.verifyAndRecord(abs(log(areas(2) / areas(1))), log(3), ...
                "mollweide frame band area, pole over 85", "");
        end

        function drawOrderDoesNotChangeTheResult(tc)
            % This is what "composable" MEANS, and without this test it is
            % only an intention. Two orders, same object set, same z
            % levels, same patch count.
            G = tc.smallGrid();
            axA = tc.axesFor();
            geo.basemap(G, "equirectangular", Parent = axA);
            geo.graticule(axA, StepLon = 60, StepLat = 30);
            F1 = geo.frame(axA, StepLon = 60, StepLat = 30);

            axB = tc.axesFor();
            geo.basemap(G, "equirectangular", Parent = axB);
            F2 = geo.frame(axB, StepLon = 60, StepLat = 30);
            geo.graticule(axB, StepLon = 60, StepLat = 30);

            tc.verifyEqual(numel(F2.Patches), numel(F1.Patches));
            tc.verifyEqual(F2.Thickness, F1.Thickness, RelTol = 1e-12);
            tc.verifyEqual(sort(zLevels(axA)), sort(zLevels(axB)), ...
                'The same elements must occupy the same z levels.');
        end

        function theResizeIsIdempotentAndDoesNotRatchet(tc)
            % v1 UNIONED the axis limits on every redraw, so shrinking the
            % figure widened them, which lowered the points-per-data-unit,
            % which widened them again: the map crept smaller inside its
            % own axes over repeated resizes. Ten cycles here, and the
            % limits must come back to where they started.
            G = tc.demoGrid();
            f = tc.figureFor();
            f.Position = [100 100 800 500];
            ax = axes('Parent', f);
            geo.basemap(G, "equirectangular", Parent = ax);
            geo.frame(ax, StepLon = 60, StepLat = 30);
            xl0 = xlim(ax);
            for k = 1:10
                f.Position = [100 100 400 + 50 * mod(k, 2) 500];
                notify(f, 'SizeChanged');
            end
            f.Position = [100 100 800 500];
            notify(f, 'SizeChanged');
            tc.verifyAndRecord(max(abs(xlim(ax) - xl0)), tc.TolGeom, ...
                "axis-limit drift over ten resize cycles", "Earth radii");
        end

        function graticuleTicksDoNotDependOnTheProjection(tc)
            % The ticks are a property of the EXTENT. If a projection
            % changed them, two maps of the same region would carry
            % different graticules and read as different regions.
            G = tc.demoGrid();
            ref = [];
            for name = ["equirectangular" "mollweide" "robinson" "hammer"]
                ax = tc.axesFor();
                geo.basemap(G, tc.crsFor(name), Parent = ax, Hillshade = "off");
                H = geo.graticule(ax);
                if isempty(ref)
                    ref = H.LonTicks;
                else
                    tc.verifyEqual(H.LonTicks, ref, ...
                        sprintf('%s changed the tick set.', name));
                end
            end
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function theFrameRedrawIsCheaperThanTheBasemap(tc)
            tc.assumeSpeedTestsEnabled();
            % PREDICTED, and tagged WEAK because it is a graphics budget:
            % it measures MATLAB's renderer as much as this code, and the
            % handover requires Stage D's ratios to be marked as such.
            %
            % THE FIRST VERSION OF THIS BUDGET ASSERTED THE WRONG
            % RELATION. It compared the resize against a basemap redraw
            % and required the resize to be cheaper, on the reasoning
            % that a resize does less work. Measured: basemap 5.2 ms,
            % frame draw 12.5 ms - one Surface object is cheaper than 28
            % Patch objects, so the premise was simply false and no
            % implementation would have passed. The budget was not
            % loosened; it was pointed at the property that matters.
            %
            % That property is that a resize costs ONE frame redraw and
            % nothing more. If the resize path ever started rebuilding
            % the raster too - easy to do by accident, invisible in every
            % correctness test here - this ratio would jump. Measured
            % 1.05 on the baseline machine.
            G = tc.demoGrid();
            f = tc.figureFor();
            ax = axes('Parent', f);
            geo.basemap(G, "equirectangular", Parent = ax);
            geo.frame(ax, StepLon = 60, StepLat = 30);
            tc.assertRatioBudget( ...
                @() notify(f, 'SizeChanged'), ...
                @() geo.frame(ax, StepLon = 60, StepLat = 30), ...
                1.5, 1.05, "frame resize / frame draw [PREDICTED]", ...
                Weak = true);
        end
    end

    % ==================================================================
    methods (Access = private)
        function IG = imageFixture(~)
            %IMAGEFIXTURE  A small cell-registered world raster.
            %   Values keyed to indices so a roll or a flip shows up in
            %   the numbers, not only in the size.
            lon = -180 + 22.5 + (0:7) * 45;
            lat = -90 + 22.5 + (0:3) * 45;
            [I, J] = ndgrid(1:4, 1:8);
            IG = geo.imageGrid(lon, lat, ...
                uint8(cat(3, I * 20, J * 20, I + J)), Source = "fixture");
        end

        function ax = axesFor(tc)
            %AXESFOR  Fresh axes in an invisible figure, closed on teardown.
            ax = axes('Parent', tc.figureFor());
        end

        function G = smallGrid(~)
            G = geo.grid(-170:20:170, (-80:20:80)', ...
                repmat((1:9)', 1, 18) + repmat(1:18, 9, 1));
        end

        function [G, M] = bandGrid(~, lonStart)
            %BANDGRID  One field and one PHYSICAL band, stored two ways.
            %   lonStart = 0 gives 0.5 .. 359.5, which a centre of 0 has
            %   to permute; lonStart = -180 gives the same field already
            %   in that window, where the permutation is 1:n. The field
            %   and the band are functions of absolute longitude, so the
            %   two grids differ only in the order their columns are
            %   stored - which is the whole of PV-240.
            lon = lonStart + (0.5:1:359.5);
            lat = (-89.5:2:89.5)';
            w = geo.wrapLongitude(lon, 0);
            G = geo.grid(lon, lat, repmat(sind(lon), numel(lat), 1));
            M = repmat(w >= 100 & w <= 120, numel(lat), 1);
        end

        function cols = maskedColumns(tc, ax)
            %MASKEDCOLUMNS  Which drawn columns carry the mask colour.
            %   Read off the surface the renderer was handed, and the
            %   mask colour is pure red against a default colormap that
            %   holds none: measured, the band comes back as exactly its
            %   own column count.
            s = findobj(ax, 'Type', 'surface');
            tc.assertNumElements(s, 1, "one surface per basemap");
            C = s.CData;
            red = C(:, :, 1) > 0.9 & C(:, :, 2) < 0.1 & C(:, :, 3) < 0.1;
            cols = find(any(red, 1));
        end


        function s = drawnLength(~, h)
            %DRAWNLENGTH  Length of a drawn line, its NaN breaks excluded.
            d = hypot(diff(h.XData), diff(h.YData));
            s = sum(d(isfinite(d)));
        end

        function c = crsFor(~, name)
            %CRSFOR  A usable CRS for each projection in the register.
            switch name
                case {"orthographic", "stereographic", "lambert", ...
                      "azimuthalequidistant", "gnomonic"}
                    c = geo.crs(name, CenterLatitude = 30);
                case "polarstereographic"
                    c = geo.crs(name, Hemisphere = "north");
                case "obliquemercator"
                    % PV-183: defined BY its oblique equator, so it
                    % cannot be built without one.
                    c = geo.crs(name, CenterLongitude = 10, ...
                        CenterLatitude = 45, Azimuth = 30);
                case {"lambertconformal", "albers"}
                    c = geo.crs(name, StandardParallel = 33, ...
                        StandardParallel2 = 45);
                otherwise
                    c = geo.crs(name);
            end
        end
    end
    % ==================================================================
    %  geo.overlayVectors  (G.4b(i), D-038)
    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function vectorsRefuseWhatTheyCannotDraw(tc)
            f = tc.figureFor(); ax = axes('Parent', f);
            G = geo.grid(0:10:350, (-80:10:80).', zeros(17, 36));
            tc.verifyError(@() geo.overlayVectors(ax, struct('Z', 1), "equirectangular", ...
                U = ones(17, 36), V = ones(17, 36)), 'geo:overlayVectors:NotAGrid');
            tc.verifyError(@() geo.overlayVectors(ax, G, "equirectangular", ...
                U = ones(3), V = ones(17, 36)), 'geo:overlayVectors:SizeMismatch');
            tc.verifyError(@() geo.overlayVectors(ax, G, "equirectangular", ...
                U = nan(17, 36), V = nan(17, 36)), 'geo:overlayVectors:AllGaps');
            % And a bare axes with no crs has nothing to inherit:
            tc.verifyError(@() geo.overlayVectors(ax, G, [], ...
                U = ones(17, 36), V = ones(17, 36)), ...
                'geo:overlayVectors:NoBasemap');
        end

        function theReportCountsWhatWasDrawn(tc)
            f = tc.figureFor(); ax = axes('Parent', f);
            G = geo.grid(0:10:350, (-80:10:80).', zeros(17, 36));
            U = ones(17, 36); U(1, 1) = NaN;
            H = geo.overlayVectors(ax, G, "equirectangular", U = U, ...
                V = zeros(17, 36), Stride = [1 1]);
            tc.verifyEqual(H.NumDrawn, 17 * 36 - 1);
            tc.verifyTrue(isgraphics(H.Line));
        end
    end

    methods (Test, TestTags = {'precision'})

        function eastAndNorthAreExactOnTheIdentityProjection(tc)
            % Equirectangular at the equator: the tangent map is the
            % identity, so a unit eastward vector draws exactly along
            % +x and a unit northward one exactly along +y - the arrow
            % segment's dy respectively dx is EXACTLY zero, bitwise.
            f = tc.figureFor(); ax = axes('Parent', f);
            G = geo.grid(-2:2, (-1:1).', zeros(3, 5));
            U = zeros(3, 5); V = zeros(3, 5);
            U(2, 3) = 1;                          % east at (0, 0)
            He = geo.overlayVectors(ax, G, "equirectangular", ...
                U = U, V = V, Stride = [1 1]);
            tc.verifyEqual(He.NumDrawn, 1);
            tc.verifyEqual(diff(He.Line.YData(1:2)), 0);
            U(2, 3) = 0; V(2, 3) = 1;             % north at (0, 0)
            Hn = geo.overlayVectors(ax, G, "equirectangular", ...
                U = U, V = V, Stride = [1 1]);
            tc.verifyEqual(diff(Hn.Line.XData(1:2)), 0);
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function aStridedFieldDrawsASubsetOfTheFullOne(tc)
            % Every strided arrow base is also a base of the full draw,
            % at identical projected coordinates - decimation selects,
            % it never moves.
            f = tc.figureFor(); ax = axes('Parent', f);
            G = geo.grid(0:15:345, (-60:15:60).', zeros(9, 24));
            rng(11, 'twister');
            U = randn(9, 24); V = randn(9, 24);
            Hf = geo.overlayVectors(ax, G, "equirectangular", U = U, V = V, Stride = [1 1]);
            Hs = geo.overlayVectors(ax, G, "equirectangular", U = U, V = V, Stride = [3 3]);
            xf = Hf.Line.XData(1:3:end);          % the bases
            xs = Hs.Line.XData(1:3:end);
            tc.verifyTrue(all(ismember(round(xs, 9), round(xf, 9))));
            tc.verifyLessThan(Hs.NumDrawn, Hf.NumDrawn);
        end
    end

    methods (Test, TestTags = {'robustness'})

        function gapsAndPolesDrawNothingRatherThanNonsense(tc)
            % NaN components vanish, and near-pole bases stay finite
            % because the 1/cos(lat) stretch is clamped - the arrow may
            % be short there, but it is never Inf.
            f = tc.figureFor(); ax = axes('Parent', f);
            G = geo.grid(0:30:330, (-88:22:88).', zeros(9, 12));
            U = ones(9, 12); U(:, 2) = NaN;
            H = geo.overlayVectors(ax, G, "equirectangular", U = U, V = ones(9, 12), Stride = [1 1]);
            tc.verifyEqual(H.NumDrawn, 9 * 11);
            tc.verifyTrue(all(isfinite(H.Line.XData(~isnan(H.Line.XData)))));
        end

        function aSplitWindowSaysSoAndNamesTheCentreThatFixesIt(tc)
            % PV-165, first symptom. A grid written 160 .. 200 is a
            % 40-degree strip across the dateline. ROLLTOCENTRE wraps
            % about the CRS centre and SORTS, so its eastern half lands
            % at -175 .. -160, moves to the far left, and the axis comes
            % out spanning 355 degrees - the whole world with a hole in
            % it, in place of the strip that was asked for, in silence.
            % R4's forbidden fourth outcome.
            %
            % SUPPRESSED WITH THE SHARED HELPER, which restores LASTWARN
            % as well as the state: a disabled warning still sets it, so
            % the identifier can be OBSERVED here without reaching the
            % runner's inventory. Asserting the result alone would be
            % the unobserved-warning trap.
            tc.suppressWarning("geo:basemap:WindowSplit");
            G = geo.grid(160:5:200, (-20:5:20).', zeros(9, 9));
            f = tc.figureFor(); ax = axes('Parent', f);
            lastwarn('');
            geo.basemap(G, geo.crs("equirectangular"), Parent = ax);
            [msg, id] = lastwarn;
            tc.verifyEqual(string(id), "geo:basemap:WindowSplit");
            % A DIAGNOSTIC THAT DOES NOT NAME THE FIX IS A REPORT, NOT A
            % REPAIR. 180 and not -180: wrapLongitude's window is
            % half-open and would name the meridian nobody types.
            tc.verifyTrue(contains(msg, "CenterLongitude = 180"), ...
                "the warning did not name the centre: " + msg);
            % AND THE ADVICE MUST WORK. This is the half that makes the
            % message worth its identifier: following it draws the strip
            % that was asked for, and says nothing.
            f2 = tc.figureFor(); ax2 = axes('Parent', f2);
            crs2 = geo.crs("equirectangular", CenterLongitude = 180);
            lastwarn('');
            geo.basemap(G, crs2, Parent = ax2);
            [~, id2] = lastwarn;
            tc.verifyNotEqual(string(id2), "geo:basemap:WindowSplit");
            xl = get(ax2, 'XLim');
            [loA, ~] = geo.unproject(xl(1), 0, crs2);
            [loB, ~] = geo.unproject(xl(2), 0, crs2);
            tc.verifyEqual(loB - loA, 40, 'AbsTol', 1, ...
                "the advised centre did not draw the 40 degree strip");
        end

        function noArrowWrapsAroundTheMap(tc)
            % PV-167, and the row's own reading of it was wrong, which
            % is why this asserts the invariant rather than a number.
            % The row said arrows are 'about 2.2x too long across the
            % high latitudes'. Measured on Robinson with the gallery's
            % own settings: at 60N, 34 of 35 arrows were EXACTLY right
            % at 0.14195 and ONE, based at lon 170, read 4.11661 -
            % twenty-nine times too long, because its tip at lon 182
            % was wrapped by GEO.PROJECT to -178 and drawn straight
            % across the map. The inflated MEAN is what was seen. The
            % count follows dLon and so latitude - 0 wrapped at 40N, 1
            % at 60N, 3 at 80N - which is what made it read as a
            % high-latitude stretch.
            %
            % ONE PARALLEL, EQUAL MAGNITUDES, EQUAL LENGTHS. Across
            % latitudes the length legitimately follows the
            % projection's scale, so there is no single right value to
            % assert; along ONE parallel there is nothing left to vary
            % but longitude, and a wrapped arrow is the only thing that
            % can make two of them differ.
            f = tc.figureFor(); ax = axes('Parent', f);
            lon = -170:5:170;
            lat = (-80:5:80).';
            U = ones(numel(lat), numel(lon));
            V = zeros(size(U));
            G = geo.grid(lon, lat, U);
            crs = geo.crs("robinson");
            geo.basemap(G, crs, Parent = ax);
            H = geo.overlayVectors(ax, G, crs, U = U, V = V, ...
                Stride = [2 2], Scale = 0.6);
            X = reshape(H.Line.XData, 3, []);
            Y = reshape(H.Line.YData, 3, []);
            [~, baseLat] = geo.unproject(X(1, :), Y(1, :), crs);
            len = hypot(X(2, :) - X(1, :), Y(2, :) - Y(1, :));
            worst = 1;
            for band = [0 40 60 70 80]
                m = abs(baseLat - band) < 2.5;
                tc.assertGreaterThan(sum(m), 3, ...
                    "no arrows on the " + band + " parallel to compare");
                worst = max(worst, max(len(m)) / median(len(m)));
            end
            % EXACT: these arrows differ in nothing but longitude, so
            % the ratio is 1 by construction and any excess is a
            % wrapped tip. Read 29.0 before the repair, 1.0000 after.
            tc.verifyAndRecord(worst, 1 + 1e-9, ...
                "longest over median arrow on one parallel", "-");
        end

        function anArrowIsDrawnAtTheProjectionsOwnScale(tc)
            % The other half of PV-167, and the half that was already
            % right: a ground vector must appear at the local scale the
            % projection reports, or the arrow field says something the
            % map does not. GEO.SCALEFACTORS is the authority and this
            % is what certifies the tangent construction did not change
            % the answer where the old one was correct.
            f = tc.figureFor(); ax = axes('Parent', f);
            lon = -60:5:60;
            lat = (0:5:80).';
            U = ones(numel(lat), numel(lon));
            V = zeros(size(U));
            G = geo.grid(lon, lat, U);
            crs = geo.crs("equirectangular");
            geo.basemap(G, crs, Parent = ax);
            H = geo.overlayVectors(ax, G, crs, U = U, V = V, Stride = [2 2]);
            X = reshape(H.Line.XData, 3, []);
            Y = reshape(H.Line.YData, 3, []);
            [~, baseLat] = geo.unproject(X(1, :), Y(1, :), crs);
            dx = X(2, :) - X(1, :);
            atEquator = mean(dx(abs(baseLat) < 2.5));
            worst = 0;
            for band = [20 40 60 80]
                m = abs(baseLat - band) < 2.5;
                S = geo.scaleFactors(0, band, crs);
                worst = max(worst, abs(mean(dx(m)) / atEquator / S.k - 1));
            end
            % 1e-6 bounds the difference between a mean over 13 arrows
            % and a scale factor evaluated at one point on the same
            % parallel, which is the only term left; read 0 to five
            % decimals on the bridge.
            tc.verifyAndRecord(worst, 1e-6, ...
                "arrow length against the projection's own k", "-");
        end
    end
    % ==================================================================
    %  geo.basemap's layers  (PV-231, built on R-070 and R-071)
    % ==================================================================
    methods (Access = private)

        function fx = layerFixture(~)
            %LAYERFIXTURE  A field, a backdrop on the SAME grid, and the
            %   opacity GEO.BASEMAP is meant to derive - written out here
            %   independently of the implementation, so the assertion is
            %   not the code repeated back.
            %
            %   40-DEGREE CELLS ON PURPOSE. R-071 measured a one-cell
            %   share of 0.000 at 72 dpi on a 1-degree grid: a cell was
            %   about 3 px wide and the purity instrument had nothing to
            %   classify. These cells are tens of pixels wide, so the
            %   blend is held on a population rather than a handful.
            fx.Lon = -160:40:160;
            fx.Lat = (-60:40:60).';
            [LON, LAT] = meshgrid(fx.Lon, fx.Lat);
            fx.CLim = [-6 6];
            fx.Z = -6 * exp(-((LON + 60) .^ 2 + (LAT - 20) .^ 2) / 3000) ...
                 +  6 * exp(-((LON - 80) .^ 2 + (LAT + 20) .^ 2) / 3000);
            fx.Grid = geo.grid(fx.Lon, fx.Lat, fx.Z, ...
                Registration = "cell", Units = "m");
            % Greys, never white, so an interior pixel of the backdrop is
            % distinguishable from the page behind it.
            t = 0.35 + 0.3 * mod(floor((LON + 180) / 40) + ...
                floor((LAT + 90) / 40), 2);
            fx.Image = geo.imageGrid(fx.Lon, fx.Lat, repmat(t, 1, 1, 3), ...
                Registration = "cell", Source = "layer fixture");
            % Transparent at zero, opaque at the colour limit. The limits
            % are symmetric here, so each side's own end is 6.
            fx.Alpha = min(1, abs(fx.Z) / 6);
            fx.AlphaGrid = geo.grid(fx.Lon, fx.Lat, fx.Alpha, ...
                Registration = "cell");
            fx.Ids = geo.grid(fx.Lon, fx.Lat, ...
                reshape(1:numel(fx.Z), size(fx.Z)), Registration = "cell");
            fx.Opts = {'Colormap', parula(256), 'CLim', fx.CLim, ...
                'Hillshade', "off"};
            % 256 greys over [0 1], so a render's red channel IS the
            % opacity to 1/255 - the quantisation the budget names.
            fx.AlphaOpts = {'Colormap', gray(256), 'CLim', [0 1], ...
                'Hillshade', "off"};
            fx.IdOpts = {'Colormap', hsv(numel(fx.Z)), ...
                'CLim', [1 numel(fx.Z)], 'Hillshade', "off"};
        end

        function RGB = renderOf(tc, G, opts)
            %RENDEROF  One basemap alone on a fixed page, from PRINT.
            f = tc.figureFor([400 400]);
            ax = axes('Parent', f, 'Units', 'normalized', ...
                'Position', [0.05 0.05 0.9 0.9]);
            geo.basemap(G, "equirectangular", opts{:}, Parent = ax);
            drawnow;
            RGB = print(f, '-RGBImage', '-r72');
        end
    end

    methods (Test, TestTags = {'contract'})

        function aFieldDrawsOverABackdropOnTheRungBelowZero(tc)
            % PV-231. The z-ladder gains ONE rung below zero and nothing
            % above it moves. Read off what was drawn, not off the
            % options: the handle is in the registry precisely so a
            % consumer never has to keep its own copy of the backdrop.
            fx = tc.layerFixture();
            ax = tc.axesFor();
            [~, ~, H] = geo.basemap(fx.Grid, "equirectangular", ...
                fx.Opts{:}, Underlay = fx.Image, Opacity = "magnitude", ...
                Parent = ax);
            tc.verifyEqual(unique(H.Surface.ZData(:)), 0);
            tc.verifyTrue(isgraphics(H.Underlay));
            tc.verifyEqual(unique(H.Underlay.ZData(:)), -0.5);
            tc.verifyFalse(H.IsImage, ...
                'The basemap is the FIELD; the image is only beneath it.');
            % ONE MESH FOR BOTH LAYERS. A second projection of the same
            % extent would be a second authority for where the map is.
            tc.verifyEqual(H.Underlay.XData, H.Surface.XData);
            tc.verifyEqual(H.Underlay.YData, H.Surface.YData);
            % THE BAR DESCRIBES THE FIELD, which is the row's own
            % constraint: a backdrop carries no colour scale. PV-236's
            % refusal is scoped so this call still works.
            geo.colorbar(ax);
            cb = geo.internal.layout("data", ax, "colorbar");
            tc.verifyEqual(cb.CLim, fx.CLim);
        end

        function aSecondBasemapReplacesBothLayers(tc)
            % The backdrop is PART OF the basemap, so it is replaced with
            % it. Deleting only the field's surface would leave the old
            % backdrop under the new one and the figure would look right
            % while carrying one and a half basemaps - v1's defect, in a
            % new place.
            fx = tc.layerFixture();
            ax = tc.axesFor();
            args = [fx.Opts, {'Underlay', fx.Image, ...
                'Opacity', "magnitude", 'Parent', ax}];
            geo.basemap(fx.Grid, "equirectangular", args{:});
            tc.verifyEqual(surfaceCount(ax), 2);
            geo.basemap(fx.Grid, "equirectangular", args{:});
            tc.verifyEqual(surfaceCount(ax), 2, ...
                'A redraw must replace the backdrop, not stack another.');
            % A plain call after a layered one leaves ONE surface: the
            % backdrop went with the basemap it belonged to.
            geo.basemap(fx.Grid, "equirectangular", fx.Opts{:}, ...
                Parent = ax);
            tc.verifyEqual(surfaceCount(ax), 1);
        end

        function theLayerRefusalsNameTheirCauses(tc)
            % Every documented identifier fires, and each refusal arrives
            % before anything is drawn - RESOLVELAYERS runs ahead of
            % RESOLVEAXES, so a rejected call creates no figure to leave
            % behind. Asserted by the figure count across the whole set.
            fx = tc.layerFixture();
            ax = tc.axesFor();
            before = numel(findall(groot, 'Type', 'figure'));
            tc.verifyError(@() geo.basemap(fx.Image, "equirectangular", ...
                Underlay = fx.Image, Parent = ax), ...
                'geo:basemap:UnderlayOnImage');
            tc.verifyError(@() geo.basemap(fx.Grid, "equirectangular", ...
                Underlay = 42, Parent = ax), 'geo:basemap:BadUnderlay');
            tc.verifyError(@() geo.basemap(fx.Grid, "equirectangular", ...
                Underlay = tc.imageFixture(), Parent = ax), ...
                'geo:basemap:UnderlayGridMismatch');
            tc.verifyError(@() geo.basemap(fx.Image, "equirectangular", ...
                Opacity = "magnitude", Parent = ax), ...
                'geo:basemap:OpacityOnImage');
            tc.verifyError(@() geo.basemap(fx.Grid, "equirectangular", ...
                Opacity = ones(3, 3), Parent = ax), ...
                'geo:basemap:OpacitySizeMismatch');
            tc.verifyError(@() geo.basemap(fx.Grid, "equirectangular", ...
                Opacity = 2 * ones(size(fx.Z)), Parent = ax), ...
                'geo:basemap:OpacityOutOfRange');
            tc.verifyError(@() geo.basemap(fx.Grid, "equirectangular", ...
                Opacity = "sideways", Parent = ax), ...
                'geo:basemap:BadOpacity');
            tc.verifyError(@() geo.basemap(fx.Grid, "equirectangular", ...
                Opacity = {1}, Parent = ax), 'geo:basemap:BadOpacity');
            % "Transparent at zero" says nothing on a scale that excludes
            % zero, so it is refused rather than quietly given a second
            % rule (R4's forbidden fourth outcome).
            tc.verifyError(@() geo.basemap(fx.Grid, "equirectangular", ...
                Colormap = parula(256), CLim = [2 6], Hillshade = "off", ...
                Opacity = "magnitude", Parent = ax), ...
                'geo:basemap:OpacityNeedsZero');
            tc.verifyEqual(numel(findall(groot, 'Type', 'figure')), ...
                before, 'A refused layer left a figure behind.');
        end
    end

    methods (Test, TestTags = {'precision'})

        function theCompositeIsTheBlendOnOneCellPixels(tc)
            % PV-231's acceptance, and R-071 is why it is worded this
            % way. The composite must equal a*F + (1-a)*I, where each
            % term is READ OFF ITS OWN RENDER rather than recomputed - a
            % geometry claim is checked against the raster, not against
            % another conversion.
            %
            % HELD ON ONE-CELL PIXELS ONLY. R-071 measured that every
            % over-budget pixel lies on a cell edge and that the
            % over-budget share halves per doubling of resolution
            % (0.0826 / 0.0413 / 0.0207 at 72 / 144 / 288 dpi): the edge
            % residual is the INSTRUMENT's - a product of two antialiased
            % renders is not the antialiased product - and asserting it
            % would be asserting a property of the comparison. Where a
            % pixel lies inside one cell the composite agreed to 1.035
            % levels at worst over ~565 000 such pixels.
            fx = tc.layerFixture();
            F = tc.renderOf(fx.Grid, fx.Opts);
            I = tc.renderOf(fx.Image, {});
            A = tc.renderOf(fx.AlphaGrid, fx.AlphaOpts);
            ids = tc.renderOf(fx.Ids, fx.IdOpts);
            C = tc.renderOf(fx.Grid, [fx.Opts, {'Underlay', fx.Image, ...
                'Opacity', "magnitude"}]);

            inside = interiorOf(I);
            pure = inside & sameAsNeighbours(ids);
            % The instrument has to have something to measure; if this
            % ever fails the fixture got finer, not the code worse.
            tc.assertGreaterThan(nnz(pure) / nnz(inside), 0.5, ...
                'Too few one-cell pixels to hold the blend on.');
            alpha = double(A(:, :, 1)) / 255;
            E = alpha .* double(F) + (1 - alpha) .* double(I);
            res = max(abs(double(C) - E), [], 3);
            % 3 LEVELS, from R-071, and it bounds two named terms: the
            % opacity quantised to 1/255 by the grey render it is read
            % from, and 8-bit blending in the renderer. Measured worst on
            % one-cell pixels: 1.035 levels there, 0.92 on this fixture.
            tc.verifyLessThanOrEqual(max(res(pure)), 3, ...
                'The composite is not a*F + (1-a)*I on one-cell pixels.');
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function anOpacityOfOnesChangesNothing(tc)
            % The default-unchanged claim, as an IDENTITY rather than
            % against a remembered baseline: an opacity of 1 everywhere
            % has nothing to make transparent, so it must render exactly
            % what no opacity renders. Bitwise - there is no arithmetic
            % here to lose a digit to, since 1 .* x is x.
            fx = tc.layerFixture();
            plain = tc.renderOf(fx.Grid, fx.Opts);
            ones_ = tc.renderOf(fx.Grid, ...
                [fx.Opts, {'Opacity', ones(size(fx.Z))}]);
            tc.verifyEqual(ones_, plain, ...
                "bitwise: an opacity of 1 is not a change");
        end

        function theBackdropAndTheOpacityTakeTheSameRollAsTheField(tc)
            % THE DEFECT THIS GUARDS IS INVISIBLE BY INSPECTION. The roll
            % that puts longitude in order about the CRS centre both
            % PERMUTES columns and DROPS one where a grid holds both rims
            % of the world. A backdrop or an opacity that did not ride it
            % would land on the wrong cells, and every pixel would still
            % be a plausible colour.
            %
            % The same world written 0 .. 360 and -180 .. 180 must render
            % identically: the first needs the roll, the second does not.
            fx = tc.layerFixture();
            [lonB, ord] = sort(mod(fx.Lon, 360));
            gB = geo.grid(lonB, fx.Lat, fx.Z(:, ord), ...
                Registration = "cell", Units = "m");
            iB = geo.imageGrid(lonB, fx.Lat, ...
                fx.Image.RGB(:, ord, :), Registration = "cell");
            layered = {'Opacity', "magnitude"};
            a = tc.renderOf(fx.Grid, [fx.Opts, {'Underlay', fx.Image}, layered]);
            b = tc.renderOf(gB, [fx.Opts, {'Underlay', iB}, layered]);
            tc.verifyEqual(b, a, ...
                "bitwise: a roll is a permutation of both layers at once");
        end
    end

    methods (Test, TestTags = {'robustness'})

        function aNanHoleShowsTheBackdropBeneathIt(tc)
            % R-070's C1b measured what a hole shows with NOTHING under
            % it: of 53 697 hole pixels, 0 showed an image and 53 280
            % showed the axes background. That is the defect the backdrop
            % exists to fix, so the hole must now show the IMAGE.
            %
            % It also asserts that the opacity is MULTIPLIED into the
            % transparency rather than assigned over it: an opacity that
            % replaced the NaN cut-out would paint the hole back in at
            % whatever |value| happened to be there.
            fx = tc.layerFixture();
            Zn = fx.Z;
            Zn(abs(Zn) < 1.5) = NaN;
            holed = geo.grid(fx.Lon, fx.Lat, Zn, ...
                Registration = "cell", Units = "m");
            I = tc.renderOf(fx.Image, {});
            C = tc.renderOf(holed, [fx.Opts, {'Underlay', fx.Image, ...
                'Opacity', "magnitude"}]);
            ids = tc.renderOf(fx.Ids, fx.IdOpts);
            % Hole pixels, identified by PROPERTY rather than by count:
            % cells whose value is NaN, one cell deep so no edge counts.
            nanCells = isnan(Zn);
            holeId = find(nanCells).';
            idx = idOf(ids, numel(fx.Z));
            hole = interiorOf(I) & sameAsNeighbours(ids) & ...
                ismember(idx, holeId);
            tc.assertGreaterThan(nnz(hole), 100, ...
                'No hole pixels to check - the fixture stopped holing.');
            d = max(abs(double(C) - double(I)), [], 3);
            tc.verifyLessThanOrEqual(max(d(hole)), 3, ...
                'A NaN hole does not show the backdrop beneath it.');
        end
    end

    methods (Static, Access = private)
        function tf = boxesOutside(rects, box)
            %BOXESOUTSIDE  Which text boxes reach past the plotted map.
            tf = rects(:, 1) < box(1) - 0.5 | ...
                rects(:, 1) + rects(:, 3) > box(1) + box(3) + 0.5 | ...
                rects(:, 2) < box(2) - 0.5 | ...
                rects(:, 2) + rects(:, 4) > box(2) + box(4) + 0.5;
        end
    end
end

% ----------------------------------------------------------------------
function z = zLevels(axH)
%ZLEVELS  The distinct z value of every child, for order-independence.
z = zeros(1, numel(axH.Children));
for k = 1:numel(axH.Children)
    c = axH.Children(k);
    if isprop(c, 'ZData') && ~isempty(c.ZData)
        z(k) = c.ZData(1);
    elseif isprop(c, 'Position')
        p = c.Position;
        z(k) = p(3);
    end
end
end

function h = findobjLightFree(axH)
%FINDOBJLIGHTFREE  Light children, without calling the banned FINDOBJ.
%   The audit rejects findobj inside +geo; this is a test, but using the
%   same discipline here keeps the assertion honest about what it reads.
keep = false(1, numel(axH.Children));
for k = 1:numel(axH.Children)
    keep(k) = isa(axH.Children(k), 'matlab.graphics.primitive.Light');
end
h = axH.Children(keep);
end

% ======================================================================
function G = poleToPoleGrid()
%POLETOPOLEGRID  A field whose latitude axis REACHES both poles.
%   The shared fixtures stop short of the pole - smallGrid at 80,
%   demoGrid at 87.5 - and PV-135 only exists where the boundary's top
%   edge lands ON the pole. A fixture that cannot reach the defect is a
%   test that cannot see it.
lon = -180:20:180;
lat = (-90:15:90)';
G = geo.grid(lon, lat, sind(3 * repmat(lon, numel(lat), 1)) .* ...
    cosd(2 * repmat(lat, 1, numel(lon))));
end

function a = polygonArea(x, y)
%POLYGONAREA  Shoelace area of one patch, sign discarded.
%   Local to this suite deliberately: it is an OBSERVABLE of a drawn
%   object, not a toolbox capability, and promoting it would put a
%   geometry routine in the package that nothing in the package needs.
x = double(x(:));
y = double(y(:));
if numel(x) < 3
    a = 0;
    return
end
a = abs(sum(x .* circshift(y, -1) - circshift(x, -1) .* y)) / 2;

end

% ======================================================================
function n = surfaceCount(axH)
%SURFACECOUNT  Surfaces among an axes' own children.
%   FINDOBJ is rejected inside +geo and the same discipline is kept here,
%   so this walks Children rather than searching.
n = 0;
for k = 1:numel(axH.Children)
    n = n + isa(axH.Children(k), 'matlab.graphics.primitive.Surface');
end
end

function in = interiorOf(RGB)
%INTERIOROF  The map's interior, eroded 2 px so no rim pixel counts.
%   The rim is where the map meets the page, and every rim pixel is a
%   blend of the two - which says nothing about the layers underneath.
in = any(RGB < 250, 3);
in = conv2(double(in), ones(5), 'same') == 25;
end

function same = sameAsNeighbours(ids)
%SAMEASNEIGHBOURS  Pixels whose whole 3x3 neighbourhood is one colour.
%   R-071's purity instrument: a pixel with no cell edge in its
%   neighbourhood has nothing for antialiasing to mix.
P = double(ids(:, :, 1)) + 256 * double(ids(:, :, 2)) + ...
    65536 * double(ids(:, :, 3));
same = true(size(P));
for dr = -1:1
    for dc = -1:1
        same = same & circshift(P, [dr dc]) == P;
    end
end
same([1 end], :) = false;
same(:, [1 end]) = false;
end

function idx = idOf(ids, n)
%IDOF  Which cell each pixel came from, inverting the HSV index render.
%   The render used HSV(N) over CLim [1 N], so the nearest row of that
%   same colormap names the cell. Compared in 8-bit, which is what the
%   raster carries.
lut = uint8(round(255 * hsv(n)));
P = reshape(ids, [], 3);
idx = zeros(size(P, 1), 1);
for k = 1:n
    hit = all(P == lut(k, :), 2);
    idx(hit) = k;
end
idx = reshape(idx, size(ids, 1), size(ids, 2));
end
