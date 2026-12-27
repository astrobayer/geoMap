classdef TestD2b_colorbarInset < GeoMapTestCase
%TESTD2B_COLORBARINSET  Stage D.2b: the colour scale and the locator.
%
%   DESCRIPTION
%     Covers the merge of v1's four colorbar implementations into one,
%     and the port of its map inset.
%
%     THE HANDLE-STALENESS TEST IS THE POINT OF THIS FILE. All three of
%     v1's custom colorbars captured the handles created by their first
%     draw and then deleted and recreated them on every resize, so the
%     struct a caller was given held nothing but invalid handles as soon
%     as the window was touched. That is asserted against here directly:
%     resize, then check the handles are still the objects on screen.
%
%   ACCURACY
%     One geometric claim, asserted exactly: a tick for value v sits at
%     (v - CLim(1))/diff(CLim) along the bar. Everything else about a
%     colorbar is layout, which has no correct answer.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestD2b");
%
%   LIMITATIONS
%     Nothing here asserts appearance.
%
%   See also GEO.COLORBAR, GEO.INSET.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.colorbar" "geo.inset" "geo.nativeColorbar" ...
                            "geo.internal.plottedBox"]
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function numbersThatWouldTouchAreThinnedEvenly(tc)
            % PV-276. The bar follows the map's width and its numbers are in
            % points. What is hidden is every second number, or more, and
            % the zero stays: an uneven scale is read wrongly.
            f = tc.figureFor([700 480]);
            ax = axes('Parent', f);
            lon = -180:10:180;
            Z = repmat(1000 * sind(lon), 19, 1);
            geo.basemap(geo.grid(lon, -90:10:90, Z), "equirectangular", ...
                Parent = ax, Hillshade = "off", CLim = [-1000 1000]);
            H = geo.colorbar(ax, FontSize = 9);
            row = H.Numbers{1};
            tc.verifyTrue(all(arrayfun(@(t) t.Visible == "on", row)));
            f.Position(3:4) = [180 160];
            geo.internal.layout("update", f);
            on = find(arrayfun(@(t) t.Visible == "on", row));
            tc.verifyLessThan(numel(on), numel(row), 'the premise: too narrow for all');
            zero = find(string({row.String}) == "0");
            tc.verifyTrue(any(on == zero), 'the zero went');
            tc.verifyLessThanOrEqual(numel(unique(diff(on))), 1, 'uneven');
            r = geo.internal.textRects(row(on));
            tc.verifyGreaterThanOrEqual( ...
                min([Inf; r(2:end, 1) - r(1:end - 1, 1) - r(1:end - 1, 3)]), -0.5);
            f.Position(3:4) = [700 480];
            geo.internal.layout("update", f);
            tc.verifyTrue(all(arrayfun(@(t) t.Visible == "on", row)), 'and back');
        end

        function eachCornerWordPutsTheLocatorInItsOwnCorner(tc)
            % PV-168, third element. The four-corner sugar, asserted as
            % the side of the map centre the locator's centre lands on,
            % through the axes rectangle the layout records for it - in
            % figure points, the same frame the placement is computed in.
            want = struct('southwest', [-1 -1], 'southeast', [1 -1], ...
                'northwest', [-1 1], 'northeast', [1 1]);
            for loc = string(fieldnames(want)).'
                ax = tc.mapAxes();
                geo.inset(ax, geo.crs("equirectangular"), Location = loc);
                box = geo.internal.plottedBox(ax);
                r = geo.internal.layout("rects", ax, "");
                d = (r(1:2) + r(3:4) / 2) - (box(1:2) + box(3:4) / 2);
                tc.verifyEqual(sign(d), want.(loc), loc);
            end
        end

        function theGrammarReachesTheLocatorAndAnOffsetTranslatesIt(tc)
            % Reference reaches what four corners cannot - the middle of
            % the top edge - and an Offset in points is an exact
            % translation of the whole locator, which has a fixed size
            % and so, unlike a scale bar, moves as one. Two statements
            % of one fact are refused.
            ax = tc.mapAxes();
            geo.inset(ax, geo.crs("equirectangular"), Reference = "TC");
            r0 = geo.internal.layout("rects", ax, "");
            ax2 = tc.mapAxes();
            geo.inset(ax2, geo.crs("equirectangular"), Reference = "TC", ...
                Offset = [-9 4]);
            r1 = geo.internal.layout("rects", ax2, "");
            tc.verifyEqual(r1 - r0, [-9 4 0 0], 'AbsTol', 1e-9);
            tc.verifyError(@() geo.inset(tc.mapAxes(), ...
                geo.crs("equirectangular"), Location = "southwest", ...
                Reference = "BL"), 'geo:inset:PlacementOverspecified');
            tc.verifyError(@() geo.inset(tc.mapAxes(), ...
                geo.crs("equirectangular"), Location = "middle"), ...
                'geo:inset:BadLocation');
        end

        function theStripsColourGridMatchesItsFaceGridInBothOrientations(tc)
            % PV-208. meshgrid(edges, BarX) gives 2 rows by n+1 columns in
            % BOTH orientations - the transposition is in which coordinate
            % varies along the columns, not in the array's shape - so the
            % faces are 1-by-n and CData must be 1-by-n-by-3. A permute
            % made the vertical bar's CData n-by-1-by-3, which MATLAB
            % accepts as a deferred property set and refuses at the NEXT
            % drawnow, anywhere: the warning surfaced in another figure's
            % graticule, and every vertical bar drew an EMPTY strip.
            % Asserted against the grid, not against a literal, so a
            % change of n or of orientation cannot make it pass by
            % coincidence; and the drawnow that would have carried the
            % refusal is asserted silent.
            for loc = ["southoutside" "westoutside" "eastoutside" "northoutside"]
                ax = tc.mapAxes();
                H = geo.colorbar(ax, Location = loc, Label = "m");
                faces = size(H.Strip.XData) - 1;
                tc.verifyEqual(size(H.Strip.CData, [1 2]), faces, ...
                    loc + ": CData does not match the face grid");
                lastwarn('');
                drawnow;
                [~, id] = lastwarn;
                tc.verifyEqual(string(id), "", loc + ": drawnow warned " + id);
            end
        end

        function aVerticalBarActuallyRendersItsColours(tc)
            % The wrong answer on screen, guarded at the screen. The strip
            % of a west bar is sampled down its centre in the rendered
            % frame: a strip that draws its colormap has as many distinct
            % colours as samples; the empty strip PV-208 found had ONE -
            % white - and no test looked. MEASURED: 40 of 40 interactively,
            % 20 of 40 in a detached matlab -batch run where the headless
            % renderer resolves the strip at fewer pixels, and 1 on the
            % reinstated fault. Ten sits in the gap between the defect and
            % the least any healthy render produced, not inside the
            % healthy spread - the first bound, 30, was.
            ax = tc.mapAxes();
            f = ancestor(ax, 'figure');
            H = geo.colorbar(ax, Location = "westoutside", Label = "m");
            drawnow;
            fr = getframe(f);
            im = fr.cdata;
            u = get(H.Axes, 'Units');
            set(H.Axes, 'Units', 'pixels');
            p = get(H.Axes, 'Position');
            set(H.Axes, 'Units', u);
            xl = xlim(H.Axes);  yl = ylim(H.Axes);
            xd = get(H.Strip, 'XData');  yd = get(H.Strip, 'YData');
            cx = p(1) + (mean(xd(:)) - xl(1)) / diff(xl) * p(3);
            ys = p(2) + (linspace(min(yd(:)), max(yd(:)), 40) - yl(1)) / diff(yl) * p(4);
            rows = min(max(round(size(im, 1) - ys), 1), size(im, 1));
            col = min(max(round(cx), 1), size(im, 2));
            probe = squeeze(double(im(rows, col, :)));
            tc.verifyGreaterThanOrEqual(size(unique(probe, 'rows'), 1), 10, ...
                "the vertical strip renders too few distinct colours");
        end

        function aBarCanBePlacedInsideTheMapByReference(tc)
            % PV-168, the surface. The grammar the authority gives every
            % embellishment reaches the first caller: a bar at Reference
            % "TR" with no Location sits INSIDE the map's top-right
            % corner - the thing that could not be asked for, and where
            % a polar frame leaves the corner empty. Asserted against the
            % plotted box in points: the bar's rectangle lies within it.
            ax = tc.mapAxes();
            H = geo.colorbar(ax, Reference = "TR", Label = "t", ...
                Style = "gmt");
            box = geo.internal.plottedBox(ax);
            u = get(H.Axes, 'Units'); set(H.Axes, 'Units', 'points');
            bar = get(H.Axes, 'Position'); set(H.Axes, 'Units', u);
            tc.verifyGreaterThanOrEqual(bar(1) + 1e-6, box(1));
            tc.verifyLessThanOrEqual(bar(1) + bar(3) - 1e-6, box(1) + box(3));
            tc.verifyGreaterThanOrEqual(bar(2) + 1e-6, box(2));
            tc.verifyLessThanOrEqual(bar(2) + bar(4) - 1e-6, box(2) + box(4));
            % A corner is horizontal by the stated rule; ML is vertical.
            tc.verifyGreaterThan(bar(3), bar(4), "a corner bar was not horizontal");
            H2 = geo.colorbar(ax, Reference = "ML", Label = "t", Style = "gmt");
            u = get(H2.Axes, 'Units'); set(H2.Axes, 'Units', 'points');
            bar2 = get(H2.Axes, 'Position'); set(H2.Axes, 'Units', u);
            tc.verifyGreaterThan(bar2(4), bar2(3), "an ML bar was not vertical");
        end

        function anOffsetMovesTheBarByExactlyThatMuch(tc)
            % The nudge a clash had no answer to. [dx dy] in points,
            % positive right and up, and the bar's rectangle moves by
            % exactly that and nothing else - a translation, asserted as
            % one, on an OUTSIDE placement where the clamp is not in play.
            ax = tc.mapAxes();
            H1 = geo.colorbar(ax, Location = "northoutside", Label = "t", ...
                Style = "gmt");
            u = get(H1.Axes, 'Units'); set(H1.Axes, 'Units', 'points');
            a = get(H1.Axes, 'Position'); set(H1.Axes, 'Units', u);
            H2 = geo.colorbar(ax, Location = "northoutside", Label = "t", ...
                Style = "gmt", Offset = [7 3]);
            u = get(H2.Axes, 'Units'); set(H2.Axes, 'Units', 'points');
            b = get(H2.Axes, 'Position'); set(H2.Axes, 'Units', u);
            tc.verifyEqual(b - a, [7 3 0 0], 'AbsTol', 1e-6);
        end

        function twoSpellingsOfOnePlacementAreRefused(tc)
            % Location fixes Reference, Outside and Orientation at once;
            % naming any of them beside it is two statements of one fact,
            % and the function refuses rather than picks (PV-185b's
            % rule). Justify and Offset ride with either and are fine.
            ax = tc.mapAxes();
            tc.verifyError(@() geo.colorbar(ax, Location = "southoutside", ...
                Reference = "BC"), 'geo:colorbar:PlacementOverspecified');
            tc.verifyError(@() geo.colorbar(ax, Location = "southoutside", ...
                Outside = true), 'geo:colorbar:PlacementOverspecified');
            tc.verifyError(@() geo.colorbar(ax, Location = "top"), ...
                'geo:colorbar:BadLocation');
            H = geo.colorbar(ax, Location = "southoutside", Offset = [0 -2], ...
                Style = "gmt");
            tc.verifyClass(H, 'struct');
        end

        function bothNeedSomethingToDescribe(tc)
            ax = axes('Parent', tc.figureFor());
            tc.verifyError(@() geo.colorbar(ax), 'geo:colorbar:NoBasemap');
            tc.verifyError(@() geo.inset(ax), 'geo:inset:NoBasemap');
        end

        function theTrackHasABarOfItsOwn(tc)
            % PV-271. The track's colours are its own scale, so a bar can
            % be drawn for them, beside the field's and not instead of
            % it; the caps follow the track's data, not the field's.
            ax = tc.mapAxes();
            tc.verifyError(@() geo.colorbar(ax, Source = "track"), ...
                'geo:colorbar:NoTrackScale');
            lon = -80:80;
            T = geo.track(lon, 0 * lon, Obs = 30 * sind(6 * lon), Units = "cm");
            geo.overlayTrack(ax, T, Style = "bicolor");
            tc.verifyError(@() geo.colorbar(ax, Source = "track"), ...
                'geo:colorbar:NoTrackScale');
            K = geo.overlayTrack(ax, T, CLim = [-10 40]);
            F = geo.colorbar(ax);
            H = geo.colorbar(ax, Source = "track", Location = "eastoutside");
            tc.verifyEqual(H.CLim, [-10 40]);
            tc.verifyEqual(numel(H.Caps), 1, ...
                "data lies below -10 and none above 40");
            tc.verifyTrue(K.HasUnder && ~K.HasOver);
            tc.verifyTrue(isgraphics(F.Axes), "the field's bar must stay");
            base = geo.internal.layout("data", ax, "basemap");
            tc.verifyEqual(F.CLim, base.CLim);
        end

        function aBarOnAnImageBasemapIsRefusedBeforeAnythingIsDrawn(tc)
            % PV-236. An image carries no colour scale: GEO.IMAGEGRID's
            % registry entry holds CLim [NaN NaN] and a 0x3 colormap, and
            % handed on they reached GEO.NICETICKS, whose `lo` is
            % mustBeFinite, so the call died as
            % MATLAB:validators:mustBeFinite with no geo: identifier.
            %
            % THE ABSENCE OF DEBRIS IS ASSERTED WITH THE IDENTIFIER, and
            % that is the point of this row rather than a second opinion
            % about it: the old failure happened INSIDE DRAWBAR, after it
            % had created its axes and built a strip from the empty
            % colormap, so an identifier alone would also be satisfied by
            % a refusal that still drew. Measured on the bridge before
            % the repair: +1 axes and +1 surface left in the figure, and
            % the next render then warned
            % MATLAB:gui:array:InvalidArrayShape about a Surface with
            % wrong-sized ZData; after it, +0 and +0 and no warning.
            f = tc.figureFor();
            ax = axes('Parent', f);
            lon = -170:20:170;
            lat = (-80:20:80).';
            tile = 0.35 + 0.3 * double(mod((1:numel(lon)) + ...
                (1:numel(lat)).', 2));
            ig = geo.imageGrid(lon, lat, repmat(tile, 1, 1, 3));
            geo.basemap(ig, "equirectangular", Parent = ax);
            before = [numel(findall(f, 'Type', 'axes')), ...
                numel(findall(f, 'Type', 'surface'))];
            tc.verifyError(@() geo.colorbar(ax), ...
                'geo:colorbar:ImageBasemap');
            after = [numel(findall(f, 'Type', 'axes')), ...
                numel(findall(f, 'Type', 'surface'))];
            tc.verifyEqual(after, before, ...
                'The refused bar left something drawn behind it.');

            % Only the case that TAKES its scale from the image is
            % refused. A caller who states the scale is not overruled
            % (R5), and that call was measured to draw.
            H = geo.colorbar(ax, CLim = [-6 2], Colormap = parula(64));
            tc.verifyClass(H, 'struct');
        end

        function thePlottedBoxIsTheMapNotTheAxes(tc)
            % An axes under `axis equal` letterboxes: it centres a box of
            % the DATA's aspect ratio inside the one it was given.
            % Anything positioned against the map in figure points has to
            % know which is which, and v1 had five verbatim copies of
            % this working it out. Asserted on a 2:1 map in a square
            % axes, where the two answers differ by construction.
            f = tc.figureFor();
            f.Position = [100 100 400 400];
            ax = axes('Parent', f, 'Units', 'points', ...
                'Position', [50 50 300 300]);
            geo.basemap(tc.demoGrid(), "equirectangular", Parent = ax, ...
                Hillshade = "off");
            box = geo.internal.plottedBox(ax);
            tc.verifyEqual(box(3), 300, ...
                'A 2:1 map in a square axes is width-limited.', ...
                AbsTol = 1e-9);
            tc.verifyEqual(box(4), 150, 'and half as tall.', RelTol = 0.02);
            tc.verifyEqual(box(2), 50 + (300 - box(4)) / 2, ...
                'centred in the leftover height.', AbsTol = 1e-9);
        end

        function theInsideLocationsAreRefusedRatherThanIgnored(tc)
            % v1's validator accepted four "inside" names and its
            % reposition callback then returned early for every one of
            % them - a documented option that did nothing. Refusing is
            % the smaller lie.
            ax = tc.mapAxes();
            tc.verifyError(@() geo.colorbar(ax, Location = "southwest"), ...
                'geo:colorbar:BadLocation');
        end

        function dualNeedsItsSecondScale(tc)
            ax = tc.mapAxes();
            tc.verifyError(@() geo.colorbar(ax, Style = "dual"), ...
                'geo:colorbar:NoSecondCLim');
        end

        function theStripIsOneObjectNotTwoHundredAndFiftySix(tc)
            % v1 drew one patch per colour plus two objects per tick: a
            % continuous GMT bar came to about 283 handles. The colour
            % ramp is a truecolor surface and every tick is one
            % NaN-separated line.
            ax = tc.mapAxes();
            H = geo.colorbar(ax, Label = "z");
            tc.verifyNumElements(H.Strip, 1);
            tc.verifyClass(H.Strip, 'matlab.graphics.primitive.Surface');
            tc.verifyNumElements(H.Ticks, 1);
            tc.verifyLessThan(numel(H.All), 30, ...
                sprintf('A five-tick bar should be about a dozen objects, not %d.', ...
                        numel(H.All)));
        end

        function bothReplaceRatherThanDuplicate(tc)
            ax = tc.mapAxes();
            f = ancestor(ax, 'figure');
            geo.colorbar(ax);
            geo.inset(ax);
            before = numel(f.Children);
            geo.colorbar(ax);
            geo.inset(ax);
            tc.verifyEqual(numel(f.Children), before, ...
                'A redraw must replace, not accumulate.');
        end

        function theNativeBarIsItsOwnFunctionWithItsOwnContract(tc)
            % D-061. This was Style = "native" on GEO.COLORBAR, and the
            % old point asserted only that a ColorBar came back - a
            % CLASS, which was true whatever the function did with it.
            %
            % The split is what makes a real assertion possible: this
            % bar's contract has no empty fields and no NaNs, where
            % under the old option HALF of GEO.COLORBAR's documented
            % return went empty or NaN and its output was not one type.
            ax = tc.mapAxes();
            H = geo.nativeColorbar(ax, Label = "m", ...
                Location = "eastoutside");
            tc.verifyClass(H.Bar, 'matlab.graphics.illustration.ColorBar');
            tc.verifyEqual(string(H.Bar.Label.String), "m");
            tc.verifyEqual(H.Location, "eastoutside");
            % R2: the answer carries where it came from, and it is the
            % AXES' limits rather than a number this function chose.
            tc.verifyEqual(H.CLim, get(ax, 'CLim'));
            % And the option it no longer has is REFUSED rather than
            % ignored - the defect PV-185b removed from geo.crs.
            tc.verifyError(@() geo.colorbar(ax, Style = "native"), ...
                'geo:options:notAllowed');   % 5.0.0: the options engine's identifier
        end

        function theNativeBarsDiscreteLevelsLandOnBlockBoundaries(tc)
            % The ONE arithmetic this function does, and it was
            % unasserted until the version gate made the gap visible:
            % the round that split it out replaced a test rather than
            % adding one, so the declared count did not move while the
            % literal did. The gate refused it, which is what it is for.
            %
            % N blocks have N+1 boundaries, and the ticks belong ON
            % them - a tick in the middle of a block names a colour that
            % spans a range, which is the reading a discrete scale
            % exists to prevent.
            ax = tc.mapAxes();
            H = geo.nativeColorbar(ax, DiscreteLevels = 5);
            want = linspace(H.CLim(1), H.CLim(2), 6);
            tc.verifyEqual(H.Bar.Ticks, want, 'AbsTol', 1e-12);
            % And NaN leaves MATLAB's own choice alone rather than
            % substituting a guess for it.
            ax2 = tc.mapAxes();
            H2 = geo.nativeColorbar(ax2);
            tc.verifyNotEmpty(H2.Bar.Ticks);
        end

        function discreteLevelsPutTicksOnBlockBoundaries(tc)
            ax = tc.mapAxes();
            H = geo.colorbar(ax, DiscreteLevels = 5);
            tc.verifyNumElements(H.Labels, 6, ...
                'Five blocks have six boundaries.');
        end

        function aVerticalBarLaysOutToo(tc)
            ax = tc.mapAxes();
            H = geo.colorbar(ax, Location = "eastoutside", Label = "z");
            pos = get(H.Axes, 'Position');
            tc.verifyGreaterThan(pos(4), pos(3), ...
                'A vertical bar must be taller than it is wide.');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function aTickSitsAtItsExactFractionAlongTheBar(tc)
            % The one geometric claim this function makes. Read back off
            % the drawn tick line rather than off any intermediate.
            ax = tc.mapAxes();
            H = geo.colorbar(ax, CLim = [0 100], Subticks = 0);
            geom = get(H.Axes, 'XLim');
            barLen = geom(2);
            worst = 0;
            for k = 1:numel(H.Labels)
                v = str2double(H.Labels(k).String);
                if isnan(v)
                    continue                % the axis label, not a number
                end
                expected = (v - 0) / 100 * barLen;
                worst = max(worst, abs(H.Labels(k).Position(1) - expected));
            end
            tc.verifyAndRecord(worst, tc.TolGeom, ...
                "colorbar tick position vs its exact fraction", "points");
        end

        function anEndCapMeansTheDataContinues(tc)
            % v1 drew both triangles whenever Arrows was on and only
            % varied their COLOUR by whether data was out of range, so a
            % bar with nothing beyond its limits still grew two
            % arrowheads announcing that there was some.
            axFull = tc.mapAxes();                 % CLim is the data range
            full = geo.colorbar(axFull);
            tc.verifyEmpty(full.Caps, ...
                'Nothing is out of range, so nothing continues.');

            axClipped = tc.mapAxes();
            base = geo.internal.layout("data", axClipped, "basemap");
            mid = mean(base.CLim);
            span = diff(base.CLim) / 10;
            geo.basemap(tc.demoGrid(), "equirectangular", ...
                Parent = axClipped, Hillshade = "off", ...
                CLim = [mid - span, mid + span]);
            clipped = geo.colorbar(axClipped);
            tc.verifyNumElements(clipped.Caps, 2, ...
                'Data continues past both ends, so both caps appear.');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function theHandlesDoNotGoStaleOnResize(tc)
            % THE v1 DEFECT THIS FILE EXISTS FOR. Its custom bars deleted
            % and rebuilt every handle on every resize while returning
            % the first set, so H.Colorbar held only invalid handles
            % after one window drag.
            ax = tc.mapAxes();
            f = ancestor(ax, 'figure');
            H = geo.colorbar(ax, Label = "z");
            I = geo.inset(ax);
            f.Position = [100 100 500 400];
            notify(f, 'SizeChanged');
            drawnow;
            tc.verifyTrue(all(isgraphics(H.All)), ...
                'Every colorbar handle must survive a resize.');
            tc.verifyTrue(all(isgraphics(I.All)), ...
                'Every inset handle must survive a resize.');
        end

        function arrowsCanBeForcedOnAndOff(tc)
            ax = tc.mapAxes();
            on = geo.colorbar(ax, Arrows = "on");
            tc.verifyNumElements(on.Caps, 2);
            off = geo.colorbar(ax, Arrows = "off");
            tc.verifyEmpty(off.Caps);
        end

        function theLocatorCentresOnTheRegionNotTheProjection(tc)
            % v1 inherited the main map's lon0/lat0, which for a regional
            % map with a global-convention centre put the region at the
            % edge of the locator or off it. A locator answers "where is
            % this"; centring it elsewhere answers something else.
            G = geo.grid(5:0.5:20, (45:0.5:55)', zeros(21, 31));
            ax = axes('Parent', tc.figureFor());
            geo.basemap(G, geo.crs("equirectangular"), Parent = ax, ...
                Hillshade = "off");
            H = geo.inset(ax);
            tc.verifyEqual(H.Crs.CenterLongitude, 12.5, AbsTol = 1e-9);
            tc.verifyEqual(H.Crs.CenterLatitude, 50, AbsTol = 1e-9);
        end

        function theLocatorExtentClosesWhereItProjects(tc)
            % Traced with its first vertex repeated as its last, so a
            % rounding difference between two traces of one corner cannot
            % leave the outline open. Asserted on a regional extent,
            % where both endpoints are inside the visible hemisphere.
            G = geo.grid(5:0.5:20, (45:0.5:55)', zeros(21, 31));
            ax = axes('Parent', tc.figureFor());
            geo.basemap(G, geo.crs("equirectangular"), Parent = ax, ...
                Hillshade = "off");
            H = geo.inset(ax);
            x = H.Extent.XData;
            y = H.Extent.YData;
            tc.assertTrue(isfinite(x(1)) && isfinite(x(end)), ...
                'A regional extent must project at both ends.');
            tc.verifyEqual([x(end) y(end)], [x(1) y(1)], AbsTol = 1e-12);
        end

        function aColorbarWithoutABasemapWorksIfToldTheColours(tc)
            ax = axes('Parent', tc.figureFor());
            H = geo.colorbar(ax, CLim = [0 1], ...
                Colormap = geo.colormaps("get", "viridis", 64));
            tc.verifyEqual(H.CLim, [0 1]);
            tc.verifyEmpty(H.Caps, ...
                'With no basemap there is no out-of-range data to know about.');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function eachLocationPutsTheBarOnItsOwnSideOfTheMap(tc)
            % PV-168, the first caller. The four-case placement switch
            % is now one call to GEO.INTERNAL.ANCHORRECT with a
            % reference code and an offset, and this guards the mapping:
            % swap BC for TC and a bar goes above the map instead of
            % below it, which no other point here would notice.
            %
            % THE RELATION, NOT THE RECTANGLE. A numeric expectation
            % would be flaky, and measurably so: the same figure built
            % three times in one session gave plotted widths 406.875,
            % 406.875 and 416.175 - 9.3 points, 2.3%, with no input
            % changed (PV-207). The SIDE the bar lands on does not move
            % with that, and it is what the mapping decides.
            G = geo.grid(-180:5:180, (-85:5:85).', zeros(35, 73));
            crs = geo.crs("robinson");
            want = struct( ...
                'southoutside', [0 -1], 'northoutside', [0 1], ...
                'westoutside', [-1 0], 'eastoutside', [1 0]);
            for loc = string(fieldnames(want)).'
                f = tc.figureFor();
                % The size the placement was measured at. A default
                % figure is small enough that the graticule's
                % collision pass warns about a surface it cannot
                % build, which would reach the runner's inventory.
                set(f, 'Position', [50 50 700 460]);
                ax = axes('Parent', f);
                geo.basemap(G, crs, Parent = ax);
                % NO GRATICULE HERE. Drawing one at this size makes
                % geo.internal.textRects raise
                % MATLAB:gui:array:InvalidArrayShape from a Surface it
                % cannot build (PV-208), which would reach the runner's
                % inventory. The side a bar lands on does not depend on
                % the labels, so the premise is unaffected - and the
                % defect is recorded rather than worked around in
                % silence.
                H = geo.colorbar(ax, Location = loc, Label = "t", ...
                    Style = "gmt");
                map = geo.internal.plottedBox(ax);
                u = get(H.Axes, 'Units');
                set(H.Axes, 'Units', 'points');
                bar = get(H.Axes, 'Position');
                set(H.Axes, 'Units', u);
                d = (bar(1:2) + bar(3:4) / 2) - (map(1:2) + map(3:4) / 2);
                s = want.(loc);
                if s(1) ~= 0
                    tc.verifyEqual(sign(d(1)), s(1), ...
                        loc + " is on the wrong side horizontally");
                else
                    tc.verifyEqual(sign(d(2)), s(2), ...
                        loc + " is on the wrong side vertically");
                end
            end
        end

        function repositioningTouchesNoVertex(tc)
            % The locator's contents are fixed in its own axis-equal
            % coordinates, so a resize moves one Position and nothing
            % else. This is v1's one genuinely good idea in this area and
            % it is worth keeping asserted.
            ax = tc.mapAxes();
            f = ancestor(ax, 'figure');
            H = geo.inset(ax);
            globeBefore = H.Globe.XData;
            coastBefore = H.Coast.XData;
            posBefore = get(H.Axes, 'Position');
            f.Position = [100 100 400 320];
            notify(f, 'SizeChanged');
            drawnow;
            tc.verifyTrue(isequaln(H.Globe.XData, globeBefore));
            tc.verifyTrue(isequaln(H.Coast.XData, coastBefore));
            tc.verifyNotEqual(get(H.Axes, 'Position'), posBefore, ...
                'The locator must actually have moved.');
        end

        function theBarAgreesWithTheMapItSitsBeside(tc)
            % One source of truth. A colorbar that disagreed with its map
            % would be worse than none.
            ax = tc.mapAxes();
            base = geo.internal.layout("data", ax, "basemap");
            H = geo.colorbar(ax);
            tc.verifyEqual(H.CLim, base.CLim);
        end

        function drawOrderDoesNotChangeEither(tc)
            axA = tc.mapAxes();
            a1 = geo.colorbar(axA);
            geo.inset(axA);
            axB = tc.mapAxes();
            geo.inset(axB);
            b1 = geo.colorbar(axB);
            tc.verifyEqual(b1.CLim, a1.CLim);
            tc.verifyEqual(numel(b1.All), numel(a1.All));
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function repositioningIsCheaperThanDrawing(tc)
            tc.assumeSpeedTestsEnabled();
            % PREDICTED, tagged WEAK. This is the design property stated
            % as a budget: the locator is REPOSITIONED on resize, never
            % redrawn, so a resize must cost far less than a draw. If
            % somebody ever makes the update rebuild the contents - which
            % is what every other v1 element did - this is what notices.
            ax = tc.mapAxes();
            f = ancestor(ax, 'figure');
            geo.inset(ax);
            tc.assertRatioBudget( ...
                @() notify(f, 'SizeChanged'), ...
                @() geo.inset(ax), ...
                0.5, 0.05, "inset reposition / inset draw [PREDICTED]", ...
                Weak = true);
        end
    end

    % ==================================================================
    methods (Access = private)

    end
    methods (Test, TestTags = {'robustness'})

        function theInsetAnchorIsNormalizedAndInsideTheFigure(tc)
            % PV-159 (D-041): pinned in points, the inset was the one
            % far-corner decoration that did not rescale when print
            % rendered at page geometry, and it overflowed the E1
            % review image. The repair anchors it NORMALIZED - this
            % point asserts the anchor's units, that it sits inside
            % the unit square with margin to spare, and that the
            % normalized rectangle times the figure's point size
            % recovers the registered layout rect: the arithmetic
            % stayed in points, only the anchor converted.
            G = geo.grid(-30:2:30, (-20:2:20).', ...
                cosd((-20:2:20).') .* sind(-30:2:30));
            % basemap MAKES the figure and axes (its signature has no
            % axes argument - read, not guessed, before this ran).
            [f, ax] = geo.basemap(G, "equirectangular");
            tc.addTeardown(@() close(f));
            geo.inset(ax, "equirectangular");
            L = geo.internal.layout("data", ax, "inset");
            tc.assertTrue(~isempty(L) && isgraphics(L.Axes));
            tc.verifyEqual(string(get(L.Axes, 'Units')), "normalized");
            p = get(L.Axes, 'Position');
            tc.verifyTrue(all(p(1:2) >= 0) && all(p(1:2) + p(3:4) <= 1), ...
                "the inset must sit inside the unit square");
            figPts = hgconvertunits(f, [0 0 1 1], 'normalized', ...
                'points', f);
            % The inset is SQUARE in points (sz x sz): the normalized
            % anchor times the figure's point size must recover that
            % square, or the units conversion warped an axis.
            back = p .* figPts([3 4 3 4]);
            tc.verifyEqual(back(3), back(4), 'RelTol', 1e-6, ...
                "the recovered rect must still be the square");
        end
    end


    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function theBarMakesRoomWithoutResizingTheFigure(tc)
            % PV-214 and D-067. Until 2.0.736 a bar that did not fit grew
            % the FIGURE and moved the map up inside it. An invisible
            % figure grown mid-draw does not reliably keep the growth:
            % measured six builds of one map, the figure read
            % 703 x 439.689 px after the page was applied and 703 x 420
            % after the raster in THREE of the six, so the bar had been
            % placed for a page that was gone and the map axes moved
            % 11.5 pt underneath it. The room now comes out of the map.
            %
            % THREE CLAIMS, and the first is the one that closes the
            % defect: the figure this function was handed is the figure
            % it gives back. The second is that the bar actually got its
            % room, so the repair is not just "stopped growing". The
            % third is the premise - the bar must really not have fit
            % here, or the point proves nothing.
            %
            % PV-215 MOVED THIS PAGE, AND EXPOSED THAT THE PREMISE COULD
            % NOT FIRE. It read `axes height < 0.98 * page height`, and a
            % default axes occupies 81.5% of its page, so it passed
            % whether or not the bar had taken anything - a premise that
            % cannot fail is not a premise, and this one never fired in
            % the round that wrote it. It now compares against the SAME
            % map drawn without a bar, which is the quantity it was
            % always about. And the page is 703 x 300 rather than
            % 703 x 420 because at 420 the bar now FITS: correcting the
            % text measurement took the label overhang down by up to 17
            % points, so the map keeps 25.37 points it used to give away
            % there. Measured at 703 x 300, the map gives up 19.4536
            % points both before PV-215 and after, so this page tests
            % the same thing in both worlds.
            fig = tc.figureFor([703 300]);
            before = getpixelposition(fig);
            ax = axes('Parent', fig);
            H = geo.map(tc.demoGrid(), "equirectangular", Parent = ax);
            after = getpixelposition(fig);
            tc.verifyEqual(after, before, ...
                'the colour bar resized the figure it was given');
            cb = geo.internal.layout("data", ax, "colorbar");
            tc.assertNotEmpty(cb, "no colour bar was drawn");
            tc.verifyEqual(cb.Deficit, 0, ...
                'the bar did not get the room it asked for');
            tc.verifyGreaterThanOrEqual(cb.Reserved(2), 2 - tc.TolGeom, ...
                'the bar sits below the page margin');
            % The premise, against the only baseline that means anything:
            % the same map on the same page with no bar on it.
            figNone = tc.figureFor([703 300]);
            axNone = axes('Parent', figNone);
            geo.map(tc.demoGrid(), "equirectangular", Parent = axNone, ...
                Colorbar = false);
            tc.verifyLessThan(geo.internal.axesRectPoints(ax) * [0; 0; 0; 1], ...
                geo.internal.axesRectPoints(axNone) * [0; 0; 0; 1], ...
                "premise: the map gave up no height, so the bar fitted " + ...
                "already and this point exercised nothing");
            tc.verifyTrue(isfield(H, 'Colorbar'));
        end

        function theMapKeepsItsTopEdgeAndItsWidth(tc)
            % The room comes off the BOTTOM. A map that lost height from
            % the top, or width, would be a different figure rather than
            % a shorter one - and the title, which anchors above the map,
            % would move for no reason the reader can see.
            %
            % 703 x 300, NOT 703 x 420, SINCE PV-215. At 420 the bar now
            % fits and takes nothing, so the last claim below - that the
            % map gave up some height - had nothing to stand on and this
            % point would have passed the first three for the wrong
            % reason. That is the improvement, not a regression:
            % correcting the text conversion took up to 17 points off the
            % measured label overhang, and the map keeps the 25.3715
            % points it used to surrender at that size. Measured across
            % seven pages, what the map gives up went 25.37 -> 0 at
            % 703 x 420, 27.00 -> 11.68 at 703 x 380, 42.07 -> 4.10 at
            % 480 x 300, and did not move at all at 703 x 340, 300 or
            % 260, where the deficit is the page margin rather than the
            % labels. 703 x 300 is therefore a page that tests the same
            % geometry before and after: 19.4536 points, both worlds.
            fig = tc.figureFor([703 300]);
            ax = axes('Parent', fig);
            geo.map(tc.demoGrid(), "equirectangular", Parent = ax, ...
                Colorbar = false);
            wide = geo.internal.axesRectPoints(ax);
            fig2 = tc.figureFor([703 300]);
            ax2 = axes('Parent', fig2);
            geo.map(tc.demoGrid(), "equirectangular", Parent = ax2);
            withBar = geo.internal.axesRectPoints(ax2);
            tc.verifyEqual(withBar(1), wide(1), ...
                'the map moved sideways', AbsTol = tc.TolGeom);
            tc.verifyEqual(withBar(3), wide(3), ...
                'the map lost width', AbsTol = tc.TolGeom);
            tc.verifyEqual(withBar(2) + withBar(4), wide(2) + wide(4), ...
                'the map lost height from the top', AbsTol = tc.TolGeom);
            tc.verifyLessThan(withBar(4), wide(4), ...
                'the map gave up no height at all');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function twoRastersOfOneMapAreIdentical(tc)
            % THE PROPERTY THE WHOLE REPAIR EXISTS FOR (PV-214). Before
            % it, this figure rasterised differently about one time in
            % eight - 181 pixels, the colour bar and nothing else,
            % amplitude up to 191 of 255 - because the bar had been
            % placed for a page the print did not keep. Asserted on the
            % pixels because that is where it showed, and on a figure
            % small enough that the bar has to be given room.
            fig = tc.figureFor([703 420]);
            ax = axes('Parent', fig);
            geo.map(tc.demoGrid(), "equirectangular", Parent = ax);
            geo.internal.figurePage(fig, struct('Width', 4, ...
                'Height', [], 'Units', "centimeters", 'BackgroundColor', []));
            first = print(fig, '-RGBImage', '-r50');
            second = print(fig, '-RGBImage', '-r50');
            drawnow
            third = print(fig, '-RGBImage', '-r50');
            tc.verifyEqual(second, first, ...
                'two rasters of one settled figure differ');
            tc.verifyEqual(third, first, ...
                'a raster taken after a drawnow differs from one before it');
        end
    end

end
