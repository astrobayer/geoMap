classdef TestD5_pageStyle < GeoMapTestCase
%TESTD5_PAGESTYLE  GEO.INTERNAL.PAGESTYLE, the one authority for colour (PV-233).
%
%   DESCRIPTION
%     D-066 unified every text SIZE and FACE and left colour where it
%     was: eleven black literals in the drawing calls and eight more as
%     option defaults. On a white page that is invisible, because all
%     eleven agree. On a dark page it is the whole defect - the page
%     moves and the ink does not follow.
%
%     TWO CLAIMS CARRY THIS FILE. The first is that nothing changed:
%     with no page stated, every role hands back the literal the
%     toolbox shipped, and a map rendered after declaring the default
%     page is pixel-identical to one rendered with no declaration at
%     all. The second is that the ink follows: the furniture paints as
%     many pixels on a black page as it does on a white one, measured
%     on the raster rather than argued from the handles.
%
%     THE LITERAL IS RETURNED RATHER THAN RECOMPUTED, and one role is
%     why: 1 - 0.8 is not the same double as 0.2. A default must not
%     move by a last bit on the strength of a refactor, so the mixture
%     is computed only once a caller has stated something - and
%     theMixtureReproducesEveryShippedLiteral is where that 5.55e-17
%     is pinned down rather than left to be rediscovered.
%
%   ACCURACY
%     The literals are asserted exactly, with no tolerance, because no
%     arithmetic is done to produce them. The mixtures are asserted at
%     1e-15, which is three ulps of 1 and bounds the one multiply and
%     one add per channel. The raster claims are counts of pixels.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestD5");
%
%   LIMITATIONS
%     Nothing here asserts that a dark figure is LEGIBLE - that a
%     reader can tell the frame from the page at a given size - only
%     that the marks are drawn in a colour that differs from the page.
%     Legibility is a judgement, and the gallery is where a human makes
%     it.
%
%   See also GEO.INTERNAL.PAGESTYLE, GEO.INTERNAL.TEXTSTYLE, GEO.MAP,
%   GEO.ANIMATE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Oct-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = "geo.internal.pageStyle"
        Roles = ["ink" "grid" "cursor" "band" "page"]
        Literals = {[0 0 0], [0.35 0.35 0.35], [0.2 0.2 0.2], ...
                    [0.92 0.92 0.92], [1 1 1]}
        Fractions = [1, 0.65, 0.8, 0.08, 0]
    end

    methods (Access = private)

        function [fig, ax] = page(tc, colour)
            %PAGE  An invisible figure and an axes, optionally declared.
            fig = tc.figureFor([420 300]);
            fig.Color = [1 1 1];
            ax = axes('Parent', fig);
            if nargin > 1 && ~isempty(colour)
                geo.internal.pageStyle("declare", fig, colour, []);
            end
        end

        function G = field(~)
            lon = -75:4:-5;
            lat = 58:4:86;
            [LON, LAT] = meshgrid(lon, lat);
            Z = -12 * exp(-((LON + 42).^2 / 180 + (LAT - 72).^2 / 60));
            G = geo.grid(lon, lat, Z, Units = "cm");
        end

        function H = furniture(tc, ax)
            %FURNITURE  Everything on a map that is ink rather than data.
            %   THE SCALE BAR WARNS ON PURPOSE here: an equirectangular
            %   map 28 degrees tall has a scale that varies across it,
            %   geo.scalebar says so, and drawing it anyway is that
            %   element's documented choice. Suppressed by identifier
            %   rather than left to show up in the gate's inventory as
            %   something nobody meant.
            tc.suppressWarning('geo:scalebar:ScaleVaries');
            crs = geo.crs("equirectangular");
            geo.basemap(tc.field(), crs, Parent = ax);
            g = geo.graticule(ax, crs);
            fr = geo.frame(ax, crs);
            ti = geo.title(ax, "A title");
            sb = geo.scalebar(ax, crs);
            na = geo.northarrow(ax, crs);
            % Joined in one expression: F13 forbids growth in a loop,
            % and five known parts need none.
            H = struct('All', [g.All, fr.All, ti.All, sb.All, na.All]);
        end

        function n = furnitureFootprint(tc, ax)
            %FURNITUREFOOTPRINT  How many pixels the furniture paints.
            %   WITH AND WITHOUT, on the same page: the difference is
            %   the furniture, whatever colour the page happens to be.
            %   A count of "dark pixels" could not do this - on a dark
            %   page the page itself is dark.
            H = tc.furniture(ax);
            fig = ancestor(ax, 'figure');
            with = print(fig, '-RGBImage', '-r72');
            delete(H.All(isvalid(H.All)));
            without = print(fig, '-RGBImage', '-r72');
            n = nnz(any(with ~= without, 3));
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function nothingStatedIsNothingChanged(tc)
            % THE OPT-IN CONTRACT, and the reason this row could touch
            % nine drawing files without rebaselining an image.
            [fig, ax] = tc.page();
            for k = 1:numel(tc.Roles)
                got = geo.internal.pageStyle("of", ax, tc.Roles(k));
                tc.verifyEqual(got, tc.Literals{k}, ...
                    tc.Roles(k) + ": the literal, bit for bit");
            end
            tc.verifyEqual(geo.internal.pageStyle("of", ax, "rail"), ...
                [0 0 0; 1 1 1]);
            [~, ~, stated] = geo.internal.pageStyle("inForce", ax);
            tc.verifyFalse(stated);
            % A front passing its own empty defaults must change nothing.
            before = fig.Color;
            geo.internal.pageStyle("declare", fig, [], []);
            [~, ~, after] = geo.internal.pageStyle("inForce", fig);
            tc.verifyFalse(after, 'an empty declaration states nothing');
            tc.verifyEqual(fig.Color, before);
        end

        function aStatedColourIsObeyedOnAnyPage(tc)
            % R5, and it has to hold on a dark page too: a caller who
            % asked for red means red, not "the ink".
            [~, ax] = tc.page([0 0 0]);
            for k = 1:numel(tc.Roles)
                tc.verifyEqual(geo.internal.pageStyle("of", ax, ...
                    tc.Roles(k), [1 0 0]), [1 0 0], ...
                    tc.Roles(k) + ": an explicit colour must come back");
            end
            tc.verifyEqual(geo.internal.pageStyle("of", ax, "rail", ...
                [1 0 0; 0 1 0]), [1 0 0; 0 1 0], ...
                'and a stated pair is not reordered');
            % THE ORDER OF AN UNSTATED PAIR IS INK THEN PAGE, and it is
            % asserted on a DARK page because that is the only place
            % the two can be told apart: on a white page the pair is
            % [0 0 0; 1 1 1] either way round only if you already know
            % which is which.
            tc.verifyEqual(geo.internal.pageStyle("of", ax, "rail"), ...
                [1 1 1; 0 0 0], ...
                'a banded frame alternates ink then page, in that order');
        end

        function thePageStyleRefusalsNameTheirCauses(tc)
            [fig, ax] = tc.page();
            tc.verifyError(@() geo.internal.pageStyle("sideways", ax), ...
                'geo:pageStyle:BadCommand');
            tc.verifyError(@() geo.internal.pageStyle("of", ax, "chrome"), ...
                'geo:pageStyle:BadRole');
            tc.verifyError(@() geo.internal.pageStyle("declare", fig, ...
                [2 0 0], []), 'geo:pageStyle:BadColour');
            tc.verifyError(@() geo.internal.pageStyle("declare", fig, ...
                [0 0], []), 'geo:pageStyle:BadColour');
            tc.verifyError(@() geo.internal.pageStyle("of", ax, "rail", ...
                [0 0 0; 1 1 1; 0.5 0.5 0.5]), 'geo:pageStyle:BadColour');
            % One page, one statement: a second DIFFERENT one is refused
            % rather than ranked.
            geo.internal.pageStyle("declare", fig, [0 0 0], []);
            tc.verifyError(@() geo.internal.pageStyle("declare", fig, ...
                [1 1 1], []), 'geo:pageStyle:Conflict');
            dead = figure('Visible', 'off');
            close(dead);
            tc.verifyError(@() geo.internal.pageStyle("inForce", dead), ...
                'geo:pageStyle:DeletedHandle');
        end

        function theFrontsCanStateThePage(tc)
            % The statement has to be reachable, or the authority is an
            % orphan. GEO.ANIMATE is the row's named gap: it handed
            % FIGUREPAGE an empty background and no option could reach it.
            [~, ax] = tc.page();
            H = geo.map(tc.field(), geo.crs("equirectangular"), ...
                Parent = ax, Title = "dark", Page = [0 0 0]);
            tc.verifyEqual(H.Figure.Color, [0 0 0]);
            tc.verifyEqual(H.Title.Text.Color, [1 1 1], ...
                'the ink followed the page the front stated');
            d = tc.scratchDir();
            f = fullfile(d, "dark.gif");
            geo.animate([tc.field() tc.field()], f, Width = 6, ...
                FrameRate = 4, Page = [0 0 0]);
            tc.verifyTrue(isfile(f));
            [A, cmap] = imread(f);
            corner = 255 * cmap(A(3, 3) + 1, :);
            % A GIF IS INDEXED COLOUR, so the page arrives within
            % palette error - measured [6 10 3] for a page of black.
            tc.verifyLessThan(corner, 20 * ones(1, 3), ...
                'every frame is drawn on the stated page');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function theDerivedInkFollowsTheRec601Threshold(tc)
            % ORACLE: ITU-R BT.601's luma coefficients for gamma-
            % corrected RGB, 0.299 / 0.587 / 0.114 - published, and not
            % this toolbox's. The test recomputes the luma from the
            % published numbers rather than calling the function that
            % uses them, and asserts the choice of ink either side of
            % 0.5. A green page is the case that separates this from a
            % channel mean: luma 0.470 is DARK and (0+0.8+0)/3 = 0.267
            % would be too, but [0.6 0 0.6] is luma 0.248 and mean 0.4.
            pages = {[0 0 0], [1 1 1], [0.2 0.2 0.2], [0.6 0.6 0.6], ...
                     [0 0.8 0], [0.6 0 0.6], [0.5 0.5 0.5]};
            for k = 1:numel(pages)
                p = pages{k};
                % THE PUBLISHED FORM, scaled by 1000 exactly as the
                % function does: 299 + 587 + 114 = 1000, so the two are
                % the same rule and mid-grey is not decided by
                % round-off. The fractional form put [0.5 0.5 0.5] at
                % 0.49999999999999994 and took the wrong branch.
                luma = 299 * p(1) + 587 * p(2) + 114 * p(3);
                want = [0 0 0];
                if luma < 500
                    want = [1 1 1];
                end
                fig = tc.figureFor([200 150]);
                [~, ink] = geo.internal.pageStyle("declare", fig, p, []);
                tc.verifyEqual(ink, want, sprintf( ...
                    'page %s has luma %.4f, so the ink must be %s', ...
                    mat2str(p), luma / 1000, mat2str(want)));
            end
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'precision'})

        function theMixtureReproducesEveryShippedLiteral(tc)
            % WHY THE LITERAL IS HANDED BACK rather than recomputed,
            % pinned to a number. With the default page and ink stated
            % explicitly, every role's MIXTURE must equal the literal -
            % and one of them does not do so bitwise: 1 - 0.8 differs
            % from 0.2 by 5.55e-17, which is one ulp of 0.2. The
            % tolerance is 1e-15, three ulps of 1, bounding the one
            % multiply and one add per channel. Rendered, the two are
            % the same 8-bit colour; asserted bitwise, they are not.
            [~, ax] = tc.page();
            geo.internal.pageStyle("declare", ancestor(ax, 'figure'), ...
                [1 1 1], [0 0 0]);
            worst = 0;
            for k = 1:numel(tc.Roles)
                got = geo.internal.pageStyle("of", ax, tc.Roles(k));
                tc.verifyEqual(got, tc.Literals{k}, ...
                    tc.Roles(k) + ": the mixture must reproduce it", ...
                    AbsTol = 1e-15);
                worst = max(worst, max(abs(got - tc.Literals{k})));
            end
            tc.verifyGreaterThan(worst, 0, ...
                ['at least one role does NOT round-trip bitwise, which ' ...
                 'is the reason the literal is returned when nothing ' ...
                 'is stated']);
            tc.verifyLessThan(worst, 1e-15);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function thePageSurvivesTheAwkwardFigures(tc)
            % An axes rather than a figure; the page changed underneath
            % the statement; the same statement twice; the threshold
            % exactly.
            [fig, ax] = tc.page();
            geo.internal.pageStyle("declare", ax, [0 0 0], []);
            tc.verifyEqual(fig.Color, [0 0 0], ...
                'declaring through an axes reaches its figure');
            % READ BACK, NOT REMEMBERED: a caller who sets Color
            % directly afterwards is not contradicted by a stale copy.
            fig.Color = [0 0 0.4];
            [p, ~] = geo.internal.pageStyle("inForce", ax);
            tc.verifyEqual(p, [0 0 0.4]);
            % The same statement again is not a conflict.
            geo.internal.pageStyle("declare", fig, [0 0 0], [1 1 1]);
            [~, ink] = geo.internal.pageStyle("inForce", fig);
            tc.verifyEqual(ink, [1 1 1]);
            % Exactly at the threshold: 0.5 luma is NOT below 0.5.
            fig2 = tc.figureFor([200 150]);
            [~, ink2] = geo.internal.pageStyle("declare", fig2, ...
                [0.5 0.5 0.5], []);
            tc.verifyEqual(ink2, [0 0 0], ...
                'the comparison is luma < 0.5, so 0.5 takes dark ink');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function declaringTheDefaultPageChangesNoPixel(tc)
            % TWO ROUTES, ONE ANSWER, and the strongest form of "the
            % default did not move": a map drawn with no statement at
            % all and a map drawn after stating white-on-black must be
            % the same raster, pixel for pixel. The 5.55e-17 the
            % precision point pins down is invisible here, which is the
            % point of asserting both.
            [~, axA] = tc.page();
            tc.furniture(axA);
            a = print(ancestor(axA, 'figure'), '-RGBImage', '-r72');
            [figB, axB] = tc.page();
            geo.internal.pageStyle("declare", figB, [1 1 1], [0 0 0]);
            tc.furniture(axB);
            b = print(figB, '-RGBImage', '-r72');
            tc.assertEqual(size(a), size(b), 'same geometry, or nothing follows');
            tc.verifyEqual(nnz(any(a ~= b, 3)), 0, ...
                'not one pixel differs');
        end

        function theInkFollowsThePage(tc)
            % THE ROW'S OWN CLAIM, on the raster. The furniture must
            % paint as many pixels on a black page as on a white one -
            % if the ink stayed black, those marks would merge into the
            % page and the count would collapse. Measured before this
            % row: 11885 pixels on white, 11771 on black, ratio 0.990,
            % the 1 per cent being antialiasing against a different
            % background. A tenth is the budget, which is forty times
            % the measured difference and still far below the collapse
            % a lost ink would cause.
            [~, axW] = tc.page();
            nWhite = tc.furnitureFootprint(axW);
            [~, axB] = tc.page([0 0 0]);
            nBlack = tc.furnitureFootprint(axB);
            tc.verifyGreaterThan(nWhite, 2000, ...
                'the furniture is actually on the raster');
            tc.verifyEqual(nBlack / nWhite, 1, ...
                'the ink followed the page', AbsTol = 0.1);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'speed'})

        function askingTheAuthorityIsCheaperThanDrawingTheMark(tc)
            % The authority is consulted once per mark it colours - the
            % graticule asks for every label - so its cost has to sit
            % well under the cost of the mark. Measured: 64 us to ask
            % (76 us once a page is declared, which takes the mixture
            % path) against 548 us to create one text object, a ratio
            % of 7.2 to 8.6. The budget asserts a third of the tighter
            % of the two.
            [~, ax] = tc.page([0 0 0]);
            drawnow
            tc.assertRatioBudget(@draw, @ask, 2.4, 7.2, ...
                "one text object vs one page-style lookup, N = 1", ...
                Weak = true, Direction = ">=", Repeats = 8);

            function draw()
                h = text(ax, 0.5, 0.5, 'x');
                delete(h);
            end
            function ask()
                geo.internal.pageStyle("of", ax, "ink");
            end
        end
    end
end
