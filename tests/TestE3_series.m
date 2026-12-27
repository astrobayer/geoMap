classdef TestE3_series < GeoMapTestCase
%TESTE3_SERIES  Stage E.3: one series element, one stacking front.
%
%   DESCRIPTION
%     One assertion carries this file: the drawn ordinate of series k
%     equals its Obs plus the offset the front REPORTS, exactly. A
%     stacked plot is read by subtracting the offsets by eye, so a plot
%     whose offsets were not exactly what it reported would be
%     unreadable in a way no reader could detect.
%
%     The second theme is the rule, for the third time. GEO.TIMESERIES
%     is a front and a front draws nothing, so a series needed an
%     element - GEO.SERIES - exactly as a title did at E.1a. The
%     reference lines go through the same element, because a horizontal
%     line at a constant value over the time span IS a series.
%
%   ACCURACY
%     The ordinate claim is exact and asserted at 0. The gap rule is
%     GEO.SPLITTRACKS', asserted by the band and the line breaking in
%     the same places.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestE3");
%
%   LIMITATIONS
%     Nothing here asserts appearance, and nothing asserts that the time
%     axis is formatted - this does not convert datenums, and says so.
%
%   See also GEO.SERIES, GEO.TIMESERIES.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 20-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.series" "geo.timeseries" ...
            "geo.timeCursor" "geo.timeBands" "geo.internal.timeScale" ...
            "geo.orbitProfile" "geo.orbitDiagram" "geo.internal.orbitArcs"]
    end

    methods (Access = private)

        function T = station(~, amp, noise)
            t = 0:0.05:8;
            T = geo.track(zeros(size(t)), zeros(size(t)), Time = t, ...
                Obs = amp * sin(t) + noise * 0.1 * sin(9 * t), ...
                Units = "cm");
        end

        function [T, u] = orbit(~, step, hours)
            %ORBIT  A circular orbit like GRACE's, and its argument U.
            %   89 degrees, 94 minutes, sampled every STEP seconds.
            t = 0:step:hours * 3600;
            u = mod(17 + 360 * t / 5640, 360);
            lat = asind(sind(89) * sind(u));
            lon = atan2d(cosd(89) * sind(u), cosd(u)) - 360 * t / 86164;
            T = geo.track(geo.wrapLongitude(lon, 0), lat, ...
                Time = 736696 + t / 86400, Obs = sind(2 * u), Units = "nm/s");
        end

        function T = gapped(~)
            t = [0:0.05:4, 34:0.05:38];
            T = geo.track(zeros(size(t)), zeros(size(t)), Time = t, ...
                Obs = sin(t), Units = "cm");
        end

        function ax = plainAxes(tc)
            ax = axes('Parent', tc.figureFor());
        end

        function T = hiatusRecord(~, t)
            % A record on the given sample times, in DATENUMS, with the
            % GRACE to GRACE-FO hiatus (2017-07 .. 2018-04) taken out.
            % A real convention rather than an index, because a year
            % band cannot be derived from numbers that mean nothing.
            t = t(~(t > datenum(2017, 6, 30) & t < datenum(2018, 5, 1)));
            T = geo.track(linspace(-40, -30, numel(t)), ...
                linspace(70, 75, numel(t)), Time = t, ...
                Obs = 3 * sin(2 * pi * (t - t(1)) / 365.25), Units = "cm");
        end

        function T = monthlyWithHiatus(tc)
            % Monthly on the 15th, 2016-01 to 2018-06: 20 samples, the
            % record PV-232 was filed against.
            T = tc.hiatusRecord(datenum(2016, 1:30, 15));
        end

        function T = sixteenYearRecord(tc)
            % The length the reference film actually plots. Used where
            % the measurement needs the series to cost something.
            T = tc.hiatusRecord(linspace(datenum(2003, 1, 15), ...
                datenum(2019, 1, 15), 580));
        end

        function [ax, H] = datedAxes(tc)
            % A series axes whose limits cover the hiatus record. Sized
            % through FIGUREFOR (PV-207) and invisible, so the width the
            % band-narrowness rule measures is the same on every machine.
            ax = axes('Parent', tc.figureFor([420 260]));
            H = geo.series(ax, tc.monthlyWithHiatus());
        end

        function RGB = renderOf(~, ax)
            % The same instrument the probe used: the printed figure.
            RGB = print(ancestor(ax, 'figure'), '-RGBImage', '-r72');
        end

        function m = redMask(~, RGB)
            % MUCH MORE RED THAN GREEN OR BLUE, not "red above a
            % threshold": adding a pale band behind the line changes
            % what its antialiased edge blends against, so an absolute
            % threshold would move with the band. A difference does not
            % - grey has R - G = 0, the line's core has 217, and 60
            % separates them with a 3.6x margin either side.
            R = double(RGB(:, :, 1));
            G = double(RGB(:, :, 2));
            B = double(RGB(:, :, 3));
            m = (R - G) > 60 & (R - B) > 60;
        end

        function n = cursorCount(~, ax)
            n = nnz(arrayfun(@(h) isa(h, ...
                'matlab.graphics.chart.decoration.ConstantLine'), ...
                ax.Children));
        end
    end

    % ==================================================================
    % PV-234: the front that declares the time marks (R-074's item).
    methods (Test, TestTags = {'contract'})

        function theSeriesDeclaresItsTimeMarksAndNothingByDefault(tc)
            % R-074 left geo.timeseries declaring NEITHER element, so a
            % stacked record could not say when the figure was and a
            % film had nowhere to put its cursor. Both are declared now,
            % and an omission still draws neither - which is asserted
            % about the MARKS and the RASTER, not only about the report.
            T = tc.monthlyWithHiatus();
            axBare = axes('Parent', tc.figureFor([420 260]));
            bareH = geo.timeseries(T, Parent = axBare);
            bare = tc.renderOf(axBare);
            tc.verifyEmpty(bareH.Cursor, 'nothing said, no cursor');
            tc.verifyEmpty(bareH.Bands, 'nothing said, no bands');
            tc.verifyEqual(tc.cursorCount(axBare), 0);

            ax = axes('Parent', tc.figureFor([420 260]));
            epoch = datenum(2017, 1, 15);
            H = geo.timeseries(T, Parent = ax, Cursor = epoch, ...
                Bands = true, BandOptions = struct('TimeFormat', "datenum"));
            tc.verifyEqual(H.Cursor.Epoch, epoch, 'the epoch as given', ...
                AbsTol = 0);
            tc.verifyEqual(H.Cursor.Cursor.Value, epoch, ...
                'and the line stands there', AbsTol = 0);
            tc.verifyEqual(tc.cursorCount(ax), 1, 'one cursor, not two');
            tc.verifyEqual(H.Bands.Period, "year");
            tc.verifyEqual(H.Bands.TimeFormat, "datenum");
            tc.verifyNotEmpty(H.Bands.Bands);
            % The marks reached the page: the two rasters are the same
            % size and must not be the same pixels.
            marked = tc.renderOf(ax);
            tc.assertEqual(size(marked), size(bare), ...
                'the comparison needs one page');
            tc.verifyNotEqual(marked, bare, ...
                'the bands and the cursor are drawn, not merely reported');
        end

        function theTimeConventionIsStatedBeforeEitherElementDraws(tc)
            % MEASURED, and the repair is PV-234's. The bands are drawn
            % first, so a TimeFormat given only in CursorOptions reached
            % the axes too late: geo.timeBands refused the figure with
            % geo:timeScale:FormatUnstated while the cursor beside it
            % had been told the answer. Which of the two elements a
            % caller happens to tell is not a fact about their figure,
            % so the convention is stated to the axes once, before
            % either draws.
            T = tc.monthlyWithHiatus();
            epoch = datenum(2017, 1, 15);
            onCursor = geo.timeseries(T, ...
                Parent = axes('Parent', tc.figureFor([420 260])), ...
                Bands = true, Cursor = epoch, ...
                CursorOptions = struct('TimeFormat', "datenum"));
            tc.verifyEqual(onCursor.Bands.TimeFormat, "datenum", ...
                'the bands read a convention stated on the cursor');
            tc.verifyEqual(onCursor.Cursor.TimeFormat, "datenum");
            onBands = geo.timeseries(T, ...
                Parent = axes('Parent', tc.figureFor([420 260])), ...
                Bands = true, Cursor = epoch, ...
                BandOptions = struct('TimeFormat', "datenum"));
            tc.verifyEqual(onBands.Cursor.Label, "2017-01", ...
                'and the cursor dates itself from one stated on the bands');
            % TWO DIFFERENT STATEMENTS ARE STILL REFUSED, by the one
            % authority, rather than ranked by which element draws first.
            tc.verifyError(@() geo.timeseries(T, ...
                Parent = axes('Parent', tc.figureFor([420 260])), ...
                Bands = true, BandOptions = struct('TimeFormat', "datenum"), ...
                Cursor = epoch, ...
                CursorOptions = struct('TimeFormat', "decimalyear")), ...
                'geo:timeScale:FormatConflict');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function geoTimeseriesIsAPureFront(tc)
            tc.verifyIsAPureFront("geo.timeseries");
        end

        function aSeriesNeedsTimeAndObs(tc)
            ax = tc.plainAxes();
            tc.verifyError(@() geo.series(ax, geo.track(0, 0)), ...
                'geo:series:NoTime');
            tc.verifyError(@() geo.series(ax, ...
                geo.track([0 1], [0 1], Time = [1 2])), 'geo:series:NoObs');
        end

        function aDatetimeTimeGivesADatedAxis(tc)
            % PV-279. The axes keeps numbers, so the band is drawn as
            % well; the ticks are dates; a cursor and bands need no
            % TimeFormat; and other limits get other ticks.
            when = datetime(2002, 4, 15) + calmonths(0:180);
            y = sin((0:180) / 6);
            T = geo.track(zeros(1, 181), zeros(1, 181), Time = when, Obs = y);
            H = tc.keep(geo.timeseries([T T], Uncertainty = {0.3, []}, ...
                Cursor = datetime(2010, 1, 1), Bands = true));
            ax = H.Axes;
            tc.verifyEqual(H.Series(1).Line.XData(1), datenum(when(1)), AbsTol = 0);
            tc.verifyNotEmpty(H.Series(1).Band);
            tc.verifyEqual(H.Cursor.Cursor.Value, datenum(2010, 1, 1), AbsTol = 0);
            tc.verifyEqual(string(ax.XTickLabel).', ["2005" "2010" "2015"]);
            tc.verifyEqual(ax.XTick, datenum([2005 2010 2015], 1, 1), AbsTol = 0);
            ax.XLim = datenum(2010, [1 5], 1);
            drawnow
            tc.verifyEqual(string(ax.XTickLabel).', ...
                ["Jan 2010" "Feb 2010" "Mar 2010" "Apr 2010" "May 2010"]);
        end

        function theOrbitElementsSayWhatTheyNeed(tc)
            T = tc.orbit(60, 4);
            ax = tc.plainAxes();
            bare = geo.track(T.Lon, T.Lat);
            timed = geo.track(T.Lon, T.Lat, Time = T.Time);
            tc.verifyError(@() geo.orbitProfile(ax, bare), 'geo:orbitProfile:NoObs');
            tc.verifyError(@() geo.orbitDiagram(ax, bare), 'geo:orbitDiagram:NoTime');
            tc.verifyError(@() geo.orbitDiagram(ax, timed), 'geo:orbitDiagram:NoObs');
            % A regional piece: ten minutes that do not reach a turn.
            piece = geo.track(T.Lon(1:8), T.Lat(1:8), Time = T.Time(1:8), ...
                Obs = T.Obs(1:8));
            tc.verifyError(@() geo.orbitDiagram(ax, piece), ...
                'geo:orbitArcs:InclinationUnknown');
            tc.verifyNotEmpty(geo.orbitDiagram(ax, piece, Inclination = 89).Strip);
            tc.verifyNotEmpty(geo.orbitProfile(tc.plainAxes(), piece).Ascending, ...
                'against latitude no inclination is needed');
            tc.verifyError(@() geo.internal.orbitArcs(T, "arcs", ...
                Inclination = 66), 'geo:orbitArcs:InclinationTooLow');
        end

        function theProfileSeparatesTheTwoDirections(tc)
            T = tc.orbit(60, 6);
            isUp = diff(T.Lat([1 1:end])) > 0;      % the step into the sample
            isUp(1) = true;                         % u starts at 17 degrees
            ax = tc.plainAxes();
            H = geo.orbitProfile(ax, T, Offset = 3);
            up = isfinite(H.Ascending.YData);
            down = isfinite(H.Descending.YData);
            tc.verifyFalse(any(up & down));
            tc.verifyEqual(nnz(up) + nnz(down), T.NumPoints);
            tc.verifyEqual(sort(H.Ascending.YData(up)), ...
                sort(T.Obs(isUp) + 3), AbsTol = 0);
            % One line per arc: along a piece the latitude only rises.
            step = diff(H.Ascending.XData(1:end));
            tc.verifyGreaterThan(min(step(up(1:end - 1) & up(2:end))), 0);
            tc.verifyEqual(string({H.Key.String}), ["ascending" "descending"]);
            tc.verifyEqual(ax.XLim, [-90 90]);
            tc.verifyEqual(string(ax.YLabel.String), "nm/s");
            H = geo.orbitProfile(tc.plainAxes(), T, Against = "argument", Key = false);
            tc.verifyEmpty(H.Key);
            tc.verifyEqual(H.Inclination, max(abs(T.Lat)));
        end

        function theDiagramIsReplacedAndFollowsTheAxes(tc)
            % One strip after two calls; and neighbouring revolutions
            % touch at both sizes of the figure: 32 of them in 50 h.
            f = tc.figureFor([700 400]);
            ax = axes('Parent', f);
            T = tc.orbit(60, 50);
            first = geo.orbitDiagram(ax, T);
            H = geo.orbitDiagram(ax, T, CLim = [-2 2]);
            tc.verifyFalse(isgraphics(first.Strip));
            tc.verifyEqual(ax.CLim, [-2 2]);
            tc.verifyEqual(string(H.Bar.Label.String), "nm/s");
            tc.verifyTrue(isequaln(H.Strip.CData(1, isfinite(H.Strip.XData(1, :))), ...
                T.Obs), 'the colour is the sample');
            for width = [700 350]
                f.Position(3) = width;
                geo.internal.layout("update", f);
                rect = geo.internal.axesRectPoints(ax);
                tc.verifyEqual(H.Strip.LineWidth, ...
                    H.Period / diff(ax.XLim) * rect(3), RelTol = 1e-9);
            end
            tc.verifyEqual(geo.orbitDiagram(ax, T, LineWidth = 1, ...
                Colorbar = false).Strip.LineWidth, 1);
        end

        function aDurationTimeIsRefusedByName(tc)
            % PV-241. A duration has no unit to plot it in, and a stack
            % that mixes datetimes and numbers has no common axis.
            ax = tc.plainAxes();
            when = datetime(2020, 1, 1) + days(0:2);
            tc.verifyError(@() geo.series(ax, geo.track([0 1 2], ...
                [0 1 2], Time = days(0:2), Obs = [1 2 3])), ...
                'geo:series:TimeNotNumeric');
            % AND THE STACK NAMES THE STATION, not the line of its own
            % source that happened to reach double() first.
            good = geo.track([0 1 2], [0 1 2], Time = 1:3, Obs = [1 2 3]);
            bad = geo.track([0 1 2], [0 1 2], Time = when, Obs = [1 2 3]);
            tc.verifyError(@() geo.timeseries([good bad], ...
                Parent = tc.plainAxes()), 'geo:timeseries:TimeNotNumeric');
        end

        function uncertaintyIsScalarOrOnePerSample(tc)
            ax = tc.plainAxes();
            T = tc.station(1, 1);
            tc.verifyError(@() geo.series(ax, T, Uncertainty = [1 2 3]), ...
                'geo:series:UncertaintySize');
            tc.verifyNotEmpty(geo.series(ax, T, Uncertainty = 0.2).Band);
            tc.verifyNotEmpty(geo.series(ax, T, ...
                Uncertainty = 0.1 * ones(1, T.NumPoints)).Band);
        end

        function theTimeScaleVerbsRefuseWhatTheyCannotMean(tc)
            % Seven identifiers, each naming its own cause, because a
            % time axis that cannot say what its numbers mean is the
            % defect PV-232 is about.
            ax = tc.plainAxes();
            tc.verifyError(@() geo.internal.timeScale("sideways", ax), ...
                'geo:timeScale:BadCommand');
            tc.verifyError(@() geo.internal.timeScale("resolve", ax, ...
                "julian"), 'geo:timeScale:BadFormat');
            tc.verifyError(@() geo.internal.timeScale("toAxes", ...
                "datenum", {1}), 'geo:timeScale:BadWhen');
            tc.verifyError(@() geo.internal.timeScale("toAxes", "", ...
                datetime(2017, 1, 1)), 'geo:timeScale:FormatUnstated');
            tc.verifyError(@() geo.internal.timeScale("periodEdges", ...
                "datenum", [5 5], "year"), 'geo:timeScale:BadSpan');
            tc.verifyError(@() geo.internal.timeScale("periodEdges", ...
                "datenum", [1 2], "fortnight"), 'geo:timeScale:BadPeriod');
            % The second, DIFFERENT statement is refused, and the first
            % still stands afterwards.
            geo.internal.timeScale("resolve", ax, "datenum");
            tc.verifyError(@() geo.internal.timeScale("resolve", ax, ...
                "posixtime"), 'geo:timeScale:FormatConflict');
            tc.verifyEqual(geo.internal.timeScale("of", ax), "datenum");
        end

        function aCursorIsOneLineAtTheEpochWithItsDateBeneath(tc)
            [ax, S] = tc.datedAxes();
            H = geo.timeCursor(ax, datetime(2017, 7, 1), ...
                TimeFormat = "datenum");
            tc.verifyEqual(H.Epoch, datenum(2017, 7, 1));
            tc.verifyEqual(H.TimeFormat, "datenum");
            tc.verifyEqual(H.Label, "2017-07");
            tc.verifyEqual(string(H.Cursor.Label), "2017-07");
            tc.verifyEqual(string(H.Cursor.LabelVerticalAlignment), ...
                "bottom", 'the date goes BENEATH the cursor');
            tc.verifyEqual(string(H.Cursor.LabelOrientation), ...
                "horizontal", 'and reads across, not up the line');
            tc.verifyEqual(string(H.Cursor.Layer), "top");
            tc.verifyEqual(tc.cursorCount(ax), 1);
            tc.verifyTrue(isvalid(S.Line));
            % An omitted DateLabel on an axes with no convention dates
            % nothing and refuses nothing (R5): omission is not a choice.
            ax2 = tc.plainAxes();
            geo.series(ax2, tc.monthlyWithHiatus());
            tc.verifyEqual(geo.timeCursor(ax2, datenum(2017, 7, 1)).Label, "");
        end

        function theCursorRefusalsNameTheirCauses(tc)
            ax = tc.datedAxes();
            tc.verifyError(@() geo.timeCursor(ax, [1 2]), ...
                'geo:timeCursor:EpochNotScalar');
            tc.verifyError(@() geo.timeCursor(ax, NaN), ...
                'geo:timeCursor:EpochNotFinite');
            tc.verifyError(@() geo.timeCursor(ax, Inf), ...
                'geo:timeCursor:EpochNotFinite');
            tc.verifyError(@() geo.timeCursor(ax, 1), ...
                'geo:timeCursor:EpochOutsideView');
            tc.verifyError(@() geo.timeCursor(ax, datenum(2017, 7, 1), ...
                Label = "x", DateLabel = true), ...
                'geo:timeCursor:LabelTwice');
            tc.verifyError(@() geo.timeCursor(ax, datenum(2017, 7, 1), ...
                DateLabel = true), 'geo:timeScale:FormatUnstated');
            tc.verifyEqual(tc.cursorCount(ax), 0, ...
                'and not one of them drew anything');
        end

        function theBandsAreTheYearsAndReportTheirEdges(tc)
            ax = tc.datedAxes();
            H = geo.timeBands(ax, TimeFormat = "datenum");
            tc.verifyEqual(H.Period, "year");
            tc.verifyEqual(H.TimeFormat, "datenum");
            tc.verifyEqual(H.Span, ax.XLim);
            when = datetime(H.Edges, 'ConvertFrom', 'datenum');
            tc.verifyEqual(month(when), ones(1, numel(H.Edges)), ...
                'every edge is a January');
            tc.verifyEqual(day(when), ones(1, numel(H.Edges)), ...
                'and the first of it');
            tc.verifyEqual(numel(H.Bands), ceil((numel(H.Edges) - 1) / 2), ...
                'odd parity paints every other period');
            tc.verifyLessThanOrEqual(H.Edges(1), H.Span(1));
            tc.verifyGreaterThanOrEqual(H.Edges(end), H.Span(2));
        end

        function theBandRefusalsNameTheirCauses(tc)
            ax = tc.datedAxes();
            tc.verifyError(@() geo.timeBands(ax, Edges = [1 2 3], ...
                Period = "year"), 'geo:timeBands:EdgesAndPeriod');
            tc.verifyError(@() geo.timeBands(ax, Edges = [3 1]), ...
                'geo:timeBands:BadEdges');
            tc.verifyError(@() geo.timeBands(ax, Edges = [1 NaN 3]), ...
                'geo:timeBands:BadEdges');
            tc.verifyError(@() geo.timeBands(ax, Span = [5 5]), ...
                'geo:timeBands:BadSpan');
            tc.verifyError(@() geo.timeBands(ax, TimeFormat = "julian"), ...
                'geo:timeScale:BadFormat');
            tc.verifyError(@() geo.timeBands(ax), ...
                'geo:timeScale:FormatUnstated');
            % 4000 edges across two and a half years is a tenth of a
            % point each on a 420-point figure: grey hatching, not years.
            tc.verifyError(@() geo.timeBands(ax, ...
                Edges = linspace(ax.XLim(1), ax.XLim(2), 4000)), ...
                'geo:timeBands:BandsNarrowerThanAPoint');
            tc.verifyEmpty(findobj(ax, 'Type', 'patch'), ...
                'and not one of them drew anything');
        end

        function aBridgeConnectsTheSamplesEitherSideOfEveryGap(tc)
            ax = tc.plainAxes();
            T = tc.monthlyWithHiatus();
            H = geo.series(ax, T, GapBridge = ":");
            tc.verifyEqual(H.NumGaps, 1);
            tc.verifyEqual(numel(H.Bridge), 1, ...
                'one object carries every connector');
            tc.verifyEqual(string(H.Bridge.LineStyle), ":");
            tc.verifyEqual(H.Bridge.Color, [0.6 0.6 0.6], ...
                'grey by default: a connector must not read as data');
            % The endpoints, found independently of the drawing.
            t = double(T.Time(:)).';
            o = double(T.Obs(:)).';
            at = find(diff(t) > 5 * median(diff(t)));
            tc.verifyEqual(H.Bridge.XData(1:3:end), t(at));
            tc.verifyEqual(H.Bridge.XData(2:3:end), t(at + 1));
            tc.verifyEqual(H.Bridge.YData(1:3:end), o(at));
            tc.verifyEqual(H.Bridge.YData(2:3:end), o(at + 1));
            tc.verifyTrue(all(isnan(H.Bridge.XData(3:3:end))), ...
                'and each connector is separated from the next');
            tc.verifyError(@() geo.series(ax, T, GapBridge = ":", ...
                GapThreshold = "none"), 'geo:series:BridgeWithoutGaps');
        end

        function anEmptyStackSaysSo(tc)
            tc.verifyError(@() geo.timeseries(struct([])), ...
                'geo:timeseries:NoSeries');
        end

        function explicitOffsetsAndLabelsMustMatchTheCount(tc)
            T = [tc.station(1, 1) tc.station(2, 1)];
            tc.verifyError(@() geo.timeseries(T, Offset = [1 2 3]), ...
                'geo:timeseries:OffsetCount');
            tc.verifyError(@() geo.timeseries(T, Labels = ["a" "b" "c"]), ...
                'geo:timeseries:LabelCount');
        end

        function offsetFalsePutsEveryTraceOnOneBaseline(tc)
            T = [tc.station(1, 1) tc.station(2, 1)];
            H = tc.keep(geo.timeseries(T, Offset = false));
            tc.verifyEqual(H.Offsets, [0 0]);
            tc.verifyEqual(H.Spacing, 0);
        end

        function explicitOffsetsAreUsedAsGiven(tc)
            T = [tc.station(1, 1) tc.station(2, 1)];
            H = tc.keep(geo.timeseries(T, Offset = [10 -4]));
            tc.verifyEqual(H.Offsets, [10 -4]);
            tc.verifyEqual(H.Series(1).Offset, 10);
        end

        function theLabelSitsAtTheTraceNotInALegend(tc)
            % A legend makes the reader match a colour to a name across
            % the figure, which is the task stacking was meant to remove.
            ax = tc.plainAxes();
            T = tc.station(1, 1);
            right = geo.series(ax, T, Label = "ONSA");
            tc.verifyEqual(string(right.Label.String), "ONSA");
            tc.verifyEqual(string(right.Label.HorizontalAlignment), "left");
            left = geo.series(ax, T, Label = "ONSA", LabelSide = "left");
            tc.verifyLessThan(left.Label.Position(1), right.Label.Position(1));
            tc.verifyEmpty(geo.series(ax, T).Label, ...
                'no label asked for, no label drawn');
        end

        function theResultReportsWhatItApplied(tc)
            T = [tc.station(1, 1) tc.station(2, 1) tc.station(3, 1)];
            H = tc.keep(geo.timeseries(T));
            tc.verifyEqual(numel(H.Series), 3);
            tc.verifyEqual(numel(H.Offsets), 3);
            tc.verifyGreaterThan(H.Spacing, 0);
            for k = 1:3
                tc.verifyEqual(H.Series(k).Offset, H.Offsets(k));
            end
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function theDatesOnTheAxisAreRoundOnes(tc)
            % By hand, one span per kind of step. The instants are checked
            % through datenum, which is not how they are made.
            expect = {
                [2002 4 1 0 0 0], [2017 6 1 0 0 0], ["2005" "2010" "2015"], ""
                [2019 1 20 0 0 0], [2019 6 10 0 0 0], ...
                    ["Feb 2019" "Mar 2019" "Apr 2019" "May 2019" "Jun 2019"], ""
                [2019 1 24 0 0 0], [2019 2 12 0 0 0], ...
                    ["26 Jan" "1 Feb" "6 Feb" "11 Feb"], "2019"
                [2019 5 1 3 10 0], [2019 5 1 7 50 0], ...
                    ["04:00" "05:00" "06:00" "07:00"], "1 May 2019"};
            for k = 1:4
                span = [datenum(expect{k, 1}), datenum(expect{k, 2})];
                ticks = geo.internal.timeScale("ticks", "datenum", span);
                tc.verifyEqual(ticks.Label, expect{k, 3});
                tc.verifyEqual(ticks.Context, expect{k, 4});
                tc.verifyTrue(all(ticks.At >= span(1) & ticks.At <= span(2)));
            end
            % 1e-9 day, 0.1 ms: the spacing of a datenum of today is 10 us.
            tc.verifyEqual(ticks.At, datenum(2019, 5, 1, 4:7, 0, 0), AbsTol = 1e-9);
        end

        function theArgumentOfLatitudeIsTheOrbitsOwn(tc)
            % ORACLE: the orbit is made from its argument of latitude, by
            % sin(lat) = sin(i) sin(u). With the inclination given, u comes
            % back. 94 samples a revolution put the nearest one 0.23
            % degree from a turn, where asin multiplies rounding by 250;
            % 1e-9 degree leaves a factor of 1000 over the port's 7e-13.
            [T, u] = tc.orbit(60, 24);
            A = geo.internal.orbitArcs(T, "revolutions", Inclination = 89);
            tc.verifyAndRecord(worstAngle(A), 1e-9, ...
                "argument of latitude, inclination given", "deg");
            % From the samples alone: at most one step, 3.83 degrees here
            % (the port: 0.23).
            A = geo.internal.orbitArcs(T, "revolutions");
            tc.verifyAndRecord(worstAngle(A), 360 * 60 / 5640, ...
                "argument of latitude, inclination from the samples", "deg");
            H = geo.orbitDiagram(tc.plainAxes(), T, Inclination = 89);
            % One sample: a node is seen to the sampling step.
            tc.verifyEqual(H.Period * 86400, 5640, AbsTol = 60);

            function e = worstAngle(A)
                got = A.Argument(isfinite(A.Argument));
                e = max(abs(mod(got - u + 180, 360) - 180));
            end
        end

        function theYearBoundariesAreTheCalendarsOwn(tc)
            % ORACLE: two published constants, neither of them this
            % toolbox's and neither derived from the other here.
            %   1. The Unix epoch is 1970-01-01T00:00:00Z, so
            %      2017-01-01T00:00:00Z is 1483228800 s and
            %      2018-01-01T00:00:00Z is 1514764800 s - the values
            %      every POSIX system prints for those instants.
            %   2. MATLAB's datenum origin is 0 = 31-Dec-0000, which
            %      puts the Unix epoch at 719529. The same instant is
            %      therefore 719529 + 1483228800/86400 = 736696, and a
            %      common year later, 737061.
            % Exact, because a year boundary is a date and not a
            % measurement; AbsTol 0 asserts that there is nothing here
            % to round.
            tc.verifyEqual(geo.internal.timeScale("periodEdges", ...
                "posixtime", [1483228800 1485000000], "year"), ...
                [1483228800 1514764800], AbsTol = 0);
            tc.verifyEqual(geo.internal.timeScale("periodEdges", ...
                "datenum", [736696 736800], "year"), ...
                [736696 737061], AbsTol = 0);
            % And through the element a user actually calls.
            ax = axes('Parent', tc.figureFor([420 260]));
            ax.XLim = [736696 737061];
            tc.verifyEqual(geo.timeBands(ax, TimeFormat = "datenum").Edges, ...
                [736696 737061], AbsTol = 0);
        end

        function theCursorLandsOnThePublishedInstant(tc)
            % The same two constants, now as an instant rather than a
            % boundary: a cursor asked for 2017-01-01 must sit at the
            % number a POSIX system would print, under each convention.
            ax = axes('Parent', tc.figureFor([420 260]));
            ax.XLim = [1483228800 1514764800];
            H = geo.timeCursor(ax, datetime(2017, 1, 1), ...
                TimeFormat = "posixtime");
            tc.verifyEqual(H.Cursor.Value, 1483228800, AbsTol = 0);
            ax2 = axes('Parent', tc.figureFor([420 260]));
            ax2.XLim = [736696 737061];
            H2 = geo.timeCursor(ax2, datetime(2017, 1, 1), ...
                TimeFormat = "datenum");
            tc.verifyEqual(H2.Cursor.Value, 736696, AbsTol = 0);
            tc.verifyEqual(H2.Label, "2017-01");
        end

        function theDrawnOrdinateIsObsPlusOffsetExactly(tc)
            % The claim the whole file exists for.
            T = [tc.station(1, 1) tc.station(3, 4) tc.station(0.5, 1)];
            H = tc.keep(geo.timeseries(T));
            worst = 0;
            for k = 1:numel(T)
                drawn = H.Series(k).Line.YData;
                drawn = drawn(isfinite(drawn));
                want = double(T(k).Obs(:)).' + H.Offsets(k);
                worst = max(worst, max(abs(drawn - want)));
            end
            tc.verifyAndRecord(worst, 0, ...
                "stacked ordinate vs Obs plus the reported offset", "cm");
        end

        function theOffsetsAreEvenlySpacedByTheReportedSpacing(tc)
            T = [tc.station(1, 1) tc.station(3, 4) tc.station(0.5, 1)];
            H = tc.keep(geo.timeseries(T));
            tc.verifyAndRecord(max(abs(diff(H.Offsets) + H.Spacing)), 1e-12, ...
                "stack spacing vs the reported Spacing", "cm");
        end

        function quantileTakesAColumnAndARowOfPercentages(tc)
            % PV-119. geo.quantile documents "Z any size; treated as a
            % flat collection" and could not do it: Z(isfinite(Z)) is a
            % COLUMN for a matrix, indexing a column with a row index
            % returns a column, and implicit expansion then built a 2x2
            % where a 1x2 was meant - RESHAPE failed with "number of
            % elements must not change". Invisible until now because
            % every caller passed a SCALAR p, where the expansion is 1x1.
            tc.verifyEqual(geo.quantile((1:10).', [5 95]), ...
                geo.quantile(1:10, [5 95]), ...
                'orientation of Z must not matter', AbsTol = 0);
            tc.verifyEqual(size(geo.quantile(1:10, [5; 95])), [2 1], ...
                'the result follows the shape of p');
            tc.verifyEqual(size(geo.quantile(1:100, [1 2; 3 4])), [2 2]);
            tc.verifyEqual(geo.quantile(magic(4), 50), ...
                geo.quantile(reshape(magic(4), 1, []), 50), AbsTol = 0);
            tc.verifyEqual(geo.quantile([1 2], 50), 1.5, ...
                'and F10 still holds', AbsTol = 0);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function theCalendarHoldsAtItsAwkwardPlaces(tc)
            % A leap day, one day, and four centuries of decades.
            %
            % TOLERANCES, and why they differ. datenum and posixtime
            % carry NONE: the value is a day or a second count and the
            % round trip is a linear map, so there is nothing to round.
            % decimalyear carries 1e-3 s because its value has the
            % magnitude of a YEAR NUMBER - eps(2016) is 4.5e-13 years,
            % which is 1.4e-5 s - and the round trip divides by the
            % year's own length and multiplies back, so three such
            % steps sit well inside the bound. Widening either would be
            % a claim that the conversion rounds, which it does not.
            leap = datetime(2016, 2, 29, 12, 0, 0);
            tol = struct('datenum', 0, 'posixtime', 0, 'decimalyear', 1e-3);
            for fmt = ["datenum" "posixtime" "decimalyear"]
                x = geo.internal.timeScale("toAxes", fmt, leap);
                back = geo.internal.timeScale("toDatetime", fmt, x);
                back.TimeZone = '';
                tc.verifyEqual(seconds(back - leap), 0, ...
                    ['29 February through ' char(fmt)], AbsTol = tol.(fmt));
            end
            e = geo.internal.timeScale("periodEdges", "datenum", ...
                [datenum(2017, 3, 1) datenum(2017, 3, 2)], "year");
            tc.verifyEqual(numel(e), 2, 'one day still spans one year');
            d = geo.internal.timeScale("periodEdges", "datenum", ...
                [datenum(1700, 1, 1) datenum(2100, 1, 1)], "decade");
            tc.verifyEqual(numel(d), 41);
            tc.verifyEqual(diff(year(datetime(d, 'ConvertFrom', ...
                'datenum'))), 10 * ones(1, 40));
        end

        function aCursorSurvivesTheAwkwardAxes(tc)
            [ax, H0] = tc.datedAxes();
            % Exactly ON the limit is in view, not out of it.
            H = geo.timeCursor(ax, ax.XLim(1), TimeFormat = "datenum");
            tc.verifyEqual(H.Epoch, ax.XLim(1));
            % A ConstantLine spans whatever the limits become, so a
            % later YLim change leaves nothing stale behind - which is
            % why the cursor is one object and not a line plus a text.
            ax.YLim = [-100 100];
            tc.verifyTrue(isvalid(H.Cursor));
            tc.verifyEqual(tc.cursorCount(ax), 1);
            tc.verifyTrue(isvalid(H0.Line));
            % The shortest record that IS a series: two samples. One
            % sample is not one - geo.splitTracks refuses it at
            % MinTrackPoints 2, which this point asserted against on
            % its first run and was wrong to.
            ax2 = axes('Parent', tc.figureFor([300 200]));
            geo.series(ax2, geo.track([0 0], [0 0], Time = [5 6], ...
                Obs = [1 2]));
            tc.verifyEqual(geo.timeCursor(ax2, 5.5).Epoch, 5.5);
        end

        function aDegenerateSpanIsRefusedRatherThanBanded(tc)
            % An axes with nothing drawn on it has the default limits,
            % which are a perfectly good span and nothing to do with
            % time - so what is missing there is the CONVENTION, and
            % the span refusal is for a span that is not one.
            ax = axes('Parent', tc.figureFor([300 200]));
            tc.verifyError(@() geo.timeBands(ax), ...
                'geo:timeScale:FormatUnstated');
            tc.verifyError(@() geo.timeBands(ax, Span = [1 1]), ...
                'geo:timeBands:BadSpan');
            tc.verifyError(@() geo.timeBands(ax, Span = [2 1]), ...
                'geo:timeBands:BadSpan');
            tc.verifyError(@() geo.timeBands(ax, Span = [0 Inf]), ...
                'geo:timeBands:BadSpan');
            % Two edges and even parity paint nothing, and say so
            % rather than failing.
            H = geo.timeBands(ax, Edges = [0 1], Parity = "even");
            tc.verifyEmpty(H.Bands);
            tc.verifyEqual(H.Edges, [0 1]);
        end

        function aBridgeOverARecordWithNoGapsDrawsNothing(tc)
            ax = tc.plainAxes();
            H = geo.series(ax, tc.station(1, 1), GapBridge = ":");
            tc.verifyEqual(H.NumGaps, 0);
            tc.verifyEmpty(H.Bridge, ...
                'no gap, no connector - and no empty line object either');
        end

        function aGapBreaksTheLineAndTheBandTogether(tc)
            % A band that bridged a gap would assert a confidence over
            % an interval with no data.
            ax = tc.plainAxes();
            H = geo.series(ax, tc.gapped(), Uncertainty = 0.2);
            tc.verifyEqual(H.NumGaps, 1);
            tc.verifyEqual(numel(H.Band), 2, ...
                'one patch per unbroken run');
            tc.verifyEqual(nnz(isnan(H.Line.XData)), 1);
        end

        function gapThresholdNoneNeverBreaks(tc)
            ax = tc.plainAxes();
            H = geo.series(ax, tc.gapped(), GapThreshold = "none");
            tc.verifyEqual(H.NumGaps, 0);
            tc.verifyEqual(nnz(isnan(H.Line.XData)), 0);
        end

        function aFlatStationStillGetsSpacing(tc)
            % Every series constant: the 5-95 range is zero everywhere,
            % so a spacing derived from it would be zero and the traces
            % would sit on top of each other.
            t = 0:0.1:5;
            flat = geo.track(zeros(size(t)), zeros(size(t)), Time = t, ...
                Obs = ones(size(t)));
            H = tc.keep(geo.timeseries([flat flat]));
            tc.verifyGreaterThan(H.Spacing, 0);
            tc.verifyNotEqual(H.Offsets(1), H.Offsets(2));
        end

        function exportingFromTheFrontWritesTheFile(tc)
            d = string(tempname());
            mkdir(d);
            tc.addTeardown(@() rmdir(d, 's'));
            file = fullfile(d, "s.png");
            tc.keep(geo.timeseries(tc.station(1, 1), Export = file, ...
                ExportOptions = struct('Width', 9, 'Resolution', 150)));
            info = imfinfo(file);
            tc.verifyEqual(info.Width, round(9 / 2.54 * 150), AbsTol = 1);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function anOrbitFlownBackwardsSwapsItsArcs(tc)
            % Reversed in time, what ascended descends, at the same places.
            T = tc.orbit(60, 6);
            back = geo.track(flip(T.Lon), flip(T.Lat), Time = T.Time, Obs = flip(T.Obs));
            a = geo.orbitProfile(tc.plainAxes(), T);
            b = geo.orbitProfile(tc.plainAxes(), back);
            n = [nnz(isfinite(a.Ascending.YData)), nnz(isfinite(b.Descending.YData))];
            % A turn's own sample goes with the arc that leads into it, so
            % the two counts differ by at most the number of turns, 8.
            tc.verifyLessThanOrEqual(abs(diff(n)), 8);
            % And in two tracks the diagram is what it is in one.
            half = 1:200;
            rest = 201:T.NumPoints;
            two = [piece(half), piece(rest)];
            whole = geo.internal.orbitArcs(T, "revolutions", Inclination = 89);
            parts = geo.internal.orbitArcs(two, "revolutions", Inclination = 89);
            tc.verifyEqual(parts.Argument(isfinite(parts.Argument)), ...
                whole.Argument(isfinite(whole.Argument)), AbsTol = 0);

            function P = piece(i)
                P = geo.track(T.Lon(i), T.Lat(i), Time = T.Time(i), Obs = T.Obs(i));
            end
        end

        function aSecondCallMovesTheCursorAndLeavesTheSeriesUntouched(tc)
            % THE CLAIM PV-232 RESTS ON, and the reason the cursor is
            % one reused object: the series is the same handle with the
            % same data after the cursor has moved.
            [ax, S] = tc.datedAxes();
            y0 = S.Line.YData;
            x0 = S.Line.XData;
            H1 = geo.timeCursor(ax, datenum(2017, 1, 1), ...
                TimeFormat = "datenum");
            H2 = geo.timeCursor(ax, datenum(2018, 1, 1));
            tc.verifyTrue(H2.Cursor == H1.Cursor, ...
                'the same ConstantLine, moved rather than replaced');
            tc.verifyEqual(H2.Cursor.Value, datenum(2018, 1, 1));
            tc.verifyEqual(H2.Label, "2018-01", 'and its date moved too');
            tc.verifyEqual(tc.cursorCount(ax), 1, 'and still only one');
            % ISEQUALN, not isequal: the broken line carries a NaN at
            % the gap and isequal(NaN, NaN) is false, which read as
            % "the data changed" on the probe's first run.
            tc.verifyTrue(isequaln(S.Line.YData, y0));
            tc.verifyTrue(isequaln(S.Line.XData, x0));
            tc.verifyTrue(isvalid(S.Line));
        end

        function everyConventionPutsTheYearInTheSamePlace(tc)
            % One span, three conventions, one set of DATES. Two
            % elements on one axes must not be able to disagree about
            % where a year begins; this is that, asserted rather than
            % argued. decimalyear's bound is its own, derived in
            % theCalendarHoldsAtItsAwkwardPlaces.
            span = [datetime(2016, 4, 1) datetime(2018, 9, 1)];
            fmts = ["datenum" "posixtime" "decimalyear"];
            got = cell(1, 3);
            for k = 1:3
                x = geo.internal.timeScale("toAxes", fmts(k), span);
                e = geo.internal.timeScale("periodEdges", fmts(k), x, "year");
                d = geo.internal.timeScale("toDatetime", fmts(k), e);
                d.TimeZone = '';
                got{k} = d;
            end
            tc.verifyEqual(numel(got{1}), 4);
            tc.verifyEqual(seconds(got{2} - got{1}), zeros(1, 4), AbsTol = 0);
            tc.verifyEqual(seconds(got{3} - got{1}), zeros(1, 4), ...
                AbsTol = 1e-3);
        end

        function givenEdgesAndDerivedEdgesDrawTheSameBands(tc)
            % Two routes to one answer: the caller naming the year
            % boundaries, and the calendar deriving them.
            ax = axes('Parent', tc.figureFor([420 260]));
            ax.XLim = [datenum(2016, 1, 1) datenum(2019, 1, 1)];
            derived = geo.timeBands(ax, TimeFormat = "datenum");
            % READ BEFORE THE SECOND CALL: it replaces this set, so
            % these handles are dead a line later. The first run of
            % this point asserted on them afterwards and errored
            % MATLAB:class:InvalidHandle, which is the replacement
            % working rather than failing.
            derivedX = arrayfun(@(p) p.XData(1), derived.Bands);
            given = geo.timeBands(ax, Edges = datenum(2016:2019, 1, 1));
            tc.verifyEqual(given.Edges, derived.Edges, AbsTol = 0);
            tc.verifyEqual(numel(given.Bands), numel(derivedX));
            tc.verifyEqual(arrayfun(@(p) p.XData(1), given.Bands), ...
                derivedX, AbsTol = 0);
        end

        function aSecondCallReplacesTheBandsRatherThanAddingThem(tc)
            % The band COUNT changes with the span, so stale bands
            % would be worse than none - which is why this set is
            % deleted rather than reused the way the cursor is.
            ax = axes('Parent', tc.figureFor([420 260]));
            ax.XLim = [datenum(2016, 1, 1) datenum(2019, 1, 1)];
            first = geo.timeBands(ax, TimeFormat = "datenum");
            tc.verifyEqual(numel(findobj(ax, 'Type', 'patch')), ...
                numel(first.Bands));
            second = geo.timeBands(ax, Parity = "even");
            tc.verifyEqual(numel(findobj(ax, 'Type', 'patch')), ...
                numel(second.Bands), 'the first set is gone');
            tc.verifyFalse(any(isvalid(first.Bands)));
        end

        function aBridgeLeavesTheBrokenLineUntouched(tc)
            % THE GAP STAYS A GAP. The same call with and without the
            % connector draws the same line, NaN for NaN: the bridge is
            % drawn beside the record and never into it. This is the
            % invariance that made geo.series' metamorphic exemption
            % false, and the exemption is gone.
            ax = tc.plainAxes();
            T = tc.monthlyWithHiatus();
            plain = geo.series(ax, T, Uncertainty = 0.3);
            bridged = geo.series(ax, T, Uncertainty = 0.3, ...
                GapBridge = "--");
            tc.verifyTrue(isequaln(bridged.Line.XData, plain.Line.XData));
            tc.verifyTrue(isequaln(bridged.Line.YData, plain.Line.YData));
            tc.verifyEqual(nnz(isnan(bridged.Line.YData)), 1, ...
                'still broken at the hiatus');
            tc.verifyEqual(numel(bridged.Band), numel(plain.Band), ...
                'and the band still does not cross it');
            tc.verifyEqual(bridged.NumGaps, plain.NumGaps);
        end

        function oneNoisyStationDoesNotFlattenTheRest(tc)
            % v1's spacing was the MAXIMUM per-station range, so a
            % single noisy station pushed every trace apart and the
            % quiet ones became flat lines. The median is robust to it:
            % adding one station ten times noisier than the others must
            % not multiply the spacing by ten.
            quiet = [tc.station(1, 1) tc.station(1, 1) tc.station(1, 1)];
            a = tc.keep(geo.timeseries(quiet));
            b = tc.keep(geo.timeseries([quiet tc.station(10, 1)]));
            tc.verifyLessThan(b.Spacing, 3 * a.Spacing, ...
                'a robust spacing survives one outlier');
        end

        function twoIdenticalCallsAgree(tc)
            T = [tc.station(1, 1) tc.station(2, 3)];
            a = tc.keep(geo.timeseries(T));
            b = tc.keep(geo.timeseries(T));
            tc.verifyEqual(b.Offsets, a.Offsets);
            tc.verifyEqual(b.Spacing, a.Spacing);
            tc.verifyEqual(b.Series(1).Line.YData, a.Series(1).Line.YData);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'precision'})

        function theTimeConversionsRoundTripExactly(tc)
            % ABSTOL 0, and that is a measurement rather than an
            % aspiration: 1 January of 2016 to 2020 round-trips through
            % datenum and posixtime to 0 s on this installation
            % (pv232_cursor_probe, C9), because each is a linear map of
            % the instant with no calendar arithmetic in between.
            % decimalyear's year boundaries are integers, so its
            % fraction is exactly zero and nothing rounds there either.
            when = datetime(2016:2020, 1, 1);
            for fmt = ["datenum" "posixtime" "decimalyear"]
                x = geo.internal.timeScale("toAxes", fmt, when);
                back = geo.internal.timeScale("toDatetime", fmt, x);
                back.TimeZone = '';
                tc.verifyEqual(seconds(back - when), zeros(1, 5), ...
                    ['round trip through ' char(fmt)], AbsTol = 0);
            end
        end

        function theCursorValueEqualsTheEpochExactly(tc)
            ax = tc.datedAxes();
            e = datenum(2017, 7, 1);
            H = geo.timeCursor(ax, e, TimeFormat = "datenum");
            % EXACT: a number passes through untouched, so there is no
            % term to bound. A tolerance here would assert that
            % something rounds, and nothing does.
            tc.verifyEqual(H.Cursor.Value, e, AbsTol = 0);
            tc.verifyEqual(H.Epoch, e, AbsTol = 0);
            H2 = geo.timeCursor(ax, datetime(2017, 7, 1));
            tc.verifyEqual(H2.Cursor.Value, e, ...
                'and a datetime converts to the same number', AbsTol = 0);
        end

        function theBandsDrawBehindTheSeries(tc)
            % AGAINST THE RASTER (PV-215), not against a z value: the
            % claim is that the series survives the bands, and the only
            % instrument that can see that is the printed figure. The
            % bands are drawn AFTER the series on purpose, so painter
            % order cannot be what saves it - only z can.
            ax = axes('Parent', tc.figureFor([420 260]));
            S = geo.series(ax, tc.monthlyWithHiatus(), ...
                Color = [0.85 0 0], LineWidth = 2);
            before = tc.redMask(tc.renderOf(ax));
            geo.timeBands(ax, TimeFormat = "datenum");
            after = tc.redMask(tc.renderOf(ax));
            tc.verifyGreaterThan(nnz(before), 500, ...
                'the line is actually on the raster');
            tc.verifyEqual(nnz(before & ~after), 0, ...
                'not one pixel of the series was painted over');
            tc.verifyTrue(isvalid(S.Line));
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'vectorisation'})

        function aVectorOfInstantsIsTheScalarCallsBitwise(tc)
            when = datetime(2016, 1, 1) + calmonths(0:29);
            for fmt = ["datenum" "posixtime" "decimalyear"]
                batched = geo.internal.timeScale("toAxes", fmt, when);
                one = nan(1, numel(when));
                for k = 1:numel(when)
                    one(k) = geo.internal.timeScale("toAxes", fmt, when(k));
                end
                tc.verifyEqual(batched, one, ...
                    ['batched against scalar through ' char(fmt)], AbsTol = 0);
                tc.verifyEqual(numel(geo.internal.timeScale("toDatetime", ...
                    fmt, batched)), numel(when));
            end
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function movingTheCursorIsCheaperThanRedrawingTheSeries(tc)
            % THE ROW'S OWN CLAIM, as a ratio: moving the cursor must
            % cost less than redrawing the series under it, because
            % PV-234 does it once per frame.
            %
            % THE BUDGET SITS BETWEEN TWO MEASURED BANDS rather than at
            % a third of one number, because here BOTH values are
            % known. On this 550-sample record the healthy ratio is
            % 3.81 (per-repeat band 3.08 .. 5.51, move 5.6 ms against a
            % 21.2 ms redraw); with the cursor RECREATED instead of
            % reused - the fault this guards - it is 1.28 (band
            % 1.19 .. 1.49, move 17.7 ms). 2.2 is 1.4x above the broken
            % band's top and 1.4x below the healthy band's bottom.
            %
            % AND WHY 550 SAMPLES, NOT 20. On the 20-sample fixture
            % both sides cost about the same 10 ms and the ratio read
            % 2.396 with a band of 0.506 .. 3.543 - a span that crosses
            % 1, so it could not tell a working cursor from a broken
            % one. The move costs the same 5.6 ms at 19, 189 and 550
            % samples; it is the REDRAW that has to be made to cost
            % something before the comparison means anything.
            %
            % TWO FIGURES, not two axes in one: drawnow re-renders only
            % the dirty figure, so each side pays for its own work.
            T = tc.sixteenYearRecord();
            axA = axes('Parent', tc.figureFor([420 260]));
            geo.series(axA, T, Uncertainty = 0.3);
            geo.timeCursor(axA, mean(axA.XLim), TimeFormat = "datenum");
            axB = axes('Parent', tc.figureFor([420 260]));
            geo.series(axB, T, Uncertainty = 0.3);
            k = 0;
            % SIXTEEN REPEATS, not ten, and the budget is untouched.
            % Inside the full runner this read a median of 3.653 with a
            % per-repeat band of 0.729 .. 5.384 - one repeat where the
            % move cost MORE than the redraw, which standalone (band
            % 3.08 .. 5.51) never showed. The tail is the runner's,
            % hundreds of figures in: a deferred flush lands on
            % whichever side is timed next. A median over 16 samples
            % survives that where a median over 10 might not. Raising
            % the sample count is improving the instrument; the
            % threshold stays where the two measured bands put it.
            tc.assertRatioBudget(@redraw, @move, 2.2, 3.8, ...
                "redrawing a 550-sample series vs moving its cursor, N = 1", ...
                Weak = true, Direction = ">=", Repeats = 16);

            function redraw()
                cla(axB);
                geo.series(axB, T, Uncertainty = 0.3);
                drawnow
            end
            function move()
                k = k + 1;
                geo.timeCursor(axA, axA.XLim(1) + ...
                    (0.1 + 0.08 * mod(k, 10)) * diff(axA.XLim));
                drawnow
            end
        end

        function theCostPerBandDoesNotGrowWithTheirNumber(tc)
            % A STRUCTURAL budget rather than three times a measured
            % figure: ten times the bands may cost ten times as much
            % and no more. Over that, something in the loop is growing
            % per band - an array, a search - which is F13's shape.
            ax = axes('Parent', tc.figureFor([420 260]));
            ax.XLim = [0 400];
            many = linspace(0, 400, 41);
            few = linspace(0, 400, 5);
            % Measured: 1.521, with a tight band of 1.478 .. 1.586 -
            % ten times the bands for half again the cost, because a
            % patch is cheap beside the drawnow that follows it.
            tc.assertRatioBudget(@() draw(many), @() draw(few), ...
                10, 1.52, "40 bands vs 4, N = 1", Weak = true, ...
                Repeats = 6);

            function draw(e)
                geo.timeBands(ax, Edges = e);
                drawnow
            end
        end

        function theFrontCostsNoMoreThanItsSeries(tc)
            T = [tc.station(1, 1) tc.station(2, 1) tc.station(3, 1)];
            tc.assertRatioBudget( ...
                @() front(T), @() byHand(T), ...
                1.6, 1.2, "geo.timeseries vs three geo.series by hand, N = 3", ...
                Weak = true, Repeats = 4);

            function front(T)
                H = geo.timeseries(T);
                close(H.Figure);
            end
            function byHand(T)
                f = figure('Visible', 'off');
                ax = axes('Parent', f);
                for k = 1:numel(T)
                    geo.series(ax, T(k), Offset = k);
                end
                close(f);
            end
        end
    end
end
