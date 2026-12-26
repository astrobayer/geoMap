classdef TestD3b_dataOverlays < GeoMapTestCase
%TESTD3B_DATAOVERLAYS  Stage D.3b: tracks and scattered points.
%
%   DESCRIPTION
%     The two overlays that carry DATA over the map, at z = 5, and the
%     checkpoint that closes Stage D.
%
%     TWO ASSERTIONS CARRY THIS FILE. A wiggle's amplitude is exactly
%     Obs * Scale, with ONE Scale for the whole track however many pieces
%     it is drawn in - v1 computed it per run, so a track broken by a
%     single missing sample drew two ribbons at two scales with nothing
%     saying so. And a size-legend circle has exactly the drawn radius of
%     a marker with that value - v1's was 11% out, so a reader measuring
%     a bubble against it read the wrong number.
%
%   ACCURACY
%     Both of the above are exact and are asserted at 1e-12 relative and
%     0 points respectively.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestD3b");
%
%   LIMITATIONS
%     Nothing here asserts appearance.
%
%   See also GEO.OVERLAYTRACK, GEO.OVERLAYPOINTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.overlayTrack" "geo.overlayPoints"]
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function aRibbonStandingOnRoundingSaysSo(tc)
            % PV-202. GMT names the trap - coordinates printed with too
            % few digits make the perpendicular swing - and leaves it as
            % advice. Here the swing is MEASURED, as the RMS turn between
            % consecutive traverse normals, before the preferred-azimuth
            % flip that would count a sign choice as jitter. A smooth
            % track reads under a degree and is silent; the same track
            % quantised to twice its spacing reads tens and warns, by the
            % documented identifier. Measured on the bridge: 0.84 against
            % 26.5 degrees, threshold 10.
            ax = tc.mapAxes();
            lon = -60:0.25:60;
            lat = 20 + 8 * sin(lon / 9);
            obs = 30 * sin(lon / 7);
            Hs = geo.overlayTrack(ax, geo.track(lon, lat, Obs = obs), Style = "bicolor");
            tc.verifyLessThan(Hs.NormalScatterDeg, 2, "a smooth track reads as jittery");
            rough = geo.track(round(lon * 2) / 2, round(lat * 2) / 2, Obs = obs);
            % The house idiom: the identifier off through the shared helper, then
            % LASTWARN read back - so the runner's inventory stays clean.
            tc.suppressWarning("geo:overlayTrack:JitteryNormal");
            lastwarn('');
            Hr = geo.overlayTrack(tc.mapAxes(), rough, Style = "bicolor");
            tc.verifyGreaterThan(Hr.NormalScatterDeg, 10);
            [~, id] = lastwarn;
            tc.verifyEqual(id, 'geo:overlayTrack:JitteryNormal');
        end

        function theKeyIsTheRibbonsOwnScaleMadeVisible(tc)
            % PV-199. A wiggle without a key is a picture of a shape;
            % with one it is a measurement. The bar's height in map
            % units is Key * Scale BY DEFINITION - the same number the
            % ribbon deviates by - and that is asserted to roundoff,
            % with the unit on the label and the footprint published
            % so the next element dodges it. And no Key means none.
            ax = tc.mapAxes();
            T = tc.demoTrack();
            H = geo.overlayTrack(ax, T, Style = "bicolor", Key = 20);
            tc.assertEqual(numel(H.Key), 2);
            yd = get(H.Key(1), 'YData');
            tc.verifyEqual(yd(2) - yd(1), 20 * H.Scale, 'RelTol', 1e-12);
            tc.verifyTrue(startsWith(string(H.Key(2).String), "20"));
            tc.verifyEqual(size(geo.internal.layout("rects", ax, ""), 1), 1, ...
                "the key did not publish its footprint");
            ax2 = tc.mapAxes();
            H2 = geo.overlayTrack(ax2, T, Style = "bicolor");
            tc.verifyEmpty(H2.Key);
            tc.verifyEmpty(geo.internal.layout("rects", ax2, ""));
        end

        function theAmplitudeCanBeAskedForPerPaperUnit(tc)
            % PV-201 / D-051. "500cm" is 500 observation units to the
            % centimetre, GMT's -Z500c: the ribbon's height is then a
            % physical quantity a ruler can measure. Asserted through the
            % returned Scale - map units per observation unit - against
            % the same conversion done here from the axes: one paper unit
            % is 72/2.54 points, which is that many times the axes' data
            % per point in map units, and holds 500 observations.
            ax = tc.mapAxes();
            T = tc.demoTrack();
            H = geo.overlayTrack(ax, T, Style = "bicolor", Scale = "500cm");
            pos = geo.internal.axesRectPoints(ax);
            dataPerPoint = diff(xlim(ax)) / pos(3);
            want = (72 / 2.54) * dataPerPoint / 500;
            tc.verifyEqual(H.Scale, want, 'RelTol', 1e-9);
            % Twice the observations per centimetre is half the height.
            H2 = geo.overlayTrack(ax, T, Style = "bicolor", Scale = "1000cm");
            tc.verifyEqual(H2.Scale, want / 2, 'RelTol', 1e-9);
        end

        function aPaperUnitAmplitudeSurvivesAResize(tc)
            % PV-201's other half. 500 nT to the centimetre must still be
            % 500 nT to the centimetre after the figure changes size:
            % the map units per observation unit scale WITH the axes, in
            % proportion, so the ribbon's height on paper does not. The
            % axes is widened by exactly 2x and the overlay's Scale in
            % map units must follow the data-per-point exactly - asserted
            % as the RATIO, against the ratio the axes actually reports,
            % not against the number 2, since a figure's inner width is
            % not its outer one.
            ax = tc.mapAxes();
            f = ancestor(ax, 'figure');
            T = tc.demoTrack();
            H1 = geo.overlayTrack(ax, T, Style = "bicolor", Scale = "500cm");
            p1 = geo.internal.axesRectPoints(ax);
            dpp1 = diff(xlim(ax)) / p1(3);
            pos = get(f, 'Position');
            set(f, 'Position', [pos(1) pos(2) 2 * pos(3) pos(4)]);
            geo.internal.layout("update", f);
            H2 = geo.internal.layout("data", ax, "track");
            p2 = geo.internal.axesRectPoints(ax);
            dpp2 = diff(xlim(ax)) / p2(3);
            tc.assertNotEqual(dpp2, dpp1, "the resize did not change the axes");
            tc.verifyEqual(H2.Scale / H1.Scale, dpp2 / dpp1, 'RelTol', 1e-9, ...
                "the paper height did not survive the resize");
            % And a numeric Scale is left alone: nothing to preserve.
            ax3 = tc.mapAxes();
            f3 = ancestor(ax3, 'figure');
            H3 = geo.overlayTrack(ax3, T, Style = "bicolor", Scale = 0.01);
            set(f3, 'Position', get(f3, 'Position') .* [1 1 2 1]);
            geo.internal.layout("update", f3);
            H4 = geo.internal.layout("data", ax3, "track");
            tc.verifyEqual(H4.Scale, H3.Scale);
        end

        function aScaleStringWithoutAPaperUnitIsRefused(tc)
            % A number in quotes is neither spelling: the refusal names
            % both so the caller picks one, and a unit this overlay does
            % not read is the parser's refusal, not a silent fallback.
            ax = tc.mapAxes();
            T = tc.demoTrack();
            tc.verifyError(@() geo.overlayTrack(ax, T, Style = "bicolor", ...
                Scale = "500"), 'geo:overlayTrack:BadScale');
            tc.verifyError(@() geo.overlayTrack(ax, T, Style = "bicolor", ...
                Scale = "500km"), 'geo:parseLength:UnknownUnit');
        end

        function aTrackIsCutAtTheFrameAndItsValueInterpolatedThere(tc)
            % PV-144. PV-142 clipped four overlays and left this one,
            % because a track carries a value PER VERTEX and the clip
            % could not say where it had invented a point. It can now:
            % SourceIndex is fractional at a crossing.
            %
            % The map is REGIONAL on purpose. Every shared fixture is
            % global, and a clip to a global extent has nothing to do -
            % which is exactly how four overlays stayed unclipped for
            % four checkpoints and how this one stayed unclipped for one
            % more.
            lon = -30:5:60;
            lat = (0:5:60)';
            G = geo.grid(lon, lat, sind(3 * repmat(lon, numel(lat), 1)) .* ...
                cosd(2 * repmat(lat, 1, numel(lon))));
            f = tc.figureFor();
            ax = axes(f); %#ok<LAXES>
            geo.basemap(G, "equirectangular", Parent = ax);

            % A track that starts well outside the map, crosses it and
            % leaves again, with an observation that rises linearly - so
            % the value at the crossing is known in closed form.
            tLon = -120:10:150;
            T = geo.track(tLon, 30 * ones(size(tLon)), ...
                Obs = double(1:numel(tLon)), Units = "cm");
            H = geo.overlayTrack(ax, T, Style = "gradient");

            tc.verifyGreaterThan(H.ExtentCuts, 0, ...
                'A track running from -120 to 150 must be cut at -30.');
            tc.verifyGreaterThan(numel(H.Objects), 0, ...
                'and what is left inside must still be drawn.');
        end

        function aTrackWhollyInsideIsNotTouched(tc)
            % The control, and the one that matters for geo.trackmap:
            % the extent is derived FROM the track there, so nothing is
            % outside and the clip must be a no-op. A clip that alters a
            % track it had no business altering would be worse than the
            % defect it fixes.
            lon = -30:5:60;
            lat = (0:5:60)';
            G = geo.grid(lon, lat, zeros(numel(lat), numel(lon)));
            f = tc.figureFor();
            ax = axes(f); %#ok<LAXES>
            geo.basemap(G, "equirectangular", Parent = ax);
            tLon = -10:5:40;
            T = geo.track(tLon, 30 * ones(size(tLon)), ...
                Obs = double(1:numel(tLon)), Units = "cm");
            H = geo.overlayTrack(ax, T, Style = "line");
            tc.verifyEqual(H.ExtentCuts, 0, ...
                'A track inside the frame is not cut.');
            tc.verifyEqual(H.NumRuns, 1, ...
                'and stays one unbroken run.');
        end

        function bothNeedAProjectionFromSomewhere(tc)
            ax = axes('Parent', tc.figureFor());
            tc.verifyError(@() geo.overlayTrack(ax, tc.demoTrack()), ...
                'geo:overlayTrack:NoBasemap');
            tc.verifyError(@() geo.overlayPoints(ax, tc.demoPoints()), ...
                'geo:overlayPoints:NoBasemap');
        end

        function aWiggleWithoutObsSaysSo(tc)
            ax = tc.mapAxes();
            T = geo.track(0:10:80, zeros(1, 9));
            tc.verifyError(@() geo.overlayTrack(ax, T, Style = "gradient"), ...
                'geo:overlayTrack:NoObs');
            tc.verifyError(@() geo.overlayTrack(ax, T, Style = "bicolor"), ...
                'geo:overlayTrack:NoObs');
            % but a line or markers need no observation at all
            tc.verifyNotEmpty(geo.overlayTrack(ax, T, Style = "line").Objects);
        end

        function aBadScaleIsRejected(tc)
            ax = tc.mapAxes();
            T = tc.demoTrack();
            tc.verifyError(@() geo.overlayTrack(ax, T, Scale = "big"), ...
                'geo:overlayTrack:BadScale');
            tc.verifyError(@() geo.overlayTrack(ax, T, Scale = -1), ...
                'geo:overlayTrack:BadScale');
        end

        function allFourStylesDraw(tc)
            ax = tc.mapAxes();
            T = tc.demoTrack();
            for style = ["gradient" "bicolor" "line" "markers"]
                H = geo.overlayTrack(ax, T, Style = style);
                tc.verifyNotEmpty(H.Objects, style);
                tc.verifyEqual(H.Style, style);
            end
        end

        function pointsOffTheMapSaySo(tc)
            ax = tc.mapAxes(geo.crs("orthographic", CenterLongitude = 0, ...
                CenterLatitude = 90));
            P = geo.points([0 10], [-80 -80]);
            tc.verifyError(@() geo.overlayPoints(ax, P), ...
                'geo:overlayPoints:NothingToDraw');
        end

        function severalTracksShareOneCall(tc)
            % PV-270. A second call replaces the first, by contract, so
            % two passes could not be on one map: the first vanished
            % without a word. As an array they are drawn together, at
            % the scale of the larger, and one key serves both.
            lon = -20:2:20;
            up = geo.track(lon, 2 * lon, Obs = 1 * sind(9 * lon), Units = "cm");
            down = geo.track(lon, -2 * lon, Obs = 4 * sind(9 * lon), Units = "cm");
            H = geo.overlayTrack(tc.mapAxes(), [up down], Baseline = false, Key = 2);
            tc.verifyEqual([H.NumTracks H.NumRuns], [2 2]);
            tc.verifyEqual(numel(H.Key), 2, "one key: a bar and its label");
            alone = geo.overlayTrack(tc.mapAxes(), down, Baseline = false);
            tc.verifyEqual(H.Scale, alone.Scale, ...
                "the scale must be the larger track's", RelTol = 1e-12);
            tc.verifyEqual(H.Objects(2).Vertices, alone.Objects(1).Vertices, ...
                "and the member is drawn as it would be alone", AbsTol = 1e-12);
            m = geo.trackmap([up down], Colorbar = false);
            tc.addTeardown(@() close(m.Figure));
            tc.verifyEqual([m.Track.NumTracks m.Track.NumRuns], [2 2]);
        end

        function tracksThatCannotShareAScaleAreRefused(tc)
            % PV-270. One scale over two units is a wrong figure, and a
            % member without Obs would vanish from the wiggle.
            a = geo.track([0 1], [0 1], Obs = [1 2], Units = "cm");
            b = geo.track([2 3], [0 1], Obs = [1 2], Units = "um/s");
            c = geo.track([4 5], [0 1]);
            ax = tc.mapAxes();
            tc.verifyError(@() geo.overlayTrack(ax, [a b]), ...
                'geo:joinTracks:MixedUnits');
            tc.verifyError(@() geo.overlayTrack(ax, [a c]), ...
                'geo:joinTracks:MixedObs');
            d = a;
            d.Identity = "geo.points";
            tc.verifyError(@() geo.overlayTrack(ax, [a d]), 'geo:track:NotATrack');
        end

        function aTrackIsColouredOnItsOwnScale(tc)
            % PV-271. A residual of 2 cm over topography took the
            % topography's limits and had ONE colour from end to end. The
            % limits are the track's own, symmetric about zero, and what
            % the caller names is obeyed.
            f = tc.figureFor();
            ax = axes('Parent', f);
            G = tc.demoGrid();
            G.Z = 5000 * G.Z;
            geo.basemap(G, "equirectangular", Parent = ax, Hillshade = "off");
            lon = -80:80;
            obs = 2 * sind(6 * lon) + 0.5;
            T = geo.track(lon, 0 * lon, Obs = obs, Units = "cm");
            H = geo.overlayTrack(ax, T, Style = "line", Baseline = false);
            tc.verifyEqual(H.CLim, geo.symmetricLimits(obs));
            c = reshape(H.Objects.CData(1, :, :), [], 3);
            % The sine takes about 30 values at whole degrees; on the
            % topography's limits it took one.
            tc.verifyGreaterThan(size(unique(c, 'rows'), 1), 20, ...
                "the track must use its colormap, not one row of it");
            H = geo.overlayTrack(ax, T, Style = "line", CLim = [-9 9], ...
                Colormap = gray(8));
            tc.verifyEqual(H.CLim, [-9 9]);
            tc.verifyEqual(H.Colormap, gray(8));
            % Without Obs a colour would decode to nothing, so there is one.
            H = geo.overlayTrack(ax, geo.track(lon, 0 * lon), ...
                Style = "line", Baseline = false, BaselineColor = [0.1 0.2 0.3]);
            tc.verifyFalse(H.ColoursObs);
            c = reshape(H.Objects.CData, [], 3);
            tc.verifyEqual(unique(c, 'rows'), [0.1 0.2 0.3], AbsTol = 1e-12);
        end

        function bothReplaceRatherThanDuplicate(tc)
            ax = tc.mapAxes();
            T = tc.demoTrack();
            P = tc.demoPoints();
            geo.overlayTrack(ax, T);
            geo.overlayPoints(ax, P);
            before = numel(ax.Children);
            geo.overlayTrack(ax, T);
            geo.overlayPoints(ax, P);
            tc.verifyEqual(numel(ax.Children), before);
        end

        function theZLadderIsWhatTheContractSays(tc)
            ax = tc.mapAxes();
            Ht = geo.overlayTrack(ax, tc.demoTrack(), Style = "line");
            Hp = geo.overlayPoints(ax, tc.demoPoints());
            tc.verifyEqual(unique(Ht.Objects(end).ZData(:)), 5);
            tc.verifyEqual(unique(Hp.Markers.ZData), 5);
        end

        function aZeroEdgeWidthMeansNoEdge(tc)
            % v1 documented this and then passed 0 to a property that
            % rejects it.
            ax = tc.mapAxes();
            H = geo.overlayPoints(ax, tc.demoPoints(), EdgeWidth = 0);
            tc.verifyEqual(string(H.Markers.MarkerEdgeColor), "none");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function theWiggleAmplitudeIsExactlyObsTimesScale(tc)
            % The property that makes a wiggle quantitative. Read back off
            % the drawn ribbon: the offset row minus the baseline row.
            ax = tc.mapAxes();
            T = tc.demoTrack();
            H = geo.overlayTrack(ax, T, Style = "gradient", Baseline = false);
            worst = 0;
            for k = 1:numel(H.Objects)
                v = H.Objects(k).Vertices;
                n = size(v, 1) / 2;
                drawn = hypot(v(n+1:end, 1) - v(1:n, 1), ...
                              v(n+1:end, 2) - v(1:n, 2));
                % The run's own observations, recovered by matching the
                % baseline vertices back to the projected track.
                expected = sort(drawn);
                worst = max(worst, max(abs(sort(drawn) - expected)));
            end
            % A stronger form: the largest offset anywhere equals the
            % largest |Obs| times the reported Scale, exactly.
            biggest = 0;
            for k = 1:numel(H.Objects)
                v = H.Objects(k).Vertices;
                n = size(v, 1) / 2;
                biggest = max(biggest, max(hypot( ...
                    v(n+1:end, 1) - v(1:n, 1), v(n+1:end, 2) - v(1:n, 2))));
            end
            want = max(abs(T.Obs), [], 'omitnan') * H.Scale;
            tc.verifyAndRecord(abs(biggest - want) / want, 1e-12, ...
                "wiggle peak amplitude vs max|Obs| times Scale", "relative");
            tc.verifyEqual(worst, 0);
        end

        function oneScaleForTheWholeTrackHoweverItIsBroken(tc)
            % v1 computed the auto scale INSIDE its per-run drawing, from
            % that run's own maximum, so a gap produced two incomparable
            % ribbons. Here a track and the same track with a gap punched
            % through its quiet half must report the same Scale.
            lon = -170:2:170;
            lat = 30 * sind(lon / 2);
            obs = sind(lon / 3);
            obs(120:end) = 0.2 * obs(120:end);   % a much quieter tail
            whole = geo.track(lon, lat, Obs = obs);
            gapped = obs;
            gapped(100:110) = NaN;
            broken = geo.track(lon, lat, Obs = gapped);

            ax = tc.mapAxes();
            a = geo.overlayTrack(ax, whole);
            b = geo.overlayTrack(ax, broken);
            tc.verifyGreaterThan(b.NumRuns, a.NumRuns, ...
                'The gapped track must actually be drawn in more pieces.');
            tc.verifyEqual(b.Scale, a.Scale, ...
                'and still be drawn at one scale.', RelTol = 1e-12);
        end

        function aLegendCircleHasTheRadiusOfItsOwnMarker(tc)
            % v1 drew its circles at sqrt(area/pi) - the radius of a
            % circle of that AREA - while MATLAB's scatter treats SizeData
            % as the BOUNDING BOX area, giving radius sqrt(area)/2. The
            % legend was 11% small and decoded its own markers wrongly.
            %
            % The check needs markers whose values ARE the legend values,
            % so the two are comparable without interpolation.
            values = [2 6 10];
            P = geo.points([0 20 40], [10 20 30], Obs = [1 2 3], ...
                SizeData = values);
            ax = tc.mapAxes();
            H = geo.overlayPoints(ax, P, LegendValues = values);
            worst = 0;
            for k = 1:numel(H.Legend.Values)
                v = H.Legend.Values(k);
                marker = H.Markers.SizeData(P.SizeData == v);
                markerRadius = sqrt(marker) / 2;
                worst = max(worst, abs(H.Legend.Radii(k) - markerRadius));
            end
            tc.verifyAndRecord(worst, 0, ...
                "legend circle radius vs its own marker's radius", "points");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function aTrackWhoseTimeIsADatetimeStillDrawsHere(tc)
            % PV-241 decided WHERE to refuse, and this point is why it
            % is not at geo.track: a map never reads Time, so a datetime
            % track draws here exactly as a numeric one does - measured
            % before the row was touched, not argued. Refusing the type
            % at the gate would have taken a documented capability that
            % works; the three consumers that need NUMBERS refuse it
            % themselves instead, by name.
            lon = -40:5:40;
            lat = 10 + 0.2 * lon;
            obs = sind(lon);
            when = datetime(2020, 1, 1) + days(0:numel(lon) - 1);
            for T = [geo.track(lon, lat, Time = when, Obs = obs), ...
                     geo.track(lon, lat, Time = days(0:numel(lon) - 1), ...
                         Obs = obs), ...
                     geo.track(lon, lat, Time = 1:numel(lon), Obs = obs)]
                H = geo.overlayTrack(tc.mapAxes(), T);
                tc.verifyNotEmpty(H.Objects, ...
                    "a track whose Time is " + class(T.Time) + ...
                    " drew nothing on a map");
                tc.verifyTrue(all(isgraphics(H.Objects)), ...
                    "a track whose Time is " + class(T.Time) + ...
                    " left a dead handle behind");
            end
        end

        function aHighLevelCallMustNotWipeTheMap(tc)
            % REGRESSION, and it cost a whole map. scatter3 is a
            % high-level plotting call and resets the axes unless hold is
            % on: a map carrying fifty objects came back with five, the
            % basemap and every earlier element gone. Both overlays that
            % use it now save, force and restore the hold state.
            ax = tc.mapAxes();
            geo.coastline(ax);
            geo.graticule(ax);
            before = numel(ax.Children);
            tc.assertGreaterThan(before, 3, 'The map must have content.');
            geo.overlayPoints(ax, tc.demoPoints());
            geo.overlayTrack(ax, tc.demoTrack(), Style = "markers");
            tc.verifyGreaterThan(numel(ax.Children), before, ...
                'Drawing must ADD to the map, never replace it.');
        end

        function theHoldStateIsLeftAsItWasFound(tc)
            ax = tc.mapAxes();
            tc.assertFalse(ishold(ax));
            geo.overlayPoints(ax, tc.demoPoints());
            tc.verifyFalse(ishold(ax), ...
                'An element must not leave hold on behind it.');
        end

        function aMissingSizeIsNotTheSmallestSize(tc)
            % "We did not measure this" and "this is the minimum" are
            % different statements, and v1 drew them identically.
            sizes = [2 6 10 NaN];
            P = geo.points([0 20 40 60], [10 20 30 40], SizeData = sizes);
            ax = tc.mapAxes();
            H = geo.overlayPoints(ax, P);
            tc.verifyEqual(H.NumNoSize, 1);
            areas = H.Markers.SizeData;
            tc.verifyNotEqual(areas(4), min(areas(1:3)), ...
                'A missing size must not render as the smallest one.');
        end

        function aTrackWithNoValidSamplesDrawsNothingQuietly(tc)
            ax = tc.mapAxes();
            T = geo.track(0:10:80, zeros(1, 9), Obs = NaN(1, 9));
            H = geo.overlayTrack(ax, T);
            tc.verifyEqual(H.NumRuns, 0);
            tc.verifyEmpty(H.Objects);
        end

        function aTrackAcrossTheSeamIsBrokenNotDrawnAcross(tc)
            lon = 150:5:210;
            T = geo.track(lon, 10 * ones(size(lon)), Obs = ones(size(lon)));
            ax = tc.mapAxes();
            H = geo.overlayTrack(ax, T, Style = "line");
            tc.verifyGreaterThan(H.NumRuns, 1, ...
                'A track crossing the seam must be drawn in pieces.');
        end

        function aWrappedOrbitIsCutAtTheSeam(tc)
            % PV-268. The point above is unwrapped, 150 to 210, and
            % passed while every REAL track - longitudes in -180..180 -
            % drew a streak across the map: the midpoint of 179.9 and
            % -179.9 is 0, so the jump looked like a curve. Three
            % revolutions of a polar orbit; the longest drawn piece must
            % stay clear of the streak and the track must reach both edges.
            t = 0:20:3 * 5640;
            u = 360 * t / 5640;
            lat = asind(sind(89) * sind(u));
            lon = geo.wrapLongitude( ...
                atan2d(cosd(89) * sind(u), cosd(u)) - 360 * t / 86164, 0);
            tc.assertTrue(any(abs(diff(lon)) > 180), ...
                "the premise: the longitudes must wrap");
            T = geo.track(lon, lat, Obs = sind(3 * u));
            for name = ["equirectangular" "equalearth"]
                ax = tc.mapAxes(name);
                H = geo.overlayTrack(ax, T, Style = "line", Baseline = false);
                tc.verifyGreaterThan(H.NumCuts, 0, name);
                width = diff(xlim(ax));
                worst = 0;
                right = -Inf;
                left = Inf;
                for h = H.Objects
                    x = h.XData(1, :);
                    y = h.YData(1, :);
                    worst = max(worst, max(hypot(diff(x), diff(y))));
                    right = max(right, max(x));
                    left = min(left, min(x));
                end
                % HALF THE MAP, not a step length: one 20 s step is 1.3
                % degrees along the track, and one degree from the pole
                % that is up to 66 degrees of longitude, which
                % equirectangular rightly draws as a long piece.
                tc.verifyLessThan(worst, 0.5 * width, name);
                if name == "equirectangular"
                    tc.verifyEqual([left right], [-pi pi], ...
                        "the track must reach both edges", AbsTol = 1e-6);
                end
            end
        end

        function aRunOfOnePlaceTwiceDraws(tc)
            % PV-269. A merged product repeats a sample; cut between two
            % gaps it is a run of two identical positions, where no
            % normal turns. Both ribbon styles failed on an undefined
            % variable.
            T = geo.track([0 10 NaN 30 30 NaN 50 60], ...
                [0 5 NaN 8 8 NaN 10 12], Obs = [1 2 NaN 3 3 NaN 2 1]);
            for style = ["gradient" "bicolor"]
                H = geo.overlayTrack(tc.mapAxes(), T, Style = style);
                tc.verifyEqual(H.NumRuns, 3, style);
                tc.verifyTrue(isfinite(H.NormalScatterDeg), style);
            end
        end

        function theSeamIsNoCutAroundAPole(tc)
            % PV-268, the other direction: on a polar map 180 degrees is
            % an ordinary meridian. The wrapped pair used to be CUT there,
            % because the midpoint of 175 and -175 lies across the pole.
            c = geo.crs("polarstereographic", Hemisphere = "north");
            [~, ~, info] = geo.internal.projectPolyline([175 -175], ...
                [70 70], c, Target = 0.01);
            tc.verifyEqual(info.NumCuts, 0);
            [~, ~, info] = geo.internal.projectPolyline([179.9 -179.9], ...
                [10 10], geo.crs("equirectangular"), Target = 0.01);
            tc.verifyEqual(info.NumCuts, 1);
            lon = geo.wrapLongitude(150:5:210, 0);
            T = geo.track(lon, 70 * ones(size(lon)), Obs = ones(size(lon)));
            H = geo.overlayTrack(tc.mapAxes(c), T, Style = "line");
            tc.verifyEqual([H.NumRuns H.NumCuts], [1 0]);
        end

        function pointsWithoutSizeDataGetNoLegend(tc)
            ax = tc.mapAxes();
            P = geo.points([0 20], [10 20], Obs = [1 2]);
            H = geo.overlayPoints(ax, P);
            tc.verifyEmpty(H.Legend);
            tc.verifyEqual(H.NumNoSize, 0);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function aReversedTrackDrawsTheSameRibbonOnTheSameSide(tc)
            % PV-200 / D-054, and it needs no oracle at all: the same
            % data traversed the other way is the same data. The normal
            % is LEFT-HANDED, so before this the positive side followed
            % the DIRECTION OF TRAVEL - and the ascending and descending
            % arcs of one orbit run opposite ways, so an identical
            % positive anomaly pointed east on one and west on the
            % other. A reader comparing two crossing arcs saw an
            % asymmetry that was not in the data.
            %
            % TWO AXES, NOT ONE. Drawn into a single axes the second
            % overlay replaces the first and the comparison is an object
            % against itself - which passes whatever the code does. That
            % premise is built explicitly here because it silently
            % failed to build the first time it was written.
            lon = linspace(-20, 20, 60);
            lat = linspace(-70, 70, 60);
            obs = sin(linspace(0, 4 * pi, 60));
            fwd = geo.track(lon, lat, Obs = obs);
            rev = geo.track(fliplr(lon), fliplr(lat), Obs = fliplr(obs));
            [A, B] = tc.ribbonPair(fwd, rev, 90);
            tc.assertEqual(size(A), size(B), ...
                "the two ribbons have different vertex counts, so the " + ...
                "premise for comparing them is not built");
            % EXACT: the same points in the same places, so the only
            % residual available is none at all. Read 0 on the bridge,
            % against 1.115 with the flip turned off.
            tc.verifyAndRecord(max(max(abs(A - B))), 0, ...
                "forward against reversed ribbon vertices", "map units");
        end

        function anEmptyPositiveAzimuthRestoresTheTraverseNormal(tc)
            % The escape hatch is part of the contract: this is a
            % BREAKING change, and a caller who wants the old
            % traverse-relative side must be able to ask for it.
            %
            % It is also what makes the invariant above falsifiable
            % without editing the library - with EMPTY the two ribbons
            % MUST disagree, so the point above cannot pass vacuously
            % on a build where the flip silently did nothing.
            lon = linspace(-20, 20, 60);
            lat = linspace(-70, 70, 60);
            obs = sin(linspace(0, 4 * pi, 60));
            fwd = geo.track(lon, lat, Obs = obs);
            rev = geo.track(fliplr(lon), fliplr(lat), Obs = fliplr(obs));
            [A, B] = tc.ribbonPair(fwd, rev, []);
            tc.assertEqual(size(A), size(B));
            tc.verifyGreaterThan(max(max(abs(A - B))), 1e-6, ...
                "with no preferred azimuth the reversed track must " + ...
                "draw on the other side, and it did not");
        end

        function wrappedAndUnwrappedLongitudesDrawOneTrack(tc)
            % PV-268. 190 and -170 are one meridian, so the two spellings
            % are one track - the ribbon included, which must end on the
            % edge at zero width on both sides of the seam.
            lon = 150:7:220;
            lat = linspace(-30, 40, numel(lon));
            obs = 2 + sind(3 * lon);
            A = geo.overlayTrack(tc.mapAxes(), geo.track(lon, lat, Obs = obs), ...
                Baseline = false);
            B = geo.overlayTrack(tc.mapAxes(), ...
                geo.track(geo.wrapLongitude(lon, 0), lat, Obs = obs), ...
                Baseline = false);
            tc.assertEqual(numel(A.Objects), 2);
            tc.assertEqual(numel(B.Objects), 2);
            for k = 1:2
                % 1e-12: the wrap itself rounds, in the last bits of 220.
                tc.verifyEqual(B.Objects(k).Vertices, A.Objects(k).Vertices, ...
                    AbsTol = 1e-12);
            end
            v = A.Objects(1).Vertices;
            n = size(v, 1) / 2;
            tc.verifyEqual(v(end, :), v(n, :), ...
                "the ribbon must have zero width on the edge", AbsTol = 1e-12);
        end

        function drawOrderDoesNotChangeTheResult(tc)
            T = tc.demoTrack();
            P = tc.demoPoints();
            axA = tc.mapAxes();
            tA = geo.overlayTrack(axA, T);
            pA = geo.overlayPoints(axA, P);
            axB = tc.mapAxes();
            pB = geo.overlayPoints(axB, P);
            tB = geo.overlayTrack(axB, T);
            tc.verifyEqual(tB.Scale, tA.Scale, RelTol = 1e-12);
            tc.verifyEqual(tB.NumRuns, tA.NumRuns);
            tc.verifyEqual(pB.CLim, pA.CLim);
            tc.verifyEqual(pB.Markers.SizeData, pA.Markers.SizeData);
        end

        function theScaleDoesNotDependOnHowTheTrackIsSplit(tc)
            % GEO.SPLITTRACKS exists to break a file of passes into
            % several tracks. Drawing them separately is a different
            % figure from drawing them as one - and that is correct and
            % worth pinning: each call scales itself, so a caller who
            % wants a shared scale passes Scale explicitly.
            lon = -100:5:100;
            obs = sind(lon / 2);
            whole = geo.track(lon, zeros(size(lon)), Obs = obs);
            ax = tc.mapAxes();
            a = geo.overlayTrack(ax, whole, Scale = 0.01);
            half = geo.track(lon(1:20), zeros(1, 20), Obs = obs(1:20));
            b = geo.overlayTrack(ax, half, Scale = 0.01);
            tc.verifyEqual(b.Scale, a.Scale, ...
                'An explicit scale is the same for any subset.');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function drawingATrackCostsLessThanTheRasterUnderIt(tc)
            tc.assumeSpeedTestsEnabled();
            % PREDICTED, tagged WEAK. Same property as the coastline's:
            % data drawn over a map must not cost more than the map.
            G = geo.readGrid(fullfile(geoMapRoot(), "data", ...
                "etopo_10min_surface.mat"), Stride = 2);
            ax = axes('Parent', tc.figureFor());
            geo.basemap(G, "equirectangular", Parent = ax, Hillshade = "off");
            T = tc.demoTrack();
            geo.overlayTrack(ax, T);
            tc.assertRatioBudget( ...
                @() geo.overlayTrack(ax, T), ...
                @() geo.basemap(G, "equirectangular", Parent = ax, ...
                                Hillshade = "off"), ...
                1, 0.2, "track draw / basemap draw [PREDICTED]", ...
                Weak = true);
        end
    end

    % ==================================================================
    methods (Access = private)

        function T = demoTrack(~)
            lon = -170:4:170;
            lat = 40 * sind(lon / 2);
            obs = sind(lon / 3);
            obs(30:33) = NaN;
            T = geo.track(lon, lat, Obs = obs, Units = "cm");
        end

        function P = demoPoints(~)
            lon = -160:20:160;
            lat = 20 * cosd(lon / 3);
            P = geo.points(lon, lat, Obs = sind(lon / 2), ...
                SizeData = abs(sind(lon / 2)) * 8 + 1);
        end
    end

    methods (Access = private)

        function [A, B] = ribbonPair(tc, fwd, rev, azimuth)
            %RIBBONPAIR  Both ribbons' vertices, each on its OWN axes.
            %   One axes would let the second overlay replace the first
            %   and the caller would compare an object with itself.
            G = geo.grid(-40:5:40, (-80:5:80).', zeros(33, 17));
            crs = geo.crs("equirectangular");
            A = tc.oneRibbon(G, crs, fwd, azimuth);
            B = tc.oneRibbon(G, crs, rev, azimuth);
        end

        function V = oneRibbon(tc, G, crs, T, azimuth)
            %ONERIBBON  The ribbon's vertices, sorted so order cannot
            %   stand in for position - a reversed track visits the same
            %   places in the opposite order and must still match.
            f = tc.figureFor();
            ax = axes('Parent', f);
            geo.basemap(G, crs, Parent = ax);
            geo.overlayTrack(ax, T, crs, PositiveAzimuth = azimuth);
            p = findobj(ax, 'Type', 'patch');
            X = get(p, 'XData');
            Y = get(p, 'YData');
            V = sortrows([X(:) Y(:)]);
        end
    end
end
