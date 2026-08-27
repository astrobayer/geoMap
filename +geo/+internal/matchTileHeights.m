function matchTileHeights(axList, isMap)
%GEO.INTERNAL.MATCHTILEHEIGHTS  Make a series tile as tall as the map beside it.
%
%   SYNTAX
%     GEO.INTERNAL.MATCHTILEHEIGHTS(AXLIST, ISMAP)
%
%   DESCRIPTION
%     A map tile is fitted by aspect ratio, so it rarely fills the cell
%     the layout gave it. A series tile in the same row fills its cell
%     completely, and the two then read as different heights even though
%     the layout treated them identically. This reshapes each series
%     tile to the PLOTTED height of the map sharing its row.
%
%     TILEDLAYOUT IGNORES Position ON ITS CHILDREN - the assignment warns
%     and does nothing - so the series axes is reshaped through a plot-box
%     aspect of [tileWidth, targetHeight, 1] instead. Do not replace this
%     with Position; it was tried in v1 and does not work.
%
%     EXTRACTED FROM GEO.PANEL, unchanged in behaviour. The front carries
%     a 200 executable line budget it had reached at 194 before the
%     shared-bar work; geometry that a front merely CALLS is not
%     orchestration and belongs here, where it can also be reused.
%
%   INPUTS
%     axList  (1,:) matlab.graphics.axis.Axes  Every tile axes, in order.
%     isMap   (1,:) logical  True where the corresponding tile is a map.
%
%   OUTPUTS
%     (none) Tiles are reshaped in place.
%
%   ACCURACY
%     Geometric. A series tile whose row holds a map ends with a plot-box
%     height equal to that map's plotted height, capped at its own tile
%     height; one with no map in its row is left untouched.
%
%   ERRORS
%     (none raised)
%
%   EXAMPLE
%     geo.internal.matchTileHeights(axList, [true false]);
%
%   LIMITATIONS
%     Rows are matched by vertical centre within half a tile height, so a
%     layout whose rows overlap vertically cannot be matched reliably.
%     Deleted or invalid axes are skipped rather than reported.
%
%   See also GEO.PANEL, GEO.INTERNAL.PLOTTEDBOX, GEO.INTERNAL.AXESRECTPOINTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 28-Aug-2026 | Claude Opus 5 (Anthropic)

drawnow;
maps = axList(isMap);
series = axList(~isMap);
if isempty(maps) || isempty(series)
    return
end
[midY, contentH] = mapGeometry(maps);
for a = series(:).'
    if ~isvalid(a), continue, end
    tile = geo.internal.axesRectPoints(a);
    [dY, hit] = min(abs(midY - (tile(2) + tile(4) / 2)));
    if dY > 0.5 * tile(4) || ~isfinite(contentH(hit)) || tile(3) <= 0
        continue        % no map shares this row; leave it alone
    end
    target = min(contentH(hit), tile(4));
    if target > 0
        a.PlotBoxAspectRatioMode = 'manual';
        a.PlotBoxAspectRatio = [tile(3), target, 1];
    end
end
end

% ======================================================================
function [midY, contentH] = mapGeometry(maps)
%MAPGEOMETRY  Each map's tile centre and its PLOTTED height.
%   GEO.INTERNAL.PLOTTEDBOX, not a local copy: v1 carried its own here,
%   one of the five the duplicate-local check exists to prevent (F6).
%
%   THE RECTANGLE IS READ THROUGH GEO.INTERNAL.AXESRECTPOINTS, and that
%   matters more here than anywhere else in the toolbox. PV-157 was at
%   its worst in this loop: every tile of a panel is a child of the same
%   TILEDLAYOUT, and setting Units on the first one flushed a pending
%   relayout, so that tile kept the old rectangle while the rest got the
%   new one - 62.214 pt against 52.679, on a 0.02 relative bound. The odd
%   tile was always the first one READ, which reversing the loop order
%   proved. The one authority is non-mutating and has no such effect.
midY = nan(1, numel(maps));
contentH = nan(1, numel(maps));
for k = 1:numel(maps)
    if ~isvalid(maps(k)), continue, end
    tile = geo.internal.axesRectPoints(maps(k));
    box = geo.internal.plottedBox(maps(k));
    midY(k) = tile(2) + tile(4) / 2;
    contentH(k) = box(4);
end
end
