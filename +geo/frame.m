function H = frame(axH, varargin)
%GEO.FRAME  The segmented neatline, at constant on-screen thickness.
%
%   SYNTAX
%     H = GEO.FRAME(AX)
%     H = GEO.FRAME(AX, CRS)
%     H = GEO.FRAME(AX, CRS, Name, Value)
%
%   DESCRIPTION
%     The alternating black-and-white band around a map, at z = 6 so it
%     sits above everything else on the ladder. Ported from v1's
%     `geoSegmentedFrame` with its three variants intact and two of its
%     structural defects removed.
%
%     THE THREE VARIANTS ARE THE SAME THREE, chosen the same way. On a
%     projection whose graticule is a rectangle in projected space -
%     equirectangular and Mercator - the band is four straight strips and
%     four corner squares, computed in closed form. On every other
%     projection the map boundary is a curve, so the band is a ribbon
%     built per boundary edge with a mitred outward normal at each
%     vertex. `Style = "fixed"` cuts the boundary into a stated number of
%     equal segments instead, ignoring the graticule.
%
%     SEGMENT BOUNDARIES COME FROM THE GRATICULE, which is what makes the
%     frame read as a scale: each alternation is one graticule interval.
%     They are taken from GEO.NICETICKS, the same function GEO.GRATICULE
%     uses, so the two cannot disagree - in v1 they were computed twice
%     from the same formula, which is one refactor away from drifting.
%
%     OPPOSITE SIDES MATCH, and this is deliberate rather than emergent:
%     the colour index comes from WHICH graticule interval a segment
%     spans, not from how far round the traversal has got. Index by
%     traversal and the top edge starts wherever the bottom edge
%     finished, so the two sides are half a beat out of phase whenever
%     the segment count is odd.
%
%     CONSTANT ON-SCREEN THICKNESS IS THE LAYOUT MANAGER'S JOB. The band
%     is a fraction of the map's projected diagonal, so a naive redraw
%     changes its apparent thickness whenever the figure resizes. On each
%     resize the fraction is recomputed from the points-per-data-unit so
%     that the thickness in POINTS is preserved.
%
%     v1's RESIZE RATCHET IS FIXED, and it was a real one. v1 UNIONED the
%     axis limits every time it drew, never shrinking them. Shrinking the
%     figure raised the thickness fraction, which pushed the frame
%     further out, which permanently widened the limits, which lowered
%     the points-per-data-unit, which raised the fraction again. Over
%     repeated resizes the map crept smaller inside its own axes. Here
%     the limits are SET from GEO.BASEMAP's pristine H.DataLimits plus
%     the current band width, so a resize is idempotent: the same figure
%     size always gives the same limits, whatever happened in between.
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes  An axes with a basemap.
%     crs  (1,1) struct  A GEO.CRS or a name. Defaults to the basemap's.
%
%   OPTIONS
%     Thickness  0.012   A NUMBER is a fraction of the projected
%                        diagonal, as it always was. A STRING carries its
%                        unit: "0.8pt" is a width in POINTS - the quantity
%                        the frame keeps invariant across resizes, and
%                        the one a journal names. GMT: MAP_FRAME_WIDTH.
%     EdgeWidth  []      The outline pen, points. EMPTY derives it: on a
%                        fancy frame 0.1 x the width in points, GMT's
%                        rule for a fancy frame's pen, so a hairline band
%                        gets a hairline edge; on a plain frame 1.5 pt,
%                        GMT's MAP_FRAME_PEN. Ticks use the same pen.
%     FrameStepLon  []     The interval the BAND alternates on, degrees.
%     FrameStepLat  []     EMPTY follows StepLon/StepLat. GMT's f in
%                           -Ba10f5: a fancy frame finer than its labels,
%                           without forcing more of them (PV-175). The
%                           gridlines' interval is GEO.GRATICULE's
%                           GridStepLon/GridStepLat.
%     Type        "fancy"  "fancy" | "plain" | "inside". Orthogonal to
%                        is how the boundary is COMPUTED; this is what is
%                        DRAWN on it (GMT's MAP_FRAME_TYPE). "plain" is
%                        the same boundary as one neatline with no
%                        checkerboard - what a twelve-tile panel needs,
%                        where twelve scales are noise. The band's margin
%                        is reserved either way, so switching Type does
%                        not move the map.
%                          "inside" puts the ticks and, through
%                          GEO.GRATICULE, the annotations INSIDE the
%                          map: GMT documents the purpose as
%                          georeferenced output, where the drawn extent
%                          must equal the data extent and nothing may
%                          hang outside it (PV-174).
%     Ticks      "auto"   "auto" | "on" | "off". A tick at every
%                        graticule break, along the outward normal.
%                        "auto" is off on a fancy frame, whose alternation
%                        IS the tick, and on for plain, which marks
%                        nothing without them.
%     TickLength  5      Points. GMT's sign convention: positive OUTSIDE
%                        the map, negative inside.
%     ReserveOnly  false  Set the limits this frame will need and draw
%                        nothing, so a front can reserve the band BEFORE
%                        any element converts points to data and the
%                        scale never moves under a consumer (PV-206).
%                        GEO.MAP does this; a caller assembling a map by
%                        hand can too. The later full draw lands on the
%                        same limits.
%     Colors    (2,3) double  []  Empty: the rails in force (PV-233),
%               which are [0 0 0; 1 1 1]. Alternated. Row 1 also
%                                     fills the corners.
%     Style     (1,1) string  "auto"  "auto" | "graticule" | "rectangle"
%                                     | "fixed". "auto" picks rectangle
%                                     for a rectangular projection and
%                                     graticule otherwise, which is what
%                                     v1 did with no name for it.
%     Segments  (1,1) double  16      Used by Style = "fixed" only.
%     StepLon   (1,1)         "auto"  Graticule interval; must match the
%     StepLat   (1,1)         "auto"  graticule if one is drawn.
%     LonLimit  (1,2) double  []      Extent; defaults to the basemap's.
%     LatLimit  (1,2) double  []
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Patches      (1,:) Patch  Every band and corner.
%          Thickness    (1,1) double As drawn, in projected units.
%          ThicknessPt  (1,1) double In points - the quantity the resize
%                                    preserves. EXACTLY the value asked
%                                    for when Thickness was given in
%                                    points; measured otherwise.
%          EdgeWidth    (1,1) double The outline pen applied, points.
%          Ticks        (1,1) Line   One NaN-separated line, or empty.
%          Type         (1,1) string "fancy" or "plain", as drawn.
%          Style        (1,1) string Which variant ran.
%          All          (1,:)        Everything, for deletion.
%
%   ACCURACY
%     Geometric, at TolGeom. Two properties are asserted rather than
%     described: the patch count equals the segment count computed from
%     the extent and step for a known case, and halving the figure width
%     changes the band's on-screen thickness in points by less than 5%.
%     Five percent is the figure the eye can see at print size, and it is
%     the tolerance the layout manager exists to meet.
%
%   ERRORS
%     geo:frame:NoBasemap     - no CRS given and no basemap to take one
%                               from
%     geo:frame:NothingToDraw - fewer than three boundary vertices
%                               project, so there is no outline
%     geo:frame:DomainLimitedBoundary - the projection's domain cuts
%                               this extent AND the extent does not
%                               contain the whole cap, so the boundary
%                               is a mix of extent and rim and is not a
%                               closed curve (D-068). Limit the extent
%                               to the domain, widen it to contain the
%                               cap, or use a projection whose boundary
%                               closes over it.
%     geo:frame:BoundaryCrossesTheCut - the extent crosses the
%                               projection's branch cut, so its boundary
%                               runs off one edge of the map and back in
%                               at the other. A frame on it is a line
%                               across the middle of the map, not an
%                               outline. Limit the extent, or Frame =
%                               false (PV-230)
%     geo:frame:HorizonHasNoIntervals - Type = "fancy" on a map whose
%                               edge is the projection's rim. The band
%                               alternates per graticule interval and a
%                               rim arc spans none (D-068, D-069). Use
%                               "plain" or "inside".
%     geo:frame:TicksNeedAnExtentBoundary - Ticks = "on" on a rim, which
%                               carries no graticule breaks to mark.
%                               "auto" draws none there (PV-216).
%     geo:frame:ThicknessTooWide - a width in points that the axes
%                               cannot hold two of. A bad unit is
%                               refused by GEO.INTERNAL.PARSELENGTH.
%
%   EXAMPLE
%     G = geo.readGrid("builtin");
%     [~, ax] = geo.basemap(G, geo.crs("robinson"));
%     geo.graticule(ax);
%     H = geo.frame(ax);
%     H.ThicknessPt
%
%   LIMITATIONS
%     WHERE THE PROJECTION'S DOMAIN CUTS THE EXTENT, the frame follows
%     the projection's own RIM and is PLAIN (D-069). A global extent
%     under orthographic, gnomonic, stereographic, azimuthal-equidistant
%     or the Lambert azimuthal is the case, and the rim is a circle: the
%     extent's own ring has nothing to offer there - measured on a global
%     orthographic, 2 of 16 boundary vertices project and the densified
%     ring collapses to 18 points at x = 0, the visible sliver of the
%     +/-180 meridian.
%
%     THE RIM IS THE PROJECTION'S LIMIT AND NOT THE DATA'S. On
%     orthographic they coincide: the drawn ink reaches 145.56 pt against
%     a rim at 145.31, with no pixel beyond it. On azimuthal-equidistant,
%     whose domain reaches 178 degrees, a 5-degree global grid's furthest
%     cell centre sits 176.4984 degrees from the centre, so the ink stops
%     9.4 pt inside the rim on a 500 px figure and the frame stands off
%     the map by that much. Stated rather than clamped: a rim measured
%     from the DATA needs the grid, and the boundary is built from the
%     extent.
%
%     AND NO FANCY BAND ON A RIM (geo:frame:HorizonHasNoIntervals), no
%     ticks on one, and no frame at all where the extent covers the cap
%     only PARTLY - that boundary is a mix of extent and rim, which
%     nothing here builds.
%
%     THE PREVIOUS LIMITATION HERE - *the ribbon drops any segment whose
%     sub-samples do not all project, which shows as a gap in the band* -
%     described something that CANNOT HAPPEN. The drop is unreachable:
%     GEO.INTERNAL.MAPBOUNDARY densifies each edge with the same
%     sampling and sets Complete false if any sample fails, so a failing
%     sample has already made the whole boundary incomplete before the
%     ribbon is built. There were never gaps in a band; there was no
%     band. Refuted 07-Sep-2026 (R-063).
%
%     D-055 STANDS WHEREVER THE BOUNDARY CLOSES: the ribbon is kept on
%     mollweide, robinson, hammer, sinusoidal and a regional polar
%     stereographic, because the band indexes by graticule interval and
%     so reads as a SCALE along a curved boundary, which a plain frame
%     does not give. D-068 narrows it to the domain-limited case, where
%     GMT's refusal is right and not even plain can draw.
%
%     A boundary that follows the projection's HORIZON rather than the
%     extent is what would frame these projections, and nothing computes
%     one. That is PV-216, filed rather than approximated here.
%
%   See also GEO.BASEMAP, GEO.GRATICULE, GEO.INTERNAL.LAYOUT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    % PV-176 / D-051: a number is a fraction of the projected diagonal,
    % as it always was; a string carries its unit - "0.8pt" is a width
    % in POINTS, the invariant the resize machinery already preserves.
    % PV-177: the band's outline, EMPTY per R5 so an absent value is
    % derived - GMT's rule, MAP_FRAME_PEN = 0.1 x MAP_FRAME_WIDTH - and an
    % explicit one is obeyed.
    % PV-174: TYPE is orthogonal to STYLE. Style is how the boundary is
    % COMPUTED; Type is what is DRAWN on it - GMT's MAP_FRAME_TYPE.
    % PV-178: "auto" is off on a fancy frame, whose alternation IS the
    % tick, and on for plain, which marks nothing without them.
    % Points; GMT's MAP_TICK_LENGTH sign convention - positive OUTSIDE
    % the map, negative inside.
    % PV-206: set the limits the frame will need and draw NOTHING, so a
    % front can reserve the band BEFORE any element converts points to
    % data and the scale never moves under a consumer.
    % EMPTY (R5, PV-233): the colour resolves through
    % GEO.INTERNAL.PAGESTYLE, which hands back today's literal unless a
    % page or an ink has been stated on this figure; a colour given
    % here is obeyed exactly, on any page.
    % PV-175. The band's own interval - GMT's f in -Ba10f5. EMPTY
    % follows StepLon/StepLat, which is what it has always done (R5),
    % so a fancy frame can alternate finer than its labels without
    % forcing more of them - the density PV-164 spent five findings
    % reducing from the other side.
end
arguments (Repeating)
    varargin
end
[options, ~, leading] = geo.internal.optionsEntry("frame", string.empty, varargin, 1);
crs = leadingArguments_frame(leading{:});
options.Colors = geo.internal.pageStyle("of", axH, "rail", options.Colors);
prior = geo.internal.layout("data", axH, "frame");
if ~isempty(prior)
    delete(prior.All(isgraphics(prior.All)));
end
H = drawFrame(axH, crs, options);
if options.ReserveOnly
    return                              % limits set; nothing to keep
end
geo.internal.layout("register", axH, "frame", ...
    @(a) redraw(a, crs, options));
geo.internal.layout("setData", axH, "frame", H);
end

% ======================================================================
function redraw(axH, crs, options)
%REDRAW  Recompute the fraction so the POINTS stay put, then draw again.
%   Called by the layout manager on every resize. The target thickness in
%   points is whatever the first draw produced; everything after is
%   arithmetic to preserve it.
prior = geo.internal.layout("data", axH, "frame");
base = geo.internal.layout("data", axH, "basemap");
if isempty(prior) || ~isfinite(prior.ThicknessPt) || isempty(base)
    return
end
span = [diff(base.DataLimits.XLim), diff(base.DataLimits.YLim)];
diag = hypot(span(1), span(2));
if ~all(span > 0) || ~isfinite(diag)
    return
end

% SOLVED, NOT ITERATED. The band's thickness in points is t*W/(D + 2m)
% where the margin m = t + 0.02*diag, because drawing the band widens the
% axis limits and so shrinks the points-per-data-unit that the band
% itself is measured in. Setting that equal to the target and solving for
% t is one line and lands on the fixed point exactly:
%
%     t*W = target*(D + 2t + 0.04*diag)
%     t   = target*(D + 0.04*diag) / (W - 2*target)
%
% The same holds for the height, and the direction that binds the map is
% the one with the larger t (PV-275; the width alone was used before, so a
% band on a map bound by its height did not keep its points).
%
% Recomputing t from the CURRENT limits instead - which is what this
% function did first - converges to the same place but only after several
% resizes, and leaves the limits drifting by a measurable 0.0022 units in
% the meantime. Converging is not the same as correct.
target = prior.ThicknessPt;
t = bandFor(axH, target, span, diag);
if ~isfinite(t)
    return                              % axes narrower than two bands
end
options.Thickness = t / diag;           % a fraction again, whatever was asked
H = moveInto(prior, drawFrame(axH, crs, options));
H.ThicknessPt = target;                 % the invariant, not a measurement
geo.internal.layout("setData", axH, "frame", H);
end

function H = moveInto(prior, H)
%MOVEINTO  Give the old objects the new geometry, and drop the new ones.
%   PV-277. The caller's handles, and whatever the caller has set on them,
%   outlive a resize - which an export now is. Where the count or a type
%   differs there is nothing to move into, and the new objects stay.
old = prior.All;
new = H.All;
if numel(old) ~= numel(new) || ~all(isgraphics(old)) || ...
        ~isequal(arrayfun(@(h) string(h.Type), old), ...
                 arrayfun(@(h) string(h.Type), new))
    delete(old(isgraphics(old)));
    return
end
for k = 1:numel(old)
    if string(old(k).Type) == "patch"
        set(old(k), 'Faces', new(k).Faces, 'Vertices', new(k).Vertices);
    else
        set(old(k), 'XData', new(k).XData, 'YData', new(k).YData, ...
            'ZData', new(k).ZData);
    end
end
delete(new);
H.Patches = prior.Patches;
H.Ticks = prior.Ticks;
H.All = old;
end

function t = bandFor(axH, target, span, diag)
%BANDFOR  The band's width in data units that comes out TARGET points wide.
%   NaN where two bands do not fit. The rectangle is read without setting
%   Units (PV-157): this runs from the layout manager on every resize.
pos = geo.internal.axesRectPoints(axH);
room = pos(3:4) - 2 * target;
if ~all(isfinite(pos(3:4))) || any(room <= 0)
    t = NaN;
    return
end
t = target * max((span + 0.04 * diag) ./ room);
end

function H = drawFrame(axH, crs, options)
%DRAWFRAME  One pass: delete what was there, build, set the limits.
[crs, lonLim, latLim, base] = geo.internal.elementExtent(axH, crs, ...
    LonLimit = options.LonLimit, LatLimit = options.LatLimit, ...
    ErrorId = "geo:frame:NoBasemap");

style = resolveStyle(options.Style, crs);
lonBreaks = breaksFor(firstOf(options.FrameStepLon, options.StepLon), lonLim, crs);
latBreaks = breaksFor(firstOf(options.FrameStepLat, options.StepLat), latLim, crs);

if isempty(base)
    diag = hypot(diff(xlim(axH)), diff(ylim(axH)));
else
    diag = hypot(diff(base.DataLimits.XLim), diff(base.DataLimits.YLim));
end
if ~isfinite(diag) || diag <= 0
    diag = 1;
end
% PV-176. THE WIDTH IN THE UNIT IT WAS ASKED IN. A fraction is what it
% always was. A width in points is the quantity REDRAW keeps invariant
% across resizes, so it is solved for here the same way REDRAW solves
% it, in BANDFOR, rather than drawn at a guess
% and corrected on the first resize, which would make the first figure
% the only wrong one.
[tv, tu] = geo.internal.parseLength(options.Thickness, "fraction", ...
    ["fraction" "pt"]);
targetPt = NaN;
if tu == "pt"
    targetPt = tv;
    span = [diff(xlim(axH)), diff(ylim(axH))];
    if ~isempty(base)
        span = [diff(base.DataLimits.XLim), diff(base.DataLimits.YLim)];
    end
    t = bandFor(axH, targetPt, span, diag);
    if ~isfinite(t)
        room = geo.internal.axesRectPoints(axH);
        error('geo:frame:ThicknessTooWide', ...
            ['A %g pt frame does not fit: the axes is %g by %g pt and ' ...
             'must hold two bands.'], targetPt, room(3), room(4));
    end
else
    t = tv * diag;
end

% PV-206. RESERVE FIRST, DRAW LAST. The frame widens the limits to seat
% its band, and geo.map drew the graticule before it, so every gap the
% graticule had converted from points was delivered 3 to 7.5 percent
% short - the data did not move, the scale under it did. A front that
% calls this with ReserveOnly before its first consumer gets the FINAL
% limits set once, by the frame's own arithmetic, so the later draw
% lands on identical limits (asserted) and the scale never moves. Not a
% reorder and not a second pass: those trade one order-dependence for
% another. Measured before: 93.33% delivered; after: 100.00%.
if options.ReserveOnly
    setLimits(axH, base, t);
    H = struct('Patches', gobjects(1, 0), 'Ticks', gobjects(1, 0), ...
        'Thickness', t, 'ThicknessPt', NaN, 'EdgeWidth', NaN, ...
        'Style', style, 'Type', options.Type, 'All', gobjects(1, 0), ...
        'Reserved', true);
    return
end

% PV-180b, D-068. THE DOMAIN-LIMITED CASE IS REFUSED HERE, ONCE, FOR
% EVERY TYPE. Where the projection's domain cuts the extent, the
% boundary is not a closed curve and there is nothing for any frame to
% follow: measured on a global orthographic, 2 of 16 boundary vertices
% project and the densified ring collapses to 18 points at x = 0 with
% radius exactly 1 - the visible sliver of the +/-180 meridian, a line
% down the middle rather than an outline, covering 180 degrees of
% bearing with a 180-degree gap. stereographic and azimuthalequidistant
% give the same shape.
%
% GMT'S RULE, ADOPTED FOR THIS CASE ONLY: "For some map projections
% (e.g., Oblique Mercator), plain is the only option even if fancy is
% set as default." Here not even plain is: the neatline has the same
% nothing to follow, which is why all three types threw before this.
% D-055 stands wherever the boundary IS closed - the ribbon is kept on
% mollweide, robinson, hammer, sinusoidal and a regional polar
% stereographic, all of which come back Complete.
%
% AND IT IS A REFUSAL, NOT A FALLBACK. Drawing a frame that follows 18
% points of debris would be the silent degradation R4 forbids, and a
% frame is a statement about where the map ENDS. The real capability -
% a boundary that follows the projection's HORIZON rather than the
% extent - is PV-216, filed rather than smuggled in here.
B = geo.internal.mapBoundary(crs, lonBreaks, latBreaks, Densify = 12);
if ~B.Complete
    error('geo:frame:DomainLimitedBoundary', ...
        ['%s''s domain cuts this extent, so its boundary is not a ' ...
         'closed curve and no frame can follow it: %d of %d boundary ' ...
         'vertices project. Limit the extent to the projection''s ' ...
         'domain - %s reaches %g degrees from its %s - or use a ' ...
         'projection whose boundary closes over the extent you want.'], ...
        crs.Name, nnz(isfinite(B.X)), numel(B.X), crs.Name, ...
        crs.Domain.MaxAngularDistanceDeg, crs.Domain.MaxAngularDistanceFrom);
end

% PV-216, D-069. WHERE THE CAP LIES INSIDE THE EXTENT the boundary above
% is the projection's own RIM, and it closes - so a global extent on
% orthographic, gnomonic, stereographic, azimuthalequidistant or the
% Lambert azimuthal reaches here rather than the refusal, and draws. What
% it cannot draw is the FANCY band. The band alternates once per
% graticule interval, which is what makes it read as a scale; a rim arc
% spans none, so GEO.INTERNAL.MAPBOUNDARY returns an empty ColourIdx and
% there is nothing to alternate on. D-068 dropped the ribbon for this
% case and this is the reason it stays dropped now that a boundary
% exists.
% PV-230. A RING THAT JUMPS ACROSS THE MAP HAS CROSSED A BRANCH CUT.
% Oblique Mercator wraps in x at +/- pi, so the traced extent runs off
% one side and reappears on the other: measured on the shipped gallery,
% a single ring segment 6.253 long inside a bounding box whose diagonal
% is 6.354 - 98 per cent of the map in one step, against 9 per cent for
% the worst honest projection (Lambert conformal) and 2 per cent for
% mercator. Drawing it produced a black scribble across the middle of
% the map that looked like a frame and was not. Refused, with the same
% reasoning D-068 uses: a boundary that is not a simple closed curve on
% this projection has no frame, and saying so beats drawing one.
ringJump = maxRingStep(B);
if ringJump > 0.5
    error('geo:frame:BoundaryCrossesTheCut', ...
        ['This extent crosses %s''s branch cut: one step of the map''s ' ...
         'boundary spans %.0f%% of the whole map, because the ' ...
         'projection wraps and the boundary runs off one edge and back ' ...
         'in at the other. A frame drawn on it is a line across the ' ...
         'middle of the map, not an outline. Limit the extent so it ' ...
         'does not cross the cut - an oblique Mercator is a projection ' ...
         'for a STRIP along its oblique equator - or pass Frame = ' ...
         'false.'], crs.Name, 100 * ringJump);
end

if B.Kind == "horizon" && options.Type == "fancy"
    error('geo:frame:HorizonHasNoIntervals', ...
        ['%s clips this extent to a cap %g degrees from its centre, so ' ...
         'the map''s edge is that rim and not the graticule. A fancy ' ...
         'band alternates once per graticule interval and a rim arc ' ...
         'spans none. Type = "plain" or "inside" draws the rim as a ' ...
         'neatline.'], crs.Name, crs.Domain.MaxAngularDistanceDeg);
end

% PV-174. PLAIN IS A SUBTRACTION: the same boundary, the checkerboard
% left out, one neatline in its place. A twelve-tile panel needs twelve
% frames and not twelve scales; GMT's MAP_FRAME_TYPE plain is exactly
% that. The band's margin is still reserved so the layout is the same
% under either type - switching Type must not move the map.
% PV-225. THE RAILS ARE NOT BANDS. They are the band's own outline, one
% continuous stroke each side, and they are kept out of PATCHES so that
% "how many bands does this projection get" stays a question about the
% checkerboard - which is what TestD1's pole-run points assert.
rails = gobjects(1, 0);
if options.Type ~= "fancy"            % plain and inside both: one neatline
    patches = neatline(axH, crs, style, lonBreaks, latBreaks, lonLim, latLim);
else
    switch style
        case "rectangle"
            patches = rectangleFrame(axH, crs, lonBreaks, latBreaks, t, options);
        case "fixed"
            patches = fixedFrame(axH, crs, lonLim, latLim, t, options);
        otherwise
            [patches, rails] = ribbonFrame(axH, crs, lonBreaks, latBreaks, ...
                t, options);
    end
end
if isempty(patches)
    error('geo:frame:NothingToDraw', ...
        ['Fewer than three boundary vertices of this extent project ' ...
         'inside %s''s domain, so there is no outline to put a frame ' ...
         'around.'], crs.Name);
end

setLimits(axH, base, t);
tPt = t * pointsPerDataUnit(axH);
if isfinite(targetPt), tPt = targetPt; end     % asked for: the invariant
% PV-177. THE OUTLINE IS NOT AN INDEPENDENT FACT (R1). GMT sets the
% fancy frame's pen to 0.1 x MAP_FRAME_WIDTH; a literal 0.5 pt was right
% at one width and wrong at both ends - as heavy as a hairline band, and
% vanishing on a heavy one.
pen = options.EdgeWidth;
if isempty(pen)
    if options.Type == "plain"
        pen = 1.5;                      % GMT's MAP_FRAME_PEN, "thicker"
    else
        pen = 0.1 * tPt;
    end
end
set(patches, 'LineWidth', pen);
set(rails, 'LineWidth', pen);
% PV-178. TICKS, where the band is not the indicator. basemap's design
% statement - a map has no tick marks - was right while the fancy band
% marked the interval; plain has no band, so the interval needs marking.
ticks = gobjects(1, 0);
wantTicks = options.Ticks == "on" || ...
    (options.Ticks == "auto" && options.Type ~= "fancy");
% PV-216. A TICK MARKS A GRATICULE BREAK, and the rim has none on it.
% The extent ring's vertices ARE the breaks - TRACEEXTENT builds it from
% them - so TICKMARKS puts one at each. A rim's vertices are arbitrary
% samples of a circle, so the same code would draw one tick per sample,
% 72 of them, marking nothing. "auto" therefore means none here, and an
% explicit request is refused rather than answered with decoration.
% Ticks AT the crossings of the graticule with the rim are the right
% answer and are PV-218, filed rather than approximated.
if B.Kind == "horizon"
    if options.Ticks == "on"
        error('geo:frame:TicksNeedAnExtentBoundary', ...
            ['Ticks were asked for on a map whose edge is %s''s own ' ...
             'rim, %g degrees from its centre. A tick marks a graticule ' ...
             'break and the rim carries none, so there is nothing to ' ...
             'mark. Ticks = "auto" draws none here.'], crs.Name, ...
            crs.Domain.MaxAngularDistanceDeg);
    end
    wantTicks = false;
end
if wantTicks
    % PV-174. INSIDE REVERSES THE TICKS. GMT documents the purpose:
    % georeferenced output, where the drawn extent must EQUAL the data
    % extent and nothing may hang outside it. The sign convention is
    % already there - TickLength positive is outward - so inside is one
    % negation, and a caller who set a negative length on an inside
    % frame gets what they asked for, outward, rather than a double
    % negative nobody can predict.
    L = abs(options.TickLength) / pointsPerDataUnit(axH);
    if options.Type == "inside" || options.TickLength < 0
        L = -L;
    end
    ticks = tickMarks(axH, crs, style, lonBreaks, latBreaks, L, pen);
end
H = struct('Patches', patches, 'Ticks', ticks, 'Thickness', t, ...
    'ThicknessPt', tPt, 'EdgeWidth', pen, 'Style', style, ...
    'Type', options.Type, 'All', [patches, rails, ticks]);
end

function setLimits(axH, base, t)
%SETLIMITS  SET from the pristine data limits, never union with current.
%   This one line is the ratchet fix. See DESCRIPTION.
if isempty(base)
    return
end
margin = t + 0.02 * hypot(diff(base.DataLimits.XLim), ...
                          diff(base.DataLimits.YLim));
xlim(axH, base.DataLimits.XLim + [-margin margin]);
ylim(axH, base.DataLimits.YLim + [-margin margin]);
end

function ppdu = pointsPerDataUnit(axH)
%POINTSPERDATAUNIT  Axes width in points divided by its x range.
%   The second of two copies this file carried of one computation; both
%   now ask GEO.INTERNAL.PLOTBOXPOINTS (R1, PV-157, PV-275).
pos = geo.internal.plotBoxPoints(axH);
xl = xlim(axH);
ppdu = pos(3) / diff(xl);
end

function style = resolveStyle(asked, crs)
%RESOLVESTYLE  "auto" is rectangle where the map really is a rectangle.
if asked ~= "auto"
    style = asked;
    return
end
if any(crs.Name == ["equirectangular" "mercator"])
    style = "rectangle";
else
    style = "graticule";
end
end

function s = firstOf(preferred, fallback)
%FIRSTOF  The band's own interval where one was given, the annotation's
%   otherwise (PV-175). EMPTY is the R5 marker for "nothing was said".
s = fallback;
if ~isempty(preferred)
    s = preferred;
end
end

function b = breaksFor(step, lim, crs) %#ok<INUSD> crs kept for symmetry
%BREAKSFOR  Graticule ticks plus the two ends, deduplicated.
%   The ends are included so the band always closes; the graticule ticks
%   alone would leave the corners unpainted whenever the extent does not
%   start on a tick.
if isstring(step) || ischar(step)
    ticks = geo.niceTicks(lim(1), lim(2), Mode = "graticule");
else
    ticks = ceil(lim(1) / step) * step : step : floor(lim(2) / step) * step;
end
b = unique([lim(1), ticks, lim(2)]);
end

function patches = rectangleFrame(axH, crs, lonBreaks, latBreaks, t, options)
%RECTANGLEFRAME  Closed form for a projection whose map is a rectangle.
% CLOSED WINDOW: these are the map's CORNERS. On a global extent
% lonBreaks(end) is +180, and the half-open default folds it onto -180,
% so xMax equalled xMin and the rectangle collapsed westward (PV-145).
[xc, yc] = geo.project([lonBreaks(1) lonBreaks(end) lonBreaks(end) lonBreaks(1)], ...
    [latBreaks(1) latBreaks(1) latBreaks(end) latBreaks(end)], crs, ...
    Window = "closed");
ok = isfinite(xc) & isfinite(yc);
if nnz(ok) < 4
    patches = gobjects(1, 0);
    return
end
xMin = min(xc);  xMax = max(xc);
yMin = min(yc);  yMax = max(yc);

nLon = numel(lonBreaks) - 1;
nLat = numel(latBreaks) - 1;
patches = gobjects(1, 2 * nLon + 2 * nLat + 4);
m = 0;
for k = 1:nLon
    [xa, ~] = geo.project(lonBreaks(k), latBreaks(1), crs, ...
        Window = "closed");
    [xb, ~] = geo.project(lonBreaks(k + 1), latBreaks(1), crs, ...
        Window = "closed");
    c = bandColour(k, options.Colors);
    m = m + 1;
    patches(m) = framePatch(axH, [xa xb xb xa], [yMin yMin yMin-t yMin-t], c);
    m = m + 1;
    patches(m) = framePatch(axH, [xa xb xb xa], [yMax yMax yMax+t yMax+t], c);
end
for k = 1:nLat
    [~, ya] = geo.project(lonBreaks(1), latBreaks(k), crs, ...
        Window = "closed");
    [~, yb] = geo.project(lonBreaks(1), latBreaks(k + 1), crs, ...
        Window = "closed");
    c = bandColour(k, options.Colors);
    m = m + 1;
    patches(m) = framePatch(axH, [xMin-t xMin xMin xMin-t], [ya ya yb yb], c);
    m = m + 1;
    patches(m) = framePatch(axH, [xMax xMax+t xMax+t xMax], [ya ya yb yb], c);
end
corners = [xMin yMin; xMax yMin; xMax yMax; xMin yMax];
for k = 1:4
    cx = corners(k, 1);  cy = corners(k, 2);
    sx = sign(cx - (xMin + xMax) / 2);
    sy = sign(cy - (yMin + yMax) / 2);
    m = m + 1;
    patches(m) = framePatch(axH, ...
        cx + [0 sx*t sx*t 0], cy + [0 0 sy*t sy*t], options.Colors(1, :));
end
patches = patches(1:m);
end

function f = maxRingStep(B)
%MAXRINGSTEP  The longest boundary step, as a fraction of the map (PV-230).
%   Relative to the ring's own bounding diagonal, so the answer is a
%   shape statement and carries no unit - a projected coordinate carries
%   the sphere's radius and an absolute threshold on one would be a
%   statement about that instead.
x = B.RingX(:); y = B.RingY(:);
ok = isfinite(x) & isfinite(y);
x = x(ok); y = y(ok);
if numel(x) < 3
    f = 0;
    return
end
diag = hypot(max(x) - min(x), max(y) - min(y));
if ~isfinite(diag) || diag <= 0
    f = 0;
    return
end
f = max(hypot(diff([x; x(1)]), diff([y; y(1)]))) / diag;
end

% ======================================================================
function [patches, rails] = ribbonFrame(axH, crs, lonBreaks, latBreaks, t, options)
%RIBBONFRAME  A mitred band around a boundary that is not a rectangle.
B = geo.internal.mapBoundary(crs, lonBreaks, latBreaks, ...
    Densify = 12);
% D-068: the incomplete boundary is refused in DRAWFRAME, once, for
% every Type. No second decision here - three copies of one rule is
% what R1 forbids, and the one that reaches a caller is the refusal.
V = [B.Lon, B.Lat];
colourIdx = B.ColourIdx;
xv = B.X;
yv = B.Y;
ok = isfinite(xv) & isfinite(yv);
cx = mean(xv(ok));
cy = mean(yv(ok));
[nx, ny] = outwardNormals(xv, yv, cx, cy, B.Tolerance);

% PV-226/227. A SEGMENT SHORTER THAN THE BAND IS THICK IS NOT A
% SEGMENT. On a pseudocylindrical projection the extent's polar edge is
% a parallel near the pole: its twelve 30-degree intervals are
% geometrically tiny, and alternating them drew a row of dashes a
% fraction of a millimetre long where a reader expects 30-degree steps.
% Measured on the shipped gallery: mollweide's shortest ring segment was
% 0.0048 against a median of 0.027, hammer's 0.00059 against 0.021 - a
% 228-fold spread. Consecutive intervals are merged until the run is at
% least as long as the band is wide, and the run keeps the colour of its
% FIRST interval, so the alternation still starts where the graticule
% says it does.
keep = mergeShortRuns(xv, yv, t);
V = V(keep, :);
colourIdx = colourIdx(keep);
xv = xv(keep);
yv = yv(keep);
[nx, ny] = outwardNormals(xv, yv, cx, cy, B.Tolerance);

nV = size(V, 1);
patches = gobjects(1, nV);
m = 0;
nSub = 12;
% PV-225. THE OUTLINE IS THE BAND'S, NOT EACH SEGMENT'S. Outlining every
% patch put the pen on the two dividing edges as well as the two rails,
% so a WHITE segment was a black rectangle with a white core: measured
% on the shipped mercator, an 8.0 pt band with a 1.26 pt pen on all four
% sides. GMT strokes the band once. The rails are accumulated here and
% drawn as two closed polylines after the loop.
% ACCUMULATED INTO CELLS AND CONCATENATED ONCE. Growing an array in a
% loop inside +geo is F13 and the audit says so; it caught this the same
% round it was written.
inner = cell(1, nV);
outer = cell(1, nV);
for k = 1:nV
    kNext = mod(k, nV) + 1;
    lonA = V(k, 1);   latA = V(k, 2);
    lonB = V(kNext, 1);  latB = V(kNext, 2);
    if abs(lonA - lonB) > 180
        lonB = lonB - 360 * sign(lonB - lonA);
    end
    lonS = linspace(lonA, lonB, nSub);
    latS = linspace(latA, latB, nSub);
    [xs, ys] = geo.project(lonS, latS, crs, Window = "closed");
    if any(~isfinite(xs)) || any(~isfinite(ys))
        continue                        % a gap beats a wrong half
    end
    w = linspace(0, 1, nSub);
    % NOT renormalised: adjacent ribbons must share their corner point
    % exactly, and renormalising the interpolated normal moves it.
    nxs = (1 - w) * nx(k) + w * nx(kNext);
    nys = (1 - w) * ny(k) + w * ny(kNext);
    m = m + 1;
    patches(m) = framePatch(axH, ...
        [xs, fliplr(xs + t * nxs)], [ys, fliplr(ys + t * nys)], ...
        bandColour(colourIdx(k), options.Colors));
    set(patches(m), 'EdgeColor', 'none');
    inner{m} = [xs(:).'; ys(:).'];
    outer{m} = [xs(:).' + t * nxs; ys(:).' + t * nys];
end
patches = patches(1:m);
rails = gobjects(1, 0);
if m > 0
    ic = [inner{1:m}];
    oc = [outer{1:m}];
    rails = [bandRail(axH, ic(1, :), ic(2, :), options.Colors(1, :)), ...
             bandRail(axH, oc(1, :), oc(2, :), options.Colors(1, :))];
end
end

% ======================================================================
function keep = mergeShortRuns(xv, yv, t)
%MERGESHORTRUNS  Ring vertices that start a run at least T long.
%   T is the band thickness in the same units as the ring. A run shorter
%   than that cannot be READ as a band segment - it is narrower than it
%   is deep - so it is absorbed into the run before it.
%
%   THE FIRST VERTEX IS ALWAYS KEPT and at least three survive, because a
%   ring is not a ring below that and a map whose whole boundary is
%   shorter than one band width is a degenerate case this must not turn
%   into an empty frame.
n = numel(xv);
keep = false(1, n);
if n < 4 || ~isfinite(t) || t <= 0
    keep(:) = true;
    return
end
run = 0;
keep(1) = true;
for k = 1:n
    kNext = mod(k, n) + 1;
    run = run + hypot(xv(kNext) - xv(k), yv(kNext) - yv(k));
    if run >= t && kNext ~= 1
        keep(kNext) = true;
        run = 0;
    end
end
if sum(keep) < 3
    keep(:) = true;                     % nothing sensible to merge to
end
end

% ======================================================================
function h = bandRail(axH, x, y, colour)
%BANDRAIL  One continuous stroke along a side of the band (PV-225).
h = line('Parent', axH, 'XData', [x, x(1)], 'YData', [y, y(1)], ...
    'Color', colour, 'LineWidth', 0.5, 'Clipping', 'off', ...
    'HandleVisibility', 'off');
h.Annotation.LegendInformation.IconDisplayStyle = 'off';
end

function [nx, ny] = outwardNormals(xv, yv, cx, cy, tol)
%OUTWARDNORMALS  Mitred bisector at each vertex, pointing away from centre.
nV = numel(xv);
nx = zeros(1, nV);
ny = zeros(1, nV);
miterLimit = 4;
for k = 1:nV
    kPrev = mod(k - 2, nV) + 1;
    kNext = mod(k, nV) + 1;
    dIn = [xv(k) - xv(kPrev), yv(k) - yv(kPrev)];
    dOut = [xv(kNext) - xv(k), yv(kNext) - yv(k)];
    if ~all(isfinite([dIn dOut])) || norm(dIn) < tol || norm(dOut) < tol
        continue                        % coincident vertices: zero offset
    end
    dIn = dIn / norm(dIn);
    dOut = dOut / norm(dOut);
    tv = dIn + dOut;
    if norm(tv) < 1e-9
        tv = dOut;                      % a near-reversal: use the outgoing
        miterScale = 1;
    else
        tv = tv / norm(tv);
        cosTurn = min(max(dot(dIn, dOut), -1), 1);
        miterScale = min(1 / max(cos(acos(cosTurn) / 2), 1 / miterLimit), ...
                         miterLimit);
    end
    nv = [-tv(2), tv(1)];
    if nv(1) * (xv(k) - cx) + nv(2) * (yv(k) - cy) < 0
        nv = -nv;
    end
    nx(k) = nv(1) * miterScale;
    ny(k) = nv(2) * miterScale;
end
end

function patches = fixedFrame(axH, crs, lonLim, latLim, t, options)
%FIXEDFRAME  Equal-count segmentation, ignoring the graticule.
nSeg = options.Segments;
nSide = max(60, ceil(nSeg / 4) * 15);
lonS = linspace(lonLim(1), lonLim(2), nSide);
latS = linspace(latLim(1), latLim(2), nSide);
lonB = [lonS, repmat(lonLim(2), 1, nSide), fliplr(lonS), ...
        repmat(lonLim(1), 1, nSide)];
latB = [repmat(latLim(1), 1, nSide), latS, repmat(latLim(2), 1, nSide), ...
        fliplr(latS)];
[xb, yb] = geo.project(lonB, latB, crs, Window = "closed");
ok = isfinite(xb) & isfinite(yb);
if nnz(ok) < 10
    patches = gobjects(1, 0);
    return
end
xb = xb(ok);
yb = yb(ok);
M = numel(xb);
ip1 = [2:M, 1];
im1 = [M, 1:M-1];
tx = xb(ip1) - xb(im1);
ty = yb(ip1) - yb(im1);
tl = hypot(tx, ty);
tl(tl == 0) = 1;
nx = -ty ./ tl;
ny = tx ./ tl;
cx = mean(xb);
cy = mean(yb);
flip = nx .* (xb - cx) + ny .* (yb - cy) < 0;
nx(flip) = -nx(flip);
ny(flip) = -ny(flip);
xo = xb + t * nx;
yo = yb + t * ny;

edges = round(linspace(1, M + 1, nSeg + 1));
patches = gobjects(1, nSeg);
m = 0;
for k = 1:nSeg
    idx = edges(k):(edges(k + 1) - 1);
    if isempty(idx)
        continue
    end
    m = m + 1;
    patches(m) = framePatch(axH, [xb(idx), fliplr(xo(idx))], ...
        [yb(idx), fliplr(yo(idx))], bandColour(k, options.Colors));
end
patches = patches(1:m);
end

function [x, y, nx, ny] = boundaryAnchors(crs, style, lonBreaks, latBreaks)
%BOUNDARYANCHORS  The boundary's vertices at the breaks, with UNIT
%   outward normals - one source for the neatline and the ticks, and the
%   same vertices the fancy band is built on, so all three agree.
if style == "rectangle"
    [xc, yc] = geo.project( ...
        [lonBreaks(1) lonBreaks(end) lonBreaks(end) lonBreaks(1)], ...
        [latBreaks(1) latBreaks(1) latBreaks(end) latBreaks(end)], crs, ...
        Window = "closed");
    xMin = min(xc);  xMax = max(xc);  yMin = min(yc);  yMax = max(yc);
    [xb, ~] = geo.project(lonBreaks, latBreaks(1) * ones(size(lonBreaks)), ...
        crs, Window = "closed");
    [~, yb] = geo.project(lonBreaks(1) * ones(size(latBreaks)), latBreaks, ...
        crs, Window = "closed");
    x  = [xb, xb, xMin * ones(size(yb)), xMax * ones(size(yb))];
    y  = [yMin * ones(size(xb)), yMax * ones(size(xb)), yb, yb];
    nx = [zeros(size(xb)), zeros(size(xb)), -ones(size(yb)), ones(size(yb))];
    ny = [-ones(size(xb)), ones(size(xb)), zeros(size(yb)), zeros(size(yb))];
    return
end
B = geo.internal.mapBoundary(crs, lonBreaks, latBreaks, Densify = 12);
% D-068: the incomplete boundary is refused in DRAWFRAME, once, for
% every Type. No second decision here - three copies of one rule is
% what R1 forbids, and the one that reaches a caller is the refusal.
x = B.X;  y = B.Y;
ok = isfinite(x) & isfinite(y);
[nx, ny] = outwardNormals(x, y, mean(x(ok)), mean(y(ok)), B.Tolerance);
len = hypot(nx, ny);
len(len == 0) = 1;
nx = nx ./ len;  ny = ny ./ len;          % mitre scale removed: ticks are lengths
end

function h = neatline(axH, crs, style, lonBreaks, latBreaks, lonLim, latLim)
%NEATLINE  One closed line along the map boundary (PV-174, Type plain).
if style == "rectangle"
    [xc, yc] = geo.project( ...
        [lonLim(1) lonLim(2) lonLim(2) lonLim(1)], ...
        [latLim(1) latLim(1) latLim(2) latLim(2)], crs, Window = "closed");
    xs = [min(xc) max(xc) max(xc) min(xc) min(xc)];
    ys = [min(yc) min(yc) max(yc) max(yc) min(yc)];
else
    % Densified between the breaks as RIBBONFRAME does, so a curved
    % boundary draws as a curve and not as a chord between graticules.
    B = geo.internal.mapBoundary(crs, lonBreaks, latBreaks, Densify = 12);
    % D-068: the incomplete boundary is refused in DRAWFRAME, once, for
    % every Type. No second decision here - three copies of one rule is
    % what R1 forbids, and the one that reaches a caller is the refusal.
    if B.Kind == "horizon"
        % PV-216. A RIM IS DRAWN FROM ITS OWN PROJECTED RING, not
        % densified in lon/lat like an extent edge. The loop below walks
        % lon/lat between consecutive vertices, and on a cap LARGER THAN
        % A HEMISPHERE the chord between two rim points passes OUTSIDE
        % the cap, so every interpolated point projects to NaN: measured
        % on stereographic (154 degrees), every vertex of the drawn line
        % came back NaN and the frame was an empty line object that
        % looked like a drawn one. orthographic (90) and gnomonic (84)
        % survived it, which is exactly how a defect this shape hides.
        %
        % The rim's ring is already the curve, sampled in BEARING and
        % projected, so there is nothing to interpolate: 360 samples,
        % one per degree, whose chord sag is 1 - cos(0.5 deg) = 3.8e-5
        % of the radius - 0.006 pt on a 145 pt map, below a device pixel.
        xs = [B.RingX, B.RingX(1)];
        ys = [B.RingY, B.RingY(1)];
        h = line('Parent', axH, 'XData', xs, 'YData', ys, ...
            'ZData', 6 * ones(size(xs)), ...
            'Color', geo.internal.pageStyle("of", axH, "ink"), ...
            'LineStyle', '-');
        return
    end
    V = [B.Lon, B.Lat];
    nV = size(V, 1);
    nSub = 12;
    xs = nan(1, nV * nSub);
    ys = nan(1, nV * nSub);
    for k = 1:nV
        kNext = mod(k, nV) + 1;
        lonB = V(kNext, 1);
        if abs(V(k, 1) - lonB) > 180
            lonB = lonB - 360 * sign(lonB - V(k, 1));
        end
        [px, py] = geo.project(linspace(V(k, 1), lonB, nSub), ...
            linspace(V(k, 2), V(kNext, 2), nSub), crs, Window = "closed");
        if any(~isfinite(px)) || any(~isfinite(py))
            continue                     % a gap beats a wrong half
        end
        at = (k - 1) * nSub + (1:nSub);
        xs(at) = px;  ys(at) = py;
    end
end
h = line('Parent', axH, 'XData', xs, 'YData', ys, ...
    'ZData', 6 * ones(size(xs)), ...
    'Color', geo.internal.pageStyle("of", axH, "ink"), 'LineStyle', '-');
end

function h = tickMarks(axH, crs, style, lonBreaks, latBreaks, L, pen)
%TICKMARKS  One NaN-separated line: a tick of length L along the outward
%   normal at every break, outward for L > 0 and inward for L < 0.
[x, y, nx, ny] = boundaryAnchors(crs, style, lonBreaks, latBreaks);
if isempty(x)
    h = gobjects(1, 0);
    return
end
ok = isfinite(x) & isfinite(y);
x = x(ok);  y = y(ok);  nx = nx(ok);  ny = ny(ok);
X = [x; x + L * nx; nan(size(x))];
Y = [y; y + L * ny; nan(size(y))];
h = line('Parent', axH, 'XData', X(:).', 'YData', Y(:).', ...
    'ZData', 6 * ones(1, numel(X)), ...
    'Color', geo.internal.pageStyle("of", axH, "ink"), 'LineWidth', pen);
end

function c = bandColour(i, colors)
if mod(i, 2) == 1
    c = colors(1, :);
else
    c = colors(2, :);
end
end

function h = framePatch(axH, x, y, colour)
%FRAMEPATCH  One band, at z = 6, with the hairline that makes it read.
%   The black edge is what makes a white segment a segment rather than a
%   gap. FaceLighting none because nothing in v2 lights anything, and a
%   patch that could be shaded would not be white on every machine.
h = patch('Parent', axH, 'XData', x, 'YData', y, ...
    'ZData', 6 * ones(size(x)), 'FaceColor', colour, ...
    'EdgeColor', [0 0 0], 'FaceLighting', 'none');   % pen set by drawFrame
end

function crs = leadingArguments_frame(crs)
% The optional positional arguments, as the arguments block declared them.
arguments
    crs = []
end
end
