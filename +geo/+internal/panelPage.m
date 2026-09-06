function page = panelPage(figH, rows, cols, tileSize)
%GEO.INTERNAL.PANELPAGE  The panel's page: rows x cols of one stated tile (D-052).
%
%   SYNTAX
%     PAGE = GEO.INTERNAL.PANELPAGE(FIGH, ROWS, COLS, TILESIZE)
%
%   DESCRIPTION
%     PV-195. GEO.PANEL set no page - `figure('Color', 'w')` and nothing
%     more - so every tile dimension, and with it the text scale
%     GEO.INTERNAL.TILETEXTSCALE derives and the label budget
%     GEO.NICETICKS takes from it, was a function of the HOST's default
%     figure. Measured: the bridge's default figure is 1045.5 x 630 pt
%     (a DefaultFigurePosition of 1394 x 840 px), a hosted runner's is
%     MATLAB's factory 420 x 315 pt, so one [1 3] panel had 285 pt tiles
%     on one machine and 140 pt tiles on the other, from identical
%     sources. A panel is now sized from rows, columns and a stated
%     tile, BEFORE its layout exists, and is the same figure everywhere.
%
%     THE DEFAULT TILE IS MATLAB'S FACTORY FIGURE. 560 x 420 px at 96 dpi
%     is 420 x 315 pt, so a one-tile panel is exactly the figure a front
%     gets on a factory-default host, and an R x C panel is R x C of
%     them. It is a LITERAL, deliberately, and not read from the root:
%     the point is that the page does not depend on what this host says.
%     Its consequence on the two panels the suite measures: the [2 3]
%     Greenland panel keeps its 315 pt rows on the bridge, so the label
%     budget there is unchanged, while hosted CI moves from 140 pt to
%     420 pt tiles - which is the convergence D-052 is for.
%
%     SET AFTER CREATION, IN POINTS, AND READ BACK. PV-207 measured that
%     a figure CREATED with a pixel Position alternates between honouring
%     it as the inner and the outer size on Windows, and that a Position
%     set afterwards does not; this is that idiom. A second site of the
%     same window-manager race was measured while building this: in an
%     interactive Windows session the first Position set on a figure
%     that has ALREADY BEEN SHOWN is dropped outright - asked 680 pt,
%     read 630, and the identical second set read 680 - so the size is
%     read back after a DRAWNOW and set again, up to three times, and
%     refused if the window still disagrees (R4). The value returned is
%     the read-back, not the request.
%
%   INPUTS
%     figH      (1,1) matlab.ui.Figure  Freshly created. Its Units are
%                                       restored on return.
%     rows      (1,1) double            The grid.
%     cols      (1,1) double
%     tileSize  [] | (1,2) double | (1,2) string
%                                       One tile's [w h]. EMPTY is the
%                                       default above; numbers are
%                                       points; strings carry their unit
%                                       (D-051) - "pt", "cm", "mm", "in".
%
%   OUTPUTS
%     page  (1,2) double  [w h] in points, READ BACK from the figure after
%                         the page was applied.
%
%   ACCURACY
%     The request is the tile times the grid, exactly. A window is an
%     integer number of device pixels, so what the figure holds can
%     differ from the request by at most one pixel per side - 0.75 pt at
%     96 dpi - and that is the bound the read-back is accepted within.
%     At the default tile the request is a whole number of pixels and
%     the read-back equals it to the bit, which TestE4 asserts.
%
%   ERRORS
%     Input:
%       geo:panel:BadTileSize    - not empty, a (1,2) positive finite
%                                  numeric, or a (1,2) string. A bad unit
%                                  is refused by GEO.INTERNAL.PARSELENGTH.
%     Platform:
%       geo:panel:PageNotApplied - the window did not take the size in
%                                  three attempts; the message says what
%                                  it holds.
%
%   EXAMPLE
%     figH = figure('Color', 'w');
%     page = geo.internal.panelPage(figH, 2, 3, []);     % 1260 x 630 pt
%
%   LIMITATIONS
%     Left and bottom are left where the host put the window; only the
%     size is decided here. A large grid at the default tile makes a
%     window taller than a small screen, which the window manager may
%     move but does not, measured, resize: 1680 x 945 pt asked and read
%     back three times of three on a 1440 px screen.
%
%   See also GEO.PANEL, GEO.INTERNAL.FIGUREPAGE, GEO.INTERNAL.PARSELENGTH.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Sep-2026 | Claude Fable 5.1 (Anthropic)

arguments
    figH (1,1) matlab.ui.Figure
    rows (1,1) double {mustBePositive, mustBeInteger}
    cols (1,1) double {mustBePositive, mustBeInteger}
    tileSize = []
end

wh = tilePoints(tileSize);
want = [cols * wh(1), rows * wh(2)];

prior = get(figH, 'Units');
restore = onCleanup(@() set(figH, 'Units', prior)); %#ok<NASGU>
set(figH, 'Units', 'points');
fp = get(figH, 'Position');
% One device pixel: a window holds an integer number of them, so a
% request that is not one rounds by up to half a pixel per edge.
onePixel = 72 / get(groot, 'ScreenPixelsPerInch');
for attempt = 1:3
    set(figH, 'Position', [fp(1), fp(2), want]);
    drawnow;
    got = get(figH, 'Position');
    if all(abs(got(3:4) - want) <= onePixel)
        page = got(3:4);
        return
    end
end
error('geo:panel:PageNotApplied', ...
    ['The panel page of %.1f x %.1f pt was set three times and the ' ...
     'window holds %.1f x %.1f. The figure is not the deterministic ' ...
     'page D-052 promises; nothing was drawn on it.'], ...
    want(1), want(2), got(3), got(4));
end

% ======================================================================
function wh = tilePoints(tileSize)
%TILEPOINTS  One tile's [w h] in points, from the three spellings.
if isempty(tileSize)
    % MATLAB's factory figure, 560 x 420 px at 96 dpi. A literal: see
    % DESCRIPTION for why it is not read from the root.
    wh = [420 315];
    return
end
if isnumeric(tileSize)
    if ~isequal(size(tileSize), [1 2]) || ~all(isfinite(tileSize)) ...
            || any(tileSize <= 0)
        error('geo:panel:BadTileSize', ...
            'TileSize is [w h], two positive finite numbers in points.');
    end
    wh = double(tileSize);
    return
end
if ~isstring(tileSize) || ~isequal(size(tileSize), [1 2])
    error('geo:panel:BadTileSize', ...
        ['TileSize is [w h] in points, or two strings carrying a unit, ' ...
         'as in ["12cm" "9cm"].']);
end
perPoint = struct('pt', 1, 'cm', 72 / 2.54, 'mm', 72 / 25.4, 'in', 72);
wh = zeros(1, 2);
for k = 1:2
    [v, u] = geo.internal.parseLength(tileSize(k), "pt", ...
        ["pt" "cm" "mm" "in"]);
    wh(k) = v * perPoint.(u);
end
end
