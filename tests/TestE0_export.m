classdef TestE0_export < GeoMapTestCase
%TESTE0_EXPORT  Stage E.0: the export tail, and the size it promises.
%
%   DESCRIPTION
%     One assertion carries this file: a figure asked for at 17.0 cm
%     arrives as a file 17.0 cm wide, measured on the file the operating
%     system wrote and not on the figure that produced it.
%
%     That is worth a test class because v1 could not do it. Its export
%     was one line - EXPORTGRAPHICS with a DPI - over a figure sized in
%     SCREEN PIXELS, so the centimetres delivered were a function of the
%     machine's ScreenPixelsPerInch and of how much margin the axes left
%     after cropping. There was no way to ask v1 for 17.0 cm at all, and
%     17.0 cm is what a journal asks for.
%
%   ACCURACY
%     PDF page width within 0.05 cm of the request, read from the
%     MediaBox. Raster pixel count within 1 px of width/2.54*dpi. Both
%     read back out of the produced file. A vector export of a map
%     carrying 17 circle markers holds at least one CIRCLE element per
%     marker, and the same map without the overlay holds none - 289
%     against 0, measured on the bridge. The bound is one per point and
%     not 289, because a count is a platform fact.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestE0");
%
%   LIMITATIONS
%     The MediaBox is read as text, which MATLAB's own PDF writer
%     produces and which is not true of PDFs in general. Nothing here
%     asserts that the page CONTENT is correct, only its size - and for
%     the marker points, only that the markers are IN the file, never
%     that they are in the right place on it, which is Stage D's claim.
%
%   See also GEO.EXPORT, GEO.INTERNAL.WRITEFIGUREFILE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.export" "geo.internal.writeFigureFile" ...
                            "geo.internal.hasParallelPool"]
    end

    methods (TestClassSetup)

        function rasteriseOnceBeforeAnythingIsMeasured(tc)
            %RASTERISEONCEBEFOREANYTHINGISMEASURED  PV-114's resolution.
            %   ONE discarded export before any test in this class runs.
            %
            %   The evidence it rests on, in order. PV-104 found that a
            %   figure's first export differs from its second by 31.29%
            %   of pixels on software OpenGL, so a per-FIGURE warm-up was
            %   added. That was not enough: the assertion still failed
            %   intermittently, and when it failed the magnitude was
            %   EXACTLY reproducible - 42 176 of 134 805 pixels, every
            %   time, on both CI triggers. A noisy rasteriser does not
            %   repeat a number, so the difference was deterministic and
            %   only its occurrence varied.
            %
            %   Sampling FOUR independent figures at three exports each
            %   then came back completely clean in a single run. That
            %   rules out "every figure's second render differs": if it
            %   were per figure, four chances would have caught it.
            %
            %   What fits all of it is that the cold render is the
            %   PROCESS's first rasterisation - the software GL context
            %   is built lazily on first use - and whether it lands
            %   inside a measured comparison depends only on which suite
            %   happens to rasterise first. That is scheduling, not
            %   geoMap, and it is absorbed here rather than tolerated in
            %   an assertion.
            %
            %   HONEST RESIDUAL: this is the hypothesis that survives the
            %   evidence, not one that has been isolated directly - the
            %   effect has never been reproduced on Windows, so it cannot
            %   be stepped through. If the assertion fails again, the
            %   hypothesis is wrong and the four-figure diagnostic below
            %   will say how.
            f = figure('Visible', 'off', 'Color', 'w');
            c = onCleanup(@() close(f));
            ax = axes('Parent', f);
            surface(ax, peaks(10), 'EdgeColor', 'none');
            d = string(tempname());
            mkdir(d);
            tc.addTeardown(@() rmdir(d, 's'));
            geo.export(f, fullfile(d, "classwarm.png"), Width = 4, ...
                Resolution = 100);
        end
    end

    methods (TestMethodSetup)

        function noGpuIsAMachineFactNotADefect(tc)
            %NOGPUISAMACHINEFACTNOTADEFECT  One suppression, with a reason.
            %   MATLAB:graphics:HardwareUnavailable is a statement about
            %   the HOST - no hardware OpenGL, the software rasteriser
            %   will be used - and not about anything geoMap does. Every
            %   test in this class rasterises, so any of them can raise
            %   it, and which one does depends on execution order; it is
            %   set up per method rather than guessed at.
            %
            %   It is also the exact condition behind PV-104: the
            %   first-render difference is a property of that software
            %   rasteriser. So it is suppressed with its cause named,
            %   which is the opposite of hiding it.
            tc.suppressWarning('MATLAB:graphics:HardwareUnavailable');
        end
    end

    methods (Access = private)

        function f = exportFigure(tc, colour)
            %EXPORTFIGURE  A figure with something on it, closed on teardown.
            if nargin < 2, colour = [1 1 1]; end
            f = tc.figureFor();
            f.Color = colour;
            ax = axes('Parent', f);
            surface(ax, peaks(20), 'EdgeColor', 'none');
            axis(ax, 'off');
        end

        function [H, texts] = colouredMap(tc)
            %COLOUREDMAP  A full map in grey, every text in its own colour.
            [LON, LAT] = meshgrid(-180:5:180, -90:5:90);
            G = geo.grid(-180:5:180, -90:5:90, 20 * sind(LAT) .* cosd(LON));
            H = tc.keep(geo.map(G, geo.crs("robinson"), Title = "Mass trend", ...
                Basemap = struct('Colormap', gray(64), 'Hillshade', "off"), ...
                Graticule = struct('StepLon', 60, 'StepLat', 30), ...
                Colorbar = struct('Label', "EWH (cm)")));
            texts = [H.Graticule.Labels, H.Colorbar.Labels, H.Title.Text];
            for k = 1:numel(texts)
                % Full red and no green: no grey and no black is near it.
                texts(k).Color = [255, 0, 5 * k] / 255;
            end
        end

        function [box, page] = inkBoxes(~, file, texts)
            %INKBOXES  Each text's glyphs in the raster, [x0 y0 x1 y1] in px.
            %   NaN where a text has no pixel of its colour: it is hidden.
            %   Only the core of a stroke has the exact colour, so a box is
            %   up to one antialiased pixel narrower than the glyphs.
            img = imread(file);
            page = [size(img, 2), size(img, 1)];
            box = nan(numel(texts), 4);
            for k = 1:numel(texts)
                hit = img(:, :, 1) == 255 & img(:, :, 2) == 0 & ...
                    img(:, :, 3) == 5 * k;
                [r, c] = find(hit);
                if ~isempty(r)
                    box(k, :) = [min(c), min(r), max(c), max(r)];
                end
            end
        end

        function logBoxes(tc, name, box, page, texts)
            %LOGBOXES  Where the ink is, beside what it says, into the log.
            line = strings(1, numel(texts));
            for k = 1:numel(texts)
                line(k) = sprintf("  %-12s %s [%s]", string(texts(k).String), ...
                    string(texts(k).Visible), num2str(box(k, :)));
            end
            tc.log(1, sprintf("ink boxes, %s, page %d x %d px\n%s", name, page, ...
                strjoin(line, newline)));
        end

        function [worst, pair] = worstOverlap(~, box, texts)
            %WORSTOVERLAP  The deepest overlap of two texts, and which two.
            worst = 0;
            pair = "none";
            % Only what is there: MIN passes over the NaN of a hidden text,
            % and the first version found it to overlap everything.
            seen = reshape(find(~isnan(box(:, 1))), 1, []);
            for i = seen
                for j = seen(seen > i)
                    o = min(min(box([i j], 3:4)) - max(box([i j], 1:2)));
                    if o > worst
                        worst = o;
                        pair = string(texts(i).String) + " / " + string(texts(j).String);
                    end
                end
            end
        end

        function s = captionShift(~, box, texts)
            %CAPTIONSHIFT  Bar caption against title: horizontal centres, px.
            name = arrayfun(@(t) string(t.String), texts);
            x = (box(:, 1) + box(:, 3)) / 2;
            s = abs(x(name == "EWH (cm)") - x(name == "Mass trend"));
        end

        function s = imageDiff(~, fileA, fileB)
            %IMAGEDIFF  How two produced images differ, in one string.
            %   An "is not equal" diagnostic tells you nothing about
            %   WHICH failure you have. A size difference is a layout
            %   problem; a handful of channels off by one is renderer
            %   noise; a large count is a real drift. They need different
            %   answers, so the diagnostic names which one it is.
            a = imread(fileA);
            b = imread(fileB);
            da = dir(fileA);
            db = dir(fileB);
            if ~isequal(size(a), size(b))
                s = sprintf('DIMENSIONS differ: %s vs %s (%d vs %d bytes)', ...
                    mat2str(size(a)), mat2str(size(b)), da.bytes, db.bytes);
                return
            end
            d = double(a) - double(b);
            s = sprintf(['same %s; %d of %d pixels differ (%.4f%%), ' ...
                'max channel delta %g, mean |delta| %.4g; %d vs %d bytes'], ...
                mat2str(size(a)), nnz(any(d ~= 0, 3)), ...
                size(a, 1) * size(a, 2), ...
                100 * nnz(any(d ~= 0, 3)) / (size(a, 1) * size(a, 2)), ...
                max(abs(d(:))), mean(abs(d(:))), da.bytes, db.bytes);
        end

        function file = realise(~, figH, folder)
            %REALISE  One discarded export, so the figure is settled.
            %   See the metamorphic block for why this is part of the
            %   test rather than a tolerance. Returns the path it wrote,
            %   so PV-114 can ask whether it rendered at all.
            file = fullfile(folder, "warm.png");
            geo.export(figH, file, Width = 8, Resolution = 150);
        end

        function w = pageWidthCm(tc, file)
            %PAGEWIDTHCM  The page box of the file, in centimetres.
            txt = fileread(file);
            m = regexp(txt, '/MediaBox\s*\[([^\]]*)\]', 'tokens', 'once');
            tc.assertNotEmpty(m, ...
                'No MediaBox in the produced PDF; the size claim is unreadable.');
            box = str2double(strsplit(strtrim(m{1})));
            w = (box(3) - box(1)) / 72 * 2.54;
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function twoMapsExportedAtOneScaleShareOneScale(tc)
            % PV-181, the case the row was filed for: two regional maps
            % of different extent, exported at one stated scale, so their
            % anomalies are visually comparable. A scale is a property of
            % the PRINT: the page width is chosen so the map's plotted
            % extent in metres spans its extent over N on the page, read
            % from the figure as it is at export. Asserted as metres per
            % centimetre of map on the page, equal across the two to 1e-9
            % and equal to N/100 - the definition, not a number that
            % happens to come out.
            N = 50e6;
            ext = {[-30 30; 30 70], [-120 -60; 10 50]};
            mPerCm = zeros(1, 2);
            for k = 1:2
                f = tc.figureFor([600 420]);
                ax = axes('Parent', f);
                G = geo.grid(ext{k}(1,1):1:ext{k}(1,2), ...
                    (ext{k}(2,1):1:ext{k}(2,2)).', ...
                    zeros(diff(ext{k}(2,:)) + 1, diff(ext{k}(1,:)) + 1));
                geo.basemap(G, geo.crs("equirectangular"), Parent = ax);
                base = geo.internal.layout("data", ax, "basemap");
                out = fullfile(tc.scratchDir(), sprintf("scale%d.png", k));
                H = geo.export(f, out, Scale = "1:" + N, Resolution = 72);
                pb = geo.internal.plottedBox(ax);
                px = getpixelposition(f);
                frac = pb(3) / (px(3) * 72 / get(groot, 'ScreenPixelsPerInch'));
                metres = diff(xlim(ax)) * base.Crs.Radius * 1000;
                mPerCm(k) = metres / (H.Width * frac);
                tc.verifyEqual(H.Scale, N);
            end
            tc.verifyEqual(mPerCm(1), mPerCm(2), 'RelTol', 1e-9, ...
                "the two maps do not share one scale");
            tc.verifyEqual(mPerCm(1), N / 100, 'RelTol', 1e-9, ...
                "the scale on the page is not the one asked for");
        end

        function mapWidthPutsTheMapAtThatWidthOnThePage(tc)
            % GMT's upper-case form: -JM12c is a map twelve centimetres
            % wide, whatever the page around it. Asserted twice: through
            % the report and the plotted fraction, and through the FILE -
            % the written page's pixel width at the stated resolution,
            % which is what a reader measures.
            ax = tc.mapAxes();
            f = ancestor(ax, 'figure');
            out = fullfile(tc.scratchDir(), "mapwidth.png");
            H = geo.export(f, out, MapWidth = 12, Resolution = 100);
            pb = geo.internal.plottedBox(ax);
            px = getpixelposition(f);
            frac = pb(3) / (px(3) * 72 / get(groot, 'ScreenPixelsPerInch'));
            tc.verifyEqual(H.Width * frac, 12, 'RelTol', 1e-9);
            info = imfinfo(out);
            tc.verifyAndRecord(abs(info.Width - H.Width / 2.54 * 100), 1, ...
                "page width in the file against the report", "px");
            tc.verifyTrue(isfinite(H.Scale) && H.Scale > 0, ...
                "the achieved scale is reported for a MapWidth export");
        end

        function noTextTouchesAnotherOnTheExportedPage(tc)
            % PV-277, and the claim the layout exists for, measured where it
            % counts: in the file. Every text gets a colour of its own on a
            % map without colour; the pixels of that colour in the raster are
            % its glyphs, so no conversion of ours takes part. At one column
            % and at two, no two texts may share a rectangle, none may touch
            % the edge of the page, and the bar stands under the map.
            %
            % THE SAME PAGE WITHOUT THE NEW LAYOUT is written as well and
            % logged, not asserted: what PRINT does to a layout in points
            % depends on whether it delivers a resize event.
            [H, texts] = tc.colouredMap();
            d = tc.scratchDir();
            for width = [8.5 17]
                out = fullfile(d, sprintf("w%g.png", width));
                E = geo.export(H.Figure, out, Width = width, Resolution = 300);
                tc.assertTrue(E.AtPageSize, 'the figure did not take the size');
                [box, page] = tc.inkBoxes(out, texts);
                tc.logBoxes(sprintf("%g cm", width), box, page, texts);
                [worst, pair] = tc.worstOverlap(box, texts);
                tc.verifyAndRecord(worst, 0, sprintf( ...
                    "%g cm: overlap of two texts in the file [%s]", width, pair), "px");
                seen = ~isnan(box(:, 1));
                tc.verifyGreaterThan(nnz(seen), 6, 'most of the text is gone');
                % The map is what the page is for. The text reaches from the
                % parallels' labels to the last number of the bar, 0.68 of
                % the page for a map as wide as its axes; it was 0.37 where
                % the map had been shrunk to 3 cm (A8, 27-Dec-2026).
                span = (max(box(:, 3)) - min(box(:, 1))) / page(1);
                tc.verifyAndRecord(1 - span, 0.4, sprintf( ...
                    "%g cm: share of the page's width without map or text", width), "");
                inside = min([box(seen, 1:2) - 1; page - box(seen, 3:4)], [], 'all');
                tc.verifyGreaterThan(inside, 0, 'a text touches the page''s edge');
                % 2 px, 0.17 mm: the caption's ink is not symmetric about
                % its own centre by up to a side bearing.
                tc.verifyAndRecord(tc.captionShift(box, texts), 2, sprintf( ...
                    "%g cm: bar caption against the title, both centred", width), "px");
            end
            opts = struct('Width', 8.5, 'Height', [], 'Units', "centimeters", ...
                'BackgroundColor', []);
            geo.internal.figurePage(H.Figure, opts);
            out = fullfile(d, "asbefore.png");
            count = line('Parent', H.Axes, 'Visible', 'off', 'UserData', 0);
            geo.internal.layout("register", H.Axes, "probe", ...
                @(~) set(count, 'UserData', count.UserData + 1));
            geo.internal.writeFigureFile(H.Figure, out, Resolution = 300);
            tc.log(1, sprintf("layout updates while print ran: %d", count.UserData));
            [box, page] = tc.inkBoxes(out, texts);
            tc.logBoxes("8.5 cm, not laid out", box, page, texts);
        end

        function theLayoutIsBackAsItWasAfterAnExport(tc)
            % An export lays the figure out for the page and must put it
            % back: the same objects, where they were, all of them shown.
            % 1e-6 pt and data units: the way there and back is arithmetic
            % on the window's rectangle, which is restored exactly.
            [H, texts] = tc.colouredMap();
            place = @() [vertcat(texts.Position); xlim(H.Axes), 0; ...
                ylim(H.Axes), 0; H.Axes.Position(1:3); H.Colorbar.Axes.Position(1:3)];
            geo.internal.layout("update", H.Figure);
            shown = string({texts.Visible});
            before = place();
            E = geo.export(H.Figure, fullfile(tc.scratchDir(), "a.png"), ...
                Width = 8.5, Resolution = 100);
            tc.verifyTrue(E.AtPageSize);
            tc.assertTrue(all(isgraphics(texts)), 'the caller''s handles went stale');
            tc.assertTrue(all(isgraphics(H.Frame.Patches)));
            tc.verifyEqual(place(), before, AbsTol = 1e-6);
            tc.verifyEqual(string({texts.Visible}), shown);
        end

        function whatIsNotLaidOutForThePageSaysSo(tc)
            % A cropped file and a .gif take the window's size, and a figure
            % without geoMap elements has nothing to lay out.
            H = tc.colouredMap();
            d = tc.scratchDir();
            E = geo.export(H.Figure, fullfile(d, "a.gif"), Resolution = 72);
            tc.verifyFalse(E.AtPageSize);
            E = geo.export(H.Figure, fullfile(d, "a.png"), Crop = true, Resolution = 72);
            tc.verifyFalse(E.AtPageSize);
            E = geo.export(tc.exportFigure(), fullfile(d, "b.png"), Resolution = 72);
            tc.verifyFalse(E.AtPageSize);
        end

        function theThreeSizingsAreOneAtATime(tc)
            % Width, Scale and MapWidth each fix the page. Two of them is
            % two statements of one fact, refused rather than resolved by
            % picking (PV-185b's rule); a scale that is not 1:N is
            % refused as such; a figure with no map cannot be scaled.
            ax = tc.mapAxes();
            f = ancestor(ax, 'figure');
            out = fullfile(tc.scratchDir(), "x.png");
            tc.verifyError(@() geo.export(f, out, Width = 10, Scale = 1e7), ...
                'geo:export:SizeOverspecified');
            tc.verifyError(@() geo.export(f, out, Scale = "wide"), ...
                'geo:export:BadScale');
            g = tc.figureFor();
            axes('Parent', g);
            tc.verifyError(@() geo.export(g, out, Scale = 1e7), ...
                'geo:export:ScaleNeedsOneMap');
        end

        function everyFileNeedsItsOwnPath(tc)
            f = tc.exportFigure();
            tc.verifyError(@() geo.export(f, ["a.png" "b.png"]), ...
                'geo:export:CountMismatch');
        end

        function figuresOrBuildersAndNothingElse(tc)
            tc.verifyError(@() geo.export(struct('a', 1), "a.png"), ...
                'geo:export:BadFigures');
            tc.verifyError(@() geo.export({1, 2}, ["a.png" "b.png"]), ...
                'geo:export:BadFigures');
        end

        function aClosedFigureIsNotAFigure(tc)
            % A handle to a deleted figure still reports class
            % matlab.ui.Figure, so the check is ISGRAPHICS and not CLASS.
            f = figure('Visible', 'off');
            close(f);
            tc.verifyError(@() geo.export(f, "a.png"), ...
                'geo:export:InvalidFigure');
        end

        function alwaysWithLiveHandlesSaysWhyNot(tc)
            % The design point. A figure lives in one MATLAB's graphics
            % system, so the parallel form takes builders, and asking for
            % it with handles is an error rather than a silent failure on
            % a worker.
            f = tc.exportFigure();
            g = tc.exportFigure();
            tc.verifyError(@() geo.export([f g], ["a.png" "b.png"], ...
                UseParallel = "always"), 'geo:export:HandlesCannotCross');
        end

        function theParallelProbeAnswersInsteadOfThrowing(tc)
            % PV-123. The old guard asked the FILE SYSTEM whether the
            % toolbox was there - exist('parfeval','file') > 0 - and on
            % CI, which has no Parallel Computing Toolbox, that was
            % TRUE. The short circuit never fired, gcp was called, and
            % the run died with "Undefined function 'gcp'" instead of
            % geo:export:NoParallel. A guard written to produce a
            % helpful error produced an unhelpful one on the exact
            % configuration it existed for.
            %
            % The probe must therefore answer on every machine, with or
            % without the toolbox, and never raise. That is asserted
            % here rather than assumed, because the machine this runs on
            % is the one where it already worked.
            [tf, why] = geo.internal.hasParallelPool();
            tc.verifyClass(tf, 'logical');
            tc.verifyClass(why, 'string');
            tc.verifyEqual(strlength(why) == 0, tf, ...
                'a reason when false, none when true');
            [tf2, why2] = geo.internal.hasParallelPool(true);
            tc.verifyClass(tf2, 'logical');
            tc.verifyTrue(tf2 || strlength(why2) > 0);
            tc.verifyFalse(tf2 && ~tf, ...
                'a running pool implies an available toolbox');
        end

        function aBuilderMustReturnItsFigure(tc)
            d = tc.scratchDir();
            tc.verifyError(@() geo.export({@() 42}, fullfile(d, "a.png")), ...
                'geo:export:BuilderReturnedNothing');
        end

        function theRouteThatWroteEachFileIsReported(tc)
            % An export that silently changed instrument has silently
            % changed size, so the instrument is part of the result.
            d = tc.scratchDir();
            f = tc.exportFigure();
            H = geo.export(f, fullfile(d, "a.pdf"), Width = 8);
            tc.verifyEqual(H.Method, "print");
            H = geo.export(f, fullfile(d, "a.png"), Width = 8);
            tc.verifyEqual(H.Method, "print");
        end

        function gifHasNoPrintDriverSoItGoesTheOtherWay(tc)
            % Measured: print(-dgif) raises MATLAB:print:InvalidDeviceOption.
            % The route is chosen from the format, not from a failure.
            d = tc.scratchDir();
            H = geo.export(tc.exportFigure(), fullfile(d, "a.gif"), Width = 6);
            tc.verifyEqual(H.Method, "exportgraphics");
            tc.verifyTrue(isfile(fullfile(d, "a.gif")));
        end

        function cropIsADifferentInstrumentAndSaysSo(tc)
            d = tc.scratchDir();
            H = geo.export(tc.exportFigure(), fullfile(d, "c.png"), ...
                Width = 8, Crop = true);
            tc.verifyEqual(H.Method, "exportgraphics");
            tc.verifyTrue(H.Cropped, ...
                'A cropped file is not the requested size, and must say so.');
        end

        function heightFollowsTheFigureWhenItIsNotGiven(tc)
            d = tc.scratchDir();
            f = tc.exportFigure();
            f.Units = 'centimeters';
            f.Position(3:4) = [20 10];
            H = geo.export(f, fullfile(d, "a.png"), Width = 8);
            tc.verifyEqual(H.Height, 4, 'aspect ratio carried over', ...
                RelTol = 1e-12);
        end

        function neverIsNeverEvenWhenItCould(tc)
            % Builders, more than one, toolbox present - and still serial,
            % because "never" is an instruction and not a preference.
            d = tc.scratchDir();
            H = geo.export({@() figure('Visible', 'off'), ...
                            @() figure('Visible', 'off')}, ...
                fullfile(d, ["a.png" "b.png"]), Width = 5, ...
                UseParallel = "never");
            tc.verifyFalse(H.Parallel);
        end

        function theResultCarriesWhatWasAsked(tc)
            d = tc.scratchDir();
            H = geo.export(tc.exportFigure(), fullfile(d, "a.png"), ...
                Width = 9, Height = 6, Units = "centimeters", ...
                Resolution = 150);
            tc.verifyEqual(sort(string(fieldnames(H)))', sort(["Files" ...
                "Method" "Width" "Scale" "Height" "Units" "Resolution" "Cropped" ...
                "Parallel" "NumWritten" "AtPageSize"]));
            tc.verifyEqual(H.Width, 9);
            tc.verifyEqual(H.Height, 6);
            tc.verifyEqual(H.Resolution, 150);
            tc.verifyEqual(H.NumWritten, 1);
        end

        function aVectorFileCarriesTheMarkersItWasGiven(tc)
            % PV-239's coverage gap, and it was a real one: every export
            % in this class ran over a SURFACE, so the one combination
            % the crash implicated - PRINT -VECTOR over
            % GEO.OVERLAYPOINTS, which draws the only circle markers in
            % the toolbox - was never run here at all.
            %
            % It asserts that the markers reach the FILE, not that the
            % call returns - and it asserts it on the file's CONTENT,
            % because the first form of this point compared byte counts
            % and its own fixture refuted it. Over a bare graticule the
            % marker-bearing PDF was 1.91 times the marker-free one; over
            % THIS class's map, where the surface dominates the file, the
            % same comparison reads 1.0955, and a proxy whose margin
            % depends on what else is on the page is not a claim about
            % markers. MATLAB's PDF writer Flate-compresses its content
            % stream, but its SVG writer emits one CIRCLE element per
            % marker, so the SVG is where they can be counted: 289
            % elements here against ZERO for the same map without the
            % overlay. The bound is one per point and not 289 - a count
            % is a platform fact - and the marker-free file is counted
            % too, because 289 is evidence of the overlay only if the
            % same map without it carries none.
            %
            % The PDF page is read back as well, so the PDF route is
            % exercised over the markers and not only the SVG one: a
            % route that wrote the markers and mangled the page would
            % otherwise pass here, and the page is the claim this class
            % exists for.
            d = tc.scratchDir();
            lon = -160:20:160;
            P = geo.points(lon, 20 * cosd(lon / 3), Obs = sind(lon));

            axWith = tc.mapAxes();
            geo.overlayPoints(axWith, P);
            figWith = ancestor(axWith, 'figure');
            withSvg = fullfile(d, "markers.svg");
            withPdf = fullfile(d, "markers.pdf");
            geo.export(figWith, withSvg, Width = 12);
            geo.export(figWith, withPdf, Width = 12);

            axNone = tc.mapAxes();
            noneSvg = fullfile(d, "plain.svg");
            geo.export(ancestor(axNone, 'figure'), noneSvg, Width = 12);

            tc.verifyAndRecord(count(fileread(withSvg), "<circle"), ...
                numel(lon), "circle elements in a vector export of " + ...
                numel(lon) + " circle markers", "elements", ">=");
            tc.verifyEqual(count(fileread(noneSvg), "<circle"), 0, ...
                "the same map without the overlay already carries " + ...
                "circles, so the count above is not evidence of markers");
            tc.verifyAndRecord(abs(tc.pageWidthCm(withPdf) - 12), 0.05, ...
                "page width of a marker-bearing vector export " + ...
                "vs the requested 12.0 cm", "cm");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function aSeventeenCentimetrePageIsSeventeenCentimetres(tc)
            % The claim this class exists for, read off the file the
            % operating system wrote. The oracle is the PDF itself.
            d = tc.scratchDir();
            file = fullfile(d, "j.pdf");
            geo.export(tc.exportFigure(), file, Width = 17, Height = 12);
            tc.verifyAndRecord(abs(tc.pageWidthCm(file) - 17), 0.05, ...
                "PDF page width vs the requested 17.0 cm", "cm");
        end

        function aRasterHasTheRequestedPixelCount(tc)
            % width/2.54*dpi, to within the one pixel PRINT rounds up by.
            d = tc.scratchDir();
            file = fullfile(d, "j.png");
            geo.export(tc.exportFigure(), file, Width = 17, Height = 12, ...
                Resolution = 300);
            info = imfinfo(file);
            tc.verifyAndRecord(abs(info.Width - 17 / 2.54 * 300), 1, ...
                "PNG pixel width vs 17.0 cm at 300 dpi", "px");
        end

        function exportgraphicsAloneGetsAnotherSizeEntirely(tc)
            % v1's whole export path, on the same figure, for comparison.
            % EXPORTGRAPHICS ignores PaperPosition and crops to content,
            % so what it writes is the on-screen layout minus its margins
            % - which is not what anybody asked for.
            %
            % This asserts a property of MATLAB rather than of geoMap. If
            % MathWorks ever makes EXPORTGRAPHICS honour a page size this
            % test fails, and that failure is the correct signal: the
            % reason for the PRINT route would have gone away.
            d = tc.scratchDir();
            f = tc.exportFigure();
            f.Units = 'centimeters';
            f.Position(3:4) = [17 12];
            ours = fullfile(d, "ours.png");
            theirs = fullfile(d, "theirs.png");
            geo.export(f, ours, Width = 17, Height = 12, Resolution = 300);
            exportgraphics(f, theirs, 'Resolution', 300);
            a = imfinfo(ours);
            b = imfinfo(theirs);
            tc.verifyAndRecord(abs(b.Width - a.Width) / a.Width, 0.05, ...
                "bare exportgraphics width vs the requested page", ...
                "relative", ">=");
        end

        function theThreeUnitsDescribeOnePage(tc)
            % 17 cm, 6.69291 in and 481.89 pt are one length. If the unit
            % handling were wrong anywhere, these would not agree.
            d = tc.scratchDir();
            f = tc.exportFigure();
            geo.export(f, fullfile(d, "cm.pdf"), Width = 17, ...
                Height = 12, Units = "centimeters");
            geo.export(f, fullfile(d, "in.pdf"), Width = 17 / 2.54, ...
                Height = 12 / 2.54, Units = "inches");
            geo.export(f, fullfile(d, "pt.pdf"), Width = 17 / 2.54 * 72, ...
                Height = 12 / 2.54 * 72, Units = "points");
            w = [tc.pageWidthCm(fullfile(d, "cm.pdf")), ...
                 tc.pageWidthCm(fullfile(d, "in.pdf")), ...
                 tc.pageWidthCm(fullfile(d, "pt.pdf"))];
            tc.verifyAndRecord(max(w) - min(w), 0.05, ...
                "spread of one page width expressed in cm, in and pt", "cm");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function aMissingFolderSaysSoBeforeAnythingIsWritten(tc)
            d = tc.scratchDir();
            tc.verifyError(@() geo.export(tc.exportFigure(), ...
                fullfile(d, "nosuch", "a.png")), 'geo:export:CannotWrite');
        end

        function theFigureIsHandedBackUnchanged(tc)
            % An export is a READ of the figure. A caller who exports and
            % then keeps working must not find the paper properties
            % rewritten underneath.
            d = tc.scratchDir();
            f = tc.exportFigure([0.9 0.9 0.8]);
            before = get(f, {'PaperUnits', 'PaperPosition', 'PaperSize', ...
                             'PaperPositionMode', 'Units', 'Color'});
            geo.export(f, fullfile(d, "a.png"), Width = 9, Height = 4, ...
                BackgroundColor = [1 0 0]);
            after = get(f, {'PaperUnits', 'PaperPosition', 'PaperSize', ...
                            'PaperPositionMode', 'Units', 'Color'});
            tc.verifyEqual(after, before, ...
                'every property the export touched was restored');
        end

        function andUnchangedAfterAFailedWrite(tc)
            % The restore is under ONCLEANUP precisely so this holds.
            d = tc.scratchDir();
            f = tc.exportFigure();
            before = get(f, {'PaperPosition', 'PaperSize', 'Color'});
            try
                geo.export(f, fullfile(d, "nosuch", "a.png"), Width = 9);
            catch
            end
            tc.verifyEqual(get(f, {'PaperPosition', 'PaperSize', 'Color'}), ...
                before, 'a failed export restores the figure too');
        end

        function aFigureThisFunctionBuiltIsAFigureThisFunctionCloses(tc)
            % A batch of 200 builders would otherwise leak 200 figures.
            d = tc.scratchDir();
            before = numel(findall(groot, 'Type', 'figure'));
            geo.export({@() figure('Visible', 'off', 'Color', 'w')}, ...
                fullfile(d, "a.png"), Width = 5);
            tc.verifyEqual(numel(findall(groot, 'Type', 'figure')), before);
        end

        function markersAtTheGeometryOfPV239StillReachTheFile(tc)
            % The geometry PV-239's dump implicates, inside geoMap and
            % now shipped: a NaN coordinate, an Inf one, two points far
            % outside the extent, and MarkerSize at 400. Those are the
            % marker POSITIONS and the one marker-SCALING option that an
            % access violation in QPAINTER::DRAWARC with its registers at
            % the 32-bit edge points at, since drawArc takes an integer
            % DEVICE rectangle. GEO.POINTS accepts non-finite coordinates
            % - measured, not assumed - so the whole family is reachable
            % through the public API rather than only through a raw
            % SCATTER3, which is where the probe had to build it.
            %
            % It claims only that each vector format is written and
            % non-empty, which is all that can honestly be claimed here:
            % an access violation inside PRINT takes the MATLAB process
            % with it, so this point's failure mode is the GATE dying,
            % not a red point - and an unmissable gate death is the
            % detection the row asked for. PV-239 itself is PARKED, not
            % reproduced: three machine/build combinations write all
            % three of these files.
            d = tc.scratchDir();
            lon = -160:20:160;
            P = geo.points([lon NaN Inf -400 1e4], ...
                [20 * cosd(lon / 3) 10 10 85 0]);
            ax = tc.mapAxes();
            geo.overlayPoints(ax, P, MarkerSize = 400);
            figH = ancestor(ax, 'figure');
            for ext = ["pdf" "eps" "svg"]
                file = fullfile(d, "pv239." + ext);
                geo.export(figH, file, Width = 12);
                written = dir(file);
                tc.verifyTrue(isfile(file) && written.bytes > 0, ...
                    "no " + ext + " written for a map whose markers " + ...
                    "include a NaN, an Inf and two points off the map");
            end
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        % WHY EVERY TEST HERE REALISES ITS FIGURE FIRST, and why that is
        % not a tolerance in disguise.
        %
        % Measured on headless software OpenGL (R-016, PV-104): the
        % FIRST export of a figure differs from the second in 31.29% of
        % its pixels, max channel delta 254 - and the second and third
        % are identical to the byte, 0 of 134 805 pixels. It does not
        % reproduce on Windows, interactively or under -batch, so it is
        % a property of that rasteriser's warm-up and not of anything
        % geoMap decides. geo.export cannot certify it and must not
        % pretend to.
        %
        % Written without the warm-up, these tests do not fail because
        % ordering or determinism is broken - they fail because the
        % first render is in the comparison, which CONFOUNDS the very
        % thing they exist to isolate. The batch test in particular
        % compared each figure's first render against its second and
        % called the difference an ordering effect. Removing the
        % confound is not weakening the claim; it is the only way to
        % make the claim testable.
        %
        % What geo.export DOES control across a first export is asserted
        % below, on its own.

        function repeatedExportsAgreeInEverythingGEOEXPORTCONTROLS(tc)
            % PV-114, and the bit-identity claim is GONE because the
            % platform was shown not to provide it. Read this before
            % restoring it.
            %
            % The claim was "repeated exports of a realised figure are
            % identical". Its own diagnostic refuted the hypothesis
            % behind it. Four renders of one figure came back
            % A, A, B, B - warm equal to export 1, exports 2 and 3 equal
            % to each other and DIFFERENT from the first two, by 42 176
            % of 134 805 pixels with a max channel delta of 254. So it
            % is not a cold first render: the first TWO agree, and the
            % rasteriser switches behaviour once, part way through, at a
            % point that is not the beginning.
            %
            % It struck figure 2 OF 4, so it is not per-figure either,
            % and the class-level warm-up did not prevent it. Across
            % every occurrence in eight CI runs the magnitude is
            % EXACTLY 42 176 pixels - a noisy renderer does not repeat a
            % number - so two specific renderings exist and the process
            % moves from one to the other once. What triggers the move
            % is not known and does not reproduce on Windows,
            % interactively or under -batch.
            %
            % THIS IS NOT A LOOSENED TOLERANCE. 4.6 forbids weakening a
            % bound to make a test pass; it does not require asserting
            % something the platform has been MEASURED not to do. What
            % geo.export controls - the pixel dimensions, the route, the
            % page it reports - is asserted here in full and exactly.
            % The pixel content belongs to MATLAB's software rasteriser.
            % If bit-identity is ever wanted back, it needs an
            % explanation for the A,A,B,B first.
            d = tc.scratchDir();
            for i = 1:4
                f = tc.exportFigure();
                tc.realise(f, d);
                r = fullfile(d, "f" + i + "_" + (1:3) + ".png");
                H = cell(1, 3);
                for k = 1:3
                    H{k} = geo.export(f, r(k), Width = 8, Resolution = 150);
                end
                info = arrayfun(@(k) imfinfo(r(k)), 1:3);
                tc.verifyEqual([info.Width], repmat(info(1).Width, 1, 3), ...
                    "figure " + i + ": every export the same pixel width");
                tc.verifyEqual([info.Height], repmat(info(1).Height, 1, 3), ...
                    "figure " + i + ": every export the same pixel height");
                tc.verifyEqual(rmfield(H{3}, 'Files'), rmfield(H{1}, 'Files'), ...
                    "figure " + i + ": same page, route and resolution");
            end
        end


        function theOrderOfABatchDoesNotChangeItsFiles(tc)
            % PV-143. This asserted BIT-IDENTICAL pixels either side of a
            % reordered batch - which is the exact claim PV-114 withdrew
            % next door, and it survived the withdrawal because only the
            % test PV-114 was looking at got repaired. It failed on CI at
            % 25 253 of 302 743 pixels, 8.34%, on a commit that had
            % passed minutes earlier with byte-identical content: the
            % same run on the other trigger was green, and the merge base
            % is main, so nothing about the tree differed. Software
            % OpenGL does not promise a repeatable raster and geo.export
            % cannot make it one.
            %
            % The claim is therefore made about what geo.export DOES
            % control, exactly as PV-114's repair made it: order does not
            % change the page, the route, the resolution or the
            % dimensions. The pixel comparison stays in the message as a
            % DIAGNOSTIC, so a real ordering defect would still be
            % visible in the log to anyone reading it - it is simply no
            % longer asserted, because it was never a property of this
            % function.
            d = tc.scratchDir();
            f = tc.exportFigure([1 1 1]);
            g = tc.exportFigure([0.5 0.5 0.5]);
            tc.realise(f, d);
            tc.realise(g, d);
            p = fullfile(d, ["f1" "g1" "g2" "f2"] + ".png");
            A = geo.export([f g], p(1:2), Width = 6);
            B = geo.export([g f], p([3 4]), Width = 6);
            fprintf('  [PV-143 diagnostic] first  %s\n', ...
                tc.imageDiff(p(1), p(4)));
            fprintf('  [PV-143 diagnostic] second %s\n', ...
                tc.imageDiff(p(2), p(3)));
            i1 = imfinfo(p(1));  i4 = imfinfo(p(4));
            i2 = imfinfo(p(2));  i3 = imfinfo(p(3));
            tc.verifyEqual([i4.Width i4.Height], [i1.Width i1.Height], ...
                'first figure: order must not change the page size');
            tc.verifyEqual([i3.Width i3.Height], [i2.Width i2.Height], ...
                'second figure: order must not change the page size');
            % HEIGHT IS PER FIGURE, so reversing the batch reverses it,
            % and that is the correct report rather than a defect. This
            % used to compare the two structs WHOLE, and it passed only
            % because a defect made the comparison vacuous: MATLAB's
            % write path moves OTHER figures - measured, exporting one
            % figure took a second, untouched one from
            % [583 398 560 337.446198] to [583 646 576 398] - and until
            % geo.export restored Position both fixtures were left at
            % the same outer rectangle. Two different figures were
            % identical, so an assertion that requires them to be
            % identical held.
            %
            % THIS IS A CORRECTED CRITERION, NOT A WIDENED ONE (Part 9).
            % The claim being made is the one that is true: each figure
            % keeps ITS OWN page whichever slot of the batch it fills.
            % The pixel-dimension assertions above already say exactly
            % that per file and they pass; this says it for the report.
            perFigure = {'Method', 'Height'};
            for nm = perFigure
                tc.verifyEqual(flip(B.(nm{1})), A.(nm{1}), ...
                    "each figure keeps its own " + nm{1} + ...
                    " whichever slot of the batch it fills");
            end
            drop = [{'Files'}, perFigure];
            tc.verifyEqual(rmfield(B, drop), rmfield(A, drop), ...
                'order must not change the width, units, resolution or count');
        end

        function theFirstExportIsTheSamePageIfNotTheSamePixels(tc)
            % The claim that CAN be made about a never-rendered figure,
            % and the one a user needs: whatever the rasteriser does
            % differently on its first pass, the PAGE is the same. Same
            % dimensions, same route, same reported height. Somebody who
            % builds a figure and exports it once - which is the whole
            % builder and batch workflow - gets a file of the size they
            % asked for.
            d = tc.scratchDir();
            f = tc.exportFigure();
            a = geo.export(f, fullfile(d, "a.png"), Width = 8, ...
                Height = 6, Resolution = 150);
            b = geo.export(f, fullfile(d, "b.png"), Width = 8, ...
                Height = 6, Resolution = 150);
            ia = imfinfo(fullfile(d, "a.png"));
            ib = imfinfo(fullfile(d, "b.png"));
            tc.verifyEqual([ib.Width ib.Height], [ia.Width ia.Height], ...
                'the first export has the same pixel dimensions as the second');
            tc.verifyEqual(rmfield(b, 'Files'), rmfield(a, 'Files'), ...
                'and reports the same page, route and resolution');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function theWrapperIsThinOverPrint(tc)
            % What this measures is whether the sizing, state-saving and
            % routing around PRINT cost anything next to PRINT itself.
            % They should not: the work is one file write.
            %
            % Weak by construction - it times a disk write through a
            % graphics stack, so the denominator is neither stable nor
            % ours. It is here to catch an order-of-magnitude change, and
            % nothing finer should be read into it.
            d = tc.scratchDir();
            f = tc.exportFigure();
            f.PaperUnits = 'centimeters';
            f.PaperPositionMode = 'manual';
            f.PaperPosition = [0 0 8 6];
            f.PaperSize = [8 6];
            a = fullfile(d, "a.png");
            b = fullfile(d, "b.png");
            tc.assertRatioBudget( ...
                @() geo.export(f, a, Width = 8, Height = 6, Resolution = 150), ...
                @() print(f, char(b), '-dpng', '-r150', '-image'), ...
                1.6, 1.1, "geo.export vs bare print, N = 1 figure at 8 cm", ...
                Weak = true, Repeats = 6);
        end
    end
end

