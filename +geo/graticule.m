function H = graticule(axH, varargin)
%GEO.GRATICULE  Meridians, parallels and their labels.
%
%   SYNTAX
%     H = GEO.GRATICULE(AX)
%     H = GEO.GRATICULE(AX, CRS)
%     H = GEO.GRATICULE(AX, CRS, Name, Value)
%
%   DESCRIPTION
%     Draws the graticule on an axes that already carries a GEO.BASEMAP,
%     at z = 3 on the documented ladder. With no CRS given it takes the
%     one the basemap used, so the two cannot disagree.
%
%     DENSIFICATION IS MEASURED, NOT ASSUMED, AND ADAPTIVE. v1 sampled
%     every graticule line at exactly 200 points regardless of projection
%     or extent, which is far too many for a 5-degree regional map and
%     visibly too few for a meridian near the rim of an azimuthal
%     projection, where the projected curvature is greatest. Here a line
%     is bisected only where its PROJECTED segments exceed 1/200 of the
%     map diagonal, so points land where the projection bends and nowhere
%     else. The criterion is a property of the drawn result rather than
%     of the input, and it is met by all nineteen projections. Measured
%     on a 2-degree global grid: a whole graticule costs a median of 913
%     points, 633 on equirectangular where nothing bends and 1533 on the
%     projection that bends most. The unqualified "about 1 800" this
%     paragraph used to give named no extent, so it could not be checked
%     and was not - PV-220.
%
%     A SEGMENT THAT WILL NOT SHRINK UNDER BISECTION IS A BRANCH CUT, and
%     is broken with a NaN rather than drawn across. That is what stops a
%     transverse Mercator meridian on the back of the cylinder - where
%     the atan2 giving y flips by exactly 2*pi - from being drawn as a
%     straight line across the whole map. See TRACELINE.
%
%     NOTHING CLIPS HERE EITHER. GEO.PROJECT returns NaN outside
%     CRS.Domain and MATLAB breaks a line at NaN, so the clip and the
%     gap convention are the same mechanism. v1 re-derived the visible
%     radius in three places and they drifted (F12).
%
%     LABELS ARE PLACED ANALYTICALLY, AND THIS REPLACES v1's HEURISTICS.
%     v1 estimated a label's direction from a finite-difference tangent,
%     then corrected it with a chain of special cases: an "edge bias", a
%     search for the boundary point farthest from the projection origin,
%     a frame-circle radius capped against a reference point computed by
%     a spherical destination formula, and a 1.05 snap tolerance deciding
%     whether a label belonged to the circle at all. Those interacted:
%     the azimuthal label defects in the v1 review were not one bug but
%     several, each of which had been repaired by adding another case.
%     Here a label sits at the LAST FINITE PROJECTED POINT of the line it
%     names - which is by construction where that line meets the edge of
%     the map, for every projection, with no table and no search - and is
%     pushed outward along the normal to the local boundary direction,
%     obtained from a central difference of GEO.PROJECT along the edge.
%
%     AN END LABEL IS JUSTIFIED INWARD RATHER THAN CENTRED, which is
%     what an ordinary MATLAB ruler does and what GMT's -B does. A
%     label centred on its tick hangs half its width past the edge of
%     its own map; in a panel that half points straight at the
%     neighbouring tile's first label across the seam, and two such
%     pairs overlapped by 1.22 pt and 0.48 pt on a three-tile row
%     (PV-198). A label that would overhang therefore ends AT its own
%     anchor instead of straddling it, and the outward push is re-read
%     for the ALIGNMENT chosen, so the text keeps the same clearance
%     from the frame either way - the step whose absence turned one
%     red point into two. Only a label that would ACTUALLY overhang is
%     touched, so a map without the defect is unchanged to the bit.
%
%     WHY GEO.UNPROJECT IS NOT IN THE PLACEMENT PATH. The handover
%     suggested placing labels through it. It is used in the TESTS
%     instead, to check that the anchor of the label reading "60E" really
%     does unproject to longitude 60. A placement computed with
%     GEO.UNPROJECT and then checked with GEO.UNPROJECT would be checked
%     against itself; used this way the two directions are independent,
%     which is the whole point of an inverse.
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes  An axes with a basemap.
%     crs  (1,1) struct  A GEO.CRS or a name. Defaults to the basemap's.
%
%   OPTIONS
%     StepLon     (1,1)         "auto"  Degrees, or "auto" for GEO.NICETICKS.
%     StepLat     (1,1)         "auto"
%     LonLimit    (1,2) double  []      Extent; defaults to the basemap's.
%     LatLimit    (1,2) double  []
%     Color       (1,3) double  []  Empty: the grid ink in force
%                 (PV-233), which is [0.35 0.35 0.35]
%     LineStyle   (1,1) string  "--"
%     LineWidth   (1,1) double  0.5
%     Labels      (1,1) logical true
%     GridStepLon  []       The interval the LINES are drawn on, degrees.
%     GridStepLat  []       EMPTY follows StepLon/StepLat, as it always
%                          has. GMT's g in -Ba10g5: labels every ten
%                          degrees, gridlines every five (PV-175). The
%                          band's own interval is GEO.FRAME's
%                          FrameStepLon/FrameStepLat.
%     GridCrossSize  []     Draw a CROSS of this many points at every
%                            grid intersection instead of continuous
%                            lines - GMT's MAP_GRID_CROSS_SIZE, whose own
%                            documentation says 0 means lines. EMPTY is
%                            lines. On a filled field the continuous
%                            graticule competes with the data everywhere;
%                            crosses give the same reference over a few
%                            dozen pixels (PV-179). Reported in Meridians
%                            as ONE object, because it is one line.
%     LabelSide     "auto"  "auto" | "outside" | "inside": which side of
%                            the boundary the annotations sit on.
%                            "auto" READS THE FRAME - an inside frame
%                            takes its labels in with it, which is the
%                            whole point of that type - and an explicit
%                            value is obeyed either way (PV-174).
%                            EVERY label goes in, including one whose
%                            tick coincides with the extent boundary -
%                            a pole on a cell-registered global grid,
%                            whose extent is exactly +/-90, so its
%                            anchor IS the map's corner. This help used
%                            to record two such labels as staying out.
%                            They never did: the raster puts them 14
%                            points inside the map, and what was outside
%                            was the MEASUREMENT (PV-215).
%     LabelFormat  "auto"    "auto" | "decimal" | "dm" | "dms" - GMT's
%                            FORMAT_GEO_MAP as a form. "auto" picks the
%                            coarsest form that writes EVERY tick exactly,
%                            so a global map stays in degrees and a
%                            two-degree window reads in minutes (PV-170).
%     LabelSign    "letters"  "letters" | "sign": E/W/N/S, or a minus.
%     LonLabelEdge   (1,1) string "bottom"  "bottom", "top", "both" or
%                                        "none" - PV-171.
%     LatLabelEdge   (1,1) string "left"    "left", "right", "both" or
%                                        "none" - PV-171.
%     LabelGap    (1,1) double  0.034   Fraction of the map diagonal.
%                                       Matches v1's default, which was
%                                       FrameThickness 0.012 + 0.022.
%     FontName    (1,1) string  ""  Empty: Helvetica.
%     FontSize    (1,1) double  []  Empty: derived from the axes by
%                GEO.INTERNAL.TEXTSTYLE (PV-173); a number is obeyed.
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Meridians  (1,:) Line   One object per meridian.
%          Parallels  (1,:) Line
%          Labels     (1,:) Text   Empty if Labels = false.
%          LabelValues (1,:) double  The longitude or latitude each
%                                SURVIVING label names, aligned with
%                                Labels element for element. **Read this
%                                rather than indexing Labels against
%                                LonTicks**: the collision pass removes
%                                labels, so positional correspondence
%                                between those two arrays is not
%                                guaranteed and broke silently once
%                                (PV-155). Two arrays that must be
%                                indexed together are one fact stated
%                                twice; this one travels with the labels.
%          LabelIsMeridian (1,:) logical  True where LabelValues is a
%                                longitude, false where it is a latitude.
%          LabelsOmitted (1,:) string  The labels NOT drawn because they
%                                would have overlapped one already
%                                placed. Empty on a projection where
%                                nothing collides. Meridian labels are
%                                kept and a colliding parallel label is
%                                dropped: at the pole of a
%                                pseudocylindrical projection the "left
%                                edge" is not an edge but the point the
%                                parallel has collapsed to, so that label
%                                has the least claim to the corner
%                                (PV-152).
%          LabelsHidden (1,1) logical  The figure was made smaller and the
%                                labels no longer all fit: those that
%                                collide are hidden until it grows again.
%          LonTicks   (1,:) double The degrees actually drawn.
%          LatTicks   (1,:) double
%          MaxSegment (1,1) double Longest projected segment, as a
%                                  fraction of the map diagonal. The
%                                  densification criterion, measured on
%                                  the result rather than promised.
%                                  Segments broken as branch cuts are
%                                  excluded, because a gap is not a
%                                  segment.
%
%   ACCURACY
%     Geometric, at TolGeom. On equirectangular the 0-degree meridian
%     projects to x = 0 exactly and its label anchor with it; that is
%     asserted at 1e-9 rather than at a drawing tolerance, because it is
%     arithmetic and not appearance. MaxSegment is asserted at or below
%     1/200 of the diagonal for ALL NINETEEN projections. Re-measured
%     PV-220: the worst is oblique Mercator at 0.0049973, which clears
%     1/200 = 0.005 by 0.05 per cent - the criterion is MET and it is
%     met narrowly, which the bare word "asserted" did not say. An
%     earlier version of this function excluded transverse Mercator from
%     that claim; the exclusion was wrong and is recorded in RECORDS.md
%     R-011 rather than quietly dropped.
%
%   ERRORS
%     geo:graticule:NoBasemap  - no CRS was given and the axes carries no
%                                basemap to take one from
%     geo:graticule:BadStep    - a step that is not positive and finite
%
%   EXAMPLE
%     G = geo.readGrid("builtin");
%     [~, ax] = geo.basemap(G, geo.crs("mollweide"));
%     H = geo.graticule(ax, StepLon = 30, StepLat = 15);
%     H.MaxSegment
%
%   LIMITATIONS
%     Labels go on one edge each, chosen by option, and are not moved out
%     of each other's way - the layout manager's collision avoidance is
%     for the corner annotations, not for a row of tick labels. On a
%     projection whose meridians converge to a point, labels at that edge
%     will crowd; put them on the equator instead by setting LatLimit,
%     or turn them off and place your own.
%
%     An end label is JUSTIFIED inward, not clamped. Where the anchor
%     itself falls outside the map's horizontal span - which it does
%     by 0.030047 data units at one measured corner - the label
%     follows it out. The guarantee is that the glyphs reach no
%     further than the anchor they name, not that they sit inside
%     XLim; the second is not achievable and was tried.
%
%   See also GEO.BASEMAP, GEO.FRAME, GEO.NICETICKS, GEO.UNPROJECT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    % PV-175. GMT's -B carries THREE intervals: annotation, frame and
    % grid. StepLon/StepLat are the ANNOTATION interval - what the
    % labels sit on - and GridStep is what the LINES are drawn on.
    % EMPTY means follow the annotation, which is what it has always
    % done (R5), so -Ba10g5 becomes StepLon = 10, GridStep = 5: labels
    % every ten degrees, gridlines every five. The frame's own interval
    % is geo.frame's FrameStep, for the same reason and by the same
    % rule; geo.niceTicks stays the one authority, so a step that is
    % "auto" anywhere is the same "auto" everywhere.
    % PV-179. GMT's MAP_GRID_CROSS_SIZE, and its own one-line trade:
    % "0 means draw continuous gridlines instead". On a filled
    % equivalent-water-height field a continuous graticule crosses the
    % data everywhere and competes with it; crosses at the intersections
    % give the same positional reference over a few dozen pixels. EMPTY
    % is continuous, which is what it has always drawn (R5).
    % PV-174. INSIDE. The annotations move with the frame's ticks: an
    % inside frame that kept its labels outside would defeat the whole
    % purpose, which is that nothing hangs outside the data extent.
    % EMPTY READS THE FRAME (R5): a graticule drawn on an axes whose
    % frame is inside follows it, and a caller who says so explicitly is
    % obeyed either way. One authority for the fact WHICH SIDE THE
    % ANNOTATIONS ARE ON, and it is the frame's Type.
    % EMPTY (R5, PV-233): the colour resolves through
    % GEO.INTERNAL.PAGESTYLE, which hands back today's literal unless a
    % page or an ink has been stated on this figure; a colour given
    % here is obeyed exactly, on any page.
    % PV-170. GMT's FORMAT_GEO_MAP, as two choices: the form - decimal
    % degrees, degrees and minutes, or degrees, minutes and seconds - and
    % the sign - hemisphere letters or a minus. "auto" picks the coarsest
    % form that writes EVERY tick exactly, so one map's labels agree.
    % EMPTY (R5, PV-173): size and face resolve through GEO.INTERNAL.TEXTSTYLE
    % from the axes unless the caller names them; a number or a face is obeyed.
    % EMPTY, not 9 (R5): an omission must be distinguishable from a
    % choice. Empty means "derive from the axes"; any number the caller
    % names is obeyed exactly, including 9.
end
arguments (Repeating)
    varargin
end
[options, ~, leading] = geo.internal.optionsEntry("graticule", string.empty, varargin, 1);
crs = leadingArguments_graticule(leading{:});
options.Color = geo.internal.pageStyle("of", axH, "grid", options.Color);
[options.FontSize, options.FontName] = geo.internal.textStyle(axH, "annotation", ...
    FontSize = options.FontSize, FontName = options.FontName);

[crs, lonLim, latLim, base] = geo.internal.elementExtent(axH, crs, ...
    LonLimit = options.LonLimit, LatLimit = options.LatLimit, ...
    ErrorId = "geo:graticule:NoBasemap");

% PV-164, the root. TargetCount was FIXED at 6, so a 523 pt map and a
% 151 pt map were given the same number of labels - the second could
% not hold them, they collided, and the collision pass DELETED some.
% Deleting is a symptom fix: which label goes depends on drawing order,
% not on cartography, and the reader loses a meridian for no stated
% reason. The step is chosen from the space that exists instead, so the
% labels that ARE drawn are evenly spaced and all of them survive.
[nLonWant, nLatWant] = labelBudget(axH, options);
lonTicks = resolveTicks(options.StepLon, lonLim, "StepLon", nLonWant);
latTicks = resolveTicks(options.StepLat, latLim, "StepLat", nLatWant);
% PV-175. The LINES follow GridStep where it is given, the annotation
% otherwise: a fancy frame that alternates every 5 degrees with labels
% every 10 is GMT's canonical -Ba10f5g5, and it could not be said here.
gridLon = lonTicks;
gridLat = latTicks;
if ~isempty(options.GridStepLon)
    gridLon = resolveTicks(options.GridStepLon, lonLim, "GridStepLon", nLonWant);
end
if ~isempty(options.GridStepLat)
    gridLat = resolveTicks(options.GridStepLat, latLim, "GridStepLat", nLatWant);
end

prior = geo.internal.layout("data", axH, "graticule");
if ~isempty(prior)
    delete(prior.All(isgraphics(prior.All)));
end

diag = mapDiagonal(axH, base);
target = diag / 200;

% PV-179. CROSSES OR LINES, not both: a cross at every intersection of
% the GRID intervals, drawn as one NaN-separated line so the count the
% figure census sees does not grow with the graticule.
crossPt = 0;
if ~isempty(options.GridCrossSize), crossPt = options.GridCrossSize; end
if crossPt > 0
    meridians = gridCrosses(axH, crs, gridLon, gridLat, crossPt, options);
    parallels = gobjects(1, 0);
    worst = 0;
else
nLon = numel(gridLon);
nLat = numel(gridLat);
meridians = gobjects(1, nLon);
parallels = gobjects(1, nLat);
worst = 0;
for k = 1:nLon
    [x, y, seg] = traceLine(repmat(gridLon(k), 1, 2), latLim, crs, target);
    worst = max(worst, seg);
    meridians(k) = drawLine(axH, x, y, options);
end
for k = 1:nLat
    [x, y, seg] = traceLine(lonLim, repmat(gridLat(k), 1, 2), crs, target);
    worst = max(worst, seg);
    parallels(k) = drawLine(axH, x, y, options);
end
end

labels = gobjects(1, 0);
dropped = strings(1, 0);
values = double.empty(1, 0);
isLon = false(1, 0);
spots = zeros(0, 4);
if options.Labels
    [labels, dropped, values, isLon, spots] = placeLabels(axH, crs, lonTicks, latTicks, lonLim, latLim, ...
        diag, options);
end

% LABELSOMITTED IS THE REPORT, AND IT IS DELIBERATELY NOT A WARNING.
% R4 offers three outcomes, and this is the third: proceed, saying what
% was done. A warning was written first and withdrawn, because on a
% pseudocylindrical projection the extreme parallel and the seam meridian
% meet at the same corner on almost every GLOBAL map - so the warning
% would have fired on the toolbox's most ordinary call, taught its users
% to silence the identifier, and put a permanent entry in a warning
% inventory whose whole value is that it is empty.
H = struct('Meridians', meridians, 'Parallels', parallels, ...
    'Labels', labels, 'LonTicks', lonTicks, 'LatTicks', latTicks, ...
    'MaxSegment', worst / max(diag, eps), 'LabelsOmitted', dropped, ...
    'LabelValues', values, 'LabelIsMeridian', isLon, ...
    'LabelsHidden', false, 'All', [meridians, parallels, labels]);

geo.internal.layout("register", axH, "graticule", ...
    @(a) relabel(a, spots, isLon, diag, options));
geo.internal.layout("setData", axH, "graticule", H);
end

% ======================================================================
function [nLon, nLat] = labelBudget(axH, options)
%LABELBUDGET  How many labels the axes can hold, MEASURED (R3).
%   A label needs its own width plus a gap before the next one starts.
%   Both are read from a probe drawn in this axes with this font, not
%   assumed from a character count, because the font, the string and
%   the axes scale all move the answer. "180 W" is the widest label the
%   formatters produce, so it sets the budget for every one of them.
probe = text('Parent', axH, 'String', "180" + char(176) + "W", ...
    'FontName', options.FontName, 'FontSize', options.FontSize, ...
    'Units', 'points', 'Position', [0 0], 'Visible', 'off');
cleanup = onCleanup(@() delete(probe));
e = get(probe, 'Extent');
% PV-157, third leak. This read used to set the AXES' Units to points
% and put them back; on a TILEDLAYOUT-managed axes that toggle flushes
% a pending relayout and the axes being read keeps the stale rectangle,
% so the first tile measured came back a different size from its
% siblings. GEO.MAP dispatches this function and GEO.PANEL builds tiles
% of maps, so this site runs in exactly that case.
pos = geo.internal.plotBoxPoints(axH);
% 1.6 x the label pitch: the label itself plus a clear gap. Below that
% two labels read as one word, which is what a 12 x 24 panel showed.
nLon = floor(pos(3) / max(1.6 * e(3), eps));
nLat = floor(pos(4) / max(2.4 * e(4), eps));
% Never fewer than two - a map with one labelled meridian states less
% than it must - and never more than the six the toolbox has always
% used on a full-size figure, so large maps are unchanged.
nLon = min(max(nLon, 2), 6);
nLat = min(max(nLat, 2), 6);
end

function ticks = resolveTicks(step, lim, what, targetCount)
%RESOLVETICKS  Multiples of the step inside the extent.
arguments
    step
    lim (1,2) double
    what (1,1) string
    targetCount (1,1) double {mustBePositive} = 6
end
if isstring(step) || ischar(step)
    if string(step) ~= "auto"
        error('geo:graticule:BadStep', ...
            '%s must be a positive number or "auto"; got "%s".', ...
            what, string(step));
    end
    ticks = geo.niceTicks(lim(1), lim(2), Mode = "graticule", ...
        TargetCount = targetCount);
    return
end
if ~isscalar(step) || ~isfinite(step) || step <= 0
    error('geo:graticule:BadStep', ...
        '%s must be a positive finite scalar or "auto".', what);
end
ticks = ceil(lim(1) / step) * step : step : floor(lim(2) / step) * step;
end

function d = mapDiagonal(axH, base)
%MAPDIAGONAL  Bounding-box diagonal of the map, in projected units.
%   Taken from the basemap's PRISTINE limits when there is one, so that a
%   frame drawn earlier - which widens the axes - cannot change the
%   densification criterion and make a redraw disagree with the original.
if isempty(base)
    d = hypot(diff(xlim(axH)), diff(ylim(axH)));
else
    d = hypot(diff(base.DataLimits.XLim), diff(base.DataLimits.YLim));
end
if ~isfinite(d) || d <= 0
    d = 1;
end
end

function [x, y, seg] = traceLine(lonEnds, latEnds, crs, target)
%TRACELINE  A graticule line, densified where it bends, cut where it jumps.
%   The work is GEO.INTERNAL.PROJECTPOLYLINE's; this only says that a
%   generated line may be densified, which a data polyline may not. See
%   that function for why a segment that will not shrink is a cut.
%
%   SEEDED EVERY 5 DEGREES, NOT WITH THE TWO ENDS ALONE (PV-267). The
%   refinement only halves a segment that is too long ON THE MAP, and the
%   two ends say nothing about the line between them: +180 folds onto
%   -180, so a whole parallel had length zero, was never halved, and was
%   missing from every global map; and a line whose ends are both outside
%   the domain was dropped with whatever part of it is visible. Five
%   degrees is a sampling choice, not a tolerance: the refinement still
%   decides the final spacing, and only an arc shorter than 5 degrees
%   between two seeds outside the domain can still be missed.
span = max(abs(diff(lonEnds)), abs(diff(latEnds)));
n = max(2, ceil(span / 5) + 1);
[x, y, info] = geo.internal.projectPolyline( ...
    linspace(lonEnds(1), lonEnds(2), n), ...
    linspace(latEnds(1), latEnds(2), n), crs, ...
    Target = target, Densify = true);
seg = info.MaxSegment;
end

function h = gridCrosses(axH, crs, gridLon, gridLat, sizePt, options)
%GRIDCROSSES  A cross at every graticule intersection (PV-179).
%   ONE NaN-separated line, not one object per cross: a 10-by-7 grid is
%   70 crosses and 140 strokes, and the figure census counts objects.
%   The arms are sizePt long in FIGURE POINTS, converted through the
%   axes so a cross is the same size on the page whatever the extent -
%   which is what MAP_GRID_CROSS_SIZE means.
p = geo.internal.plotBoxPoints(axH);
sx = sizePt / 2 * diff(axH.XLim) / p(3);
sy = sizePt / 2 * diff(axH.YLim) / p(4);
[LON, LAT] = meshgrid(gridLon, gridLat);
[x, y] = geo.project(LON(:).', LAT(:).', crs);
ok = isfinite(x) & isfinite(y);
x = x(ok);  y = y(ok);
n = numel(x);
X = nan(6, n);
Y = nan(6, n);
X(1, :) = x - sx;  X(2, :) = x + sx;
Y(1, :) = y;       Y(2, :) = y;
X(4, :) = x;       X(5, :) = x;
Y(4, :) = y - sy;  Y(5, :) = y + sy;
% Solid, whatever LineStyle the gridlines use: a dashed cross is four
% dots. The colour and width are the graticule's.
h = line('Parent', axH, 'XData', X(:).', 'YData', Y(:).', ...
    'ZData', 3 * ones(1, numel(X)), 'Color', options.Color, ...
    'LineStyle', '-', 'LineWidth', options.LineWidth);
end

function h = drawLine(axH, x, y, options)
%DRAWLINE  One line object at z = 3. NaN breaks it; that is the clip.
h = line('Parent', axH, 'XData', x, 'YData', y, ...
    'ZData', 3 * ones(size(x)), ...
    'Color', options.Color, 'LineStyle', options.LineStyle, ...
    'LineWidth', options.LineWidth);
end

function relabel(axH, spots, isLon, diag, options)
%RELABEL  On resize, put every label back at its gap from the map.
%   PV-276. The gap is a length on the page and the label is placed in
%   data units, so a map that changes size leaves its labels at the wrong
%   distance: in the frame when it shrinks, adrift when it grows. The text
%   objects are moved, not drawn again. Where the smaller map can no
%   longer hold them all, the ones that collide are HIDDEN and not
%   deleted, and come back when there is room; H.LabelsHidden says so.
H = geo.internal.layout("data", axH, "graticule");
if isempty(H) || isempty(H.Labels) || ~all(isgraphics(H.Labels, 'text'))
    return
end
gap = max(options.LabelGap * diag, minimumGap(axH, options));
span = xlim(axH);
for k = 1:numel(H.Labels)
    bound = [];
    if isLon(k), bound = span; end
    settle(H.Labels(k), spots(k, :), gap, bound);
end
% A label the caller has hidden stays hidden: visibility is written only
% where this function has something to hide or to bring back.
if H.LabelsHidden
    set(H.Labels, 'Visible', 'on');
end
keep = clearOfEachOther(geo.internal.textRects(H.Labels));
H.LabelsHidden = ~all(keep);
set(H.Labels(~keep), 'Visible', 'off');
geo.internal.layout("setData", axH, "graticule", H);
end

function [labels, dropped, values, isLon, spots] = placeLabels(axH, crs, lonTicks, latTicks, lonLim, latLim, ...
                              diag, options)
%PLACELABELS  One label per tick, on the chosen edge, pushed outward.
%   PV-164. The gap was PURELY a fraction of the map diagonal, which is
%   a length in DATA units, while the font is a size in POINTS. Measured
%   on this machine, one call, two axes sizes:
%
%       axes 523 x 341 pt : text 13.49 pt, gap 25.64 pt -> 1.90 x
%       axes 151 x  98 pt : text 13.51 pt, gap  7.40 pt -> 0.55 x
%
%   The text does not shrink with the axes; the gap does. Below about
%   one text height the label crosses the frame and lands INSIDE the
%   map - which is what a 12 x 24 panel of tiles showed on every tile.
%   So the fraction becomes a FLOOR expressed in points and converted
%   back through the axes' own scale: large maps keep the behaviour
%   they have (the fraction still wins there, as the numbers above
%   show), small ones stop writing into their own frame.
fmt = resolveFormat(options.LabelFormat, [lonTicks(:); latTicks(:)]);
% PV-174. Which side, from the frame if nothing was said.
side = options.LabelSide;
if side == "auto"
    side = "outside";
    fr = geo.internal.layout("data", axH, "frame");
    if ~isempty(fr) && isfield(fr, 'Type') && fr.Type == "inside"
        side = "inside";
    end
end
inward = side == "inside";
gap = max(options.LabelGap * diag, minimumGap(axH, options));

% PV-198. The bound the meridian labels are justified against, read
% ONCE and before any of them is drawn, so all of them are justified
% against the same span and no second reading of it exists (R1).
lonSpan = xlim(axH);

% PV-171. EACH AXIS NOW ANNOTATES A LIST OF EDGES, not one. GMT's -B
% takes any subset of WSEN, and the shape that was here - exactly one
% edge per axis, never both, never none - is what a panel could not
% express: every interior tile repeated the latitude labels its
% neighbour already carried, and on hosted CI two of those pairs
% overlapped across the tile boundary (V17).
%
% SPELLED PER AXIS RATHER THAN AS A WSEN STRING, deliberately. A single
% LabelEdges = "WS" beside these two options would be a second authority
% for one fact, and replacing them outright is a breaking rename for no
% gain - bottom/top/both/none crossed with left/right/both/none already
% reaches all sixteen combinations WSEN can spell.
lonEdges = edgeList(options.LonLabelEdge, ["bottom" "top"]);
latEdges = edgeList(options.LatLabelEdge, ["left" "right"]);

nSlots = numel(lonEdges) * numel(lonTicks) + numel(latEdges) * numel(latTicks);
labels = gobjects(1, nSlots);
values = nan(1, nSlots);
isLon = false(1, nSlots);
spots = nan(nSlots, 4);
m = 0;
mLon = 0;
for e = lonEdges
    if e == "bottom"
        lonEdgeLat = latLim(1);
    else
        lonEdgeLat = latLim(2);
    end
    for k = 1:numel(lonTicks)
        % Anchor: where this meridian meets the edge. Direction: along
        % the PARALLEL at that edge, because the label is pushed off the
        % boundary it sits on, not along the line it names.
        [px, py] = anchorOnEdge(lonTicks(k), lonEdgeLat, crs, ...
            [lonTicks(k) lonTicks(k)], [latLim(1) latLim(2)], e);
        if ~isfinite(px)
            continue
        end
        [nx, ny] = outwardNormal(@(u) deal(u, lonEdgeLat), lonTicks(k), ...
            crs, px, py, lonLim, latLim);
        m = m + 1;
        mLon = mLon + 1;
        [inx, iny] = inwardIf(nx, ny, px, py, crs, lonLim, latLim, inward);
        spots(m, :) = [px, py, inx, iny];
        labels(m) = drawLabel(axH, ...
            formatLon(lonTicks(k), fmt, options.LabelSign), options);
        settle(labels(m), spots(m, :), gap, lonSpan);
        values(m) = lonTicks(k);
        isLon(m) = true;
    end
end
for e = latEdges
    if e == "left"
        latEdgeLon = lonLim(1);
    else
        latEdgeLon = lonLim(2);
    end
    for k = 1:numel(latTicks)
        [px, py] = anchorOnEdge(latEdgeLon, latTicks(k), crs, ...
            [lonLim(1) lonLim(2)], [latTicks(k) latTicks(k)], e);
        if ~isfinite(px)
            continue
        end
        [nx, ny] = outwardNormal(@(u) deal(latEdgeLon, u), latTicks(k), ...
            crs, px, py, lonLim, latLim);
        [inx, iny] = inwardIf(nx, ny, px, py, crs, lonLim, latLim, inward);
        m = m + 1;
        spots(m, :) = [px, py, inx, iny];
        labels(m) = drawLabel(axH, ...
            formatLat(latTicks(k), fmt, options.LabelSign), options);
        settle(labels(m), spots(m, :), gap, []);
        values(m) = latTicks(k);
        isLon(m) = false;
    end
end
labels = labels(1:m);
values = values(1:m);
isLon = isLon(1:m);
% mLon, NOT numel(lonTicks): a tick can fail to project and a tick can
% now appear on two edges, so the split index must be COUNTED as the
% labels are placed rather than inferred from the tick vector.
[labels, dropped, keep] = resolveCollisions(labels, mLon);
values = values(keep);
isLon = isLon(keep);
spots = spots(keep, :);
end

function edges = edgeList(choice, pair)
%EDGELIST  The concrete edges an axis annotates, from its option.
%   "none" returns EMPTY, which is a list the loops below handle without
%   a special case - the alternative was a guard at every use site.
switch choice
    case "none"
        edges = strings(1, 0);
    case "both"
        edges = pair;
    otherwise
        edges = choice;
end
end

function gap = minimumGap(axH, options)
%MINIMUMGAP  The smallest gap that keeps a label out of the frame,
%   in DATA units, derived from the rendered text height rather than
%   declared (R3). Half a text height clears the baseline, plus the
%   frame's own band, plus a hair so the two never touch.
%
%   PV-157, fourth leak, and the same repair as LABELBUDGET's: the
%   rectangle is read without touching the axes, so a tile cannot be
%   left a different size from its siblings by having been measured.
pos = geo.internal.axesRectPoints(axH);
yl = ylim(axH);
if pos(4) <= 0 || diff(yl) <= 0
    gap = 0;
    return
end
% The map is fitted by ASPECT RATIO, so it does not fill the axes in
% both directions: the effective scale is set by whichever direction
% binds. Using the height alone under-reads it by 2.6x here (measured:
% floor asked for 6.75 pt and delivered 2.60), which is why the first
% version of this repair only closed 40% of the gap.
xl = xlim(axH);
dataPerPoint = max(diff(xl) / pos(3), diff(yl) / pos(4));
% The frame band is 0.012 of the diagonal (geo.frame's own default);
% a label must clear it, not sit on it.
frameBand = 0.012 * hypot(diff(xl), diff(yl));
gap = 0.75 * options.FontSize * dataPerPoint + frameBand;
end

function [labels, dropped, keep] = resolveCollisions(labels, nLon)
%RESOLVECOLLISIONS  Delete a label that lands on one already placed.
%   PV-152. PLACELABELS pushed every label outward and compared it to
%   nothing, so on Robinson "90S" and "180" overlapped by 12.4 x 9.6
%   points in the toolbox's own showcase call - and 518 green tests did
%   not see it, because every graphics assertion here measures ONE
%   element against its own claim and none compares two to each other.
%
%   EARLIER LABELS WIN, and meridians are placed first, so a parallel
%   label loses the corner to a meridian. The asymmetry is deliberate and is what a
%   cartographer does by hand: on a pseudocylindrical projection the
%   "left edge" at the pole is not an edge, it is the point the parallel
%   has collapsed to, so the parallel label there is the one with least
%   claim to the corner. Where nothing collides - equirectangular, where
%   the pole is a full line - nothing is dropped and this pass is a
%   no-op.
%
%   DELETING AND NOT SLIDING. Sliding a parallel label along the edge
%   moves it away from the parallel it names, which is a label that lies
%   rather than a label that is missing.
dropped = strings(1, 0);
keep = true(1, numel(labels));
if numel(labels) < 2
    return
end
keep = clearOfEachOther(geo.internal.textRects(labels));   % which settles the layout

% F13: nothing grows in a loop inside +geo, and the audit enforces it.
% One pass decides, one reports, one deletes - and the report is taken
% BEFORE the delete, because a deleted handle has no String to read.
gone = find(~keep);
dropped = strings(1, numel(gone));
for i = 1:numel(gone)
    dropped(i) = string(labels(gone(i)).String);
end
delete(labels(gone));
labels = labels(keep);
end

function keep = clearOfEachOther(rects)
%CLEAROFEACHOTHER  Which labels stay: an earlier one always wins.
keep = true(1, size(rects, 1));
% EVERY label is a candidate, not only the parallels. The first version
% of this pass started at nLon + 1, on the reasoning that meridians win
% the corner - which is true and is still true, because they are placed
% first and an earlier label always wins. But it left two MERIDIAN
% labels free to overlap each other, which they do on a small axes, and
% the rule the suite asserts is that no two SURVIVING labels overlap.
% The implementation was weaker than the claim; this is the claim.
for k = 2:size(rects, 1)
    if any(isnan(rects(k, :)))
        continue
    end
    for j = find(keep(1:k - 1))
        if any(isnan(rects(j, :)))
            continue
        end
        ox = min(rects(k,1) + rects(k,3), rects(j,1) + rects(j,3)) ...
             - max(rects(k,1), rects(j,1));
        oy = min(rects(k,2) + rects(k,4), rects(j,2) + rects(j,4)) ...
             - max(rects(k,2), rects(j,2));
        if ox > 0 && oy > 0
            keep(k) = false;
            break
        end
    end
end
end

function [px, py] = anchorOnEdge(lonAt, latAt, crs, lonSpan, latSpan, edge)
%ANCHORONEDGE  The point where a graticule line meets the map's edge.
%   Tried directly first. If the nominal edge point is outside the
%   projection's domain - the usual case on an azimuthal projection,
%   where the map ends at a horizon circle and not at a latitude - walk
%   the line and take the LAST FINITE point instead. That is the edge, by
%   construction, without a visible-radius table and without a search for
%   the farthest point from the origin.
% Label anchors and edge tangents are all points ON the boundary, so
% they take the same closed window the ring does. Left on the default
% they fold +180 onto -180 and a label for the eastern rim is placed on
% the western one (PV-145).
[px, py] = geo.project(lonAt, latAt, crs, Window = "closed");
if isfinite(px) && isfinite(py)
    return
end
n = 256;
lonV = linspace(lonSpan(1), lonSpan(2), n);
latV = linspace(latSpan(1), latSpan(2), n);
[x, y] = geo.project(lonV, latV, crs, Window = "closed");
ok = find(isfinite(x) & isfinite(y));
if isempty(ok)
    px = NaN;
    py = NaN;
    return
end
if edge == "bottom" || edge == "left"
    pick = ok(1);
else
    pick = ok(end);
end
px = x(pick);
py = y(pick);
end

function [nx, ny] = outwardNormal(edgePoint, u, crs, px, py, lonLim, latLim)
%OUTWARDNORMAL  Unit normal to the boundary at (px,py), pointing outward.
%   The tangent is a CENTRAL difference of GEO.PROJECT along the edge, so
%   it is the projection's true local direction and not an approximation
%   of one. Outward is decided by the sign against the map centroid,
%   which needs no knowledge of which edge this is.
h = 0.25;                               % degrees, half-step
[lonA, latA] = edgePoint(u - h);
[lonB, latB] = edgePoint(u + h);
[xa, ya] = geo.project(lonA, min(max(latA, -90), 90), crs, ...
    Window = "closed");
[xb, yb] = geo.project(lonB, min(max(latB, -90), 90), crs, ...
    Window = "closed");
tx = xb - xa;
ty = yb - ya;
if ~isfinite(tx) || ~isfinite(ty) || hypot(tx, ty) < 1e-12
    % Degenerate edge - a meridian converging to a pole, say. Push
    % radially from the centroid, which is always defined.
    [cx, cy] = mapCentroid(crs, lonLim, latLim);
    tx = px - cx;
    ty = py - cy;
    r = hypot(tx, ty);
    if r < 1e-12
        nx = 0;
        ny = -1;
        return
    end
    nx = tx / r;
    ny = ty / r;
    return
end
r = hypot(tx, ty);
nx = -ty / r;
ny = tx / r;
[cx, cy] = mapCentroid(crs, lonLim, latLim);
if nx * (px - cx) + ny * (py - cy) < 0
    nx = -nx;
    ny = -ny;
end
end

function [cx, cy] = mapCentroid(crs, lonLim, latLim)
%MAPCENTROID  Mean of the projected extent corners, NaNs dropped.
[x, y] = geo.project([lonLim(1) lonLim(2) lonLim(2) lonLim(1)], ...
    [latLim(1) latLim(1) latLim(2) latLim(2)], crs, Window = "closed");
ok = isfinite(x) & isfinite(y);
if ~any(ok)
    cx = 0;
    cy = 0;
    return
end
cx = mean(x(ok));
cy = mean(y(ok));
end

function settle(h, spot, gap, justifySpan)
%SETTLE  Justify a label inward and push it clear of the frame.
%   SPOT is [px py nx ny]: the anchor on the boundary and the normal there.
%   PV-164, second finding, and the one the first repair missed. The
%   gap is measured from the ANCHOR along the outward normal, but
%   DRAWLABEL centres the text on that point, so half the rectangle
%   extends back TOWARDS the boundary. On a straight edge that half is
%   the text height and the gap floor covers it; on a SLANTED edge -
%   and in a polar fan every edge is slanted - the rectangle is still
%   axis-aligned while the boundary is not, so a corner reaches into
%   the frame while the anchor is comfortably outside. Measured on one
%   polar-stereographic tile: 9 of 10 labels overlapped a frame band.
%
%   The exact correction is the rectangle's SUPPORT along the normal,
%   which places the near edge of the text at the gap rather than its
%   centre. Width and height are read from the rendered object (R3),
%   because the string, the font and the axes scale all change them.
%
%   PV-198. JUSTIFYSPAN is the horizontal span this label's glyphs may
%   not reach past, or EMPTY for a label that has no such bound. Empty
%   rather than a flag beside a span, so an omission is distinguishable
%   from a choice (R5): a parallel's label sits outside the map's span
%   BY DESIGN - that is what its gap is for - and giving it a bound
%   would push it back onto the frame it was just pushed off.
%
%   THE ANCHOR IS THE BOUND, NOT THE SPAN, because the span is not
%   always reachable. Measured on the panel case: the westernmost
%   anchor sits 0.030047 data units OUTSIDE XLim, so no alignment can
%   put its glyphs inside it and an invariant demanding that is
%   unachievable. What IS achievable, and is what the seam needs, is
%   that the glyphs reach no further out than the anchor they name.
%
%   AND THE SUPPORT IS RE-READ FOR THE ALIGNMENT CHOSEN, which is the
%   step the first attempt at this missed. Justifying moves the block
%   to one side of the anchor, so on a slanted edge its reach BACK
%   along the normal grows from |nx|*w/2 to |nx|*w and it lands on the
%   frame it was clear of. Measured on the polar tile, 75W: clearance
%   0.0259729 centred against 0.0129272 justified without this step -
%   3.94 pt of a 7.84 pt gap given away, which is how the first
%   attempt turned one red point into two. NORMALSUPPORT takes the
%   alignment, so the near edge sits at the gap whichever side of the
%   anchor the glyphs occupy.
px = spot(1);
py = spot(2);
nx = spot(3);
ny = spot(4);
e = get(h, 'Extent');
w = e(3);
align = "center";
if ~isempty(justifySpan)
    % Decided on the CENTRED placement - where this label would have
    % gone - and applied to the final one. A block wider than the map
    % overhangs both ends; the right is taken and the left then
    % overhangs by decision rather than silently.
    cx = px + (gap + normalSupport(align, nx, ny, w, e(4))) * nx;
    if cx + 0.5 * w > max(justifySpan(2), cx)
        align = "right";
    elseif cx - 0.5 * w < min(justifySpan(1), cx)
        align = "left";
    end
end
set(h, 'HorizontalAlignment', char(align));
support = normalSupport(align, nx, ny, w, e(4));
set(h, 'Position', [px + (gap + support) * nx, ...
                    py + (gap + support) * ny, 3]);
end

function [nx, ny] = inwardIf(nx, ny, px, py, crs, lonLim, latLim, inward)
%INWARDIF  For an inside frame, the normal that points INTO the map.
%   NOT a negation of the outward normal, which was the first attempt
%   and failed at exactly the place it had to hold: at a pole on an
%   equirectangular map the latitude label's anchor IS the boundary
%   corner, the edge geometry degenerates there, and OUTWARDNORMAL
%   returns a sign that already points inward - so negating it sent
%   90N and 90S back out, 2 of 20, while the other 18 went in.
%
%   Measured before this: 90N at y 544.4..556.8 with the map top at
%   542.1. Deciding by GEOMETRY instead - the sign that carries the
%   label towards the map's centroid, which MAPCENTROID already
%   computes for the outward normal itself - is right at a corner and
%   at every ordinary edge, because a normal pointing away from the
%   centroid is what outward MEANS.
if ~inward
    return
end
[cx, cy] = mapCentroid(crs, lonLim, latLim);
if (cx - px) * nx + (cy - py) * ny < 0
    nx = -nx;
    ny = -ny;
end
end

function s = normalSupport(align, nx, ny, w, ht)
%NORMALSUPPORT  How far the glyph block reaches back along the normal.
%   The support of the block in the direction -N, which is what
%   SETTLE adds to the gap so the NEAR edge of the text sits AT the
%   gap. The block spans dx in [-w/2, w/2] centred, [0, w]
%   left-justified and [-w, 0] right-justified, and dy in [-ht/2,
%   ht/2] for the middle vertical alignment DRAWLABEL sets; the
%   support is the largest -(dx*nx + dy*ny) over that rectangle, which
%   separates into the two terms below. The centred case is
%   0.5*(|nx|*w + |ny|*ht) - the expression this replaced - so a label
%   that is not justified keeps its position to the bit.
switch align
    case "left"
        s = w * max(-nx, 0);
    case "right"
        s = w * max(nx, 0);
    otherwise
        s = 0.5 * abs(nx) * w;
end
s = s + 0.5 * abs(ny) * ht;
end

function h = drawLabel(axH, str, options)
%DRAWLABEL  The text object; SETTLE decides where it goes.
h = text('Parent', axH, 'Position', [0 0 3], 'String', str, ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'FontName', options.FontName, 'FontSize', options.FontSize, ...
    'Color', geo.internal.pageStyle("of", axH, "ink"), ...
    'Clipping', 'off');
end

function fmt = resolveFormat(want, ticks)
%RESOLVEFORMAT  "auto" is the coarsest form that writes every tick
%   exactly - decimal for whole degrees, minutes if they all end on a
%   minute, seconds otherwise - so one map's labels read alike.
if want ~= "auto"
    fmt = want;
elseif all(abs(ticks - round(ticks)) < 1e-9)
    fmt = "decimal";
elseif all(abs(ticks * 60 - round(ticks * 60)) < 1e-9)
    fmt = "dm";
else
    fmt = "dms";
end
end

function s = formatAngle(a, fmt)
%FORMATANGLE  A non-negative angle in the requested form.
switch fmt
    case "decimal"
        s = trimNumber(a) + char(176);
    case "dm"
        d = floor(a + 1e-9);
        m = round((a - d) * 60);
        if m == 60, d = d + 1; m = 0; end
        s = sprintf("%d%s%02d'", d, char(176), m);
    otherwise
        d = floor(a + 1e-9);
        rest = (a - d) * 60;
        m = floor(rest + 1e-9);
        sec = round((rest - m) * 60);
        if sec == 60, m = m + 1; sec = 0; end
        if m == 60, d = d + 1; m = 0; end
        s = sprintf("%d%s%02d'%02d""", d, char(176), m, sec);
end
end

function s = formatLon(v, fmt, sign)
%FORMATLON  Degrees east or west, with the seam written as 180.
w = mod(v + 180, 360) - 180;
if abs(abs(w) - 180) < 1e-9
    s = formatAngle(180, fmt);
elseif abs(w) < 1e-9
    s = formatAngle(0, fmt);
elseif sign == "sign"
    s = formatAngle(abs(w), fmt);
    if w < 0, s = "-" + s; end
elseif w > 0
    s = formatAngle(w, fmt) + "E";
else
    s = formatAngle(-w, fmt) + "W";
end
end

function s = formatLat(v, fmt, sign)
if abs(v) < 1e-9
    s = formatAngle(0, fmt);
elseif sign == "sign"
    s = formatAngle(abs(v), fmt);
    if v < 0, s = "-" + s; end
elseif v > 0
    s = formatAngle(v, fmt) + "N";
else
    s = formatAngle(-v, fmt) + "S";
end
end

function s = trimNumber(v)
%TRIMNUMBER  Shortest exact-looking form: 30, not 30.0000.
if abs(v - round(v)) < 1e-9
    s = string(round(v));
else
    s = string(round(v, 4));
end
end

function crs = leadingArguments_graticule(crs)
% The optional positional arguments, as the arguments block declared them.
arguments
    crs = []
end
end
