function cb = panelSharedBar(tl, axList, isMap, options)
%GEO.INTERNAL.PANELSHAREDBAR  One colour scale for the whole panel, spanning it.
%
%   SYNTAX
%     CB = GEO.INTERNAL.PANELSHAREDBAR(TL, AXLIST, ISMAP, OPTIONS)
%
%   DESCRIPTION
%     Extracted verbatim from GEO.PANEL, which is an L4 front carrying a
%     200 executable line budget it had already reached at 194 before the
%     shared bar existed. A front orchestrates public geo.* elements; the
%     arithmetic of WHERE a panel-wide bar goes, and of growing the page
%     under it, is not orchestration. The reasoning below is the original
%     round's, unchanged.
%
%   INPUTS
%     tl       (1,1) TiledChartLayout  The panel's layout.
%     axList   (1,:) Axes              Every tile axes, in order.
%     isMap    (1,:) logical           True where the tile is a map.
%     options  (1,1) struct            GEO.PANEL's resolved options.
%
%   OUTPUTS
%     cb  (1,:) Axes  The bar's axes, or empty when no bar was drawn.
%
%   ACCURACY
%     Geometric, and the numbers are in the notes below: the bar is built
%     at its anchor rather than moved, so the strip, ticks, subticks and
%     caption render at their requested sizes. The residual 6.7 points of
%     clearance below the label row is PV-153 and is named, not absorbed.
%
%   ERRORS
%     geo:panel:SharedBarNeedsOneScale - the map tiles carry different
%                              colour limits, so one bar cannot honestly
%                              label them.
%
%   EXAMPLE
%     cb = geo.internal.panelSharedBar(tl, axList, isMap, options);
%
%   LIMITATIONS
%     One bar for one panel, on the south side. A caller wanting a bar
%     per row, or on another side, wants GEO.COLORBAR with its own Anchor.
%
%   See also GEO.PANEL, GEO.COLORBAR, GEO.INTERNAL.LAYOUT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 28-Aug-2026 | Claude Opus 5 (Anthropic)
%   PV-166. A tile's own bar belongs to that tile: it takes the tile's
%   space and stops at its width, which is what put a bar across the
%   fifth map of a five-map panel. A panel-wide scale has to be
%   anchored to the LAYOUT, which is what Layout.Tile = "south" does -
%   the layout then reserves a strip for it and no tile pays.
%
%   The tiles must already share one scale for this to be honest;
%   SharedCLim is what makes that true, so this is refused rather than
%   drawn misleadingly when the maps disagree.
cb = gobjects(1, 0);
first = find(isMap, 1);
if isempty(first) || ~isgraphics(axList(first))
    return
end
live = find(isMap(:).' & isgraphics(axList(:)).');
lims = zeros(numel(live), 2);
for k = 1:numel(live)
    lims(k, :) = clim(axList(live(k)));
end
if size(lims, 1) > 1 && any(any(abs(lims - lims(1, :)) > 0))
    error('geo:panel:SharedBarNeedsOneScale', ...
        ['Colorbar = "shared" draws ONE scale for the panel, but the ' ...
         'tiles carry %d different colour limits. Set SharedCLim, or ' ...
         'use "each" so every tile states its own.'], ...
        size(unique(lims, 'rows'), 1));
end
% THROUGH GEO.COLORBAR, not MATLAB's. The first version of this called
% colorbar() directly and anchored it with Layout.Tile - which spans
% the panel correctly but throws away everything the toolbox's own bar
% provides: the cap arrows, the subticks between labelled ticks, the
% GMT frame. Those are not decoration; the subticks are how a reader
% interpolates between labels.
%
% THE SECOND VERSION DREW THAT BAR AND THEN MOVED IT, and moving it was
% the defect (PV-166). The bar's axes carries limits equal to its own
% size in points, so writing a normalized Position keeps the limits and
% rescales everything inside: measured here, 3.3010 points per unit
% across and 0.5178 down, which rendered the 12-point strip at 6.21, the
% 3-point subticks at 1.55, and pushed the caption 2.27 points into the
% tick numbers. The 0.16 and the [0.08 0.055 0.84 0.030] below it were
% guesses at a geometry the bar had already computed exactly.
%
% NOW THE BAR IS BUILT WHERE IT BELONGS. Anchor = the map tiles makes
% geo.colorbar span their union - so the bar lines up with the MAPS
% rather than with a margin someone estimated - and Reserved comes back
% as the strip it actually needs, in points, which is what the layout is
% shortened by. The tiles then move, so the bar is repositioned through
% the registry it is already registered in; nobody sets its Position.
fs = geo.internal.tileTextScale(axList(first), options.FontSize);
maps = axList(isMap);
maps = maps(isgraphics(maps));
H = geo.colorbar(maps(1), Anchor = maps, Label = options.ColorbarLabel, ...
    Length = 1, Arrows = options.ColorbarArrows, ...
    FontName = options.FontName, FontSize = fs);
cb = H.Axes;

% CLEARANCE, NOT RESERVED(4). The first version here shortened by the
% bar's own height plus a gap it invented, which left out the graticule
% label row the bar has to clear - and the bar landed on the PV-153
% clamp at y = 2.00 exactly, which is what a clamp looks like from the
% outside. The bar knows the whole figure and reports it.
%
% THE FIGURE GROWS; THE TILES DO NOT SHRINK. This is GEO.COLORBAR's own
% MAKEROOM doctrine, applied one level up: growing the page changes
% nothing anyone measures about the maps, while shortening the layout
% re-letterboxes every tile and changes the plotted heights this
% function promises are equal. The layout is pinned in POINTS and slid
% up by the strip, then the figure is grown by the same amount, so the
% tiles keep their exact geometry and the strip appears below them.
%
% THE FIGURE RESIZE IS DELIBERATELY LAST, and that is not decoration.
% GETPIXELPOSITION - which every geoMap rectangle is read through - is
% NOT refreshed when a TiledChartLayout changes shape: measured, the
% tile moved 5.984 points and the reading moved 0.000, and none of seven
% candidate refresh calls helped. A FIGURE resize does refresh it
% (measured: both moved 8.250, exactly). So the sequence ends with the
% one operation that leaves every reading live. The staleness itself is
% a defect of its own and is recorded as one; this order means the panel
% does not depend on it being fixed.
figH = ancestor(cb, 'figure');
priorUnits = tl.Units;
restore = onCleanup(@() set(tl, 'Units', priorUnits)); %#ok<NASGU>
priorFig = get(figH, 'Units');
restoreFig = onCleanup(@() set(figH, 'Units', priorFig)); %#ok<NASGU>

% ONE PASS, AND THE RESIDUAL IS PV-153's, NOT THIS FUNCTION'S. Making
% room moves the tiles, the tiles redraw their graticule, and the label
% overhang the bar must clear grows with them: 7.89 points when the bar
% was built, 18.53 once the page had grown. So one reservation
% under-reserves, and the PV-153 clamp takes the difference - here 6.72
% points.
%
% ITERATING WAS TRIED AND IS NOT THE REPAIR, which is worth recording
% because it looks like one. Feeding the reported deficit back in gave
% 6.72, 6.31, 5.95, 5.60, 5.27 over five passes - a ratio of 0.94, so
% roughly eighty passes to close - while the clearance being chased rose
% from 65.03 to 69.82. The target moves about as fast as the chase, and
% the figure grows six points a pass to buy a third of a point. The loop
% was removed rather than tuned.
%
% WHAT THIS ROUND DOES FIX is everything the bar itself controls: the
% strip, ticks, subticks, caps and caption are at their requested sizes
% instead of 52% of them. The bar now sits 1.31 points clear of the
% label row where it should sit 8, and that last 6.7 points is the
% named, measured, scoped defect PV-153 - not something to bury here.
makeRoomBelow(tl, figH, H.Clearance);
geo.internal.layout("update", figH);
end

function makeRoomBelow(tl, figH, strip)
%MAKEROOMBELOW  Slide the layout up, then grow the page under it.
%   THE FIGURE GROWS AND THE TILES KEEP THEIR SIZE. Shortening the
%   layout instead would re-letterboxes every tile and change the
%   plotted heights GEO.PANEL promises are equal.
%
%   THE FIGURE RESIZE IS LAST ON PURPOSE. GETPIXELPOSITION - which every
%   geoMap rectangle is read through - is not refreshed when a
%   TiledChartLayout changes shape (measured: the tile moved 5.984
%   points and the reading moved 0.000, and none of seven candidate
%   refresh calls helped), while a FIGURE resize does refresh it
%   (measured: both moved 8.250, exactly). Ending on the figure leaves
%   every reading live.
%
%   AND THE LAYOUT IS PUT BACK ON A FRACTION OF THE PAGE. Leaving its
%   Units in points PINS it to an absolute rectangle, so it stops
%   following the figure: measured on the five-tile Greenland panel, the
%   page ended 1045.5 x 630 pt with the layout still 771 x 454.5 - a
%   fraction of [0 0.08 0.74 0.72], which is 26% of the width dead on
%   the right and 20% dead at the top. That one defect produced all
%   three reported symptoms: the overall title looked gone because it
%   sits at the top of a layout that had stopped reaching the top of the
%   page; the gap under the bottom tiles was the layout floating above a
%   bar anchored to the figure; and the bar's label was clipped because
%   the bar had nothing but the page edge beneath it.
opFrac0 = normalisedOuter(tl);
tl.Units = 'points';
op = tl.OuterPosition;
tl.OuterPosition = [op(1), op(2) + strip, op(3), op(4)];

set(figH, 'Units', 'points');
fp = get(figH, 'Position');
newH = fp(4) + strip;
set(figH, 'Position', [fp(1), fp(2), fp(3), newH]);
drawnow;

% The strip as a fraction of the page it now sits on, and the layout's
% ORIGINAL fractional box scaled into what is left above it.
f = strip / newH;
tl.Units = 'normalized';
tl.OuterPosition = [opFrac0(1), f + opFrac0(2) * (1 - f), ...
                    opFrac0(3), opFrac0(4) * (1 - f)];
end

% ======================================================================
function op = normalisedOuter(tl)
%NORMALISEDOUTER  The layout's box as a FRACTION, whatever its Units are.
%   Read before anything is moved, so the restore above has the shape the
%   caller actually gave the layout rather than assuming it filled the
%   page.
old = tl.Units;
restore = onCleanup(@() set(tl, 'Units', old)); %#ok<NASGU>
tl.Units = 'normalized';
op = tl.OuterPosition;
end
