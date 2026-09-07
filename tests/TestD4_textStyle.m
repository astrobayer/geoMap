classdef TestD4_textStyle < GeoMapTestCase
%TESTD4_TEXTSTYLE  GEO.INTERNAL.TEXTSTYLE, the one authority for text (PV-173).
%
%   DESCRIPTION
%     Twelve files carried their own font defaults - "Helvetica" as a
%     literal in eleven, sizes hardcoded at 8, 9, 11 and 13 - while the
%     graticule derived its size from the axes and the panel handed one
%     derived size to every front. One authority now: the basis PV-164
%     established, and a ratio per role that reproduces the shipped
%     sizes at the 9 pt cap, so a full-size figure is unchanged.
%
%   ACCURACY
%     Closed-form arithmetic on a height this file reads through
%     GEO.INTERNAL.AXESRECTPOINTS, asserted at TolGeom. Nothing rendered
%     is compared here; the end-to-end ratios on a map and in a tile are
%     TestE1's and TestE4's.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestD4");
%
%   LIMITATIONS
%     Three categories are exempt, each with its reason in
%     tests/EXEMPTIONS.md: reference, vectorisation, speed.
%
%   See also GEO.INTERNAL.TEXTSTYLE, GEO.GRATICULE, GEO.TITLE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 07-Sep-2026 | Claude Fable 5.1 (Anthropic)

    properties (Constant)
        CoveredFunctions = "geo.internal.textStyle"
        Roles = ["annotation" "inline" "emblem" "title"]
        Ratios = [1, 8 / 9, 11 / 9, 13 / 9]
    end

    methods (Access = private)

        function ax = axesOfHeight(tc, hPt)
            %AXESOFHEIGHT  An axes hPt points tall on a 600 x 450 pt figure.
            figH = tc.figureFor([800 600]);
            ax = axes('Parent', figH, 'Units', 'normalized', ...
                'Position', [0.1 0.1 0.8 hPt / 450]);
            drawnow
        end

        function fs = sizesFor(tc, ax)
            fs = arrayfun(@(r) geo.internal.textStyle(ax, r), tc.Roles);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function anExplicitSizeAndFaceAreObeyed(tc)
            % R5: only an omission is derived. A caller who names 7.5 pt
            % on a tile whose basis is 6 gets 7.5, in every role.
            ax = tc.axesOfHeight(100);
            for r = tc.Roles
                [fs, fn] = geo.internal.textStyle(ax, r, ...
                    FontSize = 7.5, FontName = "Arial");
                tc.verifyEqual(fs, 7.5, r + ": an explicit size must be returned as is");
                tc.verifyEqual(fn, "Arial", r + ": an explicit face must be returned as is");
            end
        end

        function anEmptyFaceIsHelvetica(tc)
            % The one place the literal lives now.
            ax = tc.axesOfHeight(300);
            [~, fn] = geo.internal.textStyle(ax, "annotation");
            tc.verifyEqual(fn, "Helvetica");
            [~, fn] = geo.internal.textStyle(ax, "title", FontName = "");
            tc.verifyEqual(fn, "Helvetica", 'an empty string is an omission too');
        end

        function aRoleOutsideTheFourIsRefused(tc)
            ax = tc.axesOfHeight(300);
            tc.verifyError(@() geo.internal.textStyle(ax, "caption"), ...
                'MATLAB:validators:mustBeMember');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'precision'})

        function theBasisIsTheClosedFormWithFloorAndCap(tc)
            % ONE CALL, ONE KNOWN ANSWER, three times: below the floor,
            % between, above the cap. The height is read through the
            % rectangle authority rather than assumed from the request,
            % so the comparison is the closed form
            % round(min(max(0.026 h, 6), 9)) on the same h the function
            % sees - whole points, because the self-hosted runner
            % rendered identical figures differently at 6.7225 pt (CI on
            % PR #121). TolGeom: floating rounding of one multiply.
            for hPt = [100 300 500]
                ax = tc.axesOfHeight(hPt);
                r = geo.internal.axesRectPoints(ax);
                want = round(min(max(0.026 * r(4), 6), 9));
                got = geo.internal.textStyle(ax, "annotation");
                tc.verifyAndRecord(abs(got - want), tc.TolGeom, ...
                    sprintf("annotation size vs closed form, axes %d pt tall", hPt), ...
                    "points");
            end
        end

        function theRatiosReproduceTheShippedSizesAtTheCap(tc)
            % THE D-066 CLAIM: at the 9 pt cap the four roles are the
            % 9, 8, 11 and 13 points the toolbox shipped, so a full-size
            % figure is unchanged. TolGeom, because 8/9 x 9 is 8 only to
            % a rounding.
            ax = tc.axesOfHeight(500);
            fs = tc.sizesFor(ax);
            tc.verifyAndRecord(max(abs(fs - [9 8 11 13])), tc.TolGeom, ...
                "role sizes at the cap vs the shipped 9, 8, 11, 13", "points");
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function everyRoleScalesWithTheAnnotation(tc)
            % Two axes of different heights, both between floor and cap:
            % the role-to-annotation ratios must hold on both, which is
            % the property PV-173 exists for - a tile's title is 13/9 of
            % ITS labels. Within HALF A POINT over the basis, because a
            % derived size is a whole point (the runner's renderer, CI on
            % PR #121): |round(r b)/b - r| <= 0.5/b exactly, and that is
            % the bound, derived and not chosen. A wrong ratio is off by
            % 1/9 or more.
            a = tc.sizesFor(tc.axesOfHeight(250));
            b = tc.sizesFor(tc.axesOfHeight(320));
            tc.assertGreaterThan(b(1), a(1), ...
                "premise: the two axes must give different bases");
            tc.verifyAndRecord(max(abs(a / a(1) - tc.Ratios)), 0.5 / a(1), ...
                "role ratios on a 250 pt axes vs the stated 1, 8/9, 11/9, 13/9", "-");
            tc.verifyAndRecord(max(abs(b / b(1) - tc.Ratios)), 0.5 / b(1), ...
                "role ratios on a 320 pt axes vs the stated 1, 8/9, 11/9, 13/9", "-");
            tc.verifyEqual(a, round(a), 'every derived size is a whole point');
            tc.verifyEqual(b, round(b), 'every derived size is a whole point');
        end

        function theBasisIsFixedAtTheFirstAskOnAnAxes(tc)
            % Two asks on ONE axes, the axes resized between them: the
            % second returns the first's basis, bitwise, because an axes
            % has one text scale and every element on it must get the
            % same one whatever the rectangle reads at its moment. On
            % the self-hosted runner, elements reading for themselves
            % put a tile's title 17 per cent over 13/9 of its labels
            % (CI on PR #121). An explicit size is not stored: it was
            % not derived.
            ax = tc.axesOfHeight(250);
            first = geo.internal.textStyle(ax, "annotation");
            ax.Position(4) = ax.Position(4) * 1.3;
            drawnow
            r = geo.internal.axesRectPoints(ax);
            tc.assertGreaterThan(0.026 * r(4), first * 1.2, ...
                "premise: the resize did not move the rectangle enough to tell");
            second = geo.internal.textStyle(ax, "title");
            tc.verifyEqual(second, round(13 / 9 * first), ...
                'the second ask must derive from the FIRST basis, not the new rectangle');
            tc.verifyEqual(geo.internal.textStyle(ax, "annotation", FontSize = 7), 7, ...
                'an explicit size still wins over the stored basis');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function aDegenerateAxesGivesTheCapBasis(tc)
            % Degeneracy constructed from the geometry: an axes of zero
            % height, which is what a caller measuring before the layout
            % has placed it can meet. The answer is the cap basis, 9,
            % times the role's ratio - a size, never a NaN (R4).
            ax = tc.axesOfHeight(0);
            fs = tc.sizesFor(ax);
            tc.verifyTrue(all(isfinite(fs)));
            tc.verifyAndRecord(max(abs(fs - 9 * tc.Ratios)), tc.TolGeom, ...
                "role sizes on a zero-height axes vs 9 x ratio", "points");
        end
    end
end
