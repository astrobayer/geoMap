function H = panel(spec, options)
%GEO.PANEL  Several maps and series in one figure, on one layout.
%
%   L4-FRONT
%
%   SYNTAX
%     H = GEO.PANEL(SPEC)
%     H = GEO.PANEL(SPEC, Name, Value)
%
%   DESCRIPTION
%     Lays out a figure of tiles and fills each one by calling the front
%     that owns it - GEO.MAP, GEO.TRACKMAP, GEO.POINTMAP or
%     GEO.TIMESERIES. It draws nothing itself and knows nothing about
%     maps; what it owns is the layout, the shared colour scale, the
%     linking, and the one geometric correction below.
%
%     THE HEIGHT CORRECTION, AND THE CONSTRAINT THAT FORCED IT. A map
%     axes uses `axis equal`, so its data fills only a centred
%     sub-rectangle of its tile; a series axes fills its whole tile. Two
%     equal tiles therefore look like two different heights, which is
%     the first thing a reader notices and the last thing they can
%     explain.
%
%     The obvious repair - move the series axes - IS NOT AVAILABLE.
%     TILEDLAYOUT forbids setting Position, InnerPosition or
%     OuterPosition on its children: the assignment warns and is
%     IGNORED, so the code appears to work and the figure does not
%     change. v1 found this and worked around it, and the workaround is
%     carried forward here deliberately rather than rediscovered: set
%     the series axes' PLOTBOXASPECTRATIO to [tileWidth, targetHeight, 1],
%     which tiledlayout does allow. The plot box then takes the tile's
%     full width and exactly that height, centred by the layout itself.
%
%     DO NOT "FIX" THIS WITH POSITION. It will look like it works.
%
%     THE TARGET HEIGHT IS THE MAP'S PLOTTED BOX, measured by
%     GEO.INTERNAL.PLOTTEDBOX - the same function the colorbar, the
%     inset, the frame and the title use. v1 carried its own copy of
%     that computation here, one of the five copies the duplicate-local
%     check exists to prevent (F6).
%
%     A SHARED COLOUR SCALE IS THE DEFAULT WHEN THERE IS MORE THAN ONE
%     MAP, because panels that are not comparable are worse than no
%     panels: a reader assumes a shared scale unless told otherwise, and
%     four maps with four silent colour limits invite exactly the wrong
%     conclusion. The limits come from every map's data together.
%
%     THE PAGE IS DECIDED HERE, NOT BY THE HOST (PV-195, D-052). A panel
%     used to inherit MATLAB's default figure, which is 1045.5 x 630 pt
%     on one machine and 420 x 315 on another, and every tile dimension,
%     text scale and label budget followed it - so one source drew two
%     different panels on two tiers. The figure is now sized from rows,
%     columns and TileSize before the layout exists, and H.Page reports
%     what the window actually holds. GEO.EXPORT still owns the PRINTED
%     page; this is the figure on screen, which is what the tiles are
%     measured against.
%
%   INPUTS
%     spec  (1,:) struct  One element per tile, with fields:
%             Type     "map" | "trackmap" | "pointmap" | "series"
%             Data     The grid, track, points or track array.
%             CRS      Optional, for the three map types.
%             Options  Optional cell of name-value pairs for that front.
%             Tile     Optional seat (PV-205): an index into the grid,
%                      row-major, or [index rowspan colspan]. Every
%                      element or none, and with an explicit Layout.
%                      Absent, the fill is row-major as it always was.
%                      The pyramid - two over three - is Layout [2 6]
%                      with seats [2 1 2], [4 1 2], [7 1 2], [9 1 2],
%                      [11 1 2].
%
%           Built in one line:
%             spec = struct('Type', {"map","series"}, ...
%                           'Data', {G, T}, ...
%                           'Options', {{'Title',"a"}, {'YLabel',"cm"}});
%
%   OPTIONS
%     Layout       [NaN NaN]  [rows cols]. NaN fills a near-square grid.
%     TileSize     []         One tile's [w h]. Numbers are points;
%                             strings carry a unit, ["12cm" "9cm"]
%                             (D-051). EMPTY is 420 x 315 pt, MATLAB's
%                             factory figure at 96 dpi, so a panel is
%                             the same page on every host (PV-195,
%                             D-052). The page is rows x cols of it.
%     Visible      []         "on" | "off" for the finished figure.
%                             EMPTY is the root's DefaultFigureVisible.
%                             The panel is BUILT invisible whatever this
%                             says and shown last, so its geometry is
%                             MATLAB's and not the window manager's.
%     TileSpacing  "compact"
%     Padding      "compact"
%     SharedCLim   []         Empty means true when more than one tile
%                             is a map. A vector sets the limits.
%     SharedShading  []       Empty means true when more than one tile
%                             is a map: the normalisation offset and
%                             sigma are derived ONCE from every tile's
%                             derivative and handed to each, so tiles
%                             that normalise share one tone scale and
%                             the seam carries no step (PV-190b).
%                             Inert unless a tile sets Basemap.Normalize.
%     Colorbar     "last"     "last" | "each" | "none" | "shared". With
%                             a shared scale one bar describes every
%                             map: "last" is that bar under the last map
%                             tile, "shared" one bar spanning the panel.
%     ColorbarLabel   ""         Label on the panel's bar.
%     ColorbarArrows  "on"       "auto" | "on" | "off": the caps on a
%                                shared bar. Both on by default, because
%                                a bar under a panel stands alone with
%                                no tile beside it to say where the
%                                scale runs out.
%     LinkX        true       Link the x limits of the series tiles.
%     EqualHeights   true       The correction above.
%     Title        ""         Written to the layout's own Title.
%     Page        []  EMPTY: the figure's page is left as it is, which
%                 is what every stored figure got before PV-233. An RGB
%                 row sets it, and the ink follows: light ink on a dark
%                 page, by Rec. 601 luma.
%     Ink         []  Empty derives the ink from the page. An RGB row
%                 states it, and every element that draws furniture -
%                 title, frame, graticule, colour bar, scale bar, north
%                 arrow - reads it instead of its own black literal.
%     FontName     ""  Empty: Helvetica.
%     FontSize     []         Empty lets each tile size its text to its
%                             axes (GEO.INTERNAL.TEXTSTYLE); a
%                             number is obeyed by every tile.
%     Export       ""
%     ExportOptions   struct()
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Figure  (1,1) matlab.ui.Figure
%          Layout  (1,1) matlab.graphics.layout.TiledChartLayout
%          Axes    (1,:) matlab.graphics.axis.Axes  One per tile.
%          Tiles   (1,:) cell  Each front's own return value.
%          IsMap   (1,:) logical
%          CLim    (1,2) double  The shared scale, or NaN when not shared.
%          Page    (1,2) double  The figure's [w h] in points, READ BACK
%                                after the page was applied (PV-195).
%          Seats   (1,:) struct  Per tile: Index, Span, and whether a map
%                                tile sits Left of or Below it (PV-205).
%
%   ACCURACY
%     One claim, and it is v1's own criterion carried forward
%     deliberately: the plotted heights of the map tiles agree within
%     2%. That is a VISUAL-EQUALITY threshold, not a numerical one - it
%     is the point at which a reader stops seeing two panels as the same
%     size - and it is stated as such rather than tightened to look
%     rigorous.
%
%   ERRORS
%     geo:panel:NoTiles      - an empty spec
%     geo:panel:UnknownType  - a Type that is not one of the four
%     geo:panel:LayoutTooSmall - a Layout with fewer cells than tiles
%     geo:panel:SeatsNeedLayout - Tile seats given with Layout left to
%                              guess (GEO.INTERNAL.PANELSEATS, as are the
%                              three below)
%     geo:panel:PartialSeating - some elements carry Tile and some do not
%     geo:panel:BadSeat      - a Tile that is not an index or
%                              [index rowspan colspan] of positive integers
%     geo:panel:SeatOutsideLayout - a seat or its span past the grid
%     geo:panel:SeatsOverlap - two seats claim one cell; NEXTTILE would
%                              have deleted the first axes silently
%     geo:panel:BadTileSize  - a TileSize that is not [w h] in points or
%                              two strings with a unit
%     geo:panel:PageNotApplied - the window would not take the page in
%                              three attempts (GEO.INTERNAL.PANELPAGE)
%     geo:panel:SharedBarNeedsOneScale - Colorbar = "shared" was asked for
%                              while the map tiles carry different colour
%                              limits. One bar cannot honestly label two
%                              scales: set SharedCLim, or use "each" so
%                              every tile states its own.
%     geo:panel:MixedNormalization - tiles ask for different
%                              normalisations. A Laplace and a Cauchy
%                              tile have no single sigma to share; make
%                              them the same, or set SharedShading = false.
%
%   WARNINGS
%     geo:panel:BarStillClamped - the shared bar is still short of room
%                              after the page was grown for it
%                              (GEO.INTERNAL.PANELSHAREDBAR); it sits in
%                              the label row rather than silently below.
%
%   EXAMPLE
%     spec = struct('Type', {"map","map","series"}, ...
%                   'Data', {G2003, G2016, stations});
%     H = geo.panel(spec, Layout = [1 3], Title = "Mass change", ...
%                   Export = "figure4.pdf");
%
%   LIMITATIONS
%     NO PANEL LABELS - (a), (b), (c) - and they are left out rather
%     than improvised. A corner annotation is not a title and there is
%     no L3 element that draws one, so the Stage E rule says flag it.
%     Put the letter in each tile's own Title meanwhile.
%
%     A PAGE LARGER THAN THE SCREEN IS CLAMPED ONCE SHOWN. The default
%     tile makes a [2 3] panel 1680 x 840 px, which a 1920 x 1080 screen
%     holds and a 1366 x 768 laptop or a 1024 x 768 runner does not; the
%     window manager then shrinks the shown window and every tile with
%     it, and GEO.EXPORT called AFTERWARDS reads that window's aspect.
%     The panel itself is built and exported invisible, so Export = ...
%     in this call is unaffected; on a small screen, export from this
%     call or give GEO.EXPORT a Height, and read H.Page for what was
%     built. Measured: the self-hosted runner held 704 px of a 840 px
%     page (CI on PR #119).
%
%     The height correction matches a series to the map SHARING ITS ROW,
%     found by nearest tile centre. A layout where that is ambiguous
%     gets no correction rather than a guessed one.
%
%   See also GEO.MAP, GEO.TRACKMAP, GEO.POINTMAP, GEO.TIMESERIES.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 20-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    spec struct
    options.Layout (1,2) double = [NaN NaN]
    options.ColorbarLabel (1,1) string = ""
    % Both caps by default on a shared bar: it stands alone under the
    % panel with no tile beside it to say where the scale runs out.
    options.ColorbarArrows (1,1) string {mustBeMember( ...
        options.ColorbarArrows, ["auto" "on" "off"])} = "on"
    options.TileSpacing (1,1) string = "compact"
    options.Padding (1,1) string = "compact"
    % PV-195, D-052. EMPTY means the default tile, 420 x 315 pt - MATLAB's
    % factory figure at 96 dpi - so the page is decided by the toolbox
    % and not by the host's DefaultFigurePosition. Numbers are points;
    % strings carry a unit (D-051). GEO.INTERNAL.PANELPAGE is the authority.
    options.TileSize = []
    % EMPTY means the root's DefaultFigureVisible (R5). The figure is
    % built INVISIBLE whatever this says and shown last - see the body.
    options.Visible = []
    options.SharedCLim double = []
    % PV-190b. Same shape as SharedCLim, for the same reason: a reader
    % assumes tiles are comparable. EMPTY means on when more than one
    % tile is a map, and it does nothing at all unless a tile normalises
    % its shading - the injected statistics are INERT under
    % Normalize = "none", which TestB2 asserts to the bit.
    options.SharedShading double = []
    % "shared" was added in PV-166. "last" does NOT mean "one bar for
    % the panel" - it means the last map TILE draws its own, which is
    % why it sits under that one tile and takes its space. "shared"
    % anchors a single bar to the LAYOUT instead, so it spans the panel.
    options.Colorbar (1,1) string {mustBeMember(options.Colorbar, ...
        ["last" "each" "none" "shared"])} = "last"
    options.LinkX (1,1) logical = true
    options.EqualHeights (1,1) logical = true
    options.Title (1,1) string = ""
    % EMPTY (R5, PV-173): size and face resolve through GEO.INTERNAL.TEXTSTYLE
    % from the axes unless the caller names them; a number or a face is obeyed.
    % EMPTY (R5, PV-233): nothing stated leaves the page and every
    % element's colour exactly as they shipped. A statement here is
    % registered on the FIGURE by GEO.INTERNAL.PAGESTYLE, so the
    % elements read one answer rather than being told nine times.
    options.Page double = []
    options.Ink double = []
    options.FontName string {mustBeScalarOrEmpty} = ""
    % EMPTY, not 9 (R5, PV-164): the fronts must not hand a hard
    % size down, or geo.graticule can never size the labels to the
    % axes. Empty travels as 'nothing was said'; a number is obeyed.
    options.FontSize double {mustBeScalarOrEmpty, mustBePositive} = []
    options.Export (1,1) string = ""
    options.ExportOptions struct = struct()
end

n = numel(spec);
if n == 0
    error('geo:panel:NoTiles', ...
        'The spec is empty. Give one element per tile.');
end
isMap = arrayfun(@(s) typeOf(s) ~= "series", spec);
% THE GRID AND EVERY SEAT IN IT, BEFORE ANY AXES EXISTS (PV-205): the
% row-major fill unless a spec element says otherwise with Tile, and per
% tile whether a map really sits beneath or beside it - measured from the
% occupancy, since a row number is not a neighbour once there are holes
% and spans. NEXTTILE deletes an axes silently on an overlapping seat, so
% the refusal has to come from here.
[rows, cols, seats] = geo.internal.panelSeats(spec, options.Layout, isMap);

% BUILT INVISIBLE, SHOWN LAST. A visible window belongs to the window
% manager, which clamps it to the screen's work area AFTER the set that
% sized it has read back correctly: the self-hosted runner's screen held
% 704 px of a 840 px page, the figure ended 102 pt short of it, and every
% rectangle read after that moved (CI on PR #119). An invisible figure
% is laid out by MATLAB alone, so the page, the tiles, the strip and the
% export are decided here and not by the host's screen; what happens
% when the window is shown is the screen's business and is said in
% LIMITATIONS.
figH = figure('Color', 'w', 'Visible', 'off');
% One page for the whole sheet, stated before a tile is filled.
geo.internal.pageStyle("declare", figH, options.Page, options.Ink);
% A FAILED CALL LEAVES NOTHING BEHIND (PV-149): from here on the figure
% exists, and a refusal below - a bad TileSize was the one the census
% caught, three figures from one point - must take it with it.
try
% THE PAGE COMES BEFORE THE LAYOUT (PV-195, D-052): rows, columns and the
% stated tile, in points, set after creation (PV-207), so a panel is the
% same figure on every host. What it inherited before was the host's
% default figure - 1045.5 x 630 pt on the bridge, 420 x 315 on a hosted
% runner - and every tile dimension, text scale and label budget followed.
page = geo.internal.panelPage(figH, rows, cols, TileSize = options.TileSize);
tl = tiledlayout(figH, rows, cols, ...
    'TileSpacing', char(options.TileSpacing), ...
    'Padding', char(options.Padding));

cLim = geo.internal.panelSharedLimits(spec, isMap, options);
shading = geo.internal.sharedShading(spec, isMap, options.SharedShading);
tiles = cell(1, n);
axList = gobjects(1, n);
% EVERY TILE EXISTS BEFORE ANY TILE IS FILLED, AND THE GRID IS SETTLED
% FIRST (PV-194). Filling inside the creation loop measured tile 1 while
% tiles 2..n did not yet exist, so the rectangle a front derived its text
% scale and label budget from was a TRANSIENT one - and a transient is a
% function of the machine's default figure size and of relayout timing,
% not of the layout. Measured on the [1 3] polar panel: the derived font
% came back 9.00 pt, the CAP, where 0.026 x 168.1 pt of settled height is
% 4.4 and floors at 6 - a 9 needs a 346 pt axes, which is the pre-layout
% one. That is why the bridge drew 29 labels and hosted CI drew enough
% more to collide, on identical sources.
for k = 1:n
    axList(k) = nexttile(tl, seats(k).Index, seats(k).Span);
end
drawnow;
shared = sharedAxes(spec, isMap);
for k = 1:n
    tiles{k} = fillTile(spec(k), axList(k), cLim, shading, ...
        barFor(k, n, isMap, options), options, seats(k), shared);
end

if options.LinkX && nnz(~isMap) > 1
    linkaxes(axList(~isMap), 'x');
end
if strlength(options.Title) > 0
    tl.Title.String = char(options.Title);
    % The face through the one authority (PV-173): an empty option is
    % an omission, not an empty face. The size stays MATLAB's layout
    % title default, as it always was - a panel caption is not a tile's.
    [~, face] = geo.internal.textStyle(axList(1), "title", ...
        FontName = options.FontName);
    tl.Title.FontName = char(face);
end
if options.EqualHeights && any(isMap) && any(~isMap)
    geo.internal.matchTileHeights(axList, isMap);
    geo.internal.layout("register", axList(find(~isMap, 1)), "panelheights", ...
        @(~) geo.internal.matchTileHeights(axList, isMap));
end

% PV-164, panel half. Tiles are separate axes, so GEO.GRATICULE cannot
% see that one tile's rightmost label and its neighbour's leftmost
% share a strip of figure. NOTHING IS DONE HERE, deliberately: the
% collision was a symptom of a fixed label count (niceTicks'
% TargetCount was 6 whatever the size), and with the density measured
% from the axes instead, the same [1 3] polar panel that showed 33
% labels and 2 collisions now draws 18 and none. A shared-outer-labels
% pass was written for this spot and DELETED unshipped: it never fired
% - the tile list is a cell and the check read it as a struct array -
% and a mechanism that has not been shown to fire is worse than none,
% because it looks like a guard. If a future panel collides despite
% the density budget, that is the round to build it, with a fixture
% that proves it fires.

sharedBar = gobjects(1, 0);
if options.Colorbar == "shared"
    sharedBar = geo.internal.panelSharedBar(tl, axList, isMap, options);
end

H = struct('Figure', figH, 'Layout', tl, 'Axes', axList, ...
    'Tiles', {tiles}, 'IsMap', isMap, 'CLim', cLim, ...
    'Colorbar', sharedBar, 'SharedShading', shading, 'Page', page, ...
    'Seats', seats);

if strlength(options.Export) > 0
    nv = namedargs2cell(options.ExportOptions);
    geo.export(figH, options.Export, nv{:});
end
% Exported BEFORE it is shown, so the printed page is the page that was
% built and not the window the screen allowed.
vis = options.Visible;
if isempty(vis), vis = get(groot, 'DefaultFigureVisible'); end
set(figH, 'Visible', vis);
catch err
    geo.internal.discardOnFailure(figH, true);
    rethrow(err);
end
end

% ======================================================================
function t = typeOf(s)
%TYPEOF  The tile's kind, defaulting to a map.
t = "map";
if isfield(s, 'Type') && strlength(string(s.Type)) > 0
    t = string(s.Type);
end
if ~any(t == ["map" "trackmap" "pointmap" "series"])
    error('geo:panel:UnknownType', ...
        ['"%s" is not a tile type. The four are map, trackmap, ' ...
         'pointmap and series.'], t);
end
end

function bar = barFor(k, n, isMap, options)
%BARFOR  Which tiles get a colorbar, given the shared scale.
switch options.Colorbar
    case "each",   bar = isMap(k);
    case "none",   bar = false;
    case "shared", bar = false;   % drawn once, on the layout, later
    otherwise,    bar = isMap(k) && k == find(isMap, 1, 'last');
end
if ~isMap(k)
    bar = false;
end
end

function out = fillTile(s, axH, cLim, shading, bar, options, place, shared)
%FILLTILE  Hand the tile to the front that owns it, and nothing more.
nv = tileOptions(s);
if typeOf(s) ~= "series"
    nv = geo.internal.outerTileLabels(nv, place, shared);
end
nv = [nv, {'Parent'}, {axH}, {'FontName'}, {options.FontName}, ...
      {'FontSize'}, {options.FontSize}];
t = typeOf(s);
if t == "series"
    out = geo.timeseries(s.Data, nv{:});
    return
end
nv = [nv, {'Colorbar'}, {bar}];
if all(isfinite(cLim))
    nv = geo.internal.withData(nv, "Basemap", struct('CLim', cLim));
end
% Merged, not set: a tile whose caller fixed its own offset or sigma keeps
% them (WITHDATA writes only absent fields) - R5, the panel does not
% overrule a choice. One line because this front sits at its 200-line
% budget (F8), and the pooling already moved out to keep it there.
if ~isempty(shading), nv = geo.internal.withData(nv, "Basemap", shading); end
crs = [];
if isfield(s, 'CRS')
    crs = s.CRS;
end
switch t
    case "map",       out = geo.map(s.Data, crs, nv{:});
    case "trackmap",  out = geo.trackmap(s.Data, crs, nv{:});
    otherwise,        out = geo.pointmap(s.Data, crs, nv{:});
end
end

function shared = sharedAxes(spec, isMap)
%SHAREDAXES  Do all the map tiles cover the same longitudes? Latitudes?
%   MEASURED, never assumed (R3). Suppressing an interior tile's labels
%   is right only when its neighbour says the same thing; a panel of four
%   different regions needs four sets, and deleting three would ship
%   unlabelled maps. An absent or unreadable limit counts as NOT shared,
%   so the answer a missing measurement gives is the safe one.
shared = struct('Lon', false, 'Lat', false);
maps = spec(isMap);
if numel(maps) < 2
    return
end
lon = nan(numel(maps), 2);
lat = nan(numel(maps), 2);
for k = 1:numel(maps)
    G = maps(k).Data;
    % Lon/Lat, CAPITALISED - the field names GEO.GRID actually returns.
    % Spelled lowercase first, which made isfield fail, which made this
    % function answer "not shared" for every panel and the suppression
    % never fire. It cost one bridge measurement to see, and nothing
    % else would have: the wrong answer here is the SAFE one, so the
    % panel drew exactly as it always had.
    if ~isstruct(G) || ~isfield(G, 'Lon') || ~isfield(G, 'Lat')
        return
    end
    lon(k, :) = [min(G.Lon(:)), max(G.Lon(:))];
    lat(k, :) = [min(G.Lat(:)), max(G.Lat(:))];
end
shared.Lon = all(isfinite(lon), 'all') && all(abs(lon - lon(1, :)) < 1e-9, 'all');
shared.Lat = all(isfinite(lat), 'all') && all(abs(lat - lat(1, :)) < 1e-9, 'all');
end

function nv = tileOptions(s)
%TILEOPTIONS  The caller's own options for this tile.
nv = {};
if isfield(s, 'Options') && ~isempty(s.Options)
    nv = s.Options;
    if ~iscell(nv)
        nv = {nv};
    end
end
end
