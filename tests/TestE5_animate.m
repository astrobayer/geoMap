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

        function p = scratch(tc, name)
            p = string(fullfile(tempdir, name));
            tc.addTeardown(@() delete(p + "*"));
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
            s = sprintf("%d of %d px differ, rows %d..%d, cols %d..%d", ...
                n, numel(d), min(r), max(r), min(c), max(c));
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
            labRect = "none";
            if ~isempty(g) && ~isempty(g.Labels)
                L = geo.internal.textRects(reshape(g.Labels, 1, []));
                labRect = sprintf("%d labels, x %.3f..%.3f, y %.3f..%.3f", size(L, 1), ...
                    min(L(:, 1)), max(L(:, 1) + L(:, 3)), min(L(:, 2)), max(L(:, 2) + L(:, 4)));
            end
            barLab = "none";
            if ~isempty(cb) && ~isempty(cb.Labels)
                Lb = geo.internal.textRects(reshape(cb.Labels, 1, []));
                barLab = sprintf("%d numbers, x %.3f..%.3f, y %.3f..%.3f", size(Lb, 1), ...
                    min(Lb(:, 1)), max(Lb(:, 1) + Lb(:, 3)), min(Lb(:, 2)), max(Lb(:, 2) + Lb(:, 4)));
            end
            s = sprintf("fig %s px, axes %s pt, basis %.4f, label %.4f, bar %.4f, bar rect %s, labels %s, bar numbers %s", ...
                mat2str(fp(3:4), 5), mat2str(r, 5), basis, fs, bs, barRect, labRect, barLab);
        end
    end

    methods (Test, TestTags = {'contract'})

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

end
