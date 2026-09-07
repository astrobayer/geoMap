function box = plottedBox(axH)
%GEO.INTERNAL.PLOTTEDBOX  Where the map really is, in figure points.
%
%   SYNTAX
%     BOX = GEO.INTERNAL.PLOTTEDBOX(AX)
%
%   DESCRIPTION
%     An axes under `axis equal` does not fill its own Position: it
%     letterboxes, centring a box of the data's aspect ratio inside the
%     one it was given. Anything positioned in figure points against the
%     MAP - a colorbar beside it, a locator inset in its corner - has to
%     know the plotted rectangle rather than the axes rectangle, or it
%     will sit against empty space on two sides.
%
%     THIS FUNCTION EXISTS BECAUSE THE AUDIT DEMANDED IT, FOUR TIMES.
%     v1 carried this computation verbatim in `geoGmtColorbar`, in both
%     copies of `localAddHalfColorbar`, in `localAddDualScaleColorbar`
%     and in `localAddMapInset` - five copies - and its own comments
%     record two more in `geoScaleBar` and `geoNorthArrow`. That is
%     defect F6 at its purest. v2 wrote it twice, in GEO.COLORBAR and
%     GEO.INSET, and the duplicate-local-function check rejected the
%     second within the same round.
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes
%
%   OUTPUTS
%     box  (1,4) double  [x y w h] in FIGURE POINTS, lower-left origin.
%                        The axes Position itself when the data aspect
%                        is not usable, which is the honest fallback:
%                        without a ratio there is no letterboxing to
%                        correct for.
%
%   ACCURACY
%     Exact arithmetic on the axes rectangle and its data limits. The
%     rectangle comes from GEO.INTERNAL.AXESRECTPOINTS, which reads it
%     WITHOUT touching the axes; this function used to switch Units and
%     switch them back, which is defect PV-157 and is why that authority
%     exists. The letterboxing arithmetic below is unchanged.
%
%   ERRORS
%     (none; a degenerate aspect returns the axes rectangle unchanged)
%
%   EXAMPLE
%     box = geo.internal.plottedBox(ax);
%     cbPos = [box(1), box(2) - 20, box(3), 12];
%
%   LIMITATIONS
%     Assumes `axis equal`, which every map axes in this toolbox uses.
%     On an axes with a free aspect ratio the plotted box IS the axes
%     box, and that is what comes back - correct, but for a different
%     reason than the one this function is about.
%
%   See also GEO.COLORBAR, GEO.INSET, GEO.INTERNAL.ELEMENTEXTENT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
end

% PV-157: this used to set Units to 'points', read Position and set
% them back. On a TILEDLAYOUT-managed axes that read is not free - it
% flushes a pending relayout and the axes being read keeps the stale
% rectangle, so whichever tile was measured FIRST came back a
% different size from its siblings. One authority now, and it does
% not touch the object it measures.
% PV-215. THE LETTERBOX ARITHMETIC MOVED TO
% GEO.INTERNAL.PLOTBOXPOINTS, and with it the rule it used. This
% function inferred the aspect from diff(xlim)/diff(ylim), which is
% right on a map - where the axes holds exactly that aspect - and
% wrong on any axes that holds none: a colorbar's own axes, 300 by
% 14 points with limits 0..1 both ways, came back 14 by 14. This
% file's LIMITATIONS said the opposite of what it did, which is how
% it survived. The aspect is now READ from the axes (R3), and the
% answer on every map axes is unchanged to the bit.
box = geo.internal.plotBoxPoints(axH);
end
