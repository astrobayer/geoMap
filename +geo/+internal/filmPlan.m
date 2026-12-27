function plan = filmPlan(stack, options)
%GEO.INTERNAL.FILMPLAN  What the film will be, decided before it starts.
%
%   SYNTAX
%     PLAN = GEO.INTERNAL.FILMPLAN(STACK, OPTIONS)
%
%   DESCRIPTION
%     GEO.ANIMATE's whole decision, taken in one place and WITHOUT
%     CREATING A FIGURE: which projection, which tile takes which row of
%     the stack, what the one colour scale is, what each frame is called,
%     where the cursor goes, and every refusal that any of those can
%     earn.
%
%     NO FIGURE EXISTS HERE, AND THAT IS THE POINT. PV-231's own test
%     asserts that a refused call leaves nothing behind, and PV-233
%     measured what it costs to break it: a page colour could not be
%     derived inside GEO.BASEMAP because the colours are computed before
%     the figure, deliberately. The same property is made STRUCTURAL
%     here - GEO.ANIMATE's body is this call and the render, so there is
%     no order left in which a refusal could follow a figure.
%
%     ONE STACK, TWO SHAPES. A 1-by-T stack is one map per frame, which
%     is every call that predates PV-234. An R-by-T stack is a PANEL per
%     frame: R is the number of tiles filled from the stack and T is
%     still the number of frames. Rows without a Panel are refused,
%     because there would be nowhere to put them.
%
%     WHICH TILE TAKES WHICH ROW IS THE SPEC'S OWN ORDER. A tile whose
%     Data is empty or absent is filled from the stack - the spelling is
%     free, measured: GEO.PANEL refuses such a tile today with
%     geo:grid:NotAVector, so it means nothing that could be meant by
%     accident. The empty tiles are paired with the stack's rows top to
%     bottom, and a count that disagrees is refused naming both numbers.
%
%     THE SCALE IS GEO.ANIMATE'S RULE, POOLED OVER EVERYTHING. Every
%     frame of every animated tile, plus the values of any tile that is
%     NOT animated, go into one pool, and the FieldKind-aware rule the
%     single-map film already used decides the limits from it: symmetric
%     about zero for an anomaly, [min max] otherwise. GEO.PANEL's own
%     2nd-to-98th-percentile derivation is deliberately NOT used - it is
%     right for a still, where clipping the extremes costs nothing a
%     reader can see, and wrong for a film, where the clip would be
%     computed from one frame. The limits are handed to GEO.PANEL as
%     SharedCLim, so panel derives nothing and there is one statement.
%
%     WHY A FRAME'S NAME IS CROSS-CHECKED. In a panel film the same
%     frame arrives R times, once per tile, and each copy may carry its
%     own Name ("2008-04"). Two rows disagreeing is not a labelling
%     detail: it means the stacks were zipped out of step, and every
%     frame after that point pairs the wrong months. It is the one
%     defect in this row that no pixel comparison could find, so it is
%     refused here (R3: the frame's identity is read from the data).
%
%   INPUTS
%     stack    (:,:) struct  Rows are the tiles filled from the stack;
%                            columns are frames. Elements are GEO.GRID
%                            structs or bridge payloads, accepted through
%                            GEO.GRID so a geocentric payload is refused
%                            with geo.grid's own identifier, here.
%     options  (1,1) struct  GEO.ANIMATE's resolved options.
%
%   OUTPUTS
%     plan  (1,1) struct  Fields:
%        IsPanel    (1,1) logical  A panel per frame, or one map.
%        Frames     (1,1) double   T.
%        Rows       (1,1) double   R.
%        Grids      (R,T) cell     Every animated grid, after GEO.GRID.
%        Labels     (1,T) string   One per frame; "" draws no title.
%        CLim       (1,2) double   The limits ASKED FOR. What the frames
%                                  were drawn under is read back off the
%                                  axes by GEO.INTERNAL.FILMFRAMES -
%                                  they differ whenever the caller's own
%                                  Basemap fixed them (PV-237).
%        Divergent  (1,1) logical  Whether the stack is an anomaly.
%        Width      (1,1) double   The page width as resolved, in Units;
%                                  NaN in panel mode, where nothing was
%                                  stated and the panel owns the page.
%        Height, Units             As resolved.
%        Crs                       Map mode: the projection.
%        Basemap    (1,1) struct   Map mode: CLim and Divergent merged
%                                  into the caller's own Basemap.
%        GeoArgs    (1,:) cell     Map mode: the rest, Basemap removed.
%        Spec       (1,:) struct   Panel mode: the spec, with Divergent
%                                  merged into each animated tile.
%        TileOf     (1,R) double   Panel mode: which tile each row fills.
%        Series     (1,:) double   Panel mode: the series tiles.
%        Epochs                    Panel mode: one per frame, or [].
%        PanelArgs  (1,:) cell     Panel mode: the arguments GEO.PANEL
%                                  is called with, every frame.
%
%   ACCURACY
%     The pooled limits are exact over the values pooled: min and max,
%     or GEO.SYMMETRICLIMITS, with non-finite values omitted and nothing
%     resampled. No percentile and no clip.
%
%   ERRORS
%     Stack:
%       geo:animate:EmptyStack      - no elements
%       geo:animate:SizeDisagrees   - frame k of row r is a different
%                                     grid size from frame 1 of that
%                                     row. ONE ROW is one tile, so two
%                                     rows may differ from each other -
%                                     Greenland and Antarctica do
%       geo:animate:RowsNeedPanel   - a stack with rows and no Panel
%       geo:animate:LabelCount      - FrameLabels, not one per frame
%       geo:animate:LabelDisagrees  - two rows name one frame
%                                     differently; the stacks are out of
%                                     step
%     Projection:
%       geo:animate:BadCrs          - CRS is neither a name nor a struct
%       geo:animate:CrsInGeoArgs    - GeoArgs carries CRS
%     Panel:
%       geo:animate:PanelRowsDisagree - the number of tiles filled from
%                                     the stack is not the number of rows
%       geo:animate:AnimatedTileNotAMap - a series tile left its Data
%                                     empty; a film's series is drawn
%                                     complete in every frame and marked
%                                     with a cursor, not grown
%       geo:animate:StatedTwiceWithPanel - one fact stated in two places:
%                                     a page, a projection or GeoArgs
%                                     given here while the panel owns
%                                     them, or SharedCLim, Page, Ink,
%                                     Visible, Export or Title given in
%                                     PanelOptions while this function
%                                     states them
%     Cursor:
%       geo:animate:BadEpochs       - Epochs is neither a real numeric
%                                     vector nor a datetime vector
%       geo:animate:EpochCount      - Epochs, not one per frame
%       geo:animate:EpochsNeedSeries - Epochs with no series tile to
%                                     carry the cursor
%       geo:animate:CursorStatedTwice - a series tile states Cursor while
%                                     Epochs walks it
%
%   EXAMPLE
%     plan = geo.internal.filmPlan(stack, options);
%
%   LIMITATIONS
%     The field kind is the STACK's: a tile that is not animated
%     contributes its values to the pool but not its FieldKind, because
%     what the film is about is what moves in it.
%
%   See also GEO.ANIMATE, GEO.INTERNAL.FILMFRAMES, GEO.PANEL,
%   GEO.SYMMETRICLIMITS, GEO.INTERNAL.TILESPEC.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Oct-2026 | Claude Opus 5 (Anthropic)

arguments
    stack (:, :) struct
    options (1, 1) struct
end

[nRows, T] = size(stack);
if T == 0 || nRows == 0
    error('geo:animate:EmptyStack', ...
        'The stack has no elements; a video needs at least one frame.');
end
isPanel = ~isempty(options.Panel);
if ~isPanel && nRows > 1
    error('geo:animate:RowsNeedPanel', ...
        ['The stack is %d rows by %d columns. Rows are the tiles a ' ...
         'PANEL fills from the stack, and no Panel was given - so ' ...
         'there is nowhere for rows 2..%d to be drawn. Give Panel = ' ...
         'spec, or pass one row.'], nRows, T, nRows);
end

plan = struct('IsPanel', isPanel, 'Frames', T, 'Rows', nRows);
% WHAT THE CALLER SAID, FIRST, and in panel mode the two-places refusals
% before any data is read: they are about the call, not about the stack.
if isPanel
    refuseStatedTwice(options);
    plan.Width = NaN;
    plan.Height = [];
    plan.Units = "points";
    plan.Crs = [];
else
    plan.Crs = resolveCrs(options.CRS);
    refuseCrsInGeoArgs(options.GeoArgs);
    % RESOLVED FROM EMPTY (R5, PV-234): the page used to default to 12 cm
    % in the arguments block, which made an omission indistinguishable
    % from a statement - and panel mode has to tell them apart, because
    % there the panel owns the page. The resolved values are today's.
    plan.Width = 12;
    if ~isempty(options.Width)
        plan.Width = options.Width(1);
    end
    plan.Height = options.Height;
    plan.Units = "centimeters";
    if strlength(options.Units) > 0
        plan.Units = options.Units;
    end
end

[plan.Grids, plan.Labels] = harvest(stack, nRows, T);
if ~isempty(options.FrameLabels)
    if numel(options.FrameLabels) ~= T
        error('geo:animate:LabelCount', ...
            'FrameLabels has %d entries for %d frames.', ...
            numel(options.FrameLabels), T);
    end
    plan.Labels = options.FrameLabels(:).';
end

plan.Divergent = any(cellfun(@(g) g.FieldKind == "anomaly", plan.Grids(:)));
plan.CLim = pooledLimits(plan, options);

if ~isPanel
    % CLIM LIVES IN THE BASEMAP, not on geo.map - the insertion rule
    % shAnalysis's writeAnimation proved out: the stack-wide limits and
    % the Divergent flag go into the caller's Basemap struct UNLESS the
    % caller set them, so overriding is deliberate rather than accidental.
    ga = options.GeoArgs;
    bi = find(strcmpi(ga(1:2:end), 'Basemap'), 1);
    if isempty(bi)
        bm = struct();
    else
        bm = ga{2 * bi};
        ga([2 * bi - 1, 2 * bi]) = [];
    end
    if ~isfield(bm, 'CLim')
        bm.CLim = plan.CLim;
    end
    if ~isfield(bm, 'Divergent')
        bm.Divergent = plan.Divergent;
    end
    % ONE COLOUR MAP FOR THE FILM (D-083), also for a frame whose grid
    % does not say it is an anomaly while its neighbours do.
    if ~isfield(bm, 'ColormapName') && ...
            geo.internal.fieldColours("name", plan.Divergent, bm.CLim) == "vik"
        bm.ColormapName = "vik";
    end
    plan.Basemap = bm;
    plan.GeoArgs = ga;
    return
end

plan = panelPlan(plan, options);
end

% ======================================================================
function [grids, labels] = harvest(stack, nRows, T)
%HARVEST  Every element through GEO.GRID, with the frame's name kept.
%   THE NAME IS READ BEFORE GEO.GRID STRIPS IT, and the grid size is
%   checked WITHIN a row: one tile has one frame size, and two tiles are
%   two different maps.
grids = cell(nRows, T);
labels = strings(1, T);
for k = 1:T
    for r = 1:nRows
        s = stack(r, k);
        if isfield(s, 'Name') && ~isfield(s, 'Identity')
            name = string(s.Name);
            if strlength(labels(k)) == 0
                labels(k) = name;
            elseif strlength(name) > 0 && name ~= labels(k)
                error('geo:animate:LabelDisagrees', ...
                    ['Frame %d is called "%s" by row %d and "%s" by an ' ...
                     'earlier row. One frame is one instant, so two ' ...
                     'names mean the stacks are zipped out of step and ' ...
                     'every frame from here on pairs the wrong ones. ' ...
                     'Align the rows, or state FrameLabels.'], ...
                    k, name, r, labels(k));
            end
        end
        grids{r, k} = geo.grid(s);
        if ~isequal(size(grids{r, k}.Z), size(grids{r, 1}.Z))
            error('geo:animate:SizeDisagrees', ...
                ['Frame %d of row %d is %s where frame 1 of that row ' ...
                 'is %s. One tile has one frame size; regrid that ' ...
                 'row onto one set of axes first.'], k, r, ...
                mat2str(size(grids{r, k}.Z)), ...
                mat2str(size(grids{r, 1}.Z)));
        end
    end
end
end

% ======================================================================
function lim = pooledLimits(plan, options)
%POOLEDLIMITS  One scale over every frame AND every tile.
%   The caller's CLim wins outright; otherwise the pool is every animated
%   grid plus the values of every tile that is not animated, under
%   GEO.ANIMATE's own rule. See DESCRIPTION for why not GEO.PANEL's.
lim = options.CLim;
if ~isempty(lim)
    return
end
parts = cellfun(@(g) g.Z(:), plan.Grids(:), 'UniformOutput', false);
if plan.IsPanel
    spec = options.Panel;
    still = cell(1, numel(spec));
    for i = 1:numel(spec)
        if geo.internal.tileSpec("animated", spec(i)) || ...
                geo.internal.tileSpec("type", spec(i)) == "series"
            continue
        end
        still{i} = geo.internal.tileSpec("values", spec(i));
    end
    parts = [parts; still(:)];
end
pooled = vertcat(parts{:});
if plan.Divergent
    lim = geo.symmetricLimits(pooled);
else
    lim = [min(pooled, [], 'omitnan'), max(pooled, [], 'omitnan')];
end
end

% ======================================================================
function plan = panelPlan(plan, options)
%PANELPLAN  The pairing, the cursor and the arguments GEO.PANEL gets.
spec = options.Panel;
plan.TileOf = find(arrayfun( ...
    @(s) geo.internal.tileSpec("animated", s), spec));
if numel(plan.TileOf) ~= plan.Rows
    error('geo:animate:PanelRowsDisagree', ...
        ['The stack has %d rows and the panel has %d tiles to fill ' ...
         'from it. A tile is filled from the stack by leaving its Data ' ...
         'empty, and the empty tiles take the rows in the order the ' ...
         'spec lists them, so the two counts have to agree.'], ...
        plan.Rows, numel(plan.TileOf));
end
plan.Series = find(arrayfun( ...
    @(s) geo.internal.tileSpec("type", s) == "series", spec));
for i = plan.TileOf
    if any(i == plan.Series)
        error('geo:animate:AnimatedTileNotAMap', ...
            ['Tile %d is a series and its Data is empty, so it would ' ...
             'be filled from the stack. A film draws its series ' ...
             'COMPLETE in every frame and says where the frame is with ' ...
             'a cursor (Epochs) - a series grown frame by frame is a ' ...
             'different figure, and the in-between values would be ' ...
             'computed rather than drawn (D-028).'], i);
    end
    % MERGED, NOT SET: a tile whose caller chose its own colour map or
    % limits keeps them (WITHDATA writes only absent fields, R5). The
    % flag is the stack's, stated once per tile here rather than per
    % frame, because it cannot change between frames of one film.
    spec(i).Options = geo.internal.withData( ...
        geo.internal.tileSpec("options", spec(i)), ...
        "Basemap", struct('Divergent', plan.Divergent));
end
plan.Spec = spec;
plan.Epochs = resolveEpochs(plan, options);
% TITLE: the frame's label is the panel's caption, so a Title in
% PanelOptions is a second statement of it - but only when the frames
% carry labels at all, and a constant caption on an unlabelled film is a
% perfectly good thing to ask for.
if any(strlength(plan.Labels) > 0)
    refuseInPanelOptions(options.PanelOptions, "Title", ...
        ['the frames carry names of their own, which become the ' ...
         'panel caption. Say it once: FrameLabels, or "" to draw none']);
end
% BUILT INVISIBLE, ALWAYS. A shown window belongs to the window manager,
% which clamps it to the screen's work area - 704 px of an 840 px page on
% the self-hosted runner (CI on PR #119) - and every frame would then be
% the screen's geometry rather than the page's. 1280 shown windows is
% not a thing to do to a desktop either.
plan.PanelArgs = [options.PanelOptions, ...
    {'SharedCLim'}, {plan.CLim}, {'Visible'}, {"off"}, ...
    {'Page'}, {options.Page}, {'Ink'}, {options.Ink}];
end

% ======================================================================
function epochs = resolveEpochs(plan, options)
%RESOLVEEPOCHS  One instant per frame, or none, and nothing between.
epochs = options.Epochs;
if isempty(epochs)
    return
end
ok = isa(epochs, 'datetime') || (isnumeric(epochs) && isreal(epochs));
if ~ok || ~isvector(epochs)
    error('geo:animate:BadEpochs', ...
        ['Epochs is one instant per frame: a real numeric vector in ' ...
         'the series'' own time units, or a datetime vector. Got a %s ' ...
         'of size %s.'], class(epochs), mat2str(size(epochs)));
end
% THE FIGURE BEFORE THE NUMBERS: a panel with no series tile cannot
% carry a cursor however many epochs are offered, and told about the
% count first a caller would correct the count and meet this next.
if isempty(plan.Series)
    error('geo:animate:EpochsNeedSeries', ...
        ['Epochs says where in time each frame is, and the panel has ' ...
         'no series tile to carry the cursor. Add a tile with Type = ' ...
         '"series", or leave Epochs empty.']);
end
if numel(epochs) ~= plan.Frames
    error('geo:animate:EpochCount', ...
        'Epochs has %d entries for %d frames.', numel(epochs), ...
        plan.Frames);
end
for i = plan.Series
    nv = geo.internal.tileSpec("options", plan.Spec(i));
    if any(strcmpi(string(nv(1:2:end)), "Cursor"))
        error('geo:animate:CursorStatedTwice', ...
            ['Tile %d states Cursor in its own options while Epochs ' ...
             'walks one per frame. Both say where the cursor is; say ' ...
             'it once.'], i);
    end
end
epochs = reshape(epochs, 1, []);
end

% ======================================================================
function refuseStatedTwice(options)
%REFUSESTATEDTWICE  One fact, one place, with a panel in the call.
%   The page, the projection and the per-map options all belong to the
%   PANEL once there is one: GEO.PANEL sizes its own page from Layout and
%   TileSize (PV-195) and every tile states its own CRS and options. The
%   same rule in the other direction keeps GEO.ANIMATE's own statements
%   out of PanelOptions - the CrsInGeoArgs precedent, where a second
%   statement was silently dropped (PV-235).
if ~isempty(options.Width) || ~isempty(options.Height)
    error('geo:animate:StatedTwiceWithPanel', ...
        ['Width or Height was given with a Panel. The panel decides ' ...
         'its own page, in points, from Layout and TileSize (PV-195), ' ...
         'and Resolution turns it into pixels: TileSize = [460.8 ' ...
         '259.2] over a [2 2] layout at Resolution = 150 renders ' ...
         '1920 x 1080, measured. Say the size there.']);
end
if strlength(options.Units) > 0
    error('geo:animate:StatedTwiceWithPanel', ...
        ['Units was given with a Panel. The panel''s page is in ' ...
         'POINTS, or in whatever unit its own TileSize carries ' ...
         '(D-051); this option describes a page this call does not ' ...
         'own.']);
end
if ~isempty(options.CRS)
    error('geo:animate:StatedTwiceWithPanel', ...
        ['CRS was given with a Panel. Each tile states its own ' ...
         'projection - that is what a panel of two hemispheres is - so ' ...
         'one projection for the frame would have to overrule them. ' ...
         'Put CRS in the spec element.']);
end
if ~isempty(options.GeoArgs)
    error('geo:animate:StatedTwiceWithPanel', ...
        ['GeoArgs was given with a Panel. It is forwarded to ONE ' ...
         'geo.map call, and a panel has several; each tile carries its ' ...
         'own Options cell instead.']);
end
refuseInPanelOptions(options.PanelOptions, "SharedCLim", ...
    ['geo.animate pools the one colour scale over every frame and ' ...
     'every tile and hands it to the panel. State it as CLim, which ' ...
     'overrides the pooling']);
refuseInPanelOptions(options.PanelOptions, "Visible", ...
    ['every frame is built invisible and rendered from the page, not ' ...
     'from the screen (D-036). A shown window is clamped to the work ' ...
     'area - 704 px of an 840 px page, measured on CI - so the frames ' ...
     'would be the screen''s geometry']);
refuseInPanelOptions(options.PanelOptions, "Export", ...
    ['this call writes the film. A per-frame export would write the ' ...
     'same path once per frame and the last frame would be all that ' ...
     'survived']);
refuseInPanelOptions(options.PanelOptions, "Page", ...
    'geo.animate states the page colour itself, as Page');
refuseInPanelOptions(options.PanelOptions, "Ink", ...
    'geo.animate states the ink itself, as Ink');
end

% ======================================================================
function refuseInPanelOptions(panelOptions, name, why)
%REFUSEINPANELOPTIONS  One forbidden name, with its own reason.
if isempty(panelOptions)
    return
end
names = panelOptions(1:2:end);
isName = cellfun(@(n) (ischar(n) || (isstring(n) && isscalar(n))) && ...
    strcmpi(n, name), names);
if any(isName)
    error('geo:animate:StatedTwiceWithPanel', ...
        'PanelOptions carries %s, and %s.', name, why);
end
end

% ======================================================================
function refuseCrsInGeoArgs(geoArgs)
%REFUSECRSINGEOARGS  PV-235: the one option that is refused in GeoArgs.
%   GEO.MAP lets the positional CRS win, so a CRS in GeoArgs was dropped
%   without a word and a south polar frame came out north (R-070, C6).
if isempty(geoArgs)
    return
end
names = geoArgs(1:2:end);
if any(cellfun(@(n) (ischar(n) || (isstring(n) && isscalar(n))) && ...
        strcmpi(n, "CRS"), names))
    error('geo:animate:CrsInGeoArgs', ...
        ['GeoArgs carries CRS, which geo.animate states with its own ' ...
         'CRS option and hands to geo.map positionally - where it wins, ' ...
         'so the one in GeoArgs would be dropped without a word. Say it ' ...
         'once, as geo.animate(..., CRS = ...); a struct from geo.crs ' ...
         'is accepted there.']);
end
end

% ======================================================================
function crs = resolveCrs(c)
%RESOLVECRS  A projection name, or a GEO.CRS struct, and nothing else.
%   The struct is checked by the one validator every arguments block
%   uses, so a hand-built look-alike is refused with geo:crs:NotACrs
%   here rather than deep inside the first frame's basemap.
if isempty(c)
    % R5: nothing stated. The default is the documented one and is
    % resolved here rather than in the arguments block, so that panel
    % mode can tell an omission from a statement (PV-234).
    crs = "equirectangular";
elseif isstruct(c)
    geo.internal.mustBeCrs(c);
    crs = c;
elseif (ischar(c) && (isrow(c) || isempty(c))) || (isstring(c) && isscalar(c))
    crs = string(c);
else
    error('geo:animate:BadCrs', ...
        ['CRS must be a projection name or a struct from geo.crs; got a ' ...
         '%s of size %s.'], class(c), mat2str(size(c)));
end
end
