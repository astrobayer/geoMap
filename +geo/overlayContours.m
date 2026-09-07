function H = overlayContours(axH, G, crs, options)
%GEO.OVERLAYCONTOURS  Contour lines of a field, projected and broken.
%
%   SYNTAX
%     H = GEO.OVERLAYCONTOURS(AX, G)
%     H = GEO.OVERLAYCONTOURS(AX, G, CRS)
%     H = GEO.OVERLAYCONTOURS(AX, G, CRS, Name, Value)
%
%   DESCRIPTION
%     Contours are computed by MATLAB's own CONTOURC on the lon/lat grid,
%     so the vertices come back in degrees, and are then projected like
%     every other polyline in the toolbox. At z = 1: above the raster,
%     below everything else, because a contour describes the field it is
%     drawn on rather than annotating the map.
%
%     THE JUMP HEURISTICS ARE GONE, and there were two of them. v1 broke
%     a contour first on a longitude difference above 180 and then again
%     on a projected-distance threshold of `min(0.5*diag, max(30*medSeg,
%     0.02*diag))` - three tuned constants and a median, described in its
%     own comments as "belt-and-suspenders". Both passes existed to catch
%     the same class of error: a segment drawn straight across the map
%     because its two ends are on opposite sides of a seam or a
%     singularity. GEO.INTERNAL.PROJECTPOLYLINE catches it with no
%     constants at all - a segment that will not shrink under bisection
%     is a cut, not a curve - and catches cases neither heuristic did.
%
%     NEGATIVE CONTOURS CAN BE DASHED, which v1 could not do and which
%     anomaly maps need: on a field of change, the sign is the first
%     thing a reader looks for, and a solid line at -2 and a solid line
%     at +2 are indistinguishable without reading the labels.
%
%     LABELSPACING IS NEW TOO. v1 labelled every contour at one point
%     per line, so a long contour carried one number and a short one
%     carried the same number twice as densely.
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes  An axes with a basemap.
%     G    (1,1) struct  A GEO.GRID.
%     crs  A GEO.CRS or a name. Defaults to the basemap's.
%
%   OPTIONS
%     Levels        []       Explicit levels. Empty uses GEO.NICETICKS
%                            over the field's range, which gives round
%                            numbers rather than v1's linspace of eight.
%     Color         [0 0 0]
%     LineWidth     0.75
%     DashNegative  true     Negative levels dashed. NEW in v2.
%     Labels        false
%     LabelSpacing  []       Distance between labels on one contour, as a
%                            fraction of the map diagonal - GMT's -Gd.
%                            EMPTY is 0.35, unless LabelCount decides.
%     LabelCount    []       A fixed COUNT of labels on every run, at
%                            equal fractions of its length - GMT's -Gn.
%                            What keeps a short closed mascon contour
%                            from getting no label while a long one gets
%                            a crowd. One of the two, never both.
%     FontName      ""  Empty: Helvetica.
%     FontSize      []  Empty: derived from the axes by
%                GEO.INTERNAL.TEXTSTYLE (PV-173); a number is obeyed.
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Lines       (1,:) Line    One per level, NaN-separated within.
%          Labels      (1,:) Text
%          LabelsDropped (1,1) double  Labels that landed on another
%                                      element's published footprint or
%                                      on an earlier label, and were
%                                      DROPPED rather than drawn over it
%                                      (PV-172b). Zero without Labels.
%          Levels      (1,:) double  As drawn.
%          NumCuts     (1,1) double  Branch cuts broken across all levels.
%          All         (1,:)
%
%   ACCURACY
%     Contour vertices are CONTOURC's, on the grid as given, and are not
%     re-interpolated: a contour is a statement about the data and
%     smoothing it here would be a statement about nothing. The
%     projection is GEO.PROJECT's.
%
%   ERRORS
%     geo:overlayContours:NoBasemap  - no crs and no basemap
%     geo:overlayContours:FlatField  - the field has no range, so there
%                                      is no contour to draw
%     geo:overlayContours:LabelsOverspecified - LabelSpacing and
%                                      LabelCount both given
%
%   EXAMPLE
%     H = geo.overlayContours(ax, G, Levels = -5:1:5, Labels = true);
%
%   LIMITATIONS
%     Labels are placed at points along the contour and are not rotated
%     to it, and nothing moves them out of each other's way. A dense
%     contour set with labels on will overlap; that is what LabelSpacing
%     and turning them off are for.
%
%   See also GEO.BASEMAP, GEO.NICETICKS, GEO.INTERNAL.PROJECTPOLYLINE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    G
    crs = []
    options.Levels double = []
    options.Color (1,3) double {mustBeInRange(options.Color, 0, 1)} = [0 0 0]
    options.LineWidth (1,1) double {mustBePositive} = 0.75
    options.DashNegative (1,1) logical = true
    options.Labels (1,1) logical = false
    options.LabelSpacing double {mustBeScalarOrEmpty, mustBePositive} = []
    % PV-172. GMT's -Gd and -Gn: a spacing along the line, or a fixed
    % COUNT per run - which is what keeps a short closed mascon contour
    % from getting no label while a long one gets a crowd. Both EMPTY
    % (R5): nothing said is a spacing of 0.35, two said is refused.
    options.LabelCount double {mustBeScalarOrEmpty, mustBePositive, mustBeInteger} = []
    % EMPTY (R5, PV-173): size and face resolve through GEO.INTERNAL.TEXTSTYLE
    % from the axes unless the caller names them; a number or a face is obeyed.
    options.FontName string {mustBeScalarOrEmpty} = ""
    options.FontSize double {mustBeScalarOrEmpty, mustBePositive} = []
end

[options.FontSize, options.FontName] = geo.internal.textStyle(axH, "inline", ...
    FontSize = options.FontSize, FontName = options.FontName);

if ~isempty(options.LabelSpacing) && ~isempty(options.LabelCount)
    error('geo:overlayContours:LabelsOverspecified', ...
        ['LabelSpacing and LabelCount each decide where labels go; ' ...
         'give one.']);
end
if isempty(options.LabelSpacing), options.LabelSpacing = 0.35; end

G = geo.grid(G);
[crs, lonLim, latLim, ~, ~, ~, diag] = geo.internal.elementExtent(axH, crs, ...
    ErrorId = "geo:overlayContours:NoBasemap");

levels = options.Levels;
if isempty(levels)
    lo = min(G.Z(:), [], 'omitnan');
    hi = max(G.Z(:), [], 'omitnan');
    if ~isfinite(lo) || ~isfinite(hi) || hi <= lo
        error('geo:overlayContours:FlatField', ...
            ['The field ranges from %g to %g, so it has no contours. ' ...
             'A constant field is not an error, but drawing nothing for ' ...
             'it silently would look like one.'], lo, hi);
    end
    levels = geo.niceTicks(lo, hi);
    levels = levels(levels > lo & levels < hi);
end

prior = geo.internal.layout("data", axH, "contours");
if ~isempty(prior)
    delete(prior.All(isgraphics(prior.All)));
end

C = contourc(G.Lon(:).', G.Lat(:).', G.Z, sort(levels(:)).');
[byLevel, drawn] = groupByLevel(C);

target = diag / 200;
% One boundary for every level, built once. A contour is computed from
% the caller's field and a field wider than the map would otherwise
% draw outside the frame (PV-142).
B = geo.internal.mapBoundary(crs, [lonLim(1) lonLim(2)], ...
    [latLim(1) latLim(2)]);
lines = gobjects(1, numel(drawn));
labels = gobjects(1, 0);
perLevel = cell(1, numel(drawn));
nCuts = 0;
for k = 1:numel(drawn)
    [x, y, cuts] = projectRuns(byLevel{k}, crs, target, B);
    nCuts = nCuts + cuts;
    lines(k) = line('Parent', axH, 'XData', x, 'YData', y, ...
        'ZData', ones(size(x)), 'Color', options.Color, ...
        'LineWidth', options.LineWidth, ...
        'LineStyle', styleFor(drawn(k), options));
    if options.Labels
        perLevel{k} = placeLabels(axH, x, y, drawn(k), diag, options);
    end
end
if options.Labels
    labels = [perLevel{:}];
    % PV-172b. OFF THE OTHER ELEMENTS AND OFF EACH OTHER, through the
    % one registry PV-169b finished. A contour label cannot slide - it
    % belongs on its line - so one that lands on a published footprint
    % or on a label placed before it is DROPPED, and the count is
    % reported rather than the drop happening in silence.
    [labels, dropped] = dropColliding(labels, ...
        geo.internal.layout("rects", axH, "contours"));
else
    dropped = 0;
end

H = struct('Lines', lines, 'Labels', labels, 'LabelsDropped', dropped, 'Levels', drawn, ...
    'NumCuts', nCuts, 'All', [lines, labels]);
geo.internal.layout("register", axH, "contours", @(~) []);
geo.internal.layout("setData", axH, "contours", H);
end

% ======================================================================
function [byLevel, drawn] = groupByLevel(C)
%GROUPBYLEVEL  CONTOURC's packed output into one run list per level.
%   Its format is a header column [level; count] followed by that many
%   vertex columns, repeated. One level can appear many times.
% Two passes: count the runs, then fill. CONTOURC's output is a packed
% stream whose length is known but whose run count is not, and growing an
% array inside the walk is exactly F13.
nRuns = 0;
idx = 1;
while idx < size(C, 2)
    n = C(2, idx);
    if idx + n > size(C, 2)
        break
    end
    nRuns = nRuns + 1;
    idx = idx + n + 1;
end
runs = cell(1, nRuns);
levelOf = zeros(1, nRuns);
idx = 1;
for k = 1:nRuns
    n = C(2, idx);
    runs{k} = C(:, idx + 1 : idx + n);
    levelOf(k) = C(1, idx);
    idx = idx + n + 1;
end
drawn = unique(levelOf);
byLevel = cell(1, numel(drawn));
for k = 1:numel(drawn)
    byLevel{k} = runs(levelOf == drawn(k));
end
end

function [x, y, nCuts] = projectRuns(runs, crs, target, B)
%PROJECTRUNS  Every run of one level, cut at the frame and NaN-joined.
%   Collected into cells and concatenated once, rather than grown per run.
%
%   CUT BEFORE PROJECTING, for the same reason the coastline is: a
%   contour is computed from the caller's field, and a field wider than
%   the map draws its contours outside the frame (PV-142). The cut lands
%   on the extent's own edge, which is the curve GEO.FRAME draws.
xs = cell(1, 2 * numel(runs));
ys = xs;
nCuts = 0;
for k = 1:numel(runs)
    [lonK, latK] = deal(runs{k}(1, :), runs{k}(2, :));
    if ~isempty(B)
        [lonK, latK] = geo.internal.clipToBoundary(lonK, latK, B);
    end
    if numel(lonK) < 2
        continue
    end
    [xk, yk, info] = geo.internal.projectPolyline(lonK, latK, ...
        crs, Target = target, Densify = false);
    nCuts = nCuts + info.NumCuts;
    if k > 1
        xs{2 * k - 1} = NaN;
        ys{2 * k - 1} = NaN;
    end
    xs{2 * k} = xk;
    ys{2 * k} = yk;
end
x = [xs{:}];
y = [ys{:}];
end

function s = styleFor(level, options)
%STYLEFOR  Dashed below zero, so the sign reads without the label.
if options.DashNegative && level < 0
    s = '--';
else
    s = '-';
end
end

function h = labelsPerRun(axH, x, y, level, options)
%LABELSPERRUN  GMT's -Gn: a fixed COUNT of labels on every run, at equal
%   fractions of its arc length - the (i - 1/2)/N points, so one label
%   sits at the middle and two sit at the quarters. A run is a NaN-
%   separated stretch of the polyline; a closed mascon contour is one
%   run and gets its N whatever its length, which is the point.
n = options.LabelCount;
isGap = ~isfinite(x);
starts = [1, find(isGap) + 1];
stops = [find(isGap) - 1, numel(x)];
keep = stops >= starts;
starts = starts(keep);  stops = stops(keep);
h = gobjects(1, n * numel(starts));
m = 0;
for r = 1:numel(starts)
    xs = x(starts(r):stops(r));  ys = y(starts(r):stops(r));
    if numel(xs) < 2, continue, end
    s = [0, cumsum(hypot(diff(xs), diff(ys)))];
    if s(end) <= 0, continue, end
    for i = 1:n
        at = (i - 0.5) / n * s(end);
        k = find(s >= at, 1);
        m = m + 1;
        h(m) = text('Parent', axH, 'Position', [xs(k) ys(k) 1], ...
            'String', sprintf('%g', level), 'FontName', options.FontName, ...
            'FontSize', options.FontSize, 'Color', options.Color, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
            'Clipping', 'on');
    end
end
h = h(1:m);
end

function [kept, nDropped] = dropColliding(labels, obstacles)
%DROPCOLLIDING  Delete every label whose box meets a published footprint
%   or an earlier label's box. Earlier wins because earlier was placed
%   first, which is the only rule that needs no memory.
if isempty(labels)
    kept = labels;  nDropped = 0;
    return
end
rects = geo.internal.textRects(labels);
keep = true(1, numel(labels));
nObs = size(obstacles, 1);
taken = [obstacles; nan(numel(labels), 4)];    % preallocated: bounded by numel(labels)
nTaken = nObs;
for k = 1:numel(labels)
    r = rects(k, :);
    T = taken(1:nTaken, :);
    hit = nTaken > 0 && any( ...
        r(1) < T(:, 1) + T(:, 3) & r(1) + r(3) > T(:, 1) & ...
        r(2) < T(:, 2) + T(:, 4) & r(2) + r(4) > T(:, 2));
    if hit
        keep(k) = false;
    else
        nTaken = nTaken + 1;
        taken(nTaken, :) = r;
    end
end
delete(labels(~keep));
kept = labels(keep);
nDropped = nnz(~keep);
end

function h = placeLabels(axH, x, y, level, diag, options)
%PLACELABELS  Numbers along the contour, at most one per LabelSpacing.
%   Placed by accumulated arc length rather than one per run, so a long
%   contour gets several and a short one gets one.
if ~isempty(options.LabelCount)
    h = labelsPerRun(axH, x, y, level, options);
    return
end
gap = options.LabelSpacing * diag;
d = hypot(diff(x), diff(y));
% A run must be at least one spacing long before it earns a label, so a
% field of small closed loops does not get a number printed inside every
% one of them.
travelled = 0;
h = gobjects(1, numel(x));
m = 0;
for k = 1:numel(x)
    if k > 1
        if ~isfinite(d(k - 1))
            travelled = 0;              % a new run starts fresh
        else
            travelled = travelled + d(k - 1);
        end
    end
    if travelled < gap || ~isfinite(x(k))
        continue
    end
    travelled = 0;
    m = m + 1;
    h(m) = text('Parent', axH, 'Position', [x(k) y(k) 1], ...
        'String', sprintf('%g', level), 'FontName', options.FontName, ...
        'FontSize', options.FontSize, 'Color', options.Color, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
        'Clipping', 'on');
end
h = h(1:m);
end
