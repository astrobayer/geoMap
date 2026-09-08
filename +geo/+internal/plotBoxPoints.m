function box = plotBoxPoints(axH)
%GEO.INTERNAL.PLOTBOXPOINTS  The rectangle the axes actually draws in.
%
%   SYNTAX
%     BOX = GEO.INTERNAL.PLOTBOXPOINTS(AX)
%
%   DESCRIPTION
%     An axes has TWO rectangles and they are not the same one. Position
%     is the box it was given; the PLOT BOX is the box it draws in, which
%     is Position letterboxed to the aspect ratio the axes is holding.
%     Data coordinates, and MATLAB's own `normalized` units, map onto the
%     PLOT BOX - so anything converting between data or normalized units
%     and figure points has to use this rectangle and not Position.
%
%     WHETHER THE AXES HOLDS AN ASPECT AT ALL IS READ, NOT ASSUMED
%     (R3), and that is the whole repair. `DataAspectRatioMode` manual
%     means it does - `axis equal` sets it - and the plot box is
%     Position letterboxed to (x-range / DataAspectRatio(1)) over
%     (y-range / DataAspectRatio(2)). Auto on both modes means it holds
%     none, and the plot box IS Position. Letterboxing unconditionally
%     by `diff(xlim)/diff(ylim)`, which is what GEO.INTERNAL.PLOTTEDBOX
%     did, gets the right answer on a map - where the axes holds exactly
%     that aspect - and a badly wrong one on an axes holding none: a
%     colorbar's own axes, 300 by 14 points with limits 0..1 both ways,
%     comes back 14 by 14 from that rule and 300 by 14 from this one.
%
%     AND NOT FROM PLOTBOXASPECTRATIO, WHICH IS NOT READY WHEN IT IS
%     ASKED. MATLAB derives it from the data aspect LAZILY: on a square
%     axes carrying a 2:1 map it reads [400 400 200] - the figure's
%     pixel size - until the next DRAWNOW, and [3.14159 1.5708 1] after.
%     `PlotBoxAspectRatioMode` says "manual" the whole time, so it is no
%     guard, and the stale ratio is 1.0 - plausible, not obviously
%     wrong. The first version of this function read it and letterboxed
%     a 2:1 map into a 300 by 300 square; the suite caught it on the
%     point that exists for exactly that geometry. A property that
%     EXISTS is not a property that is CURRENT, which is PV-157's lesson
%     arriving through another door.
%
%     WHY IT IS ITS OWN FUNCTION. Two callers need it for different
%     reasons - GEO.INTERNAL.PLOTTEDBOX, so an element can sit against
%     the map rather than against empty letterbox, and
%     GEO.INTERNAL.TEXTRECTS, so a measured text extent lands where the
%     glyphs are - and PV-215 is what happened when the second one
%     computed its own: every text rectangle on a letterboxed axes came
%     back stretched by the letterbox ratio, 1.178 on a world map, and
%     PV-210 was filed on the output.
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes
%
%   OUTPUTS
%     box  (1,4) double  [x y w h] in FIGURE POINTS, lower-left origin.
%                        Position itself when the axes holds no aspect,
%                        which is not a fallback but the answer: with
%                        nothing to letterbox to, the plot box is the
%                        whole rectangle.
%
%   ACCURACY
%     Exact arithmetic on the axes rectangle, its DataAspectRatio and its
%     limits.
%     The rectangle comes from GEO.INTERNAL.AXESRECTPOINTS, which reads
%     it without touching the axes (PV-157). Verified against the RASTER
%     rather than against another conversion: a text drawn in an axes,
%     printed with and without it and the two images differenced, so the
%     differing pixels are the glyphs themselves. Four axes - a map, a
%     framed map, a free-aspect axes and a colorbar-shaped one - agree
%     with the drawn glyphs to within one device pixel; the Position
%     rectangle misses the two letterboxed cases by 32 and 22 points.
%
%   ERRORS
%     (none; an axes holding no aspect returns its Position rectangle)
%
%   EXAMPLE
%     box = geo.internal.plotBoxPoints(ax);
%     % Where data (x, y) lands, in figure points:
%     xl = xlim(ax);  yl = ylim(ax);
%     px = box(1) + (x - xl(1)) / diff(xl) * box(3);
%
%   LIMITATIONS
%     Two dimensions only. PlotBoxAspectRatio has a third component and
%     a 3-D view letterboxes differently; nothing in this toolbox draws
%     one, and a caller that does would get the 2-D box.
%
%   See also GEO.INTERNAL.PLOTTEDBOX, GEO.INTERNAL.TEXTRECTS,
%   GEO.INTERNAL.AXESRECTPOINTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 07-Sep-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
end

pos = geo.internal.axesRectPoints(axH);
% THE DATA ASPECT FIRST, BECAUSE IT IS THE ONE THAT IS READY.
% PlotBoxAspectRatio is derived from it LAZILY: measured on a
% square axes carrying a 2:1 map, it reads [400 400 200] - the
% figure's pixel size - until the next DRAWNOW, and only then
% [3.14159 1.5708 1]. Its MODE says "manual" throughout, so the
% mode is no guard, and the stale ratio is 1.0, which is plausible
% rather than obviously wrong: it letterboxes a 2:1 map into a
% square and nothing complains. DataAspectRatio and the limits are
% correct immediately.
if axH.DataAspectRatioMode == "manual"
    d = get(axH, 'DataAspectRatio');
    want = (diff(xlim(axH)) / d(1)) / (diff(ylim(axH)) / d(2));
elseif axH.PlotBoxAspectRatioMode == "manual"
    % Set by a caller rather than derived, so it is the value they
    % set and not one waiting to be recomputed.
    p = get(axH, 'PlotBoxAspectRatio');
    want = p(1) / p(2);
else
    box = pos;
    return
end
boxAspect = pos(3) / pos(4);
if ~isfinite(want) || want <= 0 || ~isfinite(boxAspect) || boxAspect <= 0
    box = pos;
    return
end
if want > boxAspect
    w = pos(3);
    h = w / want;
else
    h = pos(4);
    w = h * want;
end
box = [pos(1) + (pos(3) - w) / 2, pos(2) + (pos(4) - h) / 2, w, h];
end
