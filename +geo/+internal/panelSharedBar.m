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
%     round's where it survived measurement; the strip and the growth
%     were rewritten in PV-204, and the notes say what was refuted.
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
%     caption render at their requested sizes. Since PV-204 the page is
%     grown by exactly the bar's reported deficit, rounded up to whole
%     device pixels, so the bar sits GEO.COLORBAR's own gap under the
%     lowest label row and within two device pixels above the page
%     margin - one for the whole-pixel strip, one because a rendered
%     text extent moves by up to a pixel when its tile is translated
%     (measured 0.36 pt on the same labels) and the bar is anchored to
%     that extent. The 6.7 pt residual earlier versions carried was
%     PV-211's misreading, not a clamp.
%
%   ERRORS
%     geo:panel:SharedBarNeedsOneScale - the map tiles carry different
%                              colour limits, so one bar cannot honestly
%                              label them.
%     geo:panel:PageNotApplied - the window would not take the grown
%                              page in three attempts.
%
%   WARNINGS
%     geo:panel:BarStillClamped - after the page was grown the bar's own
%                              re-read still finds it clamped, which the
%                              translation invariance below says cannot
%                              happen; the host has broken the premise.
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
%   geoMap v2.0 | 06-Sep-2026 | Claude Fable 5.1 (Anthropic)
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
% Nothing derived here (PV-173): an empty size lets GEO.COLORBAR resolve
% its own from the map axes it is anchored to - the authority every tile
% uses - so the bar and the labels share one basis by construction.
fs = options.FontSize;
maps = axList(isMap);
maps = maps(isgraphics(maps));
H = geo.colorbar(maps(1), Anchor = maps, Label = options.ColorbarLabel, ...
    Length = 1, Arrows = options.ColorbarArrows, ...
    FontName = options.FontName, FontSize = fs);
cb = H.Axes;

% THE STRIP IS WHAT THE PAGE LACKS, NOT THE BAR'S WHOLE CLEARANCE
% (PV-204). GEO.COLORBAR anchors the bar under the PLOTTED maps - gap,
% label overhang, its own box, the page margin - and reports two
% numbers: Clearance, that whole distance from the plotted bottom, and
% Deficit, how far below the page margin the bar wanted to go before the
% PV-153 clamp lifted it. The first version here grew the page by the
% CLEARANCE, which counts the room that already exists under a
% letterboxed tile - the letterbox and the layout's padding - a second
% time. Measured on the five-tile Greenland panel at the default page:
% Clearance 55.6 pt, Deficit 25.6 pt, and the clearance-sized strip left
% the bar 8 pt under the labels with 30.5 pt of dead page beneath it,
% which is the gap PV-204(3) reported from the reader's side. Growing by
% the DEFICIT puts the bar at the margin, 8 pt under the label row, and
% not a point of page more.
%
% THE FIGURE GROWS; THE TILES DO NOT SHRINK. This is GEO.COLORBAR's own
% MAKEROOM doctrine, applied one level up: growing the page changes
% nothing anyone measures about the maps, while shortening the layout
% re-letterboxes every tile and changes the plotted heights this
% function promises are equal. The layout is put on the FRACTION of the
% page it is about to have and the figure is grown under it, so every
% tile is translated by the strip and nothing else changes.
%
% ONE PASS CLOSES EXACTLY, and the notes that used to stand here saying
% otherwise - an overhang that grew from 7.89 to 18.53 pt as the page
% grew, an iteration converging at 0.94 a pass - were readings taken
% through PV-211, when every tiled rectangle was read against the wrong
% box the moment the layout left the full page. Read correctly, the
% label overhang is invariant under the translation (7.56 pt before and
% after on the panel above), so the deficit measured at the anchor is
% the strip, to the pixel. The strip is rounded UP to whole device
% pixels: a window holds an integer number of them, and a fractional
% request would round down half the time and hand the remainder back to
% the clamp. The bar may therefore sit up to a pixel above the margin
% from the rounding, and up to another from the rendered text extent it
% is anchored to, which moves by a fraction of a pixel when the tile is
% translated (measured 0.36 pt on the same labels) - never below the
% labels.
figH = ancestor(cb, 'figure');
priorUnits = tl.Units;
restore = onCleanup(@() set(tl, 'Units', priorUnits)); %#ok<NASGU>
priorFig = get(figH, 'Units');
restoreFig = onCleanup(@() set(figH, 'Units', priorFig)); %#ok<NASGU>

onePixel = 72 / get(groot, 'ScreenPixelsPerInch');
strip = ceil(H.Deficit / onePixel) * onePixel;
if strip > 0
    makeRoomBelow(tl, figH, strip);
end
geo.internal.layout("update", figH);
% REPORT, NEVER DEGRADE (R4). The one pass rests on the translation
% invariance measured above; if the bar's own re-read after the update
% still finds it clamped, the premise has failed on this host and the
% caller is told rather than handed a bar in the label row.
after = geo.internal.layout("data", maps(1), "colorbar");
if ~isempty(after) && after.Deficit > onePixel
    warning('geo:panel:BarStillClamped', ...
        ['The shared colour bar is still %.2f pt short of the room it ' ...
         'needs after the page was grown by %.2f pt. It sits in the ' ...
         'label row; export at a larger Height or set TileSize larger.'], ...
        after.Deficit, strip);
end
end

function makeRoomBelow(tl, figH, strip)
%MAKEROOMBELOW  Put the layout on the fraction of the page it is about
%   to have, then grow the page under it.
%   THE FIGURE GROWS AND THE TILES KEEP THEIR SIZE. Shortening the
%   layout instead would re-letterbox every tile and change the plotted
%   heights GEO.PANEL promises are equal. The layout's ORIGINAL
%   fractional box is scaled into what will be left above the strip, so
%   in points its height is unchanged and every tile is translated by
%   exactly the strip.
%
%   THE LAYOUT STAYS ON A FRACTION OF THE PAGE (PV-203). Leaving its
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
%
%   THE FIGURE GROWTH IS VERIFIED, NOT ASSUMED (PV-207's second site).
%   In an interactive Windows session the first Position set on a figure
%   that has already been shown is dropped by the window manager -
%   measured: 630 pt asked to be 680 read back 630, and the identical
%   second set read 680 - and every earlier bar measurement on the
%   bridge was taken on a page that had silently NOT grown. The size is
%   read back after a DRAWNOW and set again, up to three times; a window
%   that still disagrees is refused, because a bar placed on a page of
%   unknown height is the clamp coming back by another door.
%
%   THE TYPES ARE DECLARED BECAUSE THE UNITS TOGGLE BELOW DEPENDS ON
%   ONE OF THEM. A figure is not positioned by a layout manager, so
%   reading ITS Position after setting its Units is safe where the same
%   four lines on an AXES are PV-157. The audit's unitsToggleReads
%   check earns that exemption from this declaration rather than from
%   the variable's name, so the claim is stated where it is relied on.
arguments
    tl (1,1) matlab.graphics.layout.TiledChartLayout
    figH (1,1) matlab.ui.Figure
    strip (1,1) double
end
opFrac0 = normalisedOuter(tl);
set(figH, 'Units', 'points');
fp = get(figH, 'Position');
newH = fp(4) + strip;
f = strip / newH;
tl.Units = 'normalized';
tl.OuterPosition = [opFrac0(1), f + opFrac0(2) * (1 - f), ...
                    opFrac0(3), opFrac0(4) * (1 - f)];
onePixel = 72 / get(groot, 'ScreenPixelsPerInch');
for attempt = 1:3
    set(figH, 'Position', [fp(1), fp(2), fp(3), newH]);
    drawnow;
    got = get(figH, 'Position');
    if abs(got(4) - newH) <= onePixel
        return
    end
end
error('geo:panel:PageNotApplied', ...
    ['The page was set to %.1f pt tall three times to seat the shared ' ...
     'colour bar and the window holds %.1f. The bar cannot be placed ' ...
     'on a page of unknown height.'], newH, got(4));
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
