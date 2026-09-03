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
%   INPUTS
%     spec  (1,:) struct  One element per tile, with fields:
%             Type     "map" | "trackmap" | "pointmap" | "series"
%             Data     The grid, track, points or track array.
%             CRS      Optional, for the three map types.
%             Options  Optional cell of name-value pairs for that front.
%
%           Built in one line:
%             spec = struct('Type', {"map","series"}, ...
%                           'Data', {G, T}, ...
%                           'Options', {{'Title',"a"}, {'YLabel',"cm"}});
%
%   OPTIONS
%     Layout       [NaN NaN]  [rows cols]. NaN fills a near-square grid.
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
%     Colorbar     "last"     "last" | "each" | "none". With a shared
%                             scale one bar describes every map, and
%                             "last" is that bar.
%     LinkX        true       Link the x limits of the series tiles.
%     EqualHeights true       The correction above.
%     Title        ""         Written to the layout's own Title.
%     FontName     "Helvetica"
%     FontSize     9
%     Export       ""
%     ExportOptions struct()
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Figure  (1,1) matlab.ui.Figure
%          Layout  (1,1) matlab.graphics.layout.TiledChartLayout
%          Axes    (1,:) matlab.graphics.axis.Axes  One per tile.
%          Tiles   (1,:) cell  Each front's own return value.
%          IsMap   (1,:) logical
%          CLim    (1,2) double  The shared scale, or NaN when not shared.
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
    options.FontName (1,1) string = "Helvetica"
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
[rows, cols] = gridFor(n, options.Layout);

figH = figure('Color', 'w');
tl = tiledlayout(figH, rows, cols, ...
    'TileSpacing', char(options.TileSpacing), ...
    'Padding', char(options.Padding));

cLim = sharedLimits(spec, isMap, options);
shading = sharedShading(spec, isMap, options);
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
    axList(k) = nexttile(tl);
end
drawnow;
shared = sharedAxes(spec, isMap);
for k = 1:n
    r = ceil(k / cols);
    place = struct('Row', r, 'Col', k - (r - 1) * cols, 'Rows', rows, 'Cols', cols);
    tiles{k} = fillTile(spec(k), axList(k), cLim, shading, ...
        barFor(k, n, isMap, options), options, place, shared);
end

if options.LinkX && nnz(~isMap) > 1
    linkaxes(axList(~isMap), 'x');
end
if strlength(options.Title) > 0
    tl.Title.String = char(options.Title);
    tl.Title.FontName = char(options.FontName);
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
    'Colorbar', sharedBar, 'SharedShading', shading);

if strlength(options.Export) > 0
    nv = namedargs2cell(options.ExportOptions);
    geo.export(figH, options.Export, nv{:});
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

function [rows, cols] = gridFor(n, wanted)
%GRIDFOR  The caller's layout, or the nearest thing to a square.
if all(isfinite(wanted))
    rows = wanted(1);
    cols = wanted(2);
    if rows * cols < n
        error('geo:panel:LayoutTooSmall', ...
            'A %dx%d layout has %d cells for %d tiles.', ...
            rows, cols, rows * cols, n);
    end
    return
end
cols = ceil(sqrt(n));
rows = ceil(n / cols);
end

function cLim = sharedLimits(spec, isMap, options)
%SHAREDLIMITS  One colour scale across every map, unless told otherwise.
%   Default ON for more than one map: a reader assumes panels are
%   comparable unless told they are not, and four maps with four silent
%   colour limits invite exactly the wrong conclusion.
cLim = [NaN NaN];
if isequal(options.SharedCLim, false) || nnz(isMap) < 2
    if numel(options.SharedCLim) == 2
        cLim = options.SharedCLim(:).';
    end
    return
end
if numel(options.SharedCLim) == 2
    cLim = options.SharedCLim(:).';
    return
end
% Collected and joined once (F13).
parts = cell(1, numel(spec));
for k = 1:numel(spec)
    if ~isMap(k), continue, end
    parts{k} = valuesOf(spec(k));
end
v = vertcat(parts{:});
v = v(isfinite(v));
if isempty(v)
    return
end
cLim = geo.quantile(v, [2 98]);
if cLim(1) == cLim(2)
    cLim = cLim + [-1 1];
end
end

function shading = sharedShading(spec, isMap, options)
%SHAREDSHADING  One normalisation scale across every map (PV-190b).
%   The mirror measured what per-tile statistics do: two tiles of one
%   field, the escarpment in the east one, sigmas differing 2.07x, and a
%   0.102 tone step across the seam at amplitude 0.6 - the same gradient
%   value at different tones either side of a line the data does not
%   have. Pooling every tile's derivative and deriving ONE offset and
%   sigma reproduces the whole-field normalisation exactly, which is what
%   a reader assumes a panel is.
%
%   IT LOOKS BEFORE IT ACTS. Nothing is derived unless some tile asked
%   for normalisation, so a panel of plain Lambertian tiles pays nothing
%   and receives nothing. The kinds must agree: a Laplace tile beside a
%   Cauchy tile has no single sigma to share, and that is refused rather
%   than resolved by picking one.
shading = [];
if isequal(options.SharedShading, false) || nnz(isMap) < 2
    return
end
kinds = strings(1, 0);
pool = cell(1, numel(spec));
for k = 1:numel(spec)
    if ~isMap(k), continue, end
    [nvB, base] = basemapOptionsOf(spec(k));
    kind = "none";
    if isfield(base, 'Normalize'), kind = string(base.Normalize); end
    if kind == "none", continue, end
    kinds(end + 1) = kind; %#ok<AGROW>
    d = spec(k).Data;
    src = [];
    if isfield(d, 'Topo') && ~isempty(d.Topo), src = d.Topo;
    elseif isfield(d, 'Z'), src = d.Z; end
    if isempty(src), continue, end
    % The SAME derivative the tile will compute, by asking the same
    % function with the same options; ZFactor "auto" is resolved per
    % tile exactly as it would be when drawing.
    [~, aux] = geo.hillshade(d.Lon, d.Lat, src, nvB{:});
    pool{k} = aux.Derivative(:);
end
kinds = unique(kinds);
if isempty(kinds)
    return
end
if numel(kinds) > 1
    error('geo:panel:MixedNormalization', ...
        ['Tiles ask for different normalisations (%s). A Laplace and a ' ...
         'Cauchy tile have no single sigma to share; make them the ' ...
         'same, or set SharedShading = false.'], strjoin(kinds, ', '));
end
[o, s] = geo.internal.normalizeStatistics(vertcat(pool{:}), kinds);
shading = struct('Offset', o, 'Sigma', s, 'Kind', kinds);
end

function [nv, base] = basemapOptionsOf(s)
%BASEMAPOPTIONSOF  A tile's Basemap struct, and its hillshade fields as
%   name-values GEO.HILLSHADE accepts - Azimuth, ZFactor, Normalize -
%   so the pooling pass computes the derivative the draw will.
base = struct();
opts = tileOptions(s);
for i = 1:2:numel(opts) - 1
    if string(opts{i}) == "Basemap" && isstruct(opts{i + 1})
        base = opts{i + 1};
    end
end
nv = {};
for f = ["Azimuth" "ZFactor" "Normalize"]
    if isfield(base, f)
        nv = [nv, {char(f)}, {base.(f)}]; %#ok<AGROW>
    end
end
end

function v = valuesOf(s)
%VALUESOF  The field a map tile will colour by, as a column.
d = s.Data;
if isstruct(d) && isfield(d, 'Z')
    v = double(d.Z(:));
elseif isstruct(d) && isfield(d, 'Obs')
    v = double(d.Obs(:));
else
    v = [];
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
nv = [nv, {'Parent'}, {axH}, {'FontName'}, {char(options.FontName)}, ...
      {'FontSize'}, {geo.internal.tileTextScale(axH, options.FontSize)}];
t = typeOf(s);
if t == "series"
    out = geo.timeseries(s.Data, nv{:});
    return
end
nv = [nv, {'Colorbar'}, {bar}];
if all(isfinite(cLim))
    nv = geo.internal.withData(nv, "Basemap", struct('CLim', cLim));
end
if ~isempty(shading)
    % Merged, not set: a tile whose caller fixed its own offset or sigma
    % keeps them (WITHDATA writes only absent fields), which is R5 -
    % an explicit value is a choice and the panel does not overrule it.
    nv = geo.internal.withData(nv, "Basemap", struct( ...
        'NormalizeOffset', shading.Offset, 'NormalizeSigma', shading.Sigma));
end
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
