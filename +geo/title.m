function H = title(axH, str, options)
%GEO.TITLE  A map title, placed above the map and known to the layout.
%
%   SYNTAX
%     H = GEO.TITLE(AX, STR)
%     H = GEO.TITLE(AX, STR, Name, Value)
%
%   DESCRIPTION
%     Draws a title above the plotted map at z = 6, the frame level.
%
%     WHY THIS EXISTS AT ALL, when MATLAB has TITLE. Stage E's rule is
%     that an L4 front orchestrates public geo.* elements and owns no
%     drawing of its own, and the audit enforces it. GEO.MAP has to draw
%     a title - v1's Title option carries - and there was no element for
%     it, so the rule fired exactly as intended: the missing capability
%     belongs at L3, not inlined into the front. This is that
%     capability, and `title` joined the audit's banned list on the same
%     day so that no front can quietly acquire one later.
%
%     IT IS PLACED AGAINST THE MAP, NOT THE AXES, and the difference is
%     vertical rather than horizontal. Under `axis equal` an axes
%     letterboxes: it centres a box of the data's aspect ratio inside
%     the one it was given. The centring is symmetric, so the two boxes
%     share a horizontal centre and a title is never off to one side -
%     that was checked before it was claimed. What they do not share is
%     a TOP. Measured on a 2:1 world map in a default axes, the map's
%     top sits 53.03 points below the axes' top, so MATLAB's TITLE -
%     which anchors to the axes - floats half an inch above the map with
%     nothing in between. This anchors to the plotted box, which
%     GEO.INTERNAL.PLOTTEDBOX already computes for the frame, the
%     colorbar and the inset.
%
%     IT REGISTERS ITS FOOTPRINT, so a colorbar, inset, scale bar or
%     north arrow placed in a top corner is pushed clear of it rather
%     than drawn through it. That is the same mechanism every other
%     element uses and the reason a title is furniture rather than text.
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes  An axes with a basemap.
%     str  (1,:) string  One element per line. Empty removes the title.
%
%   OPTIONS
%     FontName    ""  Empty: Helvetica.
%     FontSize    []  Empty: derived from the axes by
%                GEO.INTERNAL.TEXTSTYLE (PV-173); a number is obeyed.
%     FontWeight  "bold"      "normal" | "bold"
%     Color       []  Empty: the ink in force (PV-233), which is
%                 [0 0 0] unless a page has been stated.
%     Gap         0.03        Clearance from the map along the axes the
%                             Reference names, as a fraction of the
%                             plotted diagonal - the grammar's Margin.
%     Interpreter   "none"      "none" | "tex" | "latex". "none" is the
%                             default deliberately: a station name with
%                             an underscore in it is a station name, not
%                             a subscript, and v1's titles went through
%                             TeX and silently ate them.
%     Reference   ""          GMT's justification code - TL, TC, TR,
%                             ML, MC, MR, BL, BC, BR - the point on the
%                             map the title is anchored to. EMPTY is
%                             TC: above the map, centred, as always.
%     Justify     ""          Which point of the TEXT lands there,
%                             becoming its alignment. EMPTY mirrors
%                             Reference (Outside flips it).
%     Offset      [0 0]       Points, positive right and up, after Gap.
%     Outside     []          EMPTY is outside - a title sits off the
%                             map. Say false to put one inside it.
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Text   (1,1) Text
%          Rect   (1,4) double  Footprint in points, as registered.
%          All    (1,:)
%
%   ACCURACY
%     One geometric claim, asserted in points on the drawn object: the
%     clearance between the top of the plotted map and the title equals
%     Gap times the plotted diagonal. Measured at the default Gap on a
%     letterboxed world map: 34.29 points asked, 34.29 points drawn,
%     while the axes' own top was 53.03 points further up.
%
%   ERRORS
%     geo:title:NoBasemap - the axes carries no basemap to sit above
%
%   EXAMPLE
%     geo.title(ax, "GRACE mass trend, 2003-2016");
%     geo.title(ax, ["Equivalent water height" "cm/yr"], FontSize = 11);
%
%   LIMITATIONS
%     The title is drawn in axes data coordinates with clipping off, so
%     it lies above the axes box. A figure whose axes reaches the top of
%     the page will clip it; leave the default margins or export with a
%     Height that accounts for it.
%
%   See also GEO.MAP, GEO.FRAME, GEO.INTERNAL.LAYOUT, GEO.INTERNAL.PLOTTEDBOX.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    str (1,:) string
    % EMPTY (R5, PV-173): size and face resolve through GEO.INTERNAL.TEXTSTYLE
    % from the axes unless the caller names them; a number or a face is obeyed.
    options.FontName string {mustBeScalarOrEmpty} = ""
    options.FontSize double {mustBeScalarOrEmpty, mustBePositive} = []
    options.FontWeight (1,1) string {mustBeMember(options.FontWeight, ["normal" "bold"])} = "bold"
    % EMPTY (R5, PV-233): the colour resolves through
    % GEO.INTERNAL.PAGESTYLE, which hands back today's literal unless a
    % page or an ink has been stated on this figure; a colour given
    % here is obeyed exactly, on any page.
    options.Color double = []
    options.Gap (1,1) double {mustBeNonnegative} = 0.03
    options.Interpreter (1,1) string {mustBeMember(options.Interpreter, ["none" "tex" "latex"])} = "none"
    % PV-168, the last element. A title had no placement at all: above
    % the map, centred, and nothing to say otherwise. It reads the same
    % grammar as every other element now. The default is the old
    % behaviour exactly - top centre, outside, Gap clear of the map -
    % and EMPTY defaults (R5) let it be said or left unsaid.
    options.Reference (1,1) string {mustBeMember(options.Reference, ...
        ["" "TL" "TC" "TR" "ML" "MC" "MR" "BL" "BC" "BR"])} = ""
    options.Justify (1,1) string {mustBeMember(options.Justify, ...
        ["" "TL" "TC" "TR" "ML" "MC" "MR" "BL" "BC" "BR"])} = ""
    options.Offset (1,2) double {mustBeFinite} = [0 0]
    options.Outside {mustBeScalarOrEmpty} = []
end

options.Color = geo.internal.pageStyle("of", axH, "ink", options.Color);
[options.FontSize, options.FontName] = geo.internal.textStyle(axH, "title", ...
    FontSize = options.FontSize, FontName = options.FontName);

[~, ~, ~, ~, ~, ~, diag] = geo.internal.elementExtent(axH, [], ...
    ErrorId = "geo:title:NoBasemap");

prior = geo.internal.layout("data", axH, "title");
if ~isempty(prior)
    delete(prior.All(isgraphics(prior.All)));
end

str = str(strlength(str) > 0);
if isempty(str)
    geo.internal.layout("remove", axH, "title");
    H = struct('Text', gobjects(1, 0), 'Rect', zeros(1, 4), ...
        'All', gobjects(1, 0));
    return
end

% PV-168. THE TITLE ANCHORS A POINT. It has no size until it is drawn,
% which is the case GEO.INTERNAL.ANCHORRECT's zero-sized item exists
% for: the reference point on the map, the Gap as the grammar's Margin
% and the caller's Offset in points, all in DATA units because a text
% is placed in data; then the justification code the authority applied
% becomes the text's alignment, so the rule lives once.
sugar = geo.internal.placementSugar("title");   % PV-246: one vocabulary
P = geo.internal.placementOf(options, Sugar = sugar.Sugar, ...
    SugarOutside = sugar.SugarOutside, DefaultCode = sugar.DefaultCode, ...
    DefaultOutside = sugar.DefaultOutside, ...
    Ids = struct());   % no Location here, so neither refusal can fire
dataBox = mapBox(axH);
p = geo.internal.axesRectPoints(axH);
dataPerPoint = diff(axH.XLim) / p(3);
[anchor, jc] = geo.internal.anchorRect(dataBox, [0 0], ...
    Reference = P.Code, Justify = P.Justify, Outside = P.Outside, ...
    Margin = options.Gap * diag, Offset = P.Offset * dataPerPoint);
[hAlign, vAlign] = alignmentOf(jc);
h = text(axH, anchor(1), anchor(2), 6, cellstr(str), ...
    'HorizontalAlignment', hAlign, ...
    'VerticalAlignment', vAlign, ...
    'FontName', char(options.FontName), ...
    'FontSize', options.FontSize, ...
    'FontWeight', char(options.FontWeight), ...
    'Color', options.Color, ...
    'Interpreter', char(options.Interpreter), ...
    'Clipping', 'off');

rect = footprint(axH, h);
geo.internal.layout("register", axH, "title", ...
    @(a) redraw(a, str, options));
geo.internal.layout("setRect", axH, "title", rect);

H = struct('Text', h, 'Rect', rect, 'All', h);
geo.internal.layout("setData", axH, "title", H);
end

% ======================================================================
function redraw(axH, str, options)
%REDRAW  On resize, re-place against the new plotted box.
%   The gap is a fraction of the diagonal, so it has to be recomputed
%   rather than remembered.
nv = namedargs2cell(options);
geo.title(axH, str, nv{:});
end

function box = mapBox(axH)
%MAPBOX  The PLOTTED map as a rectangle in data coordinates.
%   GEO.INTERNAL.PLOTTEDBOX is the project's authority on where the map
%   really is, and it answers in figure points because that is what a
%   colorbar and an inset need. A title is placed in data coordinates,
%   so its answer is converted back rather than recomputed - one
%   authority, two units, no second copy of the letterboxing rule (F6).
pb = geo.internal.plottedBox(axH);
p = geo.internal.axesRectPoints(axH);
xl = axH.XLim;
yl = axH.YLim;
sx = (xl(2) - xl(1)) / p(3);
sy = (yl(2) - yl(1)) / p(4);
box = [xl(1) + (pb(1) - p(1)) * sx, yl(1) + (pb(2) - p(2)) * sy, ...
       pb(3) * sx, pb(4) * sy];
end

function [h, v] = alignmentOf(code)
%ALIGNMENTOF  A justification code as MATLAB's two text alignments.
switch extractAfter(code, 1)
    case "L", h = 'left';
    case "R", h = 'right';
    otherwise, h = 'center';
end
switch extractBefore(code, 2)
    case "T", v = 'top';
    case "B", v = 'bottom';
    otherwise, v = 'middle';
end
end

function rect = footprint(axH, h)
%FOOTPRINT  The drawn extent in points, for the collision registry.
%   Read from the Text's own Extent in points rather than estimated from
%   the font size: a two-line title is not twice a one-line title, and
%   the renderer is the only authority on where the glyphs landed.
%   THE TEXT's Units are switched and the AXES' are not (PV-157). A
%   text object is not positioned by a layout manager, so measuring it
%   that way is safe; an axes inside a TILEDLAYOUT is, and measuring it
%   that way moved it. Two objects, two rules, one reason.
u = h.Units;
h.Units = 'normalized';
e = h.Extent;
h.Units = u;

% Normalized to the axes, then scaled by the axes rectangle, exactly as
% GEO.INTERNAL.TEXTRECTS does and for the same reason: a points extent
% comes from MATLAB's child conversion and the axes rectangle does not,
% and adding them straddles two units conventions.
p = geo.internal.axesRectPoints(axH);
rect = [p(1) + e(1) * p(3), p(2) + e(2) * p(4), e(3) * p(3), e(4) * p(4)];
end
