function [fontSize, fontName] = textStyle(axH, role, options)
%GEO.INTERNAL.TEXTSTYLE  One authority for every text size and face (PV-173).
%
%   SYNTAX
%     [FS, FN] = GEO.INTERNAL.TEXTSTYLE(AXH, ROLE)
%     [FS, FN] = GEO.INTERNAL.TEXTSTYLE(AXH, ROLE, FontSize = 9, FontName = "Arial")
%
%   DESCRIPTION
%     Before this function the toolbox had twelve authorities for one
%     fact. "Helvetica" was a literal default in eleven files and FontSize
%     defaults were hardcoded at 8, 9, 11 and 13 - while PV-164 had
%     taught GEO.GRATICULE to DERIVE its label size from the axes height
%     and GEO.PANEL to hand one derived size to every front on a tile.
%     Both rules were right on their own, so one tile could carry 6 pt
%     graticule labels beside a 9 pt colour-bar caption and a 13 pt
%     title, each correct by its own authority and wrong together (R1).
%
%     THE BASIS IS PV-164's, UNCHANGED: the annotation size is 2.6% of the
%     axes height, floored at 6 pt for print and capped at 9 pt so that a
%     full-size figure is what it always was. Measured when it was set:
%     9 pt was 2.6% of a 523 x 341 pt map, 5.9% of a 232 x 152 tile and
%     9.1% of a 151 x 98 one.
%
%     EVERY OTHER SIZE IS A RATIO OF THAT BASIS, PER ROLE, and the ratios
%     are the ones the toolbox shipped at full size, so a figure whose
%     axes reaches the 9 pt cap is unchanged to the bit (the D-063 rule:
%     a default reaches every stored figure, so it does not move on the
%     strength of a better idea). Below the cap every role now scales
%     with the annotation, which is the whole repair: a tile's title is
%     13/9 of its labels, not 13 pt over 6 pt labels.
%
%       annotation   1        graticule and colour-bar numbers, captions,
%                             scale-bar text, point labels, axis text
%       inline       8/9      a label sitting on a line: contour labels,
%                             the wiggle key
%       emblem       11/9     the north arrow's letter
%       title        13/9     GEO.TITLE
%
%     GMT's own ratios - FONT_LABEL 16p and FONT_TITLE 24p against
%     FONT_ANNOT_PRIMARY 12p, that is 4/3 and 2 - were read and NOT
%     adopted: they would enlarge every title on every stored figure,
%     which is a decision for a row of its own, not a side effect of
%     unifying the authority (D-066).
%
%     AN EXPLICIT VALUE IS OBEYED (R5). A caller's FontSize or FontName is
%     returned exactly; only an EMPTY one is derived, so an omission stays
%     distinguishable from a choice and "FontSize = 9" on a small tile
%     still means 9. The face is "Helvetica" unless said - the one place
%     that literal now lives.
%
%     THE RECTANGLE IS READ, NEVER SET. GEO.INTERNAL.AXESRECTPOINTS reads
%     the axes without touching its Units; GEO.GRATICULE's own copy of
%     this rule toggled Units to points, the PV-157 idiom, and is retired
%     with it.
%
%     AND IT IS READ ONCE PER AXES. The basis is computed at the first
%     ask on an axes and kept in the layout registry; every later element
%     on that axes derives from the stored number. The rectangle an axes
%     reports moves between one element's draw and the next - limits are
%     reserved, a colour bar makes room - and on the self-hosted runner
%     those moves put a tile's title 17 per cent over 13/9 of its labels
%     when each element read for itself. One text scale per axes is only
%     true if it is computed once; an explicit FontSize bypasses the
%     store, since nothing was derived.
%
%   INPUTS
%     axH   (1,1) matlab.graphics.axis.Axes  The axes the text belongs
%                                            to: the MAP axes for a
%                                            colour bar, not the bar's own.
%     role  (1,1) string  "annotation" | "inline" | "emblem" | "title".
%
%   OPTIONS
%     FontSize  []  The caller's explicit size in points, or EMPTY to
%                   derive.
%     FontName  ""  The caller's explicit face, or EMPTY for Helvetica.
%
%   OUTPUTS
%     fontSize  (1,1) double  Points.
%     fontName  (1,1) string
%
%   ACCURACY
%     Whole points, by construction: the basis is
%     round(min(max(0.026 h, 6), 9)) for an axes of height h points, so
%     6, 7, 8 or 9, and each role is round(ratio x basis); a degenerate
%     axes of non-positive height gets the cap basis 9 rather than a
%     NaN. At the cap the four roles are 9, 8, 11 and 13 exactly. Below
%     it a role stands within half a point of its ratio times the basis,
%     which is the bound the ratio points assert. Rounded because the
%     self-hosted runner rendered identical figures differently at
%     6.7225 pt and identically at 9 pt (CI on PR #121).
%
%   ERRORS
%     Input:
%       MATLAB:validators:mustBeMember - a role that is not one of the four
%
%   EXAMPLE
%     [fs, fn] = geo.internal.textStyle(axH, "title", FontSize = [], FontName = "");
%
%   LIMITATIONS
%     The basis follows the axes HEIGHT only, as PV-164 set it: a very
%     wide, short axes gets text sized by its short side, which binds for
%     stacked labels but not for one long caption.
%
%   See also GEO.GRATICULE, GEO.TITLE, GEO.INTERNAL.AXESRECTPOINTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 07-Sep-2026 | Claude Fable 5.1 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    role (1,1) string {mustBeMember(role, ["annotation" "inline" "emblem" "title"])}
    options.FontSize double {mustBeScalarOrEmpty, mustBePositive} = []
    options.FontName string {mustBeScalarOrEmpty} = ""
end

fontName = options.FontName;
if isempty(fontName) || strlength(fontName) == 0
    fontName = "Helvetica";
end

if ~isempty(options.FontSize)
    fontSize = options.FontSize;
    return
end

% The ratios reproduce the sizes the toolbox shipped at a 9 pt basis:
% 8, 9, 11 and 13 points, exactly.
switch role
    case "inline",  ratio = 8 / 9;
    case "emblem",  ratio = 11 / 9;
    case "title",   ratio = 13 / 9;
    otherwise,      ratio = 1;
end
% THE BASIS IS FIXED AT THE FIRST ASK ON AN AXES, and every later element
% on that axes reads the stored number rather than the rectangle again.
% Measured on the self-hosted runner (CI on PR #121, screen 1024 x 768):
% with each element reading the rectangle at its own moment, a [1 3]
% tile's title came out 17 per cent larger than its labels and a map's
% title 0.07 per cent off - the rectangle an axes reports moves between
% one element's draw and the next as limits, frames and a colour bar's
% room change it, and on that machine the moves are large. A tile has
% ONE text scale (PV-164); that is only true if it is computed once.
% The registry is the one place per-axes facts live (R1), and an axes
% without a figure store gets one, as the graticule's own entry does.
stored = geo.internal.layout("data", axH, "textbasis");
if isempty(stored)
    rect = geo.internal.axesRectPoints(axH);
    if rect(4) <= 0
        basis = 9;
    else
        basis = min(max(0.026 * rect(4), 6), 9);
    end
    % WHOLE POINTS. The self-hosted runner rendered two figures of
    % identical geometry differently - 827 of 3950 pixels, all in the
    % colour-bar strip - once that bar's numbers were 6.7225 pt, and had
    % rendered them identically at 9 pt for every run before (CI on PR
    % #121, both animation frame points). Text engines are deterministic
    % at the sizes typesetting uses; a derived size is therefore rounded
    % to a whole point, the basis first and each role after, which is
    % what GMT's FONT_* defaults are too. At the cap nothing moves.
    basis = round(basis);
    geo.internal.layout("register", axH, "textbasis", @(~) []);
    geo.internal.layout("setData", axH, "textbasis", struct('Basis', basis));
else
    basis = stored.Basis;
end
fontSize = round(ratio * basis);
end
