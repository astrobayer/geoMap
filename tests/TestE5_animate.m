classdef TestE5_animate < GeoMapTestCase
    %TESTE5_ANIMATE  geo.animate (G.4a, D-036): a stack, one scale, O18.
    %
    %   DESCRIPTION
    %   The acceptance criteria shAnalysis paid for are imported here as
    %   assertions rather than re-bought as incidents: a re-rendered
    %   frame is byte-identical, every frame has the first frame's size,
    %   and the written file reads back to exactly what was asked
    %   (oracle O18, analytic invariant).
    %
    %   See also GEO.ANIMATE, GEO.MAP, GEOMAPTESTCASE.
    %
    %   ---------------------------------------------------------------
    %   geoMap v2.0 | 24-Aug-2026 | Claude Fable 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.animate" "geo.internal.figurePage"]
    end

    methods (Access = private)

        function s = smallStack(~, T)
            %SMALLSTACK  T tiny anomaly grids, values a function of k.
            lon = 0:24:336;
            lat = (-60:24:60).';
            for k = T:-1:1
                s(k) = geo.grid(lon, lat, ...
                    (k / T) * cosd(lat) .* sind(lon), Units = "m");
                s(k).FieldKind = "anomaly";
            end
        end

        function s = southStack(~, T)
            %SOUTHSTACK  T tiny anomaly grids poleward of 60 S.
            lon = 0:24:336;
            lat = (-84:8:-60).';
            for k = T:-1:1
                s(k) = geo.grid(lon, lat, ...
                    (k / T) * sind(lon) .* ones(size(lat)), Units = "m");
                s(k).FieldKind = "anomaly";
            end
        end

        function p = scratch(tc, name)
            p = string(fullfile(tempdir, name));
            tc.addTeardown(@() delete(p + "*"));
        end

        function s = polarRow(~, T, hemisphere)
            %POLARROW  One tile's stack: T bridge payloads over one cap.
            %   PAYLOADS, not geo.grid structs, because the frame's NAME
            %   is what the label harvest reads and a grid has no such
            %   field. The two hemispheres are DIFFERENT SIZES on
            %   purpose: one tile has one frame size, two tiles need
            %   not agree, and the reference film's Greenland and
            %   Antarctica do not.
            if hemisphere == "north"
                lon = -75:5:-5;
                lat = (59:4:83).';
            else
                lon = -180:10:180;
                lat = (-89:4:-61).';
            end
            for k = T:-1:1
                s(k) = struct('Z', (k / T) * 8 * cosd(lat) .* sind(lon), ...
                    'lat', lat, 'lon', lon, 'Units', "cm", ...
                    'LatType', "geodetic", 'Source', "test", ...
                    'Name', "200" + string(k) + "-01", ...
                    'FieldKind', "anomaly");
            end
        end

        function spec = filmSpec(tc)
            %FILMSPEC  The reference film's shape: two caps and a series.
            %   The two map tiles leave Data EMPTY, which is what marks
            %   them as filled from the stack; the series tile carries
            %   its record, complete in every frame.
            spec = struct('Type', {"map", "map", "series"}, ...
                'Data', {[], [], tc.monthlyRecord()}, ...
                'CRS', {geo.crs("polarstereographic", ...
                                Hemisphere = "north"), ...
                        geo.crs("polarstereographic", ...
                                Hemisphere = "south"), []}, ...
                'Options', {{}, {}, {'YLabel', "Gt"}}, ...
                'Tile', {[1 1 1], [2 1 1], [3 1 2]});
        end

        function T = monthlyRecord(~)
            %MONTHLYRECORD  Sixteen years of monthly values, in DATENUMS.
            t = datenum(2003, 1:12*16, 15);
            T = geo.track(zeros(size(t)), zeros(size(t)), Time = t, ...
                Obs = -40 * (t - t(1)) / 365.25, Units = "cm");
        end

        function po = filmOptions(~, tile)
            %FILMOPTIONS  What GEO.PANEL is told, for every frame.
            po = {'Layout', [2 2], 'TileSize', tile, ...
                  'Colorbar', "shared", 'ColorbarLabel', "cm"};
        end

        function c = mapClims(~, axList)
            %MAPCLIMS  Every MAP tile's colour limits, one row each.
            %   Which axes is a map is MEASURED - it carries a surface -
            %   rather than taken from the spec's order: the hook is
            %   handed axes, and a series tile has colour limits too
            %   (MATLAB's own [0 1]) that would pass an equality test
            %   for the wrong reason.
            c = zeros(0, 2);
            for i = 1:numel(axList)
                if ~isempty(findobj(axList(i), 'Type', 'surface'))
                    c(end + 1, :) = axList(i).CLim; %#ok<AGROW>
                end
            end
        end

        function v = cursorValues(~, axList)
            %CURSORVALUES  Where every cursor in the frame stands.
            v = [];
            for i = 1:numel(axList)
                h = findobj(axList(i), 'Type', 'constantline');
                v = [v, arrayfun(@(x) x.Value, h)']; %#ok<AGROW>
            end
        end

        function s = frameReport(~, A, B)
            %FRAMEREPORT  Where two frames differ, for a log that has to
            %   be the instrument. The self-hosted runner is the only
            %   machine where identical stacks have rendered different
            %   frames (CI on PR #121); a count and a box say whether it
            %   is text, the bar, or the whole page that moved.
            d = any(A ~= B, 3);
            n = nnz(d);
            if n == 0
                s = "identical";
                return
            end
            [r, c] = find(d);
            % THE AMPLITUDE IS THE DISCRIMINATOR. A frame here is 79 x 50
            % pixels for a 527 pt figure, so 7 pt text renders at about one
            % pixel and lands on the raster as a near-white antialiased
            % smear. If the differing pixels are off by one or two levels
            % the two frames are the same drawing rasterised differently;
            % if they are off by tens, something moved. The count and the
            % box alone cannot tell those apart, and six CI runs were spent
            % not knowing which it was.
            D = max(abs(double(A) - double(B)), [], 3);
            v = D(d);
            darkest = min(min(A, [], 3), min(B, [], 3));
            near = nnz(darkest(d) >= 250);
            s = sprintf("%d of %d px differ, rows %d..%d, cols %d..%d; " + ...
                "amplitude max %d median %d, buckets 1:%d 2-5:%d 6-20:%d " + ...
                "21-80:%d >80:%d; %d of them near-white in both", ...
                n, numel(d), min(r), max(r), min(c), max(c), ...
                max(v), median(v), nnz(v == 1), nnz(v >= 2 & v <= 5), ...
                nnz(v >= 6 & v <= 20), nnz(v >= 21 & v <= 80), nnz(v > 80), near);
        end

        function [twice, onceEach] = printControl(tc, res)
            %PRINTCONTROL  Does PRINT repeat itself here? No geoMap drawn.
            %   Returns two reports: one figure printed twice, and two
            %   identically built figures printed once each, both paged
            %   the way an animation frame is - a 4 cm page of the
            %   figure's own aspect, rendered at RES dots per inch.
            A1 = tc.printBare(res);
            A2 = tc.printBare(res, A1.Figure);
            B = tc.printBare(res);
            twice = tc.frameReport(A1.Image, A2.Image);
            onceEach = tc.frameReport(A1.Image, B.Image);
            if ~isequal(size(A1.Image), size(B.Image))
                onceEach = sprintf("frame sizes differ: %s vs %s", ...
                    mat2str(size(A1.Image, 1:2)), mat2str(size(B.Image, 1:2)));
            end
        end

        function out = printBare(tc, res, reuse)
            %PRINTBARE  One plain MATLAB figure, paged and printed.
            arguments
                tc
                res (1,1) double
                reuse = []
            end
            if isempty(reuse)
                fig = tc.figureFor();
                ax = axes('Parent', fig);
                surface(ax, peaks(20), 'EdgeColor', 'none');
                text(ax, 10, 10, "0123456789", 'FontName', 'Helvetica', ...
                    'FontSize', 7, 'Clipping', 'off');
                % The page, by hand: what GEO.INTERNAL.FIGUREPAGE would do,
                % written out so no geoMap code is in the control arm.
                onScreen = getpixelposition(fig);
                fig.PaperUnits = 'centimeters';
                fig.PaperPositionMode = 'manual';
                h = 4 * onScreen(4) / onScreen(3);
                fig.PaperPosition = [0 0 4 h];
                fig.PaperSize = [4 h];
            else
                fig = reuse;
            end
            out = struct('Figure', fig, ...
                'Image', print(fig, '-RGBImage', sprintf('-r%d', res)));
        end

        function s = frameGeometry(~, ax)
            %FRAMEGEOMETRY  What a frame was built on, read from inside
            %   GEO.ANIMATE's loop through FrameFcn.
            fig = ancestor(ax, 'figure');
            fp = getpixelposition(fig);
            r = geo.internal.axesRectPoints(ax);
            g = geo.internal.layout("data", ax, "graticule");
            cb = geo.internal.layout("data", ax, "colorbar");
            tb = geo.internal.layout("data", ax, "textbasis");
            fs = NaN;
            if ~isempty(g) && ~isempty(g.Labels)
                fs = g.Labels(1).FontSize;
            end
            bs = NaN;
            if ~isempty(cb) && ~isempty(cb.Labels)
                bs = cb.Labels(1).FontSize;
            end
            basis = NaN;
            if ~isempty(tb)
                basis = tb.Basis;
            end
            barRect = "none";
            if ~isempty(cb)
                barRect = sprintf("%s clearance %.3f deficit %.3f", ...
                    mat2str(cb.Reserved, 5), cb.Clearance, cb.Deficit);
            end
            % NO textRects here: it calls drawnow, and a drawnow before the page
            % is applied changed the frame sizes this instrument exists to
            % observe (CI run 34093226612: SizeDisagrees, 48 against 50 rows).
            % An instrument must not change the machine it measures.
            s = sprintf("fig %s px, axes %s pt, basis %.4f, label %.4f, bar %.4f, bar rect %s", ...
                mat2str(fp(3:4), 5), mat2str(r, 5), basis, fs, bs, barRect);
        end
    end

    methods (Test, TestTags = {'contract'})

        function theRendererRepeatsItselfOnThisMachine(tc)
            % THE PREMISE OF EVERY IDENTITY POINT IN THIS CLASS, and it is
            % asserted rather than assumed because on one machine it may
            % not hold. Three points here compare rendered frames for
            % EXACT equality; that measures GEO.ANIMATE only if PRINT
            % itself returns the same pixels for the same figure. This
            % point draws NO geoMap - a bare axes, a surface and one text
            % object at the same 7 pt the frames use - and pages it the
            % way GEO.INTERNAL.FIGUREPAGE does, by hand, so nothing of the
            % toolbox is in the control arm.
            %
            % TWO ARMS, because they fail for different reasons. One
            % figure printed twice isolates the RENDERER; two identically
            % built figures printed once each also covers anything that
            % differs between one figure's lifetime and the next - which
            % is what an animation actually does, a fresh figure per
            % frame. A third arm repeats the second at four times the
            % raster density, because at 79 x 50 px a 7 pt glyph is about
            % one pixel and lands as a near-white smear; if identity holds
            % at 200 dpi and fails at 50, the frames differ in
            % antialiasing and not in what was drawn.
            arm = @(res) tc.printControl(res);
            [twice, onceEach] = arm(50);
            [twiceHi, onceEachHi] = arm(200);
            tc.log(1, sprintf("renderer control at 50 dpi: same figure twice %s; " + ...
                "two figures once each %s", twice, onceEach));
            tc.log(1, sprintf("renderer control at 200 dpi: same figure twice %s; " + ...
                "two figures once each %s", twiceHi, onceEachHi));
            tc.verifyEqual(twice, "identical", ...
                "this machine does not return the same pixels for one " + ...
                "figure printed twice, so exact frame identity is a claim " + ...
                "about its renderer and not about geo.animate");
            tc.verifyEqual(onceEach, "identical", ...
                "this machine does not return the same pixels for two " + ...
                "identically built figures, which is what every animation " + ...
                "frame is");
        end

        function theFrameIsBuiltOnTheToolboxPageNotTheHostFigure(tc)
            % PV-212. The page was applied AFTER the map was drawn, so
            % the map was laid out on whatever figure the host hands out
            % and then rendered onto the page. Measured on one frame at
            % three host defaults - 703 x 423, 1394 x 840 and 900 x 900 -
            % the plotted box came back THREE DIFFERENT rectangles,
            % worst spread 401.644 pt, and two rendered frames differed
            % in 7793 of 134805 pixels. The same shape as PV-214:
            % geometry computed for one page, rendered on another.
            %
            % ORDERING ALONE IS NOT THE FIX, and was measured not to be -
            % moving the page call before the draw changes the raster by
            % nothing at all, 7793 pixels either way. FIGUREPAGE sets
            % PaperPosition, and the layout is computed against the
            % ON-SCREEN rectangle, so the figure is now sized to the page
            % as well.
            %
            % AND THE PAGE IS ONLY DETERMINED WHEN HEIGHT IS. With Height
            % empty the height still comes from the host's figure ASPECT,
            % which is the behaviour every existing call keeps (R5) - so
            % this point asserts BOTH halves: that an omitted height
            % still follows the host, which is what makes the option
            % worth having, and that a stated one does not.
            %
            % THE GEOMETRY IS THE ASSERTION, NOT THE RASTER. 51 pixels of
            % 134332 survive between the extreme hosts with the height
            % stated, and that is renderer noise of the kind R-062 spent
            % a whole round on; a point bounding it would be measuring
            % the codec. The plotted box is what the host was reaching,
            % and it agrees to 1.7e-13 pt - seven orders inside TolGeom.
            prior = get(groot, 'DefaultFigurePosition');
            tc.addTeardown(@() set(groot, 'DefaultFigurePosition', prior));
            hosts = [161 142 703 423; 583 398 1394 840; 100 100 900 900];
            spread = nan(1, 2);
            for stated = [false true]
                boxes = nan(size(hosts, 1), 4);
                for h = 1:size(hosts, 1)
                    set(groot, 'DefaultFigurePosition', hosts(h, :));
                    seen = nan(1, 4);
                    f = tc.scratch(sprintf('e5_pv212_%d_%d.gif', ...
                        stated + 1, h));
                    if stated
                        geo.animate(tc.smallStack(1), f, Width = 4, ...
                            Height = 2.4, Resolution = 50, ...
                            FrameFcn = @(ax, ~) grab(ax));
                    else
                        geo.animate(tc.smallStack(1), f, Width = 4, ...
                            Resolution = 50, FrameFcn = @(ax, ~) grab(ax));
                    end
                    boxes(h, :) = seen;
                end
                tc.assertFalse(any(isnan(boxes), 'all'), ...
                    "the premise: every frame reported its plotted box");
                spread(stated + 1) = max(max(boxes, [], 1) - ...
                    min(boxes, [], 1));
            end
            set(groot, 'DefaultFigurePosition', prior);
            tc.verifyGreaterThan(spread(1), tc.TolGeom, ...
                "the premise: an omitted Height takes the host's " + ...
                "aspect, so this point must have something to fix");
            tc.verifyLessThan(spread(2), tc.TolGeom, sprintf( ...
                ['a stated page still followed the host figure: ' ...
                 '%.6g pt across three host defaults'], spread(2)));

            function grab(ax)
                drawnow
                seen = geo.internal.plottedBox(ax);
            end
        end

        function aGifReadsBackToExactlyWhatWasAsked(tc)
            % O18. Frame count, pixel dimensions and the per-frame
            % delay come back out of the container equal to the ask -
            % the delay in the centiseconds GIF actually stores, so a
            % rate of 5 is 0.2 s exactly.
            f = tc.scratch("e5_o18.gif");
            H = geo.animate(tc.smallStack(3), f, ...
                FrameRate = 5, Width = 4, Resolution = 50);
            info = imfinfo(char(f));
            tc.verifyEqual(numel(info), 3);
            % double() on both sides: the values printed identically and
            % still failed on run 32754845482 - a CLASS mismatch, the
            % kind a printed diagnostic cannot show.
            tc.verifyEqual(double([info(1).Height, info(1).Width]), ...
                double(H.FrameSize));
            tc.verifyEqual(info(2).DelayTime, 1 / 5 * 100);
            tc.verifyEqual(H.NumFrames, 3);
        end

        function anAviReadsBackFramesRateAndSize(tc)
            % The portable video container, through MATLAB's own reader.
            f = tc.scratch("e5_o18.avi");
            H = geo.animate(tc.smallStack(4), f, ...
                FrameRate = 8, Width = 4, Resolution = 50);
            vr = VideoReader(char(f));
            tc.verifyEqual(vr.NumFrames, 4);
            tc.verifyEqual([vr.Height, vr.Width], H.FrameSize);
            tc.verifyEqual(vr.FrameRate, 8);
        end

        function mp4IsWrittenOrRefusedPerTheMeasuredProfileList(tc)
            % BOTH ARMS ASSERTED, so this point runs on every platform
            % without a filter: where VideoWriter's own list carries
            % MPEG-4 the file must read back; where it does not, the
            % refusal must be the documented one naming the list.
            f = tc.scratch("e5_o18.mp4");
            p = VideoWriter.getProfiles();
            if any(strcmp({p.Name}, 'MPEG-4'))
                % The frame size is MEASURED first through a one-frame
                % GIF at the same page settings, because mp4's contract
                % depends on it: even dimensions write and read back;
                % odd ones are refused rather than padded - the bridge
                % run of 24-Aug caught VideoWriter's mp4FramePadded on
                % 79x54 frames, a file that no longer equalled the ask.
                probe = tc.scratch("e5_probe.gif");
                Hp = geo.animate(tc.smallStack(1), probe, ...
                    Width = 4, Resolution = 50);
                if any(mod(Hp.FrameSize, 2))
                    tc.verifyError(@() geo.animate(tc.smallStack(2), ...
                        f, Width = 4, Resolution = 50), ...
                        'geo:animate:OddDimensionForMp4');
                else
                    H = geo.animate(tc.smallStack(2), f, ...
                        Width = 4, Resolution = 50);
                    vr = VideoReader(char(f));
                    tc.verifyEqual(vr.NumFrames, H.NumFrames);
                end
            else
                tc.verifyError(@() geo.animate(tc.smallStack(2), f, ...
                    Width = 4, Resolution = 50), ...
                    'geo:animate:FormatNotOnPlatform');
            end
        end

        function theRefusalsNameTheirCauses(tc)
            f = tc.scratch("e5_ref.gif");
            s = tc.smallStack(2);
            tc.verifyError(@() geo.animate(s([]), f), ...
                'geo:animate:EmptyStack');
            bad = s;
            bad(2) = geo.grid(0:30:330, (-60:30:60).', zeros(5, 12));
            tc.verifyError(@() geo.animate(bad, f), ...
                'geo:animate:SizeDisagrees');
            tc.verifyError(@() geo.animate(s, f, ...
                FrameLabels = "only one"), 'geo:animate:LabelCount');
            tc.verifyError(@() geo.animate(s, "e5.webm"), ...
                'geo:animate:UnknownFormat');
        end
    end

    methods (Test, TestTags = {'precision'})

        function reRenderingAFrameIsByteIdentical(tc)
            % shAnalysis's acceptance criterion, imported: the page
            % route has no capture race to lose, so two runs over the
            % same one-element stack must produce THE SAME BYTES - not
            % similar pixels, the same file.
            s = tc.smallStack(1);
            f1 = tc.scratch("e5_a.gif");
            f2 = tc.scratch("e5_b.gif");
            geo.animate(s, f1, Width = 4, Resolution = 50);
            geo.animate(s, f2, Width = 4, Resolution = 50);
            a = fileread(char(f1));
            b = fileread(char(f2));
            tc.verifyEqual(a, b);
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function reversingTheStackReversesTheFrames(tc)
            % Frame k of the reversed video equals frame T+1-k of the
            % straight one - read back through VIDEOREADER, where a
            % frame arrives as RGB and no palette question exists.
            % The GIF route was tried first and refuted on run
            % 32755903272: imread's 'Frames' hands back a file-level
            % palette, so two files' index planes are incomparable
            % even when their pixels are identical. Same property,
            % unambiguous reader: identical RGB input gives identical
            % MJPEG bytes per frame, hence identical decodes, bitwise.
            %
            % THE LOG IS THE INSTRUMENT. On the self-hosted runner and
            % nowhere else, identical stacks rendered different frames
            % (CI on PR #121); headless on the bridge at the runner's
            % own figure size both the old and the new tree pass this
            % twice. So each frame records what it was built on, and a
            % mismatch says where the pixels differ and what each of the
            % two frames saw.
            geomA = strings(1, 3);
            geomB = strings(1, 3);
            s = tc.smallStack(3);
            fa = tc.scratch("e5_fwd.avi");
            fb = tc.scratch("e5_rev.avi");
            geo.animate(s, fa, Width = 4, Resolution = 50, ...
                FrameFcn = @(ax, k) grabA(ax, k));
            geo.animate(fliplr(s), fb, Width = 4, Resolution = 50, ...
                FrameFcn = @(ax, k) grabB(ax, k));
            va = VideoReader(char(fa));
            vb = VideoReader(char(fb));
            for k = 1:3
                A = read(va, k);
                B = read(vb, 4 - k);
                tc.verifyEqual(B, A, sprintf( ...
                    "frame %d: %s | fwd frame %d: %s | rev frame %d: %s", ...
                    k, tc.frameReport(A, B), k, geomA(k), 4 - k, geomB(4 - k)));
            end
            function grabA(ax, k)
                geomA(k) = tc.frameGeometry(ax);
            end
            function grabB(ax, k)
                geomB(k) = tc.frameGeometry(ax);
            end
        end

        function theStackWideScaleIsWhatEveryFrameIsDrawnUnder(tc)
            % The claim "one colour scale fixed across every frame" is
            % testable without opening a single image: a one-element
            % animation given the STACK's pooled limits explicitly must
            % be byte-identical to that element's frame inside the full
            % stack's file.
            s = tc.smallStack(3);
            full = tc.scratch("e5_full.avi");
            geomF = strings(1, 3);
            geomO = strings(1, 1);
            H = geo.animate(s, full, Width = 4, Resolution = 50, ...
                FrameFcn = @(ax, k) grabF(ax, k));
            one = tc.scratch("e5_one.avi");
            geo.animate(s(2), one, CLim = H.CLim, ...
                Width = 4, Resolution = 50, FrameFcn = @(ax, k) grabO(ax, k));
            % AVI, not GIF, for the same reason as the reversal point:
            % VideoReader hands back RGB and leaves no palette to argue
            % about (run 32755903272). The geometry each frame was built
            % on travels in the diagnostic, as in the reversal point.
            vf = VideoReader(char(full));
            vo = VideoReader(char(one));
            A = read(vf, 2);
            B = read(vo, 1);
            tc.verifyEqual(B, A, sprintf( ...
                "%s | full frame 2: %s | single frame: %s", ...
                tc.frameReport(A, B), geomF(2), geomO(1)));
            function grabF(ax, k)
                geomF(k) = tc.frameGeometry(ax);
            end
            function grabO(ax, k)
                geomO(k) = tc.frameGeometry(ax);
            end
        end
    end

    methods (Test, TestTags = {'robustness'})

        function bridgePayloadsAnimateAndTheirNamesBecomeLabels(tc)
            % The G.2 crossing feeds the G.4a consumer: payloads pass
            % through geo.grid inside animate, and a geocentric one is
            % refused by geo.grid's OWN identifier before any figure
            % exists - nothing half-written on disk.
            lon = 0:24:336;
            lat = (10:24:82).';
            mk = @(k, latType) struct('Z', k * ones(4, 15), ...
                'lat', lat, 'lon', lon, 'Units', "m", ...
                'LatType', latType, 'Quantity', "ewh", ...
                'ProductType', "GSM", 'Source', "test", ...
                'Name', "2008-0" + k, 'FieldKind', "anomaly", ...
                'Epoch', k, 'C00', 0, 'Zmin', 0, 'Zmax', k, ...
                'Zmean', k, 'History', "t");
            f = tc.scratch("e5_pay.gif");
            H = geo.animate([mk(1, "geodetic"), mk(2, "geodetic")], f, ...
                Width = 4, Resolution = 50);
            tc.verifyEqual(H.NumFrames, 2);
            g = tc.scratch("e5_geoc.gif");
            tc.verifyError(@() geo.animate( ...
                [mk(1, "geodetic"), mk(2, "geocentric")], g), ...
                'geo:grid:GeocentricLatitude');
            tc.verifyFalse(isfile(g));
        end

        function noFigureSurvivesTheCall(tc)
            % Frames are drawn on invisible figures that must ALL be
            % gone afterwards - on success and on refusal alike. The
            % suite's census would catch a leak too; this point makes
            % the promise local and the diagnostic immediate.
            before = numel(findall(groot, 'Type', 'figure'));
            f = tc.scratch("e5_leak.gif");
            geo.animate(tc.smallStack(2), f, Width = 4, Resolution = 50);
            try %#ok<TRYNC>
                geo.animate(tc.smallStack(2), "bad.webm");
            end
            after = numel(findall(groot, 'Type', 'figure'));
            tc.verifyEqual(after, before);
        end
    end
    methods (Test, TestTags = {'contract'})

        function theFrameFcnHookFiresOncePerFrameInOrder(tc)
            % D-039's overlay hook: called after geo.map, before the
            % frame renders, with (ax, k) - asserted by recording every
            % k and by the file still reading back whole.
            f = tc.scratch("e5_hook.gif");
            % appdata, not a nested recorder: classdef methods may not
            % contain nested functions, so the callback appends to a
            % groot appdata list by pure expression.
            setappdata(groot, 'e5hookSeen', []);
            tc.addTeardown(@() rmappdata(groot, 'e5hookSeen'));
            H = geo.animate(tc.smallStack(3), f, Width = 4, ...
                Resolution = 50, FrameFcn = @(ax, k) setappdata(groot, ...
                'e5hookSeen', [getappdata(groot, 'e5hookSeen'), k]));
            tc.verifyEqual(getappdata(groot, 'e5hookSeen'), [1 2 3]);
            tc.verifyEqual(numel(imfinfo(char(f))), H.NumFrames);
        end
    end

    methods (Test, TestTags = {'contract'})

        function aSouthPolarCrsReachesEveryFrame(tc)
            % PV-235. CRS was (1,1) string, so a projection's options
            % could not reach geo.animate and Antarctica could not be
            % animated at all. The hemisphere each frame was DRAWN in is
            % read back from that frame's registered basemap, not from
            % what was asked for - R-070's C6 asked for south through
            % GeoArgs and was drawn north without a word.
            s = tc.southStack(2);
            f = tc.scratch("e5_south.gif");
            south = geo.crs("polarstereographic", Hemisphere = "south");
            setappdata(groot, 'e5hemi', strings(1, 0));
            tc.addTeardown(@() rmappdata(groot, 'e5hemi'));
            H = geo.animate(s, f, CRS = south, Width = 4, ...
                Resolution = 50, FrameFcn = @(ax, ~) setappdata(groot, ...
                'e5hemi', [getappdata(groot, 'e5hemi'), ...
                TestE5_animate.hemisphereOf(ax)]));
            tc.verifyEqual(getappdata(groot, 'e5hemi'), ["south" "south"]);
            tc.verifyEqual(H.NumFrames, 2);
        end

        function theProjectionRefusalsNameTheirCauses(tc)
            % Each refusal arrives before anything is written: the file
            % must not exist afterwards, so a refused call leaves nothing
            % half-made on disk.
            s = tc.smallStack(2);
            f = tc.scratch("e5_crsref.gif");
            south = geo.crs("polarstereographic", Hemisphere = "south");
            tc.verifyError(@() geo.animate(s, f, GeoArgs = {'CRS', south}), ...
                'geo:animate:CrsInGeoArgs');
            % Name-value names are case-insensitive to MATLAB, so the
            % refusal must be too, or "crs" would slip past it.
            tc.verifyError(@() geo.animate(s, f, GeoArgs = {'crs', "robinson"}), ...
                'geo:animate:CrsInGeoArgs');
            tc.verifyError(@() geo.animate(s, f, CRS = 42), ...
                'geo:animate:BadCrs');
            tc.verifyError(@() geo.animate(s, f, CRS = struct('Name', "x")), ...
                'geo:crs:NotACrs');
            tc.verifyFalse(isfile(f));
        end
    end

    methods (Test, TestTags = {'contract'})

        function theReportedLimitsAreWhatTheFramesWereDrawnUnder(tc)
            % PV-237. H.CLim was the POOLED range even when the caller's
            % Basemap struct set the limits the frames were actually
            % drawn under - measured [-5.97727 1.98901] reported against
            % [-6 2] drawn (R-070, C4), reproduced on the bridge before
            % the repair. The limits are read back off each frame's axes,
            % so this asserts against what was DRAWN and not against the
            % option that was passed, which is the whole distinction.
            s = tc.smallStack(2);
            setappdata(groot, 'e5clim', zeros(0, 2));
            tc.addTeardown(@() rmappdata(groot, 'e5clim'));
            rec = @(ax, ~) setappdata(groot, 'e5clim', ...
                [getappdata(groot, 'e5clim'); ax.CLim]);

            % BOTH branches of the insertion rule are exercised, because
            % a repair that merely echoed the option back would pass the
            % first and fail the second.
            asked = [-6 2];
            fa = tc.scratch("e5_climasked.gif");
            Ha = geo.animate(s, fa, Width = 4, Resolution = 50, ...
                GeoArgs = {'Basemap', struct('CLim', asked)}, ...
                FrameFcn = rec);
            tc.verifyEqual(getappdata(groot, 'e5clim'), [asked; asked]);
            tc.verifyEqual(Ha.CLim, asked);

            % Nothing stated: the pooled range IS what was drawn, and the
            % report has to agree there too.
            setappdata(groot, 'e5clim', zeros(0, 2));
            fb = tc.scratch("e5_climpooled.gif");
            Hb = geo.animate(s, fb, Width = 4, Resolution = 50, ...
                FrameFcn = rec);
            tc.verifyEqual(getappdata(groot, 'e5clim'), [Hb.CLim; Hb.CLim]);
            tc.verifyNotEqual(Hb.CLim, asked);
        end

        function aFilmHasOneColourMap(tc)
            % D-083. One frame's grid does not say that it is an anomaly.
            % Asked frame by frame it would be drawn in viridis between
            % two in vik, under one bar.
            s = tc.smallStack(3);
            s(2).FieldKind = "";
            setappdata(groot, 'e5cmap', {});
            tc.addTeardown(@() rmappdata(groot, 'e5cmap'));
            geo.animate(s, tc.scratch("e5_onecmap.gif"), Width = 4, ...
                Resolution = 50, FrameFcn = @(ax, ~) setappdata(groot, ...
                'e5cmap', [getappdata(groot, 'e5cmap'), {colormap(ax)}]));
            seen = getappdata(groot, 'e5cmap');
            tc.assertNumElements(seen, 3);
            for k = 1:3
                tc.verifyEqual(seen{k}, geo.colormaps("get", "vik", 256), ...
                    sprintf("frame %d", k));
            end
        end

        function aFrameDrawnUnderOtherLimitsIsRefused(tc)
            % H.CLim is ONE number for the whole video, so a frame drawn
            % under different limits cannot be described by it. Refused
            % rather than misreported - the shape SIZEDISAGREES already
            % uses in the same loop, for the same reason, and like that
            % one it fires after the container has opened, so the file is
            % NOT asserted absent here.
            s = tc.smallStack(3);
            f = tc.scratch("e5_climdis.gif");
            tc.verifyError(@() geo.animate(s, f, Width = 4, ...
                Resolution = 50, ...
                FrameFcn = @(ax, k) set(ax, 'CLim', [-1 1] * k)), ...
                'geo:animate:ClimDisagrees');
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function aNameAndItsCrsDrawTheSameFile(tc)
            % PV-235 widened CRS from a name to a name OR a struct. The
            % two spellings of one projection must be the same request:
            % the files they write are compared byte for byte, the
            % property reRenderingAFrameIsByteIdentical already holds
            % for one spelling.
            s = tc.smallStack(2);
            fa = tc.scratch("e5_name.gif");
            fb = tc.scratch("e5_struct.gif");
            geo.animate(s, fa, CRS = "robinson", Width = 4, Resolution = 50);
            geo.animate(s, fb, CRS = geo.crs("robinson"), Width = 4, ...
                Resolution = 50);
            tc.verifyEqual(fileread(char(fb)), fileread(char(fa)));
        end
    end

    % ==================================================================
    % PV-234: a frame that is a whole composition.
    methods (Test, TestTags = {'contract'})

        function aFrameCanBeAWholePanel(tc)
            % The row's first claim. The stack gains a ROW per tile that
            % is filled from it, the spec says what the frame is, and
            % the written file reads back to T frames of the panel's own
            % page in pixels (O18).
            tile = [230.4 129.6];
            f = tc.scratch("e5_film.gif");
            H = geo.animate([tc.polarRow(3, "north"); ...
                             tc.polarRow(3, "south")], f, ...
                Panel = tc.filmSpec(), PanelOptions = tc.filmOptions(tile), ...
                Resolution = 60);
            tc.verifyEqual(H.NumFrames, 3);
            info = imfinfo(char(f));
            tc.verifyEqual(numel(info), 3);
            tc.verifyEqual(double([info(1).Height, info(1).Width]), ...
                H.FrameSize, 'the file is the frame it reported');
            % THE PAGE IS THE PANEL'S. Rows and columns of TileSize, in
            % points, times the resolution over 72 - and WITHIN ONE
            % PIXEL, not exactly: measured 960 x 541 against an
            % arithmetic 960 x 540 at this very page, which is why the
            % report carries the raster's own size and not the product.
            want = fliplr(round([2 2] .* tile / 72 * 60));
            tc.verifyLessThanOrEqual(abs(H.FrameSize - want), 1, ...
                'the frame is the panel page at this resolution');
            % NOTHING WAS STATED ABOUT THE PAGE, and the report says so
            % rather than reporting a number nobody asked for (R5).
            tc.verifyTrue(isnan(H.Width));
        end

        function oneColourScaleCoversEveryFrameAndEveryTile(tc)
            % The row's central claim, and it is read off the AXES. The
            % pooled range is the whole stack's, both hemispheres and
            % every frame together - not any one frame's, which pooling
            % per frame would give and which moved the lower limit by
            % 8.44 of a 16-unit range when measured.
            north = tc.polarRow(3, "north");
            south = tc.polarRow(3, "south");
            f = tc.scratch("e5_scale.gif");
            setappdata(groot, 'e5clim', zeros(0, 2));
            tc.addTeardown(@() rmappdata(groot, 'e5clim'));
            H = geo.animate([north; south], f, Panel = tc.filmSpec(), ...
                PanelOptions = tc.filmOptions([160 120]), ...
                Resolution = 50, FrameFcn = @grab);
            seen = getappdata(groot, 'e5clim');
            tc.verifyEqual(size(seen, 1), 6, ...
                'two map tiles in each of three frames');
            tc.verifyEqual(unique(seen, 'rows'), H.CLim, ...
                'one scale, measured on every tile of every frame');
            % And it is the stack-wide symmetric range, because every
            % payload says FieldKind = "anomaly".
            zn = arrayfun(@(s) s.Z(:), north, 'UniformOutput', false);
            zs = arrayfun(@(s) s.Z(:), south, 'UniformOutput', false);
            pooled = vertcat(zn{:}, zs{:});
            tc.verifyEqual(H.CLim, geo.symmetricLimits(pooled), AbsTol = 0);

            function grab(axList, ~)
                setappdata(groot, 'e5clim', ...
                    [getappdata(groot, 'e5clim'); tc.mapClims(axList)]);
            end
        end

        function theCursorStandsAtTheFrameEpoch(tc)
            % PV-232 built a cursor that can be moved without redrawing
            % the series; this is the consumer the row promised. One
            % epoch per frame, and the drawn Value is that epoch EXACTLY
            % - a frame dated by arithmetic of its own would be a second
            % statement of when it is.
            epochs = datenum(2005, [6 7 8], 15);
            f = tc.scratch("e5_cursor.gif");
            setappdata(groot, 'e5cur', []);
            tc.addTeardown(@() rmappdata(groot, 'e5cur'));
            geo.animate([tc.polarRow(3, "north"); ...
                         tc.polarRow(3, "south")], f, ...
                Panel = tc.filmSpec(), ...
                PanelOptions = tc.filmOptions([160 120]), ...
                Resolution = 50, Epochs = epochs, FrameFcn = @grab);
            tc.verifyEqual(getappdata(groot, 'e5cur'), epochs, AbsTol = 0);

            function grab(axList, ~)
                setappdata(groot, 'e5cur', ...
                    [getappdata(groot, 'e5cur'), tc.cursorValues(axList)]);
            end
        end

        function thePanelRefusalsNameTheirCauses(tc)
            % Every refusal the panel film can raise, and each one named
            % by its own cause. They are raised BEFORE any figure
            % exists - geo.internal.filmPlan creates nothing - which the
            % figure point asserts separately.
            tile = [160 120];
            po = tc.filmOptions(tile);
            spec = tc.filmSpec();
            north = tc.polarRow(3, "north");
            south = tc.polarRow(3, "south");
            f = tc.scratch("e5_ref2.gif");
            tc.verifyError(@() geo.animate([north; south], f), ...
                'geo:animate:RowsNeedPanel');
            tc.verifyError(@() geo.animate(north, f, Panel = spec, ...
                PanelOptions = po), 'geo:animate:PanelRowsDisagree');
            emptied = spec;
            emptied(3).Data = [];
            tc.verifyError(@() geo.animate([north; south; north], f, ...
                Panel = emptied, PanelOptions = po), ...
                'geo:animate:AnimatedTileNotAMap');
            % QUOTED, not name=value: a cs-list expansion may not
            % follow a name=value argument in one call.
            for nv = {{'Width', 12}, {'Units', "points"}, ...
                      {'CRS', "mollweide"}, {'GeoArgs', {'Colorbar', true}}}
                tc.verifyError(@() geo.animate([north; south], f, ...
                    'Panel', spec, 'PanelOptions', po, nv{1}{:}), ...
                    'geo:animate:StatedTwiceWithPanel', ...
                    sprintf('%s belongs to the panel', nv{1}{1}));
            end
            for extra = {{'SharedCLim', [-1 1]}, {'Visible', "on"}, ...
                         {'Page', [0 0 0]}, {'Ink', [1 1 1]}, ...
                         {'Export', "x.pdf"}, {'Title', "twice"}}
                tc.verifyError(@() geo.animate([north; south], f, ...
                    'Panel', spec, 'PanelOptions', [po, extra{1}]), ...
                    'geo:animate:StatedTwiceWithPanel', ...
                    sprintf('%s is this function''s to state', ...
                            extra{1}{1}));
            end
            tc.verifyError(@() geo.animate([north; south], f, ...
                Panel = spec, PanelOptions = po, Epochs = {1, 2, 3}), ...
                'geo:animate:BadEpochs');
            tc.verifyError(@() geo.animate([north; south], f, ...
                Panel = spec, PanelOptions = po, Epochs = [1 2]), ...
                'geo:animate:EpochCount');
            tc.verifyError(@() geo.animate(north, f, Panel = spec(1), ...
                PanelOptions = {'Layout', [1 1]}, ...
                Epochs = datenum(2005, 1:3, 15)), ...
                'geo:animate:EpochsNeedSeries');
            stated = spec;
            stated(3).Options = [stated(3).Options, {'Cursor'}, {0}];
            tc.verifyError(@() geo.animate([north; south], f, ...
                Panel = stated, PanelOptions = po, ...
                Epochs = datenum(2005, 1:3, 15)), ...
                'geo:animate:CursorStatedTwice');
            out = south;
            out(2).Name = "out-of-step";
            tc.verifyError(@() geo.animate([north; out], f, ...
                Panel = spec, PanelOptions = po), ...
                'geo:animate:LabelDisagrees');
            regridded = south;
            regridded(2).Z = zeros(4, 4);
            regridded(2).lat = (-80:4:-68).';
            regridded(2).lon = -180:90:90;
            tc.verifyError(@() geo.animate([north; regridded], f, ...
                Panel = spec, PanelOptions = po), ...
                'geo:animate:SizeDisagrees');
            tc.verifyFalse(isfile(f), ...
                'not one of those refusals wrote a file');
        end
    end

    methods (Test, TestTags = {'precision'})

        function reRenderingAPanelFrameIsByteIdentical(tc)
            % D-036's criterion, carried from one map to a composition.
            % A panel adds a layout, a shared bar and a tile-height
            % correction, each of which settles over a drawnow - so the
            % claim is not inherited from the single-map case, it is
            % measured again here. Measured on the bridge, 0 of 4000500
            % pixels differ between two builds of one spec.
            rows = [tc.polarRow(2, "north"); tc.polarRow(2, "south")];
            fa = tc.scratch("e5_pa.gif");
            fb = tc.scratch("e5_pb.gif");
            for f = [fa fb]
                geo.animate(rows, f, Panel = tc.filmSpec(), ...
                    PanelOptions = tc.filmOptions([160 120]), ...
                    Resolution = 50);
            end
            tc.verifyEqual(fileread(char(fb)), fileread(char(fa)));
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function theStackWideScaleIsWhatEveryPanelFrameIsDrawnUnder(tc)
            % Two related calls: the whole stack, and its last column
            % alone. The pooled film is drawn under limits that the
            % one-column film is NOT - which is the point of pooling,
            % and the only way to show that the scale came from the
            % stack rather than from the frame.
            north = tc.polarRow(3, "north");
            south = tc.polarRow(3, "south");
            spec = tc.filmSpec();
            po = tc.filmOptions([160 120]);
            whole = geo.animate([north; south], tc.scratch("e5_m1.gif"), ...
                Panel = spec, PanelOptions = po, Resolution = 50);
            one = geo.animate([north(1); south(1)], ...
                tc.scratch("e5_m2.gif"), Panel = spec, ...
                PanelOptions = po, Resolution = 50);
            tc.verifyNotEqual(one.CLim, whole.CLim, ...
                'the weakest frame alone has a narrower scale');
            tc.verifyGreaterThan(whole.CLim(2), one.CLim(2));
        end
    end

    methods (Test, TestTags = {'robustness'})

        function aPanelFilmRefusedMidFrameLeavesNothing(tc)
            % A refusal the plan CANNOT see: a tile whose own Basemap
            % fixes its colour limits is drawn on its own scale, which
            % only the drawn axes can report (PV-237's reading). It is
            % caught inside frame 1 - the figure exists at that moment -
            % and must take the figure and the file with it.
            %
            % WHICH refusal depends on the bar, and both are right. With
            % Colorbar = "shared" the PANEL refuses first, where the
            % disagreement is visible: one bar cannot label two scales.
            % Without a shared bar nothing in the panel minds, and
            % animate's own read-back of every tile's limits is what
            % catches it. The expectation here was geo:animate:
            % ClimDisagrees alone and the run said otherwise, which is
            % the measurement correcting the test rather than the code.
            rows = [tc.polarRow(2, "north"); tc.polarRow(2, "south")];
            spec = tc.filmSpec();
            spec(2).Options = {'Basemap', struct('CLim', [-99 99])};
            po = tc.filmOptions([160 120]);
            each = [po(1:4), {'Colorbar', "each"}];
            before = numel(findall(groot, 'Type', 'figure'));
            f = tc.scratch("e5_mid.gif");
            tc.verifyError(@() geo.animate(rows, f, Panel = spec, ...
                PanelOptions = po, Resolution = 50), ...
                'geo:panel:SharedBarNeedsOneScale', ...
                'one bar cannot honestly label two scales');
            g = tc.scratch("e5_mid2.gif");
            tc.verifyError(@() geo.animate(rows, g, Panel = spec, ...
                PanelOptions = each, Resolution = 50), ...
                'geo:animate:ClimDisagrees', ...
                'and with no shared bar the film reads the tiles itself');
            tc.verifyEqual(numel(findall(groot, 'Type', 'figure')), ...
                before, 'the frames that refused closed their figures');
            tc.verifyFalse(isfile(f) || isfile(g), ...
                'frame 1 refused before the container opened');
        end
    end

    methods (Test, TestTags = {'speed'})

        function aPanelFrameCostsLittleMoreThanOneMapFrame(tc)
            % THE EXEMPTION THAT BECAME FALSE. geo.animate was exempt
            % from speed because "an animate ratio would measure the
            % renderer twice" - true while a frame was one map, and no
            % longer true now that a frame is a composition: both sides
            % of this ratio are the same renderer on the same page, and
            % what differs between them is exactly what PV-234 added.
            % OB-5 says an exemption that has become false is a finding.
            %
            % Measured on the bridge, 5 paired repeats: median 1.211,
            % band 1.085 .. 1.248. The budget is placed at 1.8, between
            % that band and the 2.4 a frame built TWICE measures - not
            % at three times the expectation, which would admit the
            % double build it exists to catch.
            rows = [tc.polarRow(1, "north"); tc.polarRow(1, "south")];
            one = tc.polarRow(1, "north");
            spec = tc.filmSpec();
            po = tc.filmOptions([160 120]);
            fp = tc.scratch("e5_sp.gif");
            fm = tc.scratch("e5_sm.gif");
            tc.assertRatioBudget(@panelFrame, @mapFrame, 1.8, 1.21, ...
                "a 3-tile panel frame vs one map frame, same page, N = 1", ...
                Weak = true, Repeats = 6);

            function panelFrame()
                geo.animate(rows, fp, Panel = spec, PanelOptions = po, ...
                    Resolution = 50);
            end
            function mapFrame()
                geo.animate(one, fm, Width = 320, Height = 240, ...
                    Units = "points", Resolution = 50);
            end
        end
    end

    methods (Static, Access = private)

        function h = hemisphereOf(ax)
            %HEMISPHEREOF  The hemisphere a frame's basemap was drawn in.
            b = geo.internal.layout("data", ax, "basemap");
            h = string(b.Crs.Hemisphere);
        end
    end

end
