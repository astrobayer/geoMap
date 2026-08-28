function fs = tileTextScale(axH, wanted)
%GEO.INTERNAL.TILETEXTSCALE  One derived text size for everything a tile draws.
%
%   SYNTAX
%     FS = GEO.INTERNAL.TILETEXTSCALE(AXH, WANTED)
%
%   DESCRIPTION
%     PV-164. Dropping the size instead of deriving it let each front fall
%     back to its OWN default, and GEO.TITLE's is larger - the tile
%     captions then collided while the labels underneath were correctly
%     small. A tile has ONE text scale: it is computed once here, by the
%     same rule GEO.GRATICULE uses (0.026 of the axes height, floored at
%     6 pt for print, capped at 9 pt so a full-size figure is unchanged),
%     and every front on that tile is given it.
%
%     AN EXPLICIT SIZE IS OBEYED, per R5. WANTED empty means "the caller
%     said nothing", which is distinguishable from "the caller named 9",
%     and only the first is derived.
%
%     THE RECTANGLE IS READ, NEVER SET (PV-193, and PV-194 is why it
%     could finally be done). This used to toggle Units to points and
%     read Position back - the eighth copy of the four lines PV-157
%     removed from seven other sites, sitting in the one place PV-157
%     measured as worst: a tile of a TILEDLAYOUT, where the toggle
%     flushes a pending relayout and the first axes READ keeps the stale
%     rectangle (62.214 pt against 52.679) while its siblings get the
%     new one.
%
%     THE SWAP WAS HELD BACK ONCE, DELIBERATELY, AND THAT WAS RIGHT. The
%     toggle's flush was load-bearing: GEO.PANEL filled each tile as it
%     created it, so without the flush a front measured an axes the
%     layout had not placed yet. Removing the toggle alone would have
%     traded one wrong rectangle for another. GEO.PANEL now creates every
%     tile, calls DRAWNOW, and fills afterwards, so the rectangle is
%     SETTLED when this is asked - and the flush has nothing left to do.
%     Both halves are one repair and neither is correct without the other.
%
%   INPUTS
%     axH     (1,1) matlab.graphics.axis.Axes  The tile.
%     wanted  (1,:) double  The caller's explicit size, or [] for none.
%
%   OUTPUTS
%     fs  (1,1) double  Points. WANTED when non-empty, else the derived
%                       size in [6, 9].
%
%   ACCURACY
%     Exact by construction: min(max(0.026*h, 6), 9) for an axes of height
%     h points, and 9 for a degenerate axes of non-positive height.
%
%   ERRORS
%     (none raised)
%
%   EXAMPLE
%     fs = geo.internal.tileTextScale(axH, []);   % derive it
%
%   LIMITATIONS
%     The size follows the axes height only. A very wide, short tile gets
%     a size derived from its short side, which is the binding direction
%     for stacked text but not for a single long caption.
%
%   See also GEO.PANEL, GEO.GRATICULE, GEO.INTERNAL.AXESRECTPOINTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 28-Aug-2026 | Claude Opus 5 (Anthropic)

if ~isempty(wanted)
    fs = wanted;
    return
end
rect = geo.internal.axesRectPoints(axH);
if rect(4) <= 0
    fs = 9;
    return
end
fs = min(max(0.026 * rect(4), 6), 9);
end
