function H = colorbar(axH, varargin)
%GEO.COLORBAR  One colour scale, in four styles.
%
%   SYNTAX
%     H = GEO.COLORBAR(AX)
%     H = GEO.COLORBAR(AX, Name, Value)
%
%   DESCRIPTION
%     Replaces FOUR near-identical implementations in v1: the native
%     path, `geoGmtColorbar`, two byte-identical copies of
%     `localAddHalfColorbar` in different files, and
%     `localAddDualScaleColorbar`. They shared the plotted-box
%     computation verbatim, the redraw-callback skeleton verbatim, the
%     colour-strip loop, the box outline, the tick loop and the centred
%     label - and differed in about a dozen constants, several of which
%     were three different estimates of the same text line height.
%
%     THE STRIP IS ONE SURFACE, NOT 256 PATCHES. v1 drew one `patch` per
%     colour, capped at 256, plus two objects per tick: a continuous GMT
%     bar came to about 283 handles. Here the strip is a single truecolor
%     `surface`, every tick mark is one NaN-separated `line`, and a
%     five-tick bar is eleven objects. v1's comment says `image` was
%     rejected because its two-element XData denotes pixel CENTRES and
%     leaves a half-pixel overhang; that is true of `image` and not of a
%     `surface`, whose XData are the cell EDGES, so the ambiguity that
%     motivated the patch loop does not arise.
%
%     THE RETURNED HANDLES DO NOT GO STALE, which all three of v1's
%     custom bars did. They captured the handles created by the first
%     draw and then deleted and recreated them on every resize, so
%     `H.Colorbar` was entirely invalid handles after the user touched
%     the window once. Here the live handles live in the layout registry
%     and the struct is refreshed with them.
%
%     AN END CAP MEANS "THE DATA CONTINUES", which is what the GMT
%     convention it was copied from means and what v1 did not do. v1 drew
%     both triangles whenever Arrows was on and only varied their COLOUR
%     by whether data actually exceeded the limits - so a bar with no
%     out-of-range data still grew two arrowheads announcing that there
%     was some. With Arrows = "auto" a cap appears on an end only where
%     data really lies beyond it.
%
%     THE BAR IS PLACED WHERE IT IS BUILT, AND NEVER MOVED AFTERWARDS
%     (PV-166). The bar's axes carries XLim = [0 Width] and
%     YLim = [0 Height] equal to its own size IN POINTS, so a data unit
%     in here IS a point and every band below is stacked in real units.
%     Setting that axes' Position afterwards keeps the limits and
%     rescales the lot: measured on the five-map panel, a bar moved to
%     a normalized strip came out at 3.3010 points per unit across and
%     0.5178 down, so a 12-point strip rendered 6.21, a 5-point tick
%     2.59, a 3-point subtick 1.55, and the caption - whose FONT does
%     not shrink with the axes - landed 2.27 points inside the tick
%     numbers. ANCHOR exists so a caller with its own layout can say
%     WHERE the bar goes and HOW LONG it is, and get a bar that is
%     built there. It may not say how THICK: that is derived from
%     measured font metrics, and a caller who could override it would
%     reintroduce the squash through a documented door.
%
%     AN END CAP IS RESERVED FOR, NOT HUNG OUTSIDE (PV-166, second
%     finding). The caps are drawn a cap-length beyond each end of the
%     bar; the axes used to be exactly the bar's own box, so both
%     triangles fell outside XLim and MATLAB clipped them. Arrows = "on"
%     created two patches and put no ink on the paper - measured in the
%     exported raster: zero pixels of the cap's own fill colour in
%     either cap rectangle, against 210 in the control sample taken
%     inside the strip. The two tests that guarded this counted HANDLES
%     and passed throughout. The box now includes the cap length at each
%     end that will actually grow one, so what the layout reserves is
%     what the bar draws. Switching the clip off was the other candidate
%     and was rejected: the bar would then paint outside the rectangle
%     the layout reserved for it, and in a panel that rectangle's
%     neighbour is another map.
%
%     THE LAYOUT IS DERIVED FROM THE CONTENT, not from a flat constant.
%     v1's half colorbar reserved 34 points below the bar and drew the
%     tick numbers and the axis label into overlapping bands - about 14
%     points of overlap whenever a label was set - while leaving 15
%     points of dead space above the bar that nothing was ever drawn in.
%     Its dual-scale sibling had already been rewritten to measure, and
%     that is the version kept.
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes  An axes with a basemap.
%
%   OPTIONS
%     Style      "gmt"     "gmt" | "half" | "dual". For MATLAB's own
%                          bar see GEO.NATIVECOLORBAR (D-061).
%     Location   ""       "southoutside" | "northoutside" | "eastoutside"
%                         | "westoutside": one spelling of the placement,
%                         fixing Reference, Outside and Orientation at
%                         once. EMPTY with no Reference means
%                         "southoutside". Naming it beside any of the
%                         three it fixes is refused.
%     Reference  ""       GMT's justification code - TL, TC, TR, ML, MC,
%                         MR, BL, BC, BR - naming a point on the map. The
%                         grammar GEO.INTERNAL.ANCHORRECT gives every
%                         embellishment (PV-168, D-050). With it a bar
%                         can sit INSIDE the map, where a polar or
%                         azimuthal frame leaves the corners empty.
%     Justify    ""       Which point of the BAR lands on the reference.
%                         EMPTY derives it: the same code inside, the
%                         opposite outside.
%     Offset     [0 0]    Points, positive right and up, after
%                         justification. A nudge off the anchor - the
%                         remedy a clash used to have no answer to but
%                         a different edge.
%     Outside    []       Beyond the named edge rather than within it.
%                         EMPTY means inside when Reference is given -
%                         GMT's -Dj - and outside under Location.
%     Orientation  ""     "horizontal" | "vertical". EMPTY derives it
%                         from the code: T*, B* and MC horizontal, ML
%                         and MR vertical, and a CORNER horizontal - the
%                         last a stated choice, reversible on PV-168.
%     Anchor     []        Axes the bar is placed against, and whose
%                          union it spans. Empty means AXH itself, which
%                          is the ordinary single-map case. A caller with
%                          its own layout - GEO.PANEL - passes every map
%                          axes, and the bar is BUILT spanning them
%                          instead of being drawn small and moved. Naming
%                          an anchor also says the caller owns the page,
%                          so the bar will not grow the figure to fit.
%     Label      ""
%     LabelSide  "far"     "far" | "near" - which side of the bar the
%                          label sits on. NOT "left"/"right": on a
%                          vertical bar those named the wrong axis in v1
%                          and meant bottom and top.
%     Arrows     "auto"    "auto" | "on" | "off". See DESCRIPTION.
%     Subticks   "auto"    Count per interval, or "auto" (3 continuous,
%                          0 discrete).
%     Length     0.6       Bar length, as a fraction of the map's side.
%     Thickness  12        Bar thickness, in points.
%     Source     "basemap"  "basemap" | "track" - whose colours the bar
%                          describes. The two bars are two elements: one
%                          does not replace the other, so a field and the
%                          track over it can each have one, at different
%                          Locations (PV-271).
%     CLim       []        Defaults to the Source's.
%     Colormap   []        Defaults to the Source's.
%     Color      []        The bar's rule, box and labels. Empty: the
%                ink in force (PV-233), which is [0 0 0]. The bar had
%                no colour option at all before that row.
%     DiscreteLevels   NaN   Draw N blocks with separators.
%     SecondCLim  []       "dual" only: the second field's limits.
%     SecondLabel   ""       "dual" only.
%     FontName   ""  Empty: Helvetica.
%     FontSize   []  Empty: derived from the axes by
%                GEO.INTERNAL.TEXTSTYLE (PV-173); a number is obeyed.
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Axes      the colorbar's own axes
%          Strip     (1,1) Surface
%          Ticks     (1,1) Line, NaN-separated
%          Labels    (1,:) Text
%          Numbers   (1,2) cell  The numbers alone: the first scale's and,
%                    for "dual", the second's.
%          NumbersHidden (1,1) logical  The bar is too short for all of
%                    them, so every second one, or more, is hidden; a zero
%                    stays. They return when the figure grows.
%          Caps      (1,:) Patch  0, 1 or 2 of them
%          CLim      (1,2) double
%          Style     (1,1) string
%          Reserved  (1,4) double  The bar's whole box in figure points,
%                    everything it draws included - caps, numbers,
%                    caption. A caller laying out around the bar shortens
%                    its own container by THIS, measured, rather than by
%                    a fraction it guessed.
%          Clearance (1,1) double  The room the bar needs on its side of
%                    the anchor box, in points: gap, label overhang, the
%                    bar's own extent and the page margin. A container
%                    that must make space for the bar shortens itself by
%                    THIS. Reserved(4) alone is not it - it omits the
%                    overhang the bar has to clear, and shortening by it
%                    puts the bar back into the clamp.
%          All       (1,:)
%
%   ACCURACY
%     One geometric claim, and it is asserted: the position along the bar
%     of the tick for value v is (v - CLim(1))/diff(CLim) exactly, in the
%     bar's own coordinates. Everything else here is layout, which has no
%     correct answer to be accurate about.
%
%   ERRORS
%     geo:colorbar:NoBasemap    - the axes carries no basemap, and no
%                                 CLim and Colormap were given either
%     geo:colorbar:ImageBasemap - the basemap is an image, which has no
%                                 colour scale to describe, and the
%                                 scale was not given here either
%     geo:colorbar:NoTrackScale - Source = "track" on axes with no track
%                                 whose colours carry a value, and the
%                                 scale was not given here either
%     geo:colorbar:NoSecondCLim - Style = "dual" without SecondCLim
%     geo:colorbar:BadLocation  - a location that is not one of the four
%     geo:colorbar:PlacementOverspecified - Location given beside a
%                                 Reference, Outside or Orientation it
%                                 already fixes
%
%   EXAMPLE
%     G = geo.readGrid("builtin", Units = "m");
%     [~, ax] = geo.basemap(G, geo.crs("robinson"));
%     H = geo.colorbar(ax, Label = "elevation (m)");
%
%   LIMITATIONS
%     The four "inside" locations v1's validator accepted are not
%     accepted here. v1 took them and then ignored them - its reposition
%     callback returned early unless the name ended in "outside" - so
%     they were a documented option that did nothing. Rejecting them is
%     the smaller lie.
%
%   See also GEO.NATIVECOLORBAR, GEO.BASEMAP, GEO.COLORMAPS,
%   GEO.INTERNAL.LAYOUT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 27-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    % PV-168 / D-050. ONE PLACEMENT GRAMMAR, spelled two ways. Location is
    % the four-word sugar - "southoutside" - and it means Reference "BC",
    % Outside, horizontal. Reference is GMT's own justification code; with
    % it a bar can sit INSIDE the map, where a polar or azimuthal frame
    % leaves the corners empty, and can be nudged by Offset. EMPTY
    % defaults throughout (R5), so saying nothing is distinguishable from
    % saying the same thing twice - and saying two things is refused.
    % A corner code implies no orientation. The rule here: EMPTY derives
    % it - T*/B* and MC horizontal, ML/MR vertical, and a CORNER
    % HORIZONTAL - the last being a choice (Claude's, 03-Sep-2026, made
    % so the surface could ship; reversible on PV-168's row).
    % EMPTY (R5, PV-233): the colour resolves through
    % GEO.INTERNAL.PAGESTYLE, which hands back today's literal unless a
    % page or an ink has been stated on this figure; a colour given
    % here is obeyed exactly, on any page.
    % EMPTY (R5, PV-173): size and face resolve through GEO.INTERNAL.TEXTSTYLE
    % from the axes unless the caller names them; a number or a face is obeyed.
end
arguments (Repeating)
    varargin
end
[options, dataPairs] = geo.internal.optionsEntry("colorbar", "Anchor", varargin);
data = dataArguments_colorbar(dataPairs{:});
for dataName = string(fieldnames(data))'
    options.(dataName) = data.(dataName);
end
[options.FontSize, options.FontName] = geo.internal.textStyle(axH, "annotation", ...
    FontSize = options.FontSize, FontName = options.FontName);

% PV-168. One resolver for every caller (geo.internal.placementOf); the
% identifiers stay literals here so the audit sees them beside the help
% that documents them.
sugar = geo.internal.placementSugar("colorbar");   % PV-246: one vocabulary
options.Place = geo.internal.placementOf(options, ...
    Sugar = sugar.Sugar, SugarOutside = sugar.SugarOutside, ...
    DefaultCode = sugar.DefaultCode, DefaultOutside = sugar.DefaultOutside, ...
    Ids = struct('BadLocation', 'geo:colorbar:BadLocation', ...
                 'Overspecified', 'geo:colorbar:PlacementOverspecified'));
if options.Style == "dual" && isempty(options.SecondCLim)
    error('geo:colorbar:NoSecondCLim', ...
        ['Style = "dual" draws two scales on one bar and needs ' ...
         'SecondCLim to know what the second one is.']);
end

[cLim, cmap] = colourFrom(axH, options);
kind = kindOf(options);
prior = geo.internal.layout("data", axH, kind);
if ~isempty(prior)
    delete(prior.All(isgraphics(prior.All)));
end

H = drawBar(axH, cLim, cmap, options);
H.CLim = cLim;
H.Style = options.Style;

geo.internal.layout("register", axH, kind, ...
    @(a) reposition(a, options));
geo.internal.layout("setData", axH, kind, H);
end

% ======================================================================
function kind = kindOf(options)
%KINDOF  The registry name of this bar. The basemap's bar and the track's
%   have one each, so that drawing the second does not delete the first.
if options.Source == "track"
    kind = "trackbar";
else
    kind = "colorbar";
end
end

function [cLim, cmap] = colourFrom(axH, options)
%COLOURFROM  The basemap's colour scale, or the track's, unless told otherwise.
%   One source of truth: a colorbar that disagreed with the map it sits
%   beside would be worse than no colorbar.
cLim = options.CLim;
cmap = options.Colormap;
if (isempty(cLim) || isempty(cmap)) && options.Source == "track"
    T = geo.internal.layout("data", axH, "track");
    if isempty(T) || ~T.ColoursObs
        error('geo:colorbar:NoTrackScale', ...
            ['These axes carry no track whose colours mean a value: none ' ...
             'was drawn, or it has no Obs, or its Style is "bicolor". ' ...
             'Draw one with geo.overlayTrack first, or pass CLim and ' ...
             'Colormap.']);
    end
    if isempty(cLim), cLim = T.CLim; end
    if isempty(cmap), cmap = T.Colormap; end
elseif isempty(cLim) || isempty(cmap)
    base = geo.internal.layout("data", axH, "basemap");
    if isempty(base)
        error('geo:colorbar:NoBasemap', ...
            ['These axes carry no basemap, so there is no colour scale ' ...
             'to describe. Call geo.basemap first, or pass CLim and ' ...
             'Colormap.']);
    end
    % PV-236. AN IMAGE CARRIES NO COLOUR SCALE, so there is nothing on
    % these axes for a bar to describe: GEO.IMAGEGRID's registry entry
    % holds CLim [NaN NaN] and a 0x3 colormap. Passed on, those reached
    % GEO.NICETICKS, whose `lo` is mustBeFinite, and the call died there
    % as MATLAB:validators:mustBeFinite - with no geo: identifier and,
    % worse, AFTER DRAWBAR had already created its axes and built a
    % strip from the empty colormap. Measured on the bridge before this
    % refusal: +1 axes and +1 surface left behind in the figure, after
    % which the next render warned MATLAB:gui:array:InvalidArrayShape
    % about a Surface with wrong-sized ZData. R-070 read that debris off
    % the order of the code and said it was not measured; it is now, and
    % it was right. Refused HERE, before DRAWBAR, so no debris exists to
    % warn about.
    %
    % Only the case that TAKES its scale from the image is refused. A
    % caller who states CLim and Colormap themselves never reaches this
    % branch, and that call was measured to draw correctly - refusing it
    % would overrule a caller who said what they meant (R5).
    if base.IsImage
        error('geo:colorbar:ImageBasemap', ...
            ['These axes carry an image basemap, which has no colour ' ...
             'scale for a colorbar to describe. Draw the bar for the ' ...
             'data layer instead, or state the scale here with CLim ' ...
             'and Colormap.']);
    end
    if isempty(cLim), cLim = base.CLim; end
    if isempty(cmap), cmap = base.Colormap; end
end
if ~isnan(options.DiscreteLevels)
    cmap = geo.colormaps("discretize", cmap, options.DiscreteLevels);
end
end

function H = drawBar(axH, cLim, cmap, options)
%DRAWBAR  The custom bar, in its own axes measured in points.
geom = layoutOf(axH, options, true);
cbAx = axes('Parent', ancestor(axH, 'figure'), 'Units', 'points', ...
    'Position', geom.Position, 'Color', 'none', 'XColor', 'none', ...
    'YColor', 'none', 'XLim', [0 geom.Width], 'YLim', [0 geom.Height], ...
    'XTick', [], 'YTick', []);
hold(cbAx, 'on');

strip = drawStrip(cbAx, geom, cmap);
box = line('Parent', cbAx, ...
    'Color', geo.internal.pageStyle("of", axH, "ink", options.Color), ...
    'LineWidth', 1, ...
    'XData', geom.BarX([1 2 2 1 1]), 'YData', geom.BarY([1 1 2 2 1]));

[ticks, labels] = drawTicks(cbAx, geom, cLim, options, "primary");
caps = drawCaps(cbAx, axH, geom, cmap, cLim, options);

numbers = {labels, gobjects(1, 0)};
extra = gobjects(1, 0);
if options.Style == "dual"
    [t2, l2] = drawTicks(cbAx, geom, options.SecondCLim, options, "secondary");
    extra = [t2, l2];
    numbers{2} = l2;
end
if options.Label ~= ""
    labels(end + 1) = axisLabel(cbAx, geom, options.Label, "primary", options);
end
if options.Style == "dual" && options.SecondLabel ~= ""
    labels(end + 1) = axisLabel(cbAx, geom, options.SecondLabel, ...
        "secondary", options);
end

H = struct('Axes', cbAx, 'Strip', strip, 'Ticks', ticks, ...
    'Labels', labels, 'Caps', caps, 'Reserved', geom.Position, ...
    'Clearance', geom.Clearance, 'Deficit', geom.Deficit, ...
    'Numbers', {numbers}, 'NumbersHidden', false, ...
    'All', [cbAx, strip, box, ticks, labels, caps, extra]);
H = thinNumbers(H);
end

function H = thinNumbers(H)
%THINNUMBERS  Hide every second number, or more, where they would touch.
%   PV-276. The bar's length follows the map and its numbers are in points,
%   so on a small page seven numbers of a 130 pt bar ran into each other.
%   The step is regular and keeps the zero where there is one: a scale
%   labelled at uneven intervals is read wrongly. Hidden and not deleted,
%   so a larger page has them all again.
if H.NumbersHidden
    set([H.Numbers{:}], 'Visible', 'on');
end
H.NumbersHidden = false;
for row = 1:2
    t = H.Numbers{row};
    n = numel(t);
    if n < 2 || ~all(isgraphics(t, 'text'))
        continue
    end
    e = vertcat(t.Extent);              % one axes, one unit: comparable
    first = find(string({t.String}) == "0", 1);
    if isempty(first), first = 1; end
    for step = 1:n
        keep = mod((1:n) - first, step) == 0;
        if ~touching(e(keep, :))
            break
        end
    end
    set(t(~keep), 'Visible', 'off');
    H.NumbersHidden = H.NumbersHidden || ~all(keep);
end
end

function tf = touching(e)
%TOUCHING  Does any number overlap the next one along the bar?
%   Both directions must overlap, so the test serves a bar either way up.
a = e(1:end - 1, :);
b = e(2:end, :);
gap = max(max(a(:, 1:2), b(:, 1:2)) - ...
          min(a(:, 1:2) + a(:, 3:4), b(:, 1:2) + b(:, 3:4)), [], 2);
tf = any(gap < 0);
end

function geom = computeGeom(axH, options)
%LAYOUTOF  Every position this bar needs, in points, derived from content.
%   v1 reserved a flat 34 points below the bar and then drew tick numbers
%   and the axis label into overlapping bands. Here each row of content
%   contributes its own height and they are stacked.
[box, over] = targetBox(axH, options);
isHoriz = options.Place.Horizontal;
% MEASURED, NOT DERIVED (R3, and the third time this rule has been
% paid for in one round). FontSize * 1.4 is an ESTIMATE of a line's
% height, and it is font-dependent: it was adequate for Helvetica on
% Windows and it under-reports on the CI runner's default font, where
% the number band and the label band then overlapped by 21.2 points.
% The estimate cannot be tuned - a factor that fits two fonts will miss
% a third - so the height is read from a real text object instead.
lineH = measuredLineHeight(axH, options.FontName, options.FontSize);
tickLen = 5;
tickGap = 3;

numberBand = tickLen + tickGap + lineH;
labelBand = 0;
if options.Label ~= "" || options.SecondLabel ~= ""
    labelBand = lineH + 3;
end
secondBand = 0;
if options.Style == "dual"
    secondBand = numberBand + labelBand;
end

if isHoriz
    barLen = options.Length * box(3);
else
    barLen = options.Length * box(4);
end
across = options.Thickness + numberBand + labelBand + secondBand;

% RESERVE THE CAPS (PV-166). A cap is drawn CAPLEN beyond its end of the
% bar, so the box has to be that much longer or MATLAB clips it away -
% which is what it had been doing since this function was written. Only
% an end that will actually grow a cap is paid for, so a bar with
% Arrows = "off", and a bar whose data stops inside its limits, keep the
% box they had.
capLen = 10;
[capLo, capHi] = capsWanted(axH, options);
padLo = capLen * capLo;
padHi = capLen * capHi;

geom = struct('IsHoriz', isHoriz, 'TickLen', tickLen, 'TickGap', tickGap, ...
    'LineH', lineH, 'Thickness', options.Thickness, ...
    'NumberBand', numberBand, 'SecondBand', secondBand, ...
    'BarLength', barLen, 'CapLen', capLen, 'CapLo', capLo, 'CapHi', capHi);

% The bar sits at the far edge of its own box, leaving the near side for
% the numbers and label; "dual" leaves a matching band on the other side.
if isHoriz
    geom.Width = padLo + barLen + padHi;
    geom.Height = across;
    geom.BarX = [padLo, padLo + barLen];
    geom.BarY = [numberBand + labelBand, numberBand + labelBand + options.Thickness];
else
    geom.Width = across;
    geom.Height = padLo + barLen + padHi;
    geom.BarX = [numberBand + labelBand, numberBand + labelBand + options.Thickness];
    geom.BarY = [padLo, padLo + barLen];
end
[geom.Position, ~, geom.Clearance, geom.Deficit] = ...
    anchorBox(box, over, geom, options);
end

function geom = layoutOf(axH, options, allowGrow)
%LAYOUTOF  The bar's geometry, after making room for it if it may.
%   COMPUTEGEOM is a pure reading of the axes as it stands. Making room
%   changes the axes, so the geometry is COMPUTED AGAIN rather than
%   patched: the bar's length is a fraction of the map's width and its
%   clearance is measured from the map's labels, so a map that just moved
%   invalidates both. The old code adjusted the layout and then wrote the
%   bar's y by hand, which was right only because growing the page moved
%   the map by exactly the deficit and changed nothing else about it.
geom = computeGeom(axH, options);
% A CALLER THAT NAMED AN ANCHOR OWNS THE LAYOUT. Reshaping someone else's
% map underneath them is worse than the overlap, which is the judgement
% MAKEROOM already makes about a tiled parent; an explicit anchor is the
% same statement said out loud.
if ~allowGrow || ~isempty(options.Anchor)
    return
end
geom = makeRoom(axH, geom, options);
end

% RENAMED FROM ANCHORRECT (PV-168). GEO.INTERNAL.ANCHORRECT now answers
% a different question with the same word - where an ITEM goes - and two
% meanings for one name is the collision R1 and the naming grammar both
% forbid. This one names the rectangle the bar is placed AGAINST.
function [box, over] = targetBox(axH, options)
%TARGETBOX  The rectangle this bar is placed AGAINST, in figure points.
%   PV-152: the plotted box is the MAP, and the graticule's labels sit
%   outside it. Anchoring to the box alone put this bar's tick numbers
%   through the longitude label row on the toolbox's own showcase call.
%
%   PV-166: with an ANCHOR of several axes the box is their UNION and the
%   overhang is the worst of theirs, so a panel-wide bar spans the maps
%   and clears the lowest label row among them. The union of one axes is
%   that axes, so the ordinary path is the same arithmetic and not a
%   second branch.
src = options.Anchor;
if isempty(src)
    src = axH;
end
src = src(isgraphics(src));
if isempty(src)
    src = axH;
end
n = numel(src);
boxes = zeros(n, 4);
overs = zeros(n, 4);
for k = 1:n
    boxes(k, :) = geo.internal.plottedBox(src(k));
    overs(k, :) = geo.internal.labelOverhang(src(k));
end
x0 = min(boxes(:, 1));
y0 = min(boxes(:, 2));
x1 = max(boxes(:, 1) + boxes(:, 3));
y1 = max(boxes(:, 2) + boxes(:, 4));
box = [x0, y0, x1 - x0, y1 - y0];
over = max(overs, [], 1);
end

function [lo, hi] = capsWanted(axH, options)
%CAPSWANTED  Which ends grow a cap - asked BEFORE the box is sized.
%   DRAWCAPS asks the same question when it draws, and asks it here, so
%   the rectangle the layout reserves and the triangles that get drawn
%   cannot disagree. They did: the box was sized without consulting this
%   and the caps fell outside it.
%
%   The answer is the SOURCE's - it computed the limits and it has the
%   values - so it is read from the layout registry rather than recovered
%   from the drawn surface. Nothing searches for anything.
lo = false;
hi = false;
if options.Arrows == "off"
    return
end
if options.Arrows == "on"
    lo = true;
    hi = true;
    return
end
base = geo.internal.layout("data", axH, options.Source);
if isempty(base)
    return
end
lo = base.HasUnder;
hi = base.HasOver;
end

function geom = makeRoom(axH, geom, options)
%MAKEROOM  Shrink the map rather than squeeze the bar into the labels.
%   PV-153. ANCHORBOX clamps the bar onto the figure, and when the bar
%   does not fit below the map that clamp silently undoes the clearance
%   GEO.INTERNAL.LABELOVERHANG computed - putting the bar's numbers back
%   through the graticule's label row. Measured: the bar wanted y = -39.8
%   at FontSize 9 on a 700x400 figure and was clamped to 2.0.
%
%   THE MAP GIVES UP THE ROOM, AND THAT IS D-067, DECIDED ON A
%   MEASUREMENT. Until 2.0.736 this grew the FIGURE instead and moved the
%   map up inside it, on the reasoning that growing the page changes
%   nothing anyone measures about the map. The reasoning was sound and
%   the mechanism was not: an invisible figure grown mid-draw does not
%   reliably keep the growth. Measured six builds of one map at 703 x 420
%   px, reading the figure after the page was applied and again after the
%   raster - 703 x 439.689 px before it every time, and 703 x 420 after
%   it in THREE OF SIX, which is the size before this function grew it by
%   the 14.767 pt deficit. Where the growth was lost the map axes moved
%   11.5 pt between the page and the raster and the bar was drawn for a
%   page that was no longer there: 181 pixels of a 79 x 50 frame,
%   amplitude up to 191 of 255, in GEO.ANIMATE's frames and in one PNG of
%   eight that GEO.EXPORT had written (PV-214, R-062).
%
%   THE CONTROL IS WHAT DECIDED IT. The same six builds with the growth
%   never attempted - an ANCHOR named, so this function returns early -
%   gave ZERO variance: the axes did not move, the figure did not change,
%   and two rasters of it were byte-identical, 6 of 6. Six ways of
%   settling or re-applying the growth were tried first and every one is
%   refuted in R-062. What is left is not to grow.
%
%   THE COST IS REAL AND IS THE DECISION: where the bar does not fit, the
%   map is now SMALLER rather than the page TALLER. It changes what a
%   stored figure looks like wherever this fires, which is small figures -
%   it never fires where the bar already fits, and the developer
%   machine's own default figure is such a case.
%
%   THE GEOMETRY IS RECOMPUTED, NOT PATCHED. Shrinking the map changes
%   the bar's length, which is a fraction of the map's width, and its
%   clearance, which is measured from the map's labels; so the pure
%   computation is run again on the new axes rather than the bar's y
%   being written by hand. The loop is bounded: one pass closes it in
%   every case measured, the second exists because letterboxing can move
%   the plotted box by half of what the axes gave up, and a residual
%   after the last pass is REPORTED through H.Deficit exactly as the
%   clamp always did (R4) rather than shrinking the map away.
if geom.Deficit <= 0 || ~options.Place.Outside || options.Place.Code ~= "BC"
    return
end
%   THE GUARD IS THE PARENT'S TYPE, NOT THE FIGURE'S TAG. The first
%   version tested the figure Tag as a proxy for "someone else owns this
%   layout". It is not one: GEO.PANEL puts its axes in a
%   TiledChartLayout on an untagged figure, so the proxy let this
%   function through and SET(axH,'Position') raised
%   MATLAB:handle_graphics:Layout:NoPositionSetInTiledChartLayout three
%   times - a new identifier, which fails the warning-inventory gate on
%   its own even though every test passed. An axes whose immediate
%   Parent is not a figure is inside a layout that positions it, and
%   this function has nothing to say about it.
if ~isa(axH.Parent, 'matlab.ui.Figure')
    return
end
%   NOT BELOW HALF THE MAP. A figure too short to hold both cannot be
%   rescued by taking the map apart, and a map shrunk past this is worse
%   than a clamped bar. The floor is stated here and the remainder is
%   reported, never absorbed.
floorFraction = 0.5;
ap0 = geo.internal.axesRectPoints(axH);
for pass = 1:4
    if geom.Deficit <= 0
        break
    end
    if ~shrinkFromBottom(axH, geom.Deficit, ap0, floorFraction)
        break
    end
    geom = computeGeom(axH, options);
end
end

function moved = shrinkFromBottom(axH, deficit, ap0, floorFraction)
%SHRINKFROMBOTTOM  Raise the axes' bottom edge, keeping its top.
%   HOW MUCH THE MAP MUST GIVE UP DEPENDS ON WHICH DIRECTION BINDS, and
%   that is the arithmetic of GEO.INTERNAL.PLOTTEDBOX read backwards. A
%   map fitted by its HEIGHT moves its plotted bottom by everything the
%   axes gives up. A map fitted by its WIDTH keeps its plotted height and
%   is re-centred in what is left, so it moves by HALF - and asking for
%   the deficit alone would close only half the gap, which is what the
%   later passes are for when the binding direction changes underneath.
ap = geo.internal.axesRectPoints(axH);
dataAspect = diff(xlim(axH)) / diff(ylim(axH));
give = deficit;
if isfinite(dataAspect) && dataAspect > 0 && ap(4) > 0 && ...
        dataAspect > ap(3) / ap(4)
    give = 2 * deficit;                 % width-bound: the map re-centres
end
lowest = ap0(2) + ap0(4) - floorFraction * ap0(4);
if ap(2) + give > lowest
    give = lowest - ap(2);
end
moved = give > 0;
if ~moved
    return
end
%   THE READ IS NON-MUTATING; ONLY THE WRITE SETS UNITS (PV-157). This is
%   reached only when the axes' immediate Parent IS a figure - the guard
%   in MAKEROOM - so setting Units to write is safe here. The READ goes
%   through the one authority, because a second way of asking where an
%   axes is is what that round removed. The FIGURE's units are not
%   touched at all: that round trip is the one PV-157 measured as not
%   being the identity, and PV-214 measured what it cost here.
prior = get(axH, 'Units');
restore = onCleanup(@() set(axH, 'Units', prior));
set(axH, 'Units', 'points');
set(axH, 'Position', [ap(1), ap(2) + give, ap(3), ap(4) - give]);
%   AND EVERY ELEMENT ALREADY ON THE MAP IS PUT WHERE THE NEW MAP PUTS
%   IT. The frame's band is derived from the axes rectangle, so a map
%   that just changed height wants it recomputed; the registry is the one
%   place that knows who is on this axes and how each redraws. This is
%   synchronous and renders nothing - a DRAWNOW here moves the geometry
%   the page is later computed from, measured at 44, 48 and 50 rows for
%   one source (R-062).
geo.internal.layout("update", ancestor(axH, 'figure'));
end

function h = measuredLineHeight(axH, fontName, fontSize)
%MEASUREDLINEHEIGHT  A line's height in points, read rather than assumed.
%   The probe carries an ascender, a descender and a bracket, so the
%   answer covers the tallest thing a tick label or an axis caption can
%   contain. It is created invisible, measured, and deleted on every
%   path - a layout computation may not leave anything on the figure.
probe = text('Parent', axH, 'Units', 'points', 'Position', [0 0], ...
    'String', "0123456789 [Ay]", 'FontName', fontName, ...
    'FontSize', fontSize, 'Visible', 'off');
cleanup = onCleanup(@() delete(probe));
e = get(probe, 'Extent');
h = e(4);
end

function [pos, posRaw, clearance, deficit] = anchorBox(box, over, geom, options)
%ANCHORBOX  Where the bar's axes goes, in figure points.
%   OVER is how far the graticule's labels reach past BOX on each side,
%   [left right bottom top]. Only the side this bar is going gets it: a
%   southoutside bar must clear the bottom label row and has no reason to
%   move sideways because a latitude label sticks out on the left.
%
%   CLEARANCE IS THE THIRD RETURN BECAUSE A CALLER LAYING OUT AROUND THE
%   BAR MUST NOT RE-DERIVE IT (PV-166). It is the room the bar needs on
%   its side of the anchor box: the gap, the label overhang it has to
%   clear, its own extent and the page margin. GEO.PANEL's first attempt
%   shortened its layout by GEOM.POSITION(4) plus a gap of its own, which
%   left out the overhang, and the clamp below then put the bar back at
%   the margin - the very defect this function documents. The constants
%   live here, once, and travel to the caller as a number.
gap = 8;
margin = 2;
%   THE BAR IS CENTRED, NOT THE BOX. With a cap reserved at one end and
%   not the other the two are not the same rectangle, and it is the
%   coloured strip a reader sees as the thing that should line up with
%   the map. Where both ends are padded equally - every symmetric case,
%   which is most of them - this is the same arithmetic as before.
if geom.IsHoriz
    alongMid = mean(geom.BarX);
else
    alongMid = mean(geom.BarY);
end
% PV-168. THE PLACEMENT IS THE SHARED GRAMMAR NOW, not a fourth copy of
% it. What the four cases below used to spell out - centre along the
% edge, clear it by the gap and the label overhang - is a reference
% point, a justification and an offset, which is what GEO.INTERNAL.
% ANCHORRECT was written for and what GMT spells the same way across
% -D, -L and -T.
%
% THE OFFSET CARRIES THE TWO TERMS THE GRAMMAR CANNOT KNOW. ALONGMID is
% the centre of the STRIP, which is not the centre of the item: labels
% and a title sit inside the same rectangle and push the bar off its
% own middle, so centring the rectangle would put the BAR off centre.
% And OVER is the graticule's label overhang, which is a property of
% the map rather than of either rectangle. Both are exactly what an
% offset is for.
%
% The result is arithmetically identical to the four cases it replaces -
% measured on all four locations before and after, to the digit, clamp
% included.
P = options.Place;
if P.Horizontal
    along = [geom.Width / 2 - alongMid, 0];
else
    along = [0, geom.Height / 2 - alongMid];
end
% The clearance terms belong to OUTSIDE placements only - a bar inside
% the map has no label row to clear - and to the edge(s) the code names,
% so a corner clears both.
edgeGap = [0 0];
if P.Outside
    if startsWith(P.Code, "B"), edgeGap(2) = -(gap + over(3)); end
    if startsWith(P.Code, "T"), edgeGap(2) =   gap + over(4);  end
    if endsWith(P.Code, "L"),   edgeGap(1) = -(gap + over(1)); end
    if endsWith(P.Code, "R"),   edgeGap(1) =   gap + over(2);  end
end
pos = geo.internal.anchorRect(box, [geom.Width, geom.Height], ...
    Reference = P.Code, Justify = P.Justify, Outside = P.Outside, ...
    Offset = along + edgeGap + P.Offset);
% KEEP IT ON THE FIGURE - AND THIS CLAMP IS A KNOWN DEFECT, PV-153.
% When the bar does not fit below the map, this silently overrides the
% clearance computed above and pushes the bar back INTO the graticule's
% label row. Measured on a 700x400 figure: the bar wanted y = -39.8 at
% FontSize 9, -52.9 at 14 and -69.8 at 20, and was clamped to 2.0 every
% time. On CI that is 20.4 points of overlap between the bar's "0" and
% the graticule's "0deg"; on Windows geo.map's default figure happens to
% leave enough room, which is why it passed there for a whole round.
%
% R4 forbids exactly this - refuse, report, or proceed having assumed
% nothing, and never degrade in silence. The repair is for the colorbar
% to MAKE room by shrinking the map axes rather than to be squeezed into
% it, and that changes map geometry in the ordinary case, so it is a
% scoped change with its own round rather than a line added here under
% time pressure. Until then the clamp stays, named, with its measurement,
% instead of looking like ordinary defensive code.
posRaw = pos;                           % BEFORE the clamp, for MAKEROOM
if ~P.Outside
    clearance = 0;                      % inside: nothing beyond the map
elseif startsWith(P.Code, "B")
    clearance = box(2) - posRaw(2) + margin;
elseif startsWith(P.Code, "T")
    clearance = posRaw(2) + geom.Height - (box(2) + box(4)) + margin;
elseif endsWith(P.Code, "L")
    clearance = box(1) - posRaw(1) + margin;
else
    clearance = posRaw(1) + geom.Width - (box(1) + box(3)) + margin;
end
% DEFICIT IS HOW FAR THE CLAMP HAD TO MOVE THE BAR, and it is reported
% rather than swallowed. A caller making room for the bar cannot get the
% amount right in one pass: the room it makes changes the tiles, the
% tiles redraw their graticule, and the label overhang the bar must
% clear changes with them. Measured on the five-map panel, the overhang
% was 7.89 points when the bar was built and 18.53 after the page grew,
% so a single pass under-reserved by 10.64 and the clamp silently ate
% it. With the deficit reported, the caller can make room again until
% this is zero, and "zero" is a measurement rather than a hope.
deficit = max([0, margin - posRaw(1), margin - posRaw(2)]);
pos(1) = max(pos(1), margin);
pos(2) = max(pos(2), margin);
end

function s = drawStrip(cbAx, geom, cmap)
%DRAWSTRIP  The colour ramp: ONE surface, not one patch per colour.
n = size(cmap, 1);
rgb = reshape(cmap, [1 n 3]);
% The edges run between the bar's OWN ends, which are no longer the
% axes' edges: a reserved cap sits outside them (PV-166).
if geom.IsHoriz
    edges = linspace(geom.BarX(1), geom.BarX(2), n + 1);
    [X, Y] = meshgrid(edges, geom.BarY);
else
    edges = linspace(geom.BarY(1), geom.BarY(2), n + 1);
    [Y, X] = meshgrid(edges, geom.BarX);
    % NOT transposed. PV-208: meshgrid(edges, BarX) still gives 2 rows by
    % n+1 columns - the transposition is in which coordinate varies along
    % the columns, not in the array's shape - so the faces are 1-by-n in
    % BOTH orientations and CData stays 1-by-n-by-3. A permute here made
    % it n-by-1-by-3, which MATLAB accepts as a deferred property set and
    % refuses at the next drawnow, ANYWHERE: the warning surfaced in
    % geo.graticule's collision pass in the next figure, and every
    % vertical bar drew an EMPTY strip - white, with ticks and labels -
    % while no test looked at its pixels.
end
s = surface('Parent', cbAx, 'XData', X, 'YData', Y, ...
    'ZData', zeros(size(X)), 'CData', rgb, ...
    'FaceColor', 'flat', 'EdgeColor', 'none', 'FaceLighting', 'none');
end

function [tickLine, labels] = drawTicks(cbAx, geom, cLim, options, which)
%DRAWTICKS  Every tick as ONE NaN-separated line; one text per number.
[main, sub] = tickValues(cLim, options);
[xa, ya, xb, yb] = tickEnds(geom, which, geom.TickLen);
[xsa, ysa, xsb, ysb] = tickEnds(geom, which, geom.TickLen * 0.6);

n = numel(main);
xs = NaN(1, 3 * n);
ys = xs;
for k = 1:n
    f = frac(main(k), cLim);
    p = f * geom.BarLength;
    [x1, y1] = along(geom, p, xa, ya);
    [x2, y2] = along(geom, p, xb, yb);
    xs(3 * k - 2:3 * k - 1) = [x1 x2];
    ys(3 * k - 2:3 * k - 1) = [y1 y2];
end
m = numel(sub);
xs2 = NaN(1, 3 * m);
ys2 = xs2;
for k = 1:m
    p = frac(sub(k), cLim) * geom.BarLength;
    [x1, y1] = along(geom, p, xsa, ysa);
    [x2, y2] = along(geom, p, xsb, ysb);
    xs2(3 * k - 2:3 * k - 1) = [x1 x2];
    ys2(3 * k - 2:3 * k - 1) = [y1 y2];
end
tickLine = line('Parent', cbAx, 'XData', [xs xs2], 'YData', [ys ys2], ...
    'Color', geo.internal.pageStyle("of", cbAx, "ink", options.Color), ...
    'LineWidth', 0.75);

labels = gobjects(1, n);
for k = 1:n
    p = frac(main(k), cLim) * geom.BarLength;
    [x2, y2] = along(geom, p, xb, yb);
    [ha, va] = numberAlignment(geom, which);
    off = geom.TickGap * signOf(which);
    if geom.IsHoriz
        labels(k) = text('Parent', cbAx, 'Position', [x2, y2 + off, 0], ...
            'String', sprintf('%g', main(k)), 'HorizontalAlignment', ha, ...
            'VerticalAlignment', va, 'FontName', options.FontName, ...
            'FontSize', options.FontSize, 'Clipping', 'off');
    else
        labels(k) = text('Parent', cbAx, 'Position', [x2 + off, y2, 0], ...
            'String', sprintf('%g', main(k)), 'HorizontalAlignment', ha, ...
            'VerticalAlignment', va, 'FontName', options.FontName, ...
            'FontSize', options.FontSize, 'Clipping', 'off');
    end
end
end

function [main, sub] = tickValues(cLim, options)
%TICKVALUES  Nice ticks, or block boundaries when discrete.
if ~isnan(options.DiscreteLevels)
    main = linspace(cLim(1), cLim(2), round(options.DiscreteLevels) + 1);
    nSub = 0;
else
    main = geo.niceTicks(cLim(1), cLim(2));
    nSub = 3;
end
if ~(isstring(options.Subticks) || ischar(options.Subticks))
    nSub = round(options.Subticks);
end
nGap = max(numel(main) - 1, 0);
sub = zeros(1, nSub * nGap);
for k = 1:nGap
    step = (main(k + 1) - main(k)) / (nSub + 1);
    sub((k - 1) * nSub + (1:nSub)) = main(k) + step * (1:nSub);
end
main = main(main >= cLim(1) - eps & main <= cLim(2) + eps);
end

function f = frac(v, cLim)
%FRAC  Where a value sits along the bar. THE one geometric claim.
f = (v - cLim(1)) / (cLim(2) - cLim(1));
end

function [xa, ya, xb, yb] = tickEnds(geom, which, len)
%TICKENDS  The two cross-bar coordinates a tick runs between.
s = signOf(which);
if s < 0
    base = geom.BarY(1);
    if ~geom.IsHoriz, base = geom.BarX(1); end
    a = base;
    b = base - len;
else
    base = geom.BarY(2);
    if ~geom.IsHoriz, base = geom.BarX(2); end
    a = base;
    b = base + len;
end
xa = a;  ya = a;  xb = b;  yb = b;
end

function [x, y] = along(geom, p, crossA, crossB) %#ok<INUSD>
%ALONG  A point at distance P along the bar, at cross-coordinate CROSSA.
%   P is measured from the bar's own start, which is BarX(1)/BarY(1) and
%   not the axes origin: PV-166 reserved a cap length in front of it.
if geom.IsHoriz
    x = geom.BarX(1) + p;
    y = crossA;
else
    x = crossA;
    y = geom.BarY(1) + p;
end
end

function s = signOf(which)
%SIGNOF  Primary ticks below/left of the bar, secondary above/right.
if which == "secondary"
    s = 1;
else
    s = -1;
end
end

function [ha, va] = numberAlignment(geom, which)
if geom.IsHoriz
    ha = 'center';
    if signOf(which) < 0, va = 'top'; else, va = 'bottom'; end
else
    va = 'middle';
    if signOf(which) < 0, ha = 'right'; else, ha = 'left'; end
end
end

function h = axisLabel(cbAx, geom, str, which, options)
%AXISLABEL  The bar's own caption, outside its numbers.
s = signOf(which);
off = geom.NumberBand + 2;
if geom.IsHoriz
    if s < 0
        y = geom.BarY(1) - off;
        va = 'top';
    else
        y = geom.BarY(2) + off;
        va = 'bottom';
    end
    h = text('Parent', cbAx, 'Position', [mean(geom.BarX), y, 0], ...
        'String', str, 'HorizontalAlignment', 'center', ...
        'VerticalAlignment', va, 'FontName', options.FontName, ...
        'FontSize', options.FontSize, 'Clipping', 'off');
else
    if s < 0
        x = geom.BarX(1) - off;
        va = 'bottom';
    else
        x = geom.BarX(2) + off;
        va = 'top';
    end
    h = text('Parent', cbAx, 'Position', [x, mean(geom.BarY), 0], ...
        'String', str, 'HorizontalAlignment', 'center', ...
        'VerticalAlignment', va, 'Rotation', 90, ...
        'FontName', options.FontName, 'FontSize', options.FontSize, ...
        'Clipping', 'off');
end
end

function caps = drawCaps(cbAx, axH, geom, cmap, cLim, options)
%DRAWCAPS  A triangle where the data continues past the bar.
%   "auto" is the whole point: a cap MEANS the data goes on beyond this
%   end, which is the GMT convention v1 cited and did not implement - it
%   drew both triangles whenever Arrows was on and only varied their
%   colour. A bar with nothing out of range grew two arrowheads
%   announcing that there was some.
caps = gobjects(1, 0);
% ONE ANSWER, ASKED ONCE. LAYOUTOF already asked CAPSWANTED to size the
% box; asking it again here rather than re-deriving the condition is what
% keeps the reserved rectangle and the drawn triangles in agreement.
[lo, hi] = capsWanted(axH, options);
if ~lo && ~hi
    return
end
if geom.IsHoriz
    mid = mean(geom.BarY);
    barLo = geom.BarX(1);
    barHi = geom.BarX(2);
else
    mid = mean(geom.BarX);
    barLo = geom.BarY(1);
    barHi = geom.BarY(2);
end
if lo
    caps(end + 1) = capPatch(cbAx, geom, barLo, -geom.CapLen, mid, ...
        cmap(1, :));
end
if hi
    caps(end + 1) = capPatch(cbAx, geom, barHi, geom.CapLen, mid, ...
        cmap(end, :));
end
end

function h = capPatch(cbAx, geom, atP, len, mid, colour)
%CAPPATCH  One isoceles triangle, apex pointing away from the bar.
if geom.IsHoriz
    x = [atP + len, atP, atP];
    y = [mid, geom.BarY(1), geom.BarY(2)];
else
    x = [mid, geom.BarX(1), geom.BarX(2)];
    y = [atP + len, atP, atP];
end
h = patch('Parent', cbAx, 'XData', x, 'YData', y, ...
    'FaceColor', colour, 'EdgeColor', [0 0 0], 'LineWidth', 1, ...
    'FaceLighting', 'none');
end

function reposition(axH, options)
%REPOSITION  Move the bar with the map, without redrawing its contents.
%   The bar's contents are its axes' children and scale with it, so a
%   resize sets one Position and the visibility of the numbers (PV-276). v1 deleted
%   and rebuilt every handle on every resize, which is why the handles it
%   returned were stale by the time anybody used them.
H = geo.internal.layout("data", axH, kindOf(options));
if isempty(H) || ~isgraphics(H.Axes)
    return
end
% An anchor the caller has since deleted is not an error here - a bar
% whose panel is being torn down should stop moving, not raise from a
% resize callback where nobody can catch it. ANCHORRECT falls back to
% AXH, and if that is gone too there is nothing to anchor against.
if ~isgraphics(axH)
    return
end
geom = layoutOf(axH, options, false);
set(H.Axes, 'Units', 'points', 'Position', geom.Position);
% The registry carries the CURRENT geometry, not the geometry the bar
% had when it was first drawn. A caller that makes room for the bar and
% then asks whether it is still clamped reads these two fields, and a
% stale answer would end its loop on the wrong pass.
H.Reserved = geom.Position;
H.Clearance = geom.Clearance;
H.Deficit = geom.Deficit;
H = thinNumbers(H);
geo.internal.layout("setData", axH, kindOf(options), H);
end

function data = dataArguments_colorbar(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Anchor (1,:) matlab.graphics.axis.Axes = matlab.graphics.axis.Axes.empty(1, 0)
end
end
