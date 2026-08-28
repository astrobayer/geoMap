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
%     THIS CARRIES THE PV-157 IDIOM AND KNOWS IT. The body below toggles
%     Units to points and reads Position back - the eighth copy of the
%     four lines PV-157 removed from seven other sites, and sitting in
%     the one place PV-157 measured as worst: a tile of a TILEDLAYOUT,
%     where the toggle flushes a pending relayout so the first axes READ
%     keeps the stale rectangle (62.214 pt against 52.679) while its
%     siblings get the new one.
%
%     IT IS LEFT HERE DELIBERATELY, AND THAT IS NOT AN ENDORSEMENT. This
%     extraction exists to bring GEO.PANEL under its 200-line budget, and
%     WORKFLOW_GUIDE Part 6b is explicit that a substantial change is not
%     mixed with an unrelated repair - "a red run in a mixed round tells
%     you nothing about which half caused it". Swapping this for
%     GEO.INTERNAL.AXESRECTPOINTS also removes an incidental relayout
%     FLUSH that later label placement may be relying on, which is a
%     behaviour change and needs its own round with its own verdict. The
%     move is therefore byte-for-byte behaviour-preserving; the repair is
%     recorded as a finding and taken separately.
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
oldUnits = get(axH, 'Units');
restore = onCleanup(@() set(axH, 'Units', oldUnits)); %#ok<NASGU>
set(axH, 'Units', 'points');
pos = get(axH, 'Position');
if pos(4) <= 0
    fs = 9;
    return
end
fs = min(max(0.026 * pos(4), 6), 9);
end
