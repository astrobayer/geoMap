function H = animate(stack, file, options)
%GEO.ANIMATE  A stack of grids to GIF/AVI/MP4 under ONE colour scale.
%
%   SYNTAX
%     H = GEO.ANIMATE(STACK, FILE)
%     H = GEO.ANIMATE(STACK, FILE, Name, Value)
%
%   DESCRIPTION
%     Draws every grid of STACK with GEO.MAP and writes the frames to
%     the container FILE's extension names - because GRACE is a monthly
%     product, and a toolbox that draws one month beautifully needs a
%     way to show 240 of them (G.4a). Calculation stays in shAnalysis;
%     every drawn and encoded pixel is geoMap's (D-034).
%
%     THE COLOUR SCALE IS FIXED ACROSS EVERY FRAME, pooled from the
%     whole stack before the first frame is drawn. A per-frame scale is
%     the single most common animation mistake: it shows the scale
%     changing and the signal not. The pooling is FieldKind-aware,
%     exactly as shAnalysis's writeAnimation proved out: a stack whose
%     grids say "anomaly" gets limits symmetric about zero from
%     GEO.SYMMETRICLIMITS over the pooled values; anything else gets
%     the pooled [min max]. CLim overrides either.
%
%     FRAMES COME FROM THE PAGE, NOT FROM THE SCREEN (D-036). Every
%     frame is rendered by PRINT -RGBImage at the page geometry that
%     GEO.INTERNAL.FIGUREPAGE - the same authority GEO.EXPORT uses -
%     applied to a fresh invisible figure, so the pixel size follows
%     Width and Resolution BY CONSTRUCTION. The alternative, getframe,
%     was measured by shAnalysis to capture a transient layout 2 times
%     in 20 even after the figure settled; this route does not ask the
%     screen at all, so there is no race to lose. Their acceptance
%     criteria survive as this function's tests: a re-rendered frame is
%     byte-identical, and every frame has the first frame's size.
%
%     THE PAGE IS THE TOOLBOX'S, AND HEIGHT COMPLETES IT (PV-212).
%     Width has always been stated here; height was not, and
%     GEO.INTERNAL.FIGUREPAGE derives an omitted height from the
%     on-screen figure - so the HOST's default figure reached every
%     rendered frame. Measured on one stack rendered at two host
%     defaults, 703 x 423 and 1394 x 840: same frame size, 7793 of
%     134805 pixels different. Ordering is not the cause - the page is
%     applied before the print either way, and moving it before the draw
%     changes nothing, measured identical to the pixel. Giving Height a
%     number determines the page and the render stops depending on the
%     machine; leaving it empty is what every existing call does.
%
%     LABELS COME FROM THE DATA. A stack element that is a bridge
%     payload carries Name ("2008-04"); it is harvested before the
%     element passes through GEO.GRID and drawn as the frame's title.
%     FrameLabels overrides; "" draws no title.
%
%   INPUTS
%     stack  (1,:) struct  geo.grid structs, bridge payloads (each is
%                          accepted through GEO.GRID, so a geocentric
%                          payload is refused with geo.grid's own
%                          identifier), or a mixture. All elements must
%                          share their grid size.
%     file   (1,1) string  Destination. The extension picks the
%                          container: .gif | .avi | .mp4.
%
%   OUTPUTS
%     H  (1,1) struct  File, Format, NumFrames, FrameSize [h w],
%                      FrameRate, CLim, Width, Resolution. CLim is the
%                      range the frames were DRAWN under, read back off
%                      the rendered axes - NOT the pooled range, which
%                      is only what this function would have asked for
%                      had the caller's Basemap struct not set the
%                      limits itself (PV-237).
%
%   OPTIONS
%     FrameRate    (1,1) double [4]    Frames per second. For a GIF the
%                                      per-frame delay is 1/FrameRate.
%     CLim         (1,2) double []     Colour limits; empty pools from
%                                      the stack as described.
%     FrameLabels  (1,:) string []     One title per frame; empty
%                                      harvests payload Names, "" for
%                                      elements that have none.
%     CRS          ["equirectangular"]  A projection NAME or a
%                                      GEO.CRS struct, forwarded to
%                                      GEO.MAP as its positional CRS.
%                                      The struct is what reaches a
%                                      projection's options - a SOUTH
%                                      polar map is
%                                      geo.crs("polarstereographic",
%                                      Hemisphere = "south"), which a
%                                      name alone cannot say (PV-235).
%     Width        (1,1) double [12]   Page width, in Units.
%     Height       []                   Page height, in Units. EMPTY
%                                       derives it from the HOST's
%                                       on-screen figure aspect, which
%                                       is what makes the same stack
%                                       render differently on two
%                                       machines - measured 7793 of
%                                       134805 pixels between a
%                                       703 x 423 host and a 1394 x 840
%                                       one. A stated height determines
%                                       the page fully and the render
%                                       stops depending on the host
%                                       (PV-212). Empty rather than a
%                                       number, so an existing call
%                                       renders exactly as it did (R5).
%     Units        (1,1) string ["centimeters"]
%     Resolution   (1,1) double [150]  Raster density for the frames.
%     FrameFcn     function_handle [] Called as FrameFcn(ax, k) after
%                                      GEO.MAP draws frame k and before
%                                      the frame is rendered - the
%                                      overlay hook that lets
%                                      GEO.PARTICLES draw trails
%                                      without growing an encoder of
%                                      its own (D-039). Errors inside
%                                      the callback are the caller's,
%                                      raised undisguised.
%     Page         []  EMPTY: the frame's page is left white, which is
%                  what every frame got before PV-233. An RGB row sets
%                  it on every frame, and the ink follows by Rec. 601
%                  luma - the reference film is light text on black.
%     Ink          []  Empty derives the ink from the page; an RGB row
%                  states it. Every element that draws furniture reads
%                  it rather than its own black literal.
%     GeoArgs      (1,:) cell {}       Name-value pairs forwarded to
%                                      GEO.MAP verbatim. geoMap's
%                                      options are deliberately NOT
%                                      restated here: mirroring another
%                                      function's option table is how
%                                      two callers drift apart. CRS is
%                                      the one exception and is
%                                      REFUSED here: it is this
%                                      function's own option, and
%                                      GEO.MAP lets the positional CRS
%                                      win, so one given here was
%                                      dropped without a word.
%
%   ACCURACY
%     Not a numerical function: it renders and encodes. The claims it
%     does make are contractual and read back from the written file
%     (oracle O18): frame count, pixel dimensions and - for formats
%     whose container stores it - the frame rate equal what was asked
%     for. GIF stores per-frame delay in centiseconds, so FrameRate is
%     honoured to 0.01 s exactly and rates that do not divide 100
%     round; the report carries the rate as asked.
%
%   ERRORS
%     Stack:
%       geo:animate:EmptyStack      - the stack has no elements
%       geo:animate:SizeDisagrees   - element k's grid size differs
%                                     from element 1's; one video has
%                                     one frame size
%       geo:animate:ClimDisagrees   - frame k was drawn under different
%                                     colour limits from frame 1; one
%                                     video has one colour scale, so one
%                                     reported CLim would describe only
%                                     the first frame
%       geo:animate:LabelCount      - FrameLabels given but not one per
%                                     frame
%     Projection:
%       geo:animate:BadCrs          - CRS is neither a projection name
%                                     nor a struct; a struct that is not
%                                     a GEO.CRS is refused by
%                                     geo:crs:NotACrs
%       geo:animate:CrsInGeoArgs    - GeoArgs carries CRS, which would be
%                                     dropped in favour of this
%                                     function's own CRS option; say it
%                                     once, as CRS = ...
%     Destination:
%       geo:animate:UnknownFormat   - the extension is not .gif, .avi
%                                     or .mp4
%       geo:animate:OddDimensionForMp4 - the frames render at an odd
%                                     pixel dimension and H.264
%                                     requires even ones; VideoWriter
%                                     would pad, so the file would no
%                                     longer equal the ask (O18).
%                                     Nudge Width or Resolution, or
%                                     ask for .avi or .gif
%       geo:animate:FormatNotOnPlatform - .mp4 asked for where
%                                     VideoWriter's own profile list
%                                     says this platform cannot write
%                                     it (MEASURED, not assumed); .avi
%                                     and .gif write everywhere
%
%   EXAMPLE
%     % Twelve monthly payloads from shAnalysis, one fixed scale:
%     % H = geo.animate(months, "ewh_2008.gif", FrameRate = 6);
%
%   LIMITATIONS
%     Sequential by nature: one frame is drawn after another, and there
%     is no parallel form - a video's frames share one figure lifecycle
%     and one encoder. shSeries objects are consumed by shAnalysis's
%     writeAnimation, which delegates here; this function knows grids,
%     not spherical harmonics (D-025).
%
%   See also GEO.MAP, GEO.EXPORT, GEO.SYMMETRICLIMITS, GEO.GRID.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 24-Aug-2026 | Claude Fable 5 (Anthropic)

arguments
    stack (1, :) struct
    file (1, 1) string
    options.FrameRate (1, 1) double {mustBePositive} = 4
    options.CLim double = []
    options.FrameLabels string = string.empty
    % A NAME OR A STRUCT (PV-235). Declared (1,1) string, the option
    % could not carry a hemisphere, so a south polar animation was
    % unreachable; checked in the body, where the refusal can carry
    % its own identifier.
    options.CRS = "equirectangular"
    options.Width (1, 1) double {mustBePositive} = 12
    % EMPTY (R5): an omission takes the host's aspect, as it always has,
    % and a number determines the page. See the OPTIONS block.
    options.Height double {mustBeScalarOrEmpty, mustBePositive} = []
    options.Units (1, 1) string = "centimeters"
    options.Resolution (1, 1) double {mustBePositive} = 150
    % EMPTY (R5, PV-233): nothing stated leaves the page and every
    % element's colour exactly as they shipped. A statement here is
    % registered on the FIGURE by GEO.INTERNAL.PAGESTYLE, so the
    % elements read one answer rather than being told nine times.
    options.Page double = []
    options.Ink double = []
    options.GeoArgs (1, :) cell = {}
    options.FrameFcn = []
end

% PROJECTION FIRST, before any grid is touched or any figure exists:
% both refusals are about what the caller SAID, and neither depends on
% the stack (PV-235).
crs = resolveCrs(options.CRS);
gaNames = options.GeoArgs(1:2:end);
if any(cellfun(@(n) (ischar(n) || (isstring(n) && isscalar(n))) && ...
        strcmpi(n, "CRS"), gaNames))
    error('geo:animate:CrsInGeoArgs', ...
        ['GeoArgs carries CRS, which geo.animate states with its own ' ...
         'CRS option and hands to geo.map positionally - where it wins, ' ...
         'so the one in GeoArgs would be dropped without a word. Say it ' ...
         'once, as geo.animate(..., CRS = ...); a struct from geo.crs ' ...
         'is accepted there.']);
end

T = numel(stack);
if T == 0
    error('geo:animate:EmptyStack', ...
        'The stack has no elements; a video needs at least one frame.');
end

% Harvest labels BEFORE geo.grid strips a payload down to a grid, then
% accept every element through the one constructor - so a geocentric
% payload is refused by geo.grid's own documented identifier, here,
% before any figure exists.
labels = strings(1, T);
grids = cell(1, T);
for k = 1:T
    s = stack(k);
    if isfield(s, 'Name') && ~isfield(s, 'Identity')
        labels(k) = string(s.Name);
    end
    grids{k} = geo.grid(s);
    if ~isequal(size(grids{k}.Z), size(grids{1}.Z))
        error('geo:animate:SizeDisagrees', ...
            ['Element %d is %s where element 1 is %s. One video has ' ...
             'one frame size; regrid the stack onto one set of axes ' ...
             'first.'], k, mat2str(size(grids{k}.Z)), ...
            mat2str(size(grids{1}.Z)));
    end
end
if ~isempty(options.FrameLabels)
    if numel(options.FrameLabels) ~= T
        error('geo:animate:LabelCount', ...
            'FrameLabels has %d entries for %d frames.', ...
            numel(options.FrameLabels), T);
    end
    labels = options.FrameLabels(:).';
end

lim = options.CLim;
if isempty(lim)
    pooled = cellfun(@(g) g.Z(:), grids, 'UniformOutput', false);
    pooled = vertcat(pooled{:});
    if any(cellfun(@(g) g.FieldKind == "anomaly", grids))
        lim = geo.symmetricLimits(pooled);
    else
        lim = [min(pooled, [], 'omitnan'), max(pooled, [], 'omitnan')];
    end
end

% CLIM LIVES IN THE BASEMAP, not on geo.map - the same insertion rule
% writeAnimation proved out: the stack-wide limits and the Divergent
% flag go into the caller's Basemap struct UNLESS the caller set them,
% so overriding is deliberate and possible rather than accidental.
ga = options.GeoArgs;
bi = find(strcmpi(ga(1:2:end), 'Basemap'), 1);
if isempty(bi)
    bm = struct();
else
    bm = ga{2 * bi};
    ga([2 * bi - 1, 2 * bi]) = [];
end
if ~isfield(bm, 'CLim')
    bm.CLim = lim;
end
if ~isfield(bm, 'Divergent')
    bm.Divergent = any(cellfun(@(g) g.FieldKind == "anomaly", grids));
end

% THE CONTAINER OPENS AFTER FRAME 1, because only a rendered frame
% knows its pixel size - and for MP4 that size is a CONTRACT: H.264
% requires even dimensions, and VideoWriter otherwise pads the frame
% with a warning, so the written file no longer equals the ask (O18).
% Measured on the bridge, run of 24-Aug: 79x54 frames, mp4FramePadded.
% An odd dimension is REFUSED with the measurement and the remedy,
% never silently reshaped.
fmt = ""; writeFrame = []; finish = [];
frameSize = [];
drawnLim = [];
for k = 1:T
    fig = figure('Visible', 'off', 'Color', 'w');
    closer = onCleanup(@() close(fig)); %#ok<NASGU>
    % PER FRAME, because the figure is per frame. The statement is
    % the same every time, so the page a reader sees cannot drift
    % between frame 1 and frame 1280 - and PV-233's row is here
    % because this call used to hand figurePage an EMPTY background
    % and no option could reach it.
    geo.internal.pageStyle("declare", fig, options.Page, options.Ink);
    % PV-212. THE PAGE IS APPLIED FIRST AND THE FIGURE IS SIZED TO IT,
    % so the layout is computed at the geometry it will be rendered at.
    % It used to be applied after the map was drawn, and the map was
    % therefore laid out on the HOST's default figure - which is how the
    % same stack came out different on two machines. Measured on one
    % frame at host defaults 703 x 423 and 1394 x 840: 7793 of 134805
    % pixels different before, 51 of 134332 after.
    %
    % ORDERING ALONE IS NOT THE FIX, and was measured not to be: moving
    % the page call before the draw without sizing the figure changes
    % nothing, 7793 pixels either way to the pixel. GEO.INTERNAL.
    % FIGUREPAGE sets PaperPosition, and the layout is computed against
    % the ON-SCREEN rectangle; the two have to be the same rectangle.
    % This is D-052's rule for a panel applied to a frame - a panel
    % sizes its own page before it fills it.
    geo.internal.figurePage(fig, struct('Width', options.Width, ...
        'Height', options.Height, 'Units', options.Units, ...
        'BackgroundColor', []));
    sizeToPage(fig, options.Units);
    ax = axes('Parent', fig);
    % Built in one expression - F13 forbids growth in +geo, pragma or
    % not, and a two-element conditional cell needs none.
    if strlength(labels(k)) > 0
        titleArg = {'Title', char(labels(k))};
    else
        titleArg = {};
    end
    args = [{'Parent', ax, 'Basemap', bm}, titleArg, ga];
    geo.map(grids{k}, crs, args{:});
    if ~isempty(options.FrameFcn)
        options.FrameFcn(ax, k);
    end
    % PV-237. THE REPORTED LIMITS ARE READ OFF THE AXES, not carried from
    % the pooled range. `lim` is only INSERTED into the basemap when the
    % caller did not state CLim, so whenever they did, reporting `lim`
    % described limits nothing was drawn under: measured [-5.97727
    % 1.98901] reported against [-6 2] drawn (R-070, C4; reproduced on
    % the bridge, Update 4, before this repair). Read HERE rather than
    % straight after GEO.MAP because FRAMEFCN runs in between, and this
    % is the state the frame is printed in - what was drawn, not what was
    % asked for.
    if isempty(drawnLim)
        drawnLim = ax.CLim;
    elseif ~isequal(ax.CLim, drawnLim)
        error('geo:animate:ClimDisagrees', ...
            ['Frame %d was drawn under colour limits %s where frame 1 ' ...
             'was drawn under %s. One video has one colour scale, so a ' ...
             'single reported CLim would describe only the first ' ...
             'frame. Set CLim, or leave the per-frame limits alone in ' ...
             'FrameFcn.'], k, mat2str(ax.CLim), mat2str(drawnLim));
    end
    RGB = print(fig, '-RGBImage', sprintf('-r%d', options.Resolution));
    if isempty(frameSize)
        frameSize = size(RGB, 1:2);
        [fmt, writeFrame, finish] = ...
            openContainer(file, options, frameSize);
    elseif ~isequal(size(RGB, 1:2), frameSize)
        error('geo:animate:SizeDisagrees', ...
            ['Frame %d rendered %s where frame 1 rendered %s. The ' ...
             'page geometry is fixed, so this means the per-frame ' ...
             'layout differs - keep it constant across the stack.'], ...
            k, mat2str(size(RGB, 1:2)), mat2str(frameSize));
    end
    writeFrame(RGB, k);
end
finish();

H = struct('File', file, 'Format', fmt, 'NumFrames', T, ...
    'FrameSize', frameSize, 'FrameRate', options.FrameRate, ...
    'CLim', drawnLim, 'Width', options.Width, ...
    'Resolution', options.Resolution);
end

% ======================================================================
function sizeToPage(figH, units)
%SIZETOPAGE  Put the on-screen figure ON the page it will be printed at.
%   PV-212. GEO.INTERNAL.FIGUREPAGE sets PaperPosition; the layout is
%   computed against the ON-SCREEN rectangle. Both have to be the same
%   rectangle or the map is laid out on the host's figure and rendered
%   onto the toolbox's page - three different plotted boxes across three
%   host defaults, 401.644 pt apart, before this.
%
%   ITS TYPES ARE DECLARED BECAUSE THE UNITS TOGGLE BELOW DEPENDS ON ONE
%   OF THEM. A figure is not positioned by a layout manager, so reading
%   ITS Position after setting its Units is safe where the same four
%   lines on an AXES are PV-157. The audit's unitsToggleReads check earns
%   that exemption from this declaration and not from the variable's
%   name, so the claim is stated where it is relied on - and the check
%   caught this code when it was written inline, which is what it is for.
arguments
    figH (1,1) matlab.ui.Figure
    units (1,1) string
end
pp = get(figH, 'PaperPosition');
prior = get(figH, 'Units');
restore = onCleanup(@() set(figH, 'Units', prior)); %#ok<NASGU>
set(figH, 'Units', char(units));
onScreen = get(figH, 'Position');
set(figH, 'Position', [onScreen(1), onScreen(2), pp(3), pp(4)]);
end

% ======================================================================
function [fmt, writeFrame, finish] = openContainer(file, options, frameSize)
%OPENCONTAINER  One place that knows which extension means what.
%   MP4 availability is MEASURED from VideoWriter's own profile list
%   rather than assumed from the OS name, so the refusal is about this
%   installation, not about a platform table that goes stale. It is
%   called AFTER the first frame renders, because MP4's even-dimension
%   requirement can only be judged against a measured size.
[~, ~, ext] = fileparts(file);
fmt = lower(string(ext));
switch fmt
    case ".gif"
        delay = 1 / options.FrameRate;
        writeFrame = @gifFrame;
        finish = @() [];
    case {".avi", ".mp4"}
        if fmt == ".mp4"
            p = VideoWriter.getProfiles();
            profiles = {p.Name};
            if ~any(strcmp(profiles, 'MPEG-4'))
                error('geo:animate:FormatNotOnPlatform', ...
                    ['This MATLAB cannot write MPEG-4 (its ' ...
                     'VideoWriter profiles are: %s). Ask for .avi, ' ...
                     'which writes everywhere, or .gif.'], ...
                    strjoin(profiles, ', '));
            end
            if any(mod(frameSize, 2))
                error('geo:animate:OddDimensionForMp4', ...
                    ['The frames render at %d x %d and H.264 requires ' ...
                     'even dimensions - VideoWriter would pad the ' ...
                     'frame, so the written file would no longer ' ...
                     'equal the ask (O18). Nudge Width or Resolution ' ...
                     'until both dimensions are even, or ask for ' ...
                     '.avi or .gif, which carry any size.'], ...
                    frameSize(1), frameSize(2));
            end
            vw = VideoWriter(char(file), 'MPEG-4');
        else
            vw = VideoWriter(char(file), 'Motion JPEG AVI');
        end
        vw.FrameRate = options.FrameRate;
        open(vw);
        writeFrame = @(RGB, k) writeVideo(vw, RGB);
        finish = @() close(vw);
    otherwise
        error('geo:animate:UnknownFormat', ...
            ['"%s" is not a container this function writes. ' ...
             'Recognised: .gif, .avi, .mp4.'], fmt);
end
    function gifFrame(RGB, k)
        [ind, cmap] = rgb2ind(RGB, 256);
        if k == 1
            imwrite(ind, cmap, char(file), 'gif', ...
                'LoopCount', Inf, 'DelayTime', delay);
        else
            imwrite(ind, cmap, char(file), 'gif', ...
                'WriteMode', 'append', 'DelayTime', delay);
        end
    end
end

% ======================================================================
function crs = resolveCrs(c)
%RESOLVECRS  A projection name, or a GEO.CRS struct, and nothing else.
%   The struct is checked by the one validator every arguments block
%   uses, so a hand-built look-alike is refused with geo:crs:NotACrs
%   here rather than deep inside the first frame's basemap.
if isstruct(c)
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
