classdef TestE4_panel < GeoMapTestCase
%TESTE4_PANEL  Stage E.4: the last front, and the height correction.
%
%   DESCRIPTION
%     Two assertions carry this file. The map tiles have equal plotted
%     heights - v1's own 2% visual-equality criterion, carried forward
%     deliberately - and a series tile's plot box matches the plotted
%     height of the map sharing its row.
%
%     The second is the one with a story. A map axes uses `axis equal`
%     and fills only a centred sub-rectangle of its tile; a series axes
%     fills the whole tile, so two equal tiles look like two different
%     heights. TILEDLAYOUT FORBIDS SETTING Position ON ITS CHILDREN -
%     the assignment warns and is ignored, so the obvious repair appears
%     to work and changes nothing. v1 found that and reshaped the axes
%     with PlotBoxAspectRatio instead; the workaround is carried forward
%     rather than rediscovered, and this file is what stops someone
%     "fixing" it back.
%
%   ACCURACY
%     Map plotted heights within 2%, which is a visual threshold and is
%     labelled as one. The series match is exact and is asserted at
%     1e-12 relative.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestE4");
%
%   LIMITATIONS
%     Nothing here asserts appearance. Panel labels are absent by
%     design and are not tested.
%
%   See also GEO.PANEL, GEO.INTERNAL.PLOTTEDBOX.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 20-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = "geo.panel"
        % D-077, R-092: on a pool worker, which has no display, this class's
        % geometry reads differently - the shared bar's gap under the label
        % row by 1.1 pt (bound 0.75), the series plot box's height by 6.4e-8
        % (bound 1e-12); every other value the fast tier records was equal.
        % So it runs in the runner's session (geoMapRunsInSession).
        RunInSession = "a worker has no display; its panel geometry differs"
        % These measure no rectangle: refusals, scales, options, results.
        % With them the session took 255 s, and the pool was done before
        % it (A8, 27-Dec-2026, R-102).
        OnThePool = [ ...
            "geoPanelIsAPureFront", "anEmptySpecSaysSo", ...
            "anUnknownTileTypeNamesTheFour", "aLayoutTooSmallSaysSo", ...
            "theLayoutDefaultsToNearlySquare", ...
            "everyTileGetsItsOwnFrontsResult", ...
            "aTilesOwnOptionsReachItsFront", "theColorbarPolicyIsHonoured", ...
            "theSharedScaleCoversEveryMapsData", ...
            "anomalyTilesShareVikAboutZero", "theSeriesTilesShareAnXAxis", ...
            "allFourTileTypesDispatch", ...
            "theOrderOfTilesDoesNotChangeTheSharedScale", ...
            "twoIdenticalPanelsAgree", "tilesShareOneNormalisationScale", ...
            "sharedShadingIsInertWithoutNormalisation", "aBadTileSizeSaysSo", ...
            "aSeatedTileLandsOnItsSeat", "aSeatOutsideOrOverlappingIsRefused", ...
            "aPartialOrUnplacedSeatingIsRefused"]
    end

    methods (Access = private)

        function G = field(~, amp)
            lon = -180:4:180;
            lat = -90:4:90;
            G = geo.grid(lon, lat, ...
                amp * repmat(sind(lat(:)), 1, numel(lon)));
        end

        function S = record(~)
            t = 0:0.05:8;
            S = geo.track(zeros(size(t)), zeros(size(t)), Time = t, ...
                Obs = sin(t));
        end

        function h = boxHeight(~, axH)
            b = geo.internal.plottedBox(axH);
            h = b(4);
        end

        function h = seriesBoxHeight(~, axH)
            %SERIESBOXHEIGHT  The drawn height a PlotBoxAspectRatio gives.
            %   Through the one authority (PV-157). This helper used to
            %   set Units itself, which both perturbed the tile it
            %   measured AND put it on a different units convention from
            %   GEO.INTERNAL.PLOTTEDBOX - and the assertion that compares
            %   the two is at 1e-12 relative, so a mixed convention would
            %   fail it for a reason that has nothing to do with panels.
            p = geo.internal.axesRectPoints(axH);
            r = axH.PlotBoxAspectRatio;
            h = p(3) * r(2) / r(1);
        end

        function n = textCounts(~, P)
            %TEXTCOUNTS  Text objects per tile - the label census the
            %   PV-171 and PV-205 points compare between neighbours.
            n = zeros(1, numel(P.Axes));
            for a = 1:numel(P.Axes)
                ch = get(P.Axes(a), 'Children');
                n(a) = nnz(arrayfun(@(h) isgraphics(h, 'text'), ch));
            end
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function geoPanelIsAPureFront(tc)
            tc.verifyIsAPureFront("geo.panel");
        end

        function anEmptySpecSaysSo(tc)
            tc.verifyError(@() geo.panel(struct([])), 'geo:panel:NoTiles');
        end

        function anUnknownTileTypeNamesTheFour(tc)
            tc.verifyError(@() geo.panel(struct('Type', "nope", ...
                'Data', tc.field(50))), 'geo:panel:UnknownType');
        end

        function aLayoutTooSmallSaysSo(tc)
            spec = struct('Type', {"map", "map"}, ...
                'Data', {tc.field(50), tc.field(30)});
            tc.verifyError(@() geo.panel(spec, Layout = [1 1]), ...
                'geo:panel:LayoutTooSmall');
        end

        function theLayoutDefaultsToNearlySquare(tc)
            spec = struct('Type', {"map", "map", "map"}, ...
                'Data', {tc.field(50), tc.field(30), tc.field(10)});
            H = tc.keep(geo.panel(spec));
            tc.verifyEqual(H.Layout.GridSize, [2 2], ...
                'three tiles fill a 2x2, not a 1x3');
        end

        function everyTileGetsItsOwnFrontsResult(tc)
            spec = struct('Type', {"map", "series"}, ...
                'Data', {tc.field(50), tc.record()});
            H = tc.keep(geo.panel(spec));
            tc.verifyEqual(numel(H.Tiles), 2);
            tc.verifyEqual(H.IsMap, [true false]);
            tc.verifyTrue(isfield(H.Tiles{1}, 'Basemap'));
            tc.verifyTrue(isfield(H.Tiles{2}, 'Series'));
        end

        function aTilesOwnOptionsReachItsFront(tc)
            spec = struct('Type', {"map"}, 'Data', {tc.field(50)}, ...
                'Options', {{'Title', "(a) 2003", 'Graticule', false}});
            H = tc.keep(geo.panel(spec));
            tc.verifyTrue(isfield(H.Tiles{1}, 'Title'));
            tc.verifyFalse(isfield(H.Tiles{1}, 'Graticule'));
        end

        function theColorbarPolicyIsHonoured(tc)
            spec = struct('Type', {"map", "map"}, ...
                'Data', {tc.field(50), tc.field(30)});
            last = tc.keep(geo.panel(spec, Colorbar = "last"));
            each = tc.keep(geo.panel(spec, Colorbar = "each"));
            none = tc.keep(geo.panel(spec, Colorbar = "none"));
            tc.verifyEqual([isfield(last.Tiles{1}, 'Colorbar') ...
                            isfield(last.Tiles{2}, 'Colorbar')], [false true]);
            tc.verifyTrue(isfield(each.Tiles{1}, 'Colorbar'));
            tc.verifyFalse(isfield(none.Tiles{1}, 'Colorbar'));
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function theMapTilesHaveEqualPlottedHeights(tc)
            % v1's own criterion, carried forward deliberately. 2% is a
            % VISUAL-equality threshold - the point at which a reader
            % stops seeing two panels as the same size - and it is
            % labelled as one rather than tightened to look rigorous.
            spec = struct('Type', {"map", "map", "map"}, ...
                'Data', {tc.field(50), tc.field(30), tc.field(10)});
            H = tc.keep(geo.panel(spec, Layout = [1 3]));
            drawnow;
            h = arrayfun(@(a) tc.boxHeight(a), H.Axes);
            tc.verifyAndRecord((max(h) - min(h)) / max(h), 0.02, ...
                "panel map plotted heights, spread over three tiles", ...
                "relative");
        end

        function theSeriesBoxMatchesTheMapItSharesARowWith(tc)
            % The correction the whole file is about. Exact, because the
            % target IS the map's plotted height - of the figure as BUILT.
            % Invisible (PV-195): on the self-hosted runner's 1024 px
            % screen the shown 1120 px window is clamped, the correction
            % reruns on the resized figure, and the re-derived positions
            % carry 6.4e-8 relative of rounding against this exact claim
            % (CI run 34064025794). The claim is about the layout, not
            % about the window manager.
            spec = struct('Type', {"map", "series"}, ...
                'Data', {tc.field(50), tc.record()});
            H = tc.keep(geo.panel(spec, Layout = [1 2], Visible = "off"));
            drawnow;
            want = tc.boxHeight(H.Axes(1));
            got = tc.seriesBoxHeight(H.Axes(2));
            tc.verifyEqual(string(H.Axes(2).PlotBoxAspectRatioMode), ...
                "manual", 'the correction must actually be applied');
            tc.verifyAndRecord(abs(got - want) / want, 1e-12, ...
                "series plot-box height vs the map's plotted height", ...
                "relative");
        end

        function theSharedScaleCoversEveryMapsData(tc)
            % Panels that are not comparable are worse than no panels: a
            % reader assumes a shared scale unless told otherwise.
            spec = struct('Type', {"map", "map"}, ...
                'Data', {tc.field(50), tc.field(30)});
            H = tc.keep(geo.panel(spec));
            tc.verifyEqual(H.Tiles{2}.Basemap.CLim, H.Tiles{1}.Basemap.CLim, ...
                'both maps must share one scale');
            tc.verifyEqual(H.Tiles{1}.Basemap.CLim, H.CLim, ...
                'the reported scale is the one applied', AbsTol = 1e-12);
            tc.verifyGreaterThan(H.CLim(2), 30, ...
                'and it must reach the larger field''s range');
        end

        function anomalyTilesShareVikAboutZero(tc)
            % D-083. One bar stands for both maps, so both have its
            % colours, also where only one grid says what it is.
            one = tc.field(50);
            one.Z = one.Z + 20;
            one.FieldKind = "anomaly";
            spec = struct('Type', {"map", "map"}, 'Data', {one, tc.field(30)});
            H = tc.keep(geo.panel(spec));
            tc.verifyEqual(H.CLim, geo.symmetricLimits([one.Z(:); spec(2).Data.Z(:)]));
            vik = geo.colormaps("get", "vik", 256);
            for k = 1:2
                tc.verifyEqual(H.Tiles{k}.Basemap.Colormap, vik, sprintf("tile %d", k));
                tc.verifyEqual(H.Tiles{k}.Basemap.CLim, H.CLim);
            end
            % On limits with another middle the two agree as well.
            H = tc.keep(geo.panel(spec, SharedCLim = [0 60]));
            tc.verifyEqual(H.Tiles{1}.Basemap.Colormap, ...
                geo.colormaps("get", "viridis", 256));
            tc.verifyEqual(H.Tiles{2}.Basemap.Colormap, H.Tiles{1}.Basemap.Colormap);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function aPanelWithNoMapIsNotCorrected(tc)
            spec = struct('Type', {"series", "series"}, ...
                'Data', {tc.record(), tc.record()});
            H = tc.keep(geo.panel(spec));
            tc.verifyEqual(string(H.Axes(1).PlotBoxAspectRatioMode), "auto", ...
                'nothing to match against, so nothing is changed');
        end

        function theSeriesTilesShareAnXAxis(tc)
            spec = struct('Type', {"series", "series"}, ...
                'Data', {tc.record(), tc.record()});
            H = tc.keep(geo.panel(spec, LinkX = true));
            H.Axes(1).XLim = [2 3];
            drawnow;
            tc.verifyEqual(H.Axes(2).XLim, [2 3], ...
                'linked axes move together');
        end

        function allFourTileTypesDispatch(tc)
            lonT = -20:2:20;
            spec = struct( ...
                'Type', {"map", "trackmap", "pointmap", "series"}, ...
                'Data', {tc.field(50), ...
                         geo.track(lonT, 40 + 0 * lonT, Obs = sind(lonT)), ...
                         geo.points([0 10], [40 45], Obs = [1 2]), ...
                         tc.record()});
            H = tc.keep(geo.panel(spec, Layout = [2 2]));
            tc.verifyEqual(numel(H.Tiles), 4);
            tc.verifyTrue(isfield(H.Tiles{2}, 'Region'), 'trackmap ran');
            tc.verifyTrue(isfield(H.Tiles{3}, 'Region'), 'pointmap ran');
            tc.verifyTrue(isfield(H.Tiles{4}, 'Series'), 'timeseries ran');
        end

        function exportingFromThePanelWritesTheFile(tc)
            d = string(tempname());
            mkdir(d);
            tc.addTeardown(@() rmdir(d, 's'));
            file = fullfile(d, "p.png");
            spec = struct('Type', {"map", "series"}, ...
                'Data', {tc.field(50), tc.record()});
            tc.keep(geo.panel(spec, Export = file, ...
                ExportOptions = struct('Width', 12, 'Resolution', 150)));
            info = imfinfo(file);
            tc.verifyEqual(info.Width, round(12 / 2.54 * 150), AbsTol = 1);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function theOrderOfTilesDoesNotChangeTheSharedScale(tc)
            a = tc.keep(geo.panel(struct('Type', {"map", "map"}, ...
                'Data', {tc.field(50), tc.field(30)})));
            b = tc.keep(geo.panel(struct('Type', {"map", "map"}, ...
                'Data', {tc.field(30), tc.field(50)})));
            % PV-077, fourth occurrence: the diagnostic goes BEFORE the
            % tolerance. Written the other way round it is a syntax
            % error and costs a whole suite load.
            tc.verifyEqual(b.CLim, a.CLim, ...
                'the scale comes from the data, not from the order', ...
                AbsTol = 1e-12);
        end

        function twoIdenticalPanelsAgree(tc)
            spec = struct('Type', {"map", "series"}, ...
                'Data', {tc.field(50), tc.record()});
            a = tc.keep(geo.panel(spec));
            b = tc.keep(geo.panel(spec));
            tc.verifyEqual(b.CLim, a.CLim);
            tc.verifyEqual(b.Tiles{1}.Basemap.Surface.CData, ...
                a.Tiles{1}.Basemap.Surface.CData);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function thePanelCostsNoMoreThanItsTiles(tc)
            spec = struct('Type', {"map", "map"}, ...
                'Data', {tc.field(50), tc.field(30)});
            G1 = tc.field(50);
            G2 = tc.field(30);
            tc.assertRatioBudget( ...
                @() asPanel(spec), @() asTwoFigures(G1, G2), ...
                1.8, 1.2, "geo.panel vs two separate maps, N = 2 tiles", ...
                Weak = true, Repeats = 4);

            function asPanel(spec)
                H = geo.panel(spec, Colorbar = "none");
                close(H.Figure);
            end
            function asTwoFigures(G1, G2)
                a = geo.map(G1, [], Colorbar = false);
                b = geo.map(G2, [], Colorbar = false);
                close([a.Figure b.Figure]);
            end
        end
    end
    methods (Test, TestTags = {'robustness'})

        function tilesShareOneNormalisationScale(tc)
            % PV-190b. The mirror measured what per-tile statistics do
            % to a panel: sigmas differing 2.07x between a subdued tile
            % and one holding the escarpment, and a 0.102 tone step
            % across the seam at amplitude 0.6. Shared statistics are the
            % whole-field normalisation restricted to each tile, exactly.
            %
            % ASSERTED THROUGH THE PANEL'S OWN REPORT, against the pool
            % computed here by the same authority: the panel must hand
            % every tile the offset and sigma of ALL tiles' derivatives,
            % not of its own.
            lat = (40:0.5:60).';
            lon = -10:0.5:20;
            [LON, LAT] = meshgrid(lon, lat);
            z = 120 * sin(LON / 3) .* cos(LAT / 4) ...
                + 2500 * exp(-((LON - 12).^2 / 0.4 + (LAT - 50).^2 / 0.4));
            seam = 31;
            west = geo.grid(lon(1:seam), lat, z(:, 1:seam), Topo = z(:, 1:seam));
            east = geo.grid(lon(seam:end), lat, z(:, seam:end), Topo = z(:, seam:end));
            crs = geo.crs("equirectangular");
            bm = struct('Hillshade', "single", 'Normalize', "laplace", ...
                'ZFactor', 1, 'Azimuth', 315);
            spec = struct('Data', {west, east}, 'CRS', {crs, crs}, ...
                'Options', {{'Basemap', bm}, {'Basemap', bm}});
            P = tc.keep(geo.panel(spec, Layout = [1 2], Colorbar = "none"));
            tc.assertTrue(isstruct(P.SharedShading), ...
                "the panel derived no shared statistics");
            % The pool, computed here from the same two tiles.
            [~, aw] = geo.hillshade(west.Lon, west.Lat, west.Topo, ...
                ZFactor = 1, Azimuth = 315, Normalize = "laplace");
            [~, ae] = geo.hillshade(east.Lon, east.Lat, east.Topo, ...
                ZFactor = 1, Azimuth = 315, Normalize = "laplace");
            [o, s] = geo.internal.normalizeStatistics( ...
                [aw.Derivative(:); ae.Derivative(:)], "laplace");
            tc.verifyEqual(P.SharedShading.NormalizeOffset, o, 'AbsTol', 1e-15);
            tc.verifyEqual(P.SharedShading.NormalizeSigma, s, 'AbsTol', 1e-15);
            % And the premise: the two tiles' OWN sigmas differ, so
            % sharing changed something. The mirror read 2.07x.
            [~, sw] = geo.internal.normalizeStatistics(aw.Derivative, "laplace");
            [~, se] = geo.internal.normalizeStatistics(ae.Derivative, "laplace");
            tc.verifyGreaterThan(max(sw, se) / min(sw, se), 1.5, ...
                "the two tiles do not differ enough in relief to test sharing");
        end

        function sharedShadingIsInertWithoutNormalisation(tc)
            % A panel of plain Lambertian tiles must pay nothing and
            % receive nothing: the pooling pass looks before it acts.
            spec = struct('Type', {"map", "map"}, ...
                'Data', {tc.field(30), tc.field(35)});
            P = tc.keep(geo.panel(spec, Layout = [1 2], Colorbar = "none"));
            tc.verifyEmpty(P.SharedShading);
        end

        function theSharedBarLeavesTheLayoutOnThePage(tc)
            % PV-203. MAKEROOMBELOW slid the layout up in POINTS and
            % then grew the figure under it, so the layout kept an
            % ABSOLUTE rectangle while the page changed size and it
            % stopped following it. Measured on the five-tile Greenland
            % shape against main: the layout's OuterPosition ran to a
            % top edge of 1.0863, which is 54.4 pt ABOVE the page on a
            % 630 pt figure - and the overall title sits at the top of
            % that layout, which is why it was reported as GONE rather
            % than as clipped. The gap under the bottom tiles and the
            % clipped bar label are the same one fact seen from below.
            %
            % THE ASSERTION IS ON THE PAGE, not on the numbers, because
            % the box a correct layout takes depends on the tiles, the
            % bar and the fonts, and every one of those moves. What
            % cannot move is that a layout may not extend past the
            % figure it is drawn on.
            spec = struct('Type', {"map", "map", "map", "map", "map"}, ...
                'Data', {tc.field(50), tc.field(30), tc.field(40), ...
                         tc.field(20), tc.field(35)});
            P = tc.keep(geo.panel(spec, Layout = [2 3], ...
                Colorbar = "shared", ColorbarLabel = "trend", ...
                Title = "five solutions"));
            drawnow
            tl = findobj(P.Figure, 'Type', 'tiledlayout');
            tc.assertNotEmpty(tl, "the panel built no tiledlayout");
            u = get(tl, 'Units');
            restore = onCleanup(@() set(tl, 'Units', u)); %#ok<NASGU>
            set(tl, 'Units', 'normalized');
            op = get(tl, 'OuterPosition');
            % 4*eps of 1: the top edge is y + h, formed from one
            % expression whose exact value is 1 when the layout filled
            % the page before the strip was taken, so the only residual
            % available is the rounding of that sum. It is NOT a
            % geometric allowance - a real overshoot measured 0.0863,
            % thirteen orders of magnitude clear of this bound.
            tc.verifyAndRecord(op(2) + op(4), 1 + 4 * eps, ...
                "shared-bar layout top edge, fraction of the page", "-");
            tc.verifyAndRecord(op(1) + op(3), 1 + 4 * eps, ...
                "shared-bar layout right edge, fraction of the page", "-");
            tc.verifyGreaterThanOrEqual(op(2), -4 * eps, ...
                "the layout starts below the bottom of the page");
        end

        function theSharedBarSitsUnderTheLabelsAndOnThePageMargin(tc)
            % PV-204 (1) and (3), from the reader's side. The bar wants
            % GEO.COLORBAR's gap under the lowest graticule label row
            % and the page margin beneath itself; the strip the panel
            % grows must be what is MISSING for that, not the bar's
            % whole clearance measured from the layout box. On main the
            % clearance-sized strip left the bar 8 pt under the labels
            % with 30.5 pt of dead page beneath it, and before PV-211
            % every reading of it was wrong by the strip anyway.
            %
            % The two literals are GEO.COLORBAR's own: gap = 8 and
            % margin = 2 in its anchor arithmetic. They are repeated
            % here on purpose - a change to either is a change to the
            % contract this point states, and should be met here.
            %
            % THE POLAR TILES, NOT THE GLOBAL ONES: a global grid in a
            % 420 x 315 tile letterboxes so deep that the bar fits under
            % it without the page growing at all, and the first version
            % of this point measured the bar 11.4 pt above the margin
            % there - correctly, since no strip was needed - and learned
            % nothing about the strip. The premise below says the page
            % DID grow, so the path under test ran.
            lon = -75:0.5:-10;
            lat = (58:0.25:84).';
            G = geo.grid(lon, lat, zeros(numel(lat), numel(lon)));
            crs = geo.crs("polarstereographic", CenterLongitude = -45);
            s = struct('Data', G, 'CRS', crs, 'Options', {{'Title', "a"}});
            P = tc.keep(geo.panel([s s s s s], Layout = [2 3], ...
                SharedCLim = [-30 30], Colorbar = "shared", ...
                ColorbarLabel = "trend", Title = "five solutions", ...
                Visible = "off"));
            % INVISIBLE, because a shown window is the screen's: on the
            % self-hosted runner the window manager clamped this page to
            % its 768 px screen after the build and the premise read
            % -102 pt. The geometry under test is the built one.
            drawnow
            u = get(P.Figure, 'Units');
            set(P.Figure, 'Units', 'points');
            fp = get(P.Figure, 'Position');
            set(P.Figure, 'Units', u);
            tc.assertGreaterThan(fp(4) - P.Page(2), 0, ...
                "premise: the bar fitted without growing the page, so " + ...
                "the strip was never taken and this point tests nothing");
            D = geo.internal.layout("data", P.Axes(1), "colorbar");
            tc.assertNotEmpty(D, "no shared bar was registered");
            onePixel = 72 / get(groot, 'ScreenPixelsPerInch');
            tc.verifyEqual(D.Deficit, 0, ...
                'the bar must not be clamped once the page has grown');
            % (1) ON THE MARGIN: at it, or above it by TWO device pixels
            % - never floating on dead page. Two, derived: one is the
            % strip rounded up to a whole pixel; the other is the
            % rendered text extent, which moves by up to a pixel when
            % the tile is translated (measured: the bottom overhang read
            % 8.1687 pt before the strip and 7.8086 after, on the same
            % labels), and the bar is anchored to that extent. Measured
            % excess on the bridge 1.107 = 0.749 + 0.358. The defect
            % this catches read 30.5.
            tc.verifyAndRecord(D.Reserved(2) - 2, 2 * onePixel, ...
                "shared bar bottom above the page margin", "points");
            tc.verifyGreaterThanOrEqual(D.Reserved(2), 2 - 1e-9, ...
                "the bar is below the page margin");
            % (3) UNDER THE LABELS BY THE GAP: the distance from the
            % lowest label row of any map tile to the bar's top.
            maps = P.Axes(P.IsMap);
            rowBottom = inf;
            for a = maps
                b = geo.internal.plottedBox(a);
                o = geo.internal.labelOverhang(a);
                rowBottom = min(rowBottom, b(2) - o(3));
            end
            barTop = D.Reserved(2) + D.Reserved(4);
            tc.verifyAndRecord(abs((rowBottom - barTop) - 8), onePixel, ...
                "shared bar top below the lowest label row, vs the bar's gap", ...
                "points");
        end

        function interiorTilesDropTheSharedAxis(tc)
            % PV-171. THE FEATURE WAS INERT AND LOOKED PRESENT. sharedAxes
            % tested isfield(G,'lon') where geo.grid returns Lon, so it
            % answered "not shared" for every panel and the suppression
            % never fired - and because that is the SAFE answer, nothing
            % raised, nothing failed differently, and the panel drew
            % exactly as it had before the code existed. One bridge
            % measurement found it; no assertion here would have, because
            % none counted labels PER TILE.
            %
            % Measured on this panel: 27 labels before, 17 after, and the
            % minimum cross-tile margin 33.177 -> 77.734 points.
            lon = -75:0.5:-10;
            lat = (58:0.25:84).';
            G = geo.grid(lon, lat, zeros(numel(lat), numel(lon)));
            crs = geo.crs("polarstereographic", CenterLongitude = -45);
            spec = struct('Data', G, 'CRS', crs, 'Options', {{'Title', "a"}});
            P = geo.panel([spec, spec, spec], Layout = [1 3], ...
                Colorbar = "none");
            tc.addTeardown(@() close(P.Figure));
            n = zeros(1, numel(P.Axes));
            for a = 1:numel(P.Axes)
                ch = get(P.Axes(a), 'Children');
                n(a) = nnz(arrayfun(@(h) isgraphics(h, 'text'), ch));
            end
            tc.verifyGreaterThan(n(1), n(2), ...
                "the leftmost tile must keep the latitude labels its " + ...
                "neighbours drop");
            tc.verifyEqual(n(2), n(3), ...
                "two interior tiles of one row must agree");
        end

        function differentRegionsKeepTheirOwnLabels(tc)
            % PV-171, the other half, and the one that matters more. A
            % panel of DIFFERENT regions must not share labels: deleting
            % an interior tile's axis there would ship an unlabelled map
            % in a paper. geo.panel MEASURES whether the limits agree
            % (R3) rather than assuming a panel implies a shared axis.
            crs = geo.crs("polarstereographic", CenterLongitude = -45);
            mk = @(l0, l1) geo.grid(l0:0.5:l1, (58:0.25:84).', ...
                zeros(numel(58:0.25:84), numel(l0:0.5:l1)));
            a = struct('Data', mk(-75, -10), 'CRS', crs, 'Options', {{}});
            b = struct('Data', mk(-60,   5), 'CRS', crs, 'Options', {{}});
            P = geo.panel([a, b], Layout = [1 2], Colorbar = "none");
            tc.addTeardown(@() close(P.Figure));
            n = zeros(1, 2);
            for k = 1:2
                ch = get(P.Axes(k), 'Children');
                n(k) = nnz(arrayfun(@(h) isgraphics(h, 'text'), ch));
            end
            tc.verifyGreaterThan(n(2), 0, ...
                "a tile covering different longitudes keeps its own labels");
        end

        function noLabelCollidesAcrossTiles(tc)
            % PV-164, panel half. Measured on this exact panel: with
            % niceTicks' TargetCount fixed at 6 it drew 33 labels and
            % 2 cross-tile collisions, both "75W" against "15W" -
            % which is what the rendered panel showed. With the label
            % budget measured from the axes, 18 labels and none. This
            % asserts the OUTCOME, so it stays honest whether the
            % density budget, a future sharing pass, or something else
            % keeps the promise. Figure points, because that is the
            % only frame in which two axes are comparable.
            lon = -75:0.5:-10;
            lat = (58:0.25:84).';
            G = geo.grid(lon, lat, zeros(numel(lat), numel(lon)));
            crs = geo.crs("polarstereographic", CenterLongitude = -45);
            spec = struct('Data', G, 'CRS', crs, ...
                'Options', {{'Title', "a"}});
            P = geo.panel([spec, spec, spec], Layout = [1 3], ...
                Colorbar = "none");
            tc.addTeardown(@() close(P.Figure));
            labels = gobjects(1, 0);
            owner = gobjects(1, 0);
            for a = 1:numel(P.Axes)
                ch = get(P.Axes(a), 'Children');
                t = ch(arrayfun(@(h) isgraphics(h, 'text'), ch));
                labels = [labels, reshape(t, 1, [])]; %#ok<AGROW>
                owner = [owner, repmat(P.Axes(a), 1, numel(t))]; %#ok<AGROW>
            end
            tc.assertGreaterThan(numel(labels), 10, ...
                "the panel drew almost no labels; premise not built");
            R = geo.internal.textRects(labels);
            detail = strings(1, 0);
            tileOf = @(k) find(arrayfun(@(a) isequal(owner(k), a), P.Axes), 1);
            bad = 0;
            for i = 1:numel(labels)
                for j = i + 1:numel(labels)
                    if isequal(owner(i), owner(j))
                        continue
                    end
                    ox = min(R(i, 1) + R(i, 3), R(j, 1) + R(j, 3)) ...
                        - max(R(i, 1), R(j, 1));
                    oy = min(R(i, 2) + R(i, 4), R(j, 2) + R(j, 4)) ...
                        - max(R(i, 2), R(j, 2));
                    if ox > 0 && oy > 0
                        bad = bad + 1;
                        % NAME THE PAIR AND MEASURE THE OVERLAP. A count
                        % alone sent four sessions guessing at which
                        % class of label was colliding - latitude against
                        % longitude, or longitude against longitude at a
                        % tile seam - and the two answers want different
                        % repairs. This is reproducible on hosted CI and
                        % on no machine here, so the log IS the
                        % instrument and it has to say what it saw.
                        detail(end + 1) = sprintf( ...
                            "'%s'(tile %d) vs '%s'(tile %d) by %.2f x %.2f pt", ...
                            string(get(labels(i), 'String')), tileOf(i), ...
                            string(get(labels(j), 'String')), tileOf(j), ...
                            ox, oy); %#ok<AGROW>
                    end
                end
            end
            tc.verifyEqual(bad, 0, sprintf( ...
                "%d label pair(s) collide across tiles:\n  %s", ...
                bad, strjoin(detail, "\n  ")));
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function thePageIsRowsByColsOfTheStatedTile(tc)
            % PV-195, D-052. The page is the tile times the grid, and
            % H.Page is READ BACK from the window rather than echoed
            % from the request. Two spellings: numbers in points, and
            % strings carrying a unit (D-051), where 10 x 7.5 cm is
            % 283.465 x 212.598 pt. Bitwise for the default and the
            % points form, whose requests are whole pixels; the unit
            % form is a fractional pixel, so it is asserted against the
            % half-pixel bound a window can round by (0.375 pt at 96
            % dpi), and the bridge read it back to the digit anyway.
            spec = struct('Type', {"map", "map"}, ...
                'Data', {tc.field(50), tc.field(30)});
            byDefault = tc.keep(geo.panel(spec, Layout = [1 2], ...
                Colorbar = "none"));
            tc.verifyEqual(byDefault.Page, [2 * 420, 315], ...
                'the default tile is 420 x 315 pt, MATLAB''s factory figure');
            inPoints = tc.keep(geo.panel(spec, Layout = [2 1], ...
                Colorbar = "none", TileSize = [200 150]));
            tc.verifyEqual(inPoints.Page, [200, 2 * 150], ...
                'a numeric TileSize is points, times the grid');
            inCm = tc.keep(geo.panel(spec, Layout = [1 2], ...
                Colorbar = "none", TileSize = ["10cm" "7.5cm"]));
            halfPixel = 0.5 * 72 / get(groot, 'ScreenPixelsPerInch');
            tc.verifyAndRecord( ...
                max(abs(inCm.Page - [20, 7.5] * 72 / 2.54)), halfPixel, ...
                "panel page from a TileSize in centimetres, vs the request", ...
                "points");
            % What the read-back is FOR: it is the figure's own size.
            u = get(inCm.Figure, 'Units');
            set(inCm.Figure, 'Units', 'points');
            fp = get(inCm.Figure, 'Position');
            set(inCm.Figure, 'Units', u);
            tc.verifyEqual(inCm.Page, fp(3:4), ...
                'H.Page must be what the window holds');
        end

        function aBadTileSizeSaysSo(tc)
            spec = struct('Type', {"map"}, 'Data', {tc.field(50)});
            tc.verifyError(@() geo.panel(spec, TileSize = 300), ...
                'geo:panel:BadTileSize');
            tc.verifyError(@() geo.panel(spec, TileSize = [300 -1]), ...
                'geo:panel:BadTileSize');
            tc.verifyError(@() geo.panel(spec, TileSize = ["10cm" "2 furlongs"]), ...
                'geo:parseLength:UnknownUnit');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function aSeatedTileLandsOnItsSeat(tc)
            % PV-205. The pyramid: two tiles centred over three, on a
            % doubled grid, which is how MATLAB's own NEXTTILE spells
            % it. Each axes reports where the layout put it, and H.Seats
            % reports what the panel asked for; both must be the spec.
            spec = struct('Data', {tc.field(50), tc.field(30), ...
                tc.field(40), tc.field(20), tc.field(35)}, ...
                'Tile', {[2 1 2], [4 1 2], [7 1 2], [9 1 2], [11 1 2]});
            H = tc.keep(geo.panel(spec, Layout = [2 6], Colorbar = "none"));
            for k = 1:5
                tc.verifyEqual(H.Axes(k).Layout.Tile, spec(k).Tile(1), ...
                    sprintf('tile %d landed on the wrong seat', k));
                tc.verifyEqual(H.Axes(k).Layout.TileSpan, spec(k).Tile(2:3), ...
                    sprintf('tile %d has the wrong span', k));
                tc.verifyEqual([H.Seats(k).Index, H.Seats(k).Span], ...
                    spec(k).Tile, sprintf('tile %d reports another seat', k));
            end
        end

        function aSeatOutsideOrOverlappingIsRefused(tc)
            % NEXTTILE raises on a seat past the grid but DELETES the
            % earlier axes on an overlap, silently - measured: after
            % nexttile(tl, 3, [1 2]) over a tile seated at 2 spanning
            % two, the first handle was invalid and nothing was said.
            % Both are refused before any axes exists.
            s = struct('Data', {tc.field(50), tc.field(30)}, 'Tile', {2, 7});
            tc.verifyError(@() geo.panel(s, Layout = [2 3]), ...
                'geo:panel:SeatOutsideLayout');
            s = struct('Data', {tc.field(50), tc.field(30)}, ...
                'Tile', {1, [6 1 2]});
            tc.verifyError(@() geo.panel(s, Layout = [2 3]), ...
                'geo:panel:SeatOutsideLayout');
            s = struct('Data', {tc.field(50), tc.field(30)}, ...
                'Tile', {3, [2 1 2]});
            tc.verifyError(@() geo.panel(s, Layout = [2 3]), ...
                'geo:panel:SeatsOverlap');
        end

        function aPartialOrUnplacedSeatingIsRefused(tc)
            % All or none (R5): a mixed fill order is two statements of
            % where the tiles go. A seat without a Layout has no grid to
            % be a seat in. A seat that is not an index or a triple of
            % positive integers is not a seat.
            s = struct('Data', {tc.field(50), tc.field(30)}, 'Tile', {1, []});
            tc.verifyError(@() geo.panel(s, Layout = [1 2]), ...
                'geo:panel:PartialSeating');
            s = struct('Data', {tc.field(50), tc.field(30)}, 'Tile', {1, 2});
            tc.verifyError(@() geo.panel(s), 'geo:panel:SeatsNeedLayout');
            for bad = {[1 2], 0, 1.5, [1 0 1]}
                s = struct('Data', {tc.field(50), tc.field(30)}, ...
                    'Tile', {bad{1}, 2});
                tc.verifyError(@() geo.panel(s, Layout = [1 2]), ...
                    'geo:panel:BadSeat', ...
                    "Tile = " + mat2str(bad{1}) + " was accepted");
            end
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'precision'})

        function thePyramidIsCentred(tc)
            % ONE CALL, ONE KNOWN ANSWER: the top pair's union is centred
            % on the bottom trio's union, because seats 2 and 4 spanning
            % two columns of six are symmetric about the same axis as
            % seats 7, 9 and 11. TolGeom, 1e-6 pt: the positions are the
            % layout's normalized fractions times a 1260 pt page and the
            % two centres are the same fraction, so only floating
            % rounding remains; measured 523.9987 against 523.9987 on
            % the bridge. A wrong seating puts the pair a full cell off,
            % 200 pt.
            spec = struct('Data', {tc.field(50), tc.field(30), ...
                tc.field(40), tc.field(20), tc.field(35)}, ...
                'Tile', {[2 1 2], [4 1 2], [7 1 2], [9 1 2], [11 1 2]});
            % Invisible: the built layout is the claim, and a 3360 px
            % page shown on a 1024 px screen is the window manager's.
            H = tc.keep(geo.panel(spec, Layout = [2 6], Colorbar = "none", ...
                Visible = "off"));
            drawnow
            r = geo.internal.axesRectPoints(H.Axes);
            centre = @(R) (min(R(:, 1)) + max(R(:, 1) + R(:, 3))) / 2;
            tc.verifyAndRecord(abs(centre(r(1:2, :)) - centre(r(3:5, :))), ...
                tc.TolGeom, ...
                "pyramid: centre of the top pair vs centre of the bottom trio", ...
                "points");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function aTileWithNothingBeneathKeepsItsLongitudeLabels(tc)
            % PV-205, the neighbour rule. Five tiles in [2 3] leave the
            % last cell empty, so the top-right tile has NOTHING beneath
            % it - and the row-based rule dropped its longitude labels
            % anyway: measured on the Greenland gallery panel, one text
            % object (its title) where the tile beside it carries six.
            % Occupancy says a tile below must actually be there.
            lon = -75:0.5:-10;
            lat = (58:0.25:84).';
            G = geo.grid(lon, lat, zeros(numel(lat), numel(lon)));
            crs = geo.crs("polarstereographic", CenterLongitude = -45);
            s = struct('Data', G, 'CRS', crs, 'Options', {{'Title', "a"}});
            P = tc.keep(geo.panel([s s s s s], Layout = [2 3], ...
                Colorbar = "none"));
            n = tc.textCounts(P);
            tc.verifyGreaterThan(n(3), n(2), ...
                "the top-right tile has no tile beneath it and must " + ...
                "keep its longitude labels; the top-middle one drops them");
            tc.verifyGreaterThan(n(1), n(2), ...
                "the top-left tile keeps the latitude labels the " + ...
                "top-middle one repeats");
            tc.verifyEqual(P.Seats(3).Below, false, ...
                'the seat itself must say nothing is beneath tile 3');
        end

        function seatedTilesReportTheirRealNeighbours(tc)
            % PV-205, the interaction the row named: a seated tile must
            % report its real seat or interior tiles suppress the wrong
            % labels. In the pyramid the top-left seat starts at column
            % 2 with nothing to its left, so Col > 1 would have dropped
            % latitude labels a reader needs; the bottom trio all have
            % nothing beneath and keep longitude; the bottom-left alone
            % keeps both.
            lon = -75:0.5:-10;
            lat = (58:0.25:84).';
            G = geo.grid(lon, lat, zeros(numel(lat), numel(lon)));
            crs = geo.crs("polarstereographic", CenterLongitude = -45);
            mk = @(seat) struct('Data', G, 'CRS', crs, ...
                'Options', {{'Title', "a"}}, 'Tile', seat);
            P = tc.keep(geo.panel([mk([2 1 2]), mk([4 1 2]), mk([7 1 2]), ...
                mk([9 1 2]), mk([11 1 2])], Layout = [2 6], Colorbar = "none"));
            n = tc.textCounts(P);
            tc.verifyGreaterThan(n(1), n(2), ...
                "the top-left seat has no tile to its left and keeps " + ...
                "its latitude labels; the top-right seat drops them");
            tc.verifyGreaterThan(n(3), n(4), ...
                "the bottom-left seat keeps both axes; bottom-middle " + ...
                "drops latitude");
            tc.verifyEqual(n(4), n(5), ...
                'the two interior bottom seats must agree');
            tc.verifyEqual([P.Seats.Left], [false true false true true]);
            tc.verifyEqual([P.Seats.Below], [true true false false false]);
        end

        function aTilesTitleIsThirteenNinthsOfItsLabels(tc)
            % PV-173, the case the row was filed on: a tile whose labels
            % derive to less than 9 pt used to carry a 13 pt title, each
            % size right by its own authority and wrong together. The
            % panel no longer hands a derived size down; every element
            % on the tile asks the one authority on the same axes, so
            % the title is 13/9 of the labels by construction. The
            % premise asserts the tile is BELOW the cap, where the two
            % rules used to disagree.
            lon = -75:0.5:-10;
            lat = (58:0.25:84).';
            G = geo.grid(lon, lat, zeros(numel(lat), numel(lon)));
            crs = geo.crs("polarstereographic", CenterLongitude = -45);
            s = struct('Data', G, 'CRS', crs, 'Options', {{'Title', "a"}});
            P = tc.keep(geo.panel([s s s], Layout = [1 3], ...
                Colorbar = "none", Visible = "off"));
            for k = 1:3
                annot = P.Tiles{k}.Graticule.Labels(1).FontSize;
                tc.assertLessThan(annot, 9, ...
                    "premise: the tile's labels are at the cap, where " + ...
                    "the old literal and the derived size agreed anyway");
                % Half a point over the basis: a derived size is a whole
                % point (CI on PR #121), so |round(13/9 b)/b - 13/9| is
                % at most 0.5/b; the old literal 13 over 7 pt labels is
                % off by 0.41.
                tc.verifyAndRecord( ...
                    abs(P.Tiles{k}.Title.Text.FontSize / annot - 13 / 9), ...
                    0.5 / annot, sprintf("tile %d: title over labels vs 13/9", k), "-");
            end
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function seatingEveryTileAtItsRowMajorIndexChangesNothing(tc)
            % PV-205. The default fill is the row-major one it always
            % was, and saying it out loud - Tile = 1..n, span [1 1] -
            % must give the same figure to the bit: same page, same
            % rectangles, same seats. Invisible, for the reason the
            % host-default point gives: a shown window is the screen's.
            spec = struct('Data', {tc.field(50), tc.field(30), tc.field(40)});
            a = tc.keep(geo.panel(spec, Layout = [2 2], Colorbar = "none", Visible = "off"));
            [spec.Tile] = deal(1, 2, 3);
            b = tc.keep(geo.panel(spec, Layout = [2 2], Colorbar = "none", Visible = "off"));
            drawnow
            tc.verifyEqual(b.Page, a.Page);
            tc.verifyEqual(geo.internal.axesRectPoints(b.Axes), ...
                geo.internal.axesRectPoints(a.Axes));
            tc.verifyEqual(b.Seats, a.Seats);
        end

        function thePageDoesNotDependOnTheHostsDefaultFigure(tc)
            % PV-195. THE PROPERTY D-052 BUYS: two hosts with different
            % default figures draw one panel on one page. The host is
            % simulated by changing the root's DefaultFigurePosition
            % between two builds, which is exactly the fact the bridge
            % (1394 x 840 px) and a hosted runner (560 x 420) differ in.
            % Bitwise, because the page is a whole number of pixels and
            % the read-back of a whole number of pixels is exact. Both
            % panels stay INVISIBLE: a shown window is clamped to the
            % screen by the window manager at its own pace, and on the
            % self-hosted runner the two rectangle sets were read on
            % either side of that clamp.
            %
            % THE PREMISE IS ASSERTED TOO: on the old tree a bare
            % figure() under the odd default would be 225 x 150 pt, and
            % a panel that still inherited it would read that page. If
            % the odd default did not change a bare figure, this point
            % would prove nothing.
            spec = struct('Type', {"map", "map", "map"}, ...
                'Data', {tc.field(50), tc.field(30), tc.field(10)});
            odd = [100 100 300 200];
            prior = get(groot, 'DefaultFigurePosition');
            tc.addTeardown(@() set(groot, 'DefaultFigurePosition', prior));
            a = tc.keep(geo.panel(spec, Layout = [1 3], Colorbar = "none", Visible = "off"));
            set(groot, 'DefaultFigurePosition', odd);
            bare = tc.figureFor();
            u = get(bare, 'Units');
            set(bare, 'Units', 'points');
            bp = get(bare, 'Position');
            set(bare, 'Units', u);
            tc.assertLessThan(bp(4), 0.9 * 315, ...
                "the odd default did not change a bare figure; premise not built");
            b = tc.keep(geo.panel(spec, Layout = [1 3], Colorbar = "none", Visible = "off"));
            tc.verifyEqual(b.Page, a.Page, ...
                'one panel, two host defaults, one page');
            tc.verifyEqual(geo.internal.axesRectPoints(b.Axes), ...
                geo.internal.axesRectPoints(a.Axes), ...
                'and therefore one set of tile rectangles');
        end
    end

end
