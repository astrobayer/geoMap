function [rect, justify] = anchorRect(box, itemSize, options)
%GEO.INTERNAL.ANCHORRECT  Where an embellishment sits, from ONE grammar.
%
%   SYNTAX
%     rect = GEO.INTERNAL.ANCHORRECT(box, itemSize)
%     [rect, justify] = GEO.INTERNAL.ANCHORRECT(...)
%     rect = GEO.INTERNAL.ANCHORRECT(box, itemSize, Reference = "TR", ...
%                Justify = "TR", Offset = [-6 -6], Outside = false)
%
%   DESCRIPTION
%     Places a rectangle of ITEMSIZE against BOX and returns where it
%     goes. Everything is in FIGURE POINTS, lower-left origin, which is
%     the frame GEO.INTERNAL.PLOTTEDBOX and GEO.INTERNAL.AXESRECTPOINTS
%     already report in.
%
%     WHY THIS EXISTS. Five embellishments carried THREE placement
%     vocabularies and no offset at all: GEO.COLORBAR took four
%     outside-only locations, GEO.SCALEBAR, GEO.NORTHARROW and GEO.INSET
%     took the eight compass points inside-only, and GEO.TITLE had none.
%     Each then re-derived the arithmetic from its own name - nine
%     separate CONTAINS tests on the location string across three files
%     - so a bar could not be put INSIDE a map, which is where an
%     azimuthal or polar frame leaves the corners empty and where GMT
%     routinely puts it, and nothing could be nudged off its anchor at
%     all, leaving a clash with no remedy but a different corner
%     (PV-168).
%
%     THE GRAMMAR IS GMT'S, and deliberately so: -D for a colour bar,
%     -L for a scale and -T for a rose all spell the same thing - a
%     REFERENCE POINT on the map, a JUSTIFICATION saying which point of
%     the item lands on it, and an OFFSET. A reader who knows one knows
%     all three, and this toolbox gains nothing by inventing a fourth
%     spelling.
%
%     INSIDE AND OUTSIDE ARE A CASE DISTINCTION, NOT A SECOND
%     VOCABULARY. OUTSIDE changes exactly one thing - the DEFAULT
%     justification becomes the opposite code - so the item hangs off
%     the edge it names instead of sitting within it. Nothing else in
%     the arithmetic knows which case it is in, which is what keeps the
%     two from drifting apart.
%
%     THE OFFSET IS A PLAIN TRANSLATION in points, positive right and
%     up, applied after justification. GMT's own offset direction
%     depends on the reference code, which reads well in a command line
%     and badly in a function: a caller who nudges by [0 6] here always
%     gets six points UP, whichever corner they anchored to.
%
%   INPUTS
%     box       (1,4) double  [x y w h] in figure points, the rectangle
%                             to place against - normally the PLOTTED
%                             map rather than the axes rectangle.
%     itemSize  (1,2) double  [w h] in figure points. Zero is allowed:
%                             a degenerate item is a point, and callers
%                             that measure their content later must ask
%                             where it goes before they have it.
%
%   OPTIONS
%     Reference  BC      Point on BOX. Two letters: T/M/B for top,
%                        middle, bottom and L/C/R for left, centre,
%                        right - GMT's own justification codes.
%     Justify    empty   Point on the ITEM that lands on the reference.
%                        EMPTY means derive it: the same code when
%                        inside, the opposite code when outside. Empty
%                        rather than a copy of Reference, so that an
%                        omission stays distinguishable from a caller
%                        who asked for them to match (R5).
%     Offset     [0 0]   Translation in points, positive right and up,
%                        applied after justification.
%     Margin     0       Pushed INWARD along each axis the reference
%                        code names - L or R, T or B - outward when
%                        Outside, not at all along a centred axis. The
%                        traditional corner inset, as part of the grammar
%                        rather than of each caller.
%     Outside    false   Place the item beyond the named edge rather
%                        than within it.
%
%   OUTPUTS
%     rect  (1,4) double  [x y w h] in figure points. W and H are
%                         ITEMSIZE unchanged: this function decides
%                         WHERE, never how big.
%     justify  (1,1) string  The justification code applied - the one
%                            given, or the one derived from Reference
%                            and Outside. A text item, which has no
%                            size until it is drawn, anchors a POINT
%                            here and turns this code into its
%                            alignment, so the rule lives once.
%
%   ACCURACY
%     Exact. Every result is a sum of BOX, ITEMSIZE and OFFSET halved at
%     most once, so a centred placement is the only place a half appears
%     and it is representable.
%
%   ERRORS
%     Codes:
%       MATLAB:validators:mustBeMember     - Reference or Justify is not
%                                            one of the nine codes
%     Input geometry:
%       MATLAB:validation:IncompatibleSize - box is not 1x4, or itemSize
%                                            is not 1x2
%
%   EXAMPLE
%     box = [100 80 300 200];
%     geo.internal.anchorRect(box, [60 12], Reference = "BC", ...
%         Outside = true, Offset = [0 -8])
%
%   LIMITATIONS
%     It does not know what the item IS, so it cannot avoid another one.
%     Collision is GEO.INTERNAL.AVOIDRECTCOLLISIONS' question and stays
%     there; this function answers only where a caller asked for.
%
%   See also GEO.INTERNAL.PLOTTEDBOX, GEO.INTERNAL.AXESRECTPOINTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 30-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    box (1,4) double {mustBeFinite}
    itemSize (1,2) double {mustBeFinite, mustBeNonnegative}
    options.Reference (1,1) string {mustBeMember(options.Reference, ...
        ["TL" "TC" "TR" "ML" "MC" "MR" "BL" "BC" "BR"])} = "BC"
    options.Justify (1,1) string {mustBeMember(options.Justify, ...
        ["" "TL" "TC" "TR" "ML" "MC" "MR" "BL" "BC" "BR"])} = ""
    options.Offset (1,2) double {mustBeFinite} = [0 0]
    % PV-168, second and third callers. The traditional inward margin
    % - a scale bar or an inset sits a little in from the corner it
    % names - is part of the GRAMMAR, not of each caller: along each
    % axis the code names (L or R, T or B) the item is pushed inward by
    % this much, outward when Outside, and not at all along a centred
    % axis. Two callers had begun to spell the sign rule separately.
    options.Margin (1,1) double {mustBeFinite} = 0
    options.Outside (1,1) logical = false
end

justify = options.Justify;
if justify == ""
    if options.Outside
        justify = oppositeCode(options.Reference);
    else
        justify = options.Reference;
    end
end

ref = pointOn(box, options.Reference);
own = pointOn([0 0 itemSize], justify);

side = 1;
if options.Outside, side = -1; end
h = extractAfter(options.Reference, 1);
v = extractBefore(options.Reference, 2);
margin = options.Margin * side * [(h == "L") - (h == "R"), (v == "B") - (v == "T")];
rect = [ref - own + margin + options.Offset, itemSize];
end

% ======================================================================
function p = pointOn(rect, code)
%POINTON  The point a two-letter code names on a rectangle.
%   ONE mapping, used for BOTH the box and the item, which is what makes
%   justifying TR to TR mean what it says: the same code resolves the
%   same corner of whichever rectangle it is given.
vertical = extractBefore(code, 2);
horizontal = extractAfter(code, 1);

switch horizontal
    case "L"
        x = rect(1);
    case "R"
        x = rect(1) + rect(3);
    otherwise
        x = rect(1) + rect(3) / 2;
end

switch vertical
    case "B"
        y = rect(2);
    case "T"
        y = rect(2) + rect(4);
    otherwise
        y = rect(2) + rect(4) / 2;
end

p = [x y];
end

% ======================================================================
function code = oppositeCode(code)
%OPPOSITECODE  The code across the rectangle: T-B and L-R exchanged.
%   This is the whole of what OUTSIDE means. Keeping it to one function
%   is what stops the inside and outside cases growing separate
%   arithmetic, which is how the three vocabularies this replaces began.
code = swapPair(code, "T", "B");
code = swapPair(code, "L", "R");
end

% ======================================================================
function s = swapPair(s, a, b)
%SWAPPAIR  Exchange two letters without the second pass undoing the
%   first, which is why the placeholder is here and not a comment.
s = replace(s, a, "?");
s = replace(s, b, a);
s = replace(s, "?", b);
end
