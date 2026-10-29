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
%     changing and the signal not. Measured on three frames of the
%     reference film's shape, pooling per frame instead moved the lower
%     limit by 8.44 of a 16-unit range. The pooling is FieldKind-aware,
%     exactly as shAnalysis's writeAnimation proved out: a stack whose
%     grids say "anomaly" gets limits symmetric about zero from
%     GEO.SYMMETRICLIMITS over the pooled values; anything else gets
%     the pooled [min max]. CLim overrides either.
%
%     A FRAME CAN BE A COMPOSITION (PV-234). Panel takes a GEO.PANEL
%     spec and the frame becomes that whole panel - two maps in two
%     projections, a series, a shared bar - rendered once per frame. The
%     stack then has one ROW per tile that is filled from it and one
%     COLUMN per frame: a tile marks itself as animated by leaving its
%     Data empty, and the empty tiles take the rows in the order the
%     spec lists them. The one colour scale is pooled over every frame
%     AND every tile and handed to the panel as SharedCLim, so the
%     panel's own per-still percentile derivation is not used - it would
%     be computed from one frame. Epochs puts GEO.TIMECURSOR on the
%     series tiles at the frame's own instant, which is how a film says
%     WHEN it is. The in-between frames of a dense film are NOT this
%     function's: interpolating a field in time is processing, and it
%     belongs to shAnalysis (D-028), which hands over the dense stack.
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
%     byte-identical, and every frame has the first frame's size. Both
%     hold for a panel frame too, measured: 0 of 4000500 pixels differ
%     between two builds of one spec.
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
%     machine; leaving it empty is what every existing call does. WITH A
%     PANEL the page is the panel's own, in points, from its Layout and
%     TileSize - and stating one here as well is refused rather than
%     ranked.
%
%     LABELS COME FROM THE DATA. A stack element that is a bridge
%     payload carries Name ("2008-04"); it is harvested before the
%     element passes through GEO.GRID and drawn as the frame's title -
%     the panel's caption in panel mode. FrameLabels overrides; "" draws
%     no title. In a panel film the same frame arrives once per tile,
%     and two tiles naming it differently is REFUSED: it means the
%     stacks were zipped out of step, which no pixel comparison could
%     find.
%
%   INPUTS
%     stack  (:,:) struct  geo.grid structs, bridge payloads (each is
%                          accepted through GEO.GRID, so a geocentric
%                          payload is refused with geo.grid's own
%                          identifier), or a mixture. COLUMNS are
%                          frames. ROWS are the panel tiles filled from
%                          the stack, one row each, and a stack with
%                          rows needs a Panel to put them in. Every
%                          element of one ROW must share its grid size;
%                          two rows need not, and the reference film's
%                          Greenland and Antarctica do not.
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
%                      limits itself (PV-237). Width is the page width
%                      as resolved, in Units, and is NaN with a Panel,
%                      where nothing was stated and the panel owns the
%                      page; FrameSize is the measured pixel size in
%                      both modes.
%
%   OPTIONS
%     FrameRate    (1,1) double [4]    Frames per second. For a GIF the
%                                      per-frame delay is 1/FrameRate.
%     CLim         (1,2) double []     Colour limits; empty pools from
%                                      the stack as described.
%     FrameLabels  (1,:) string []     One title per frame; empty
%                                      harvests payload Names, "" for
%                                      elements that have none.
%     Panel        (1,:) struct []     EMPTY: one map per frame, which
%                                      is what every call before PV-234
%                                      got. A GEO.PANEL spec makes each
%                                      frame that panel; a tile with
%                                      empty Data is filled from a row
%                                      of the stack. Refused together
%                                      with CRS, GeoArgs, Width, Height
%                                      or Units, each of which the panel
%                                      or its tiles state themselves.
%     PanelOptions   (1,:) cell {}     Name-value pairs forwarded to
%                                      GEO.PANEL verbatim - Layout,
%                                      TileSize, Colorbar, Seats. Its
%                                      option table is deliberately NOT
%                                      restated here: mirroring another
%                                      function's options is how two
%                                      callers drift apart. SharedCLim,
%                                      Page, Ink, Visible, Export and
%                                      (when the frames are labelled)
%                                      Title are REFUSED here, because
%                                      this function states them.
%     Epochs       (1,:) []            EMPTY: no cursor. One instant per
%                                      frame - numbers in the series'
%                                      own time units, or a datetime
%                                      vector - sets GEO.TIMECURSOR on
%                                      every series tile of the frame,
%                                      with the date beneath it. Needs a
%                                      Panel with a series tile; a
%                                      datetime needs the tile to say
%                                      TimeFormat.
%     CRS          []                  EMPTY: "equirectangular". A
%                                      projection NAME or a GEO.CRS
%                                      struct, forwarded to GEO.MAP as
%                                      its positional CRS. The struct is
%                                      what reaches a projection's
%                                      options - a SOUTH polar map is
%                                      geo.crs("polarstereographic",
%                                      Hemisphere = "south"), which a
%                                      name alone cannot say (PV-235).
%                                      Empty rather than the name itself
%                                      (R5), so that a panel film can
%                                      tell an omission from a
%                                      statement.
%     Width        []                  EMPTY: 12. Page width, in Units.
%                                      Empty rather than 12 for the same
%                                      reason as CRS (R5, PV-234).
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
%     Units        (1,1) string [""]   EMPTY: "centimeters".
%     Resolution   (1,1) double [150]  Raster density for the frames.
%                                      With a panel this is the only
%                                      statement of pixel size: the
%                                      panel's page in points, times
%                                      Resolution over 72. Measured, a
%                                      [2 2] layout of 460.8 x 259.2 pt
%                                      tiles at 150 renders exactly
%                                      1920 x 1080.
%     FrameFcn     function_handle [] Called as FrameFcn(ax, k) after
%                                      the frame is drawn and before it
%                                      is rendered - the overlay hook
%                                      that lets GEO.PARTICLES draw
%                                      trails without growing an encoder
%                                      of its own (D-039). ax is the
%                                      frame's axes: one axes for a map,
%                                      the panel's whole vector for a
%                                      panel, because a composition has
%                                      no single axes to hand over.
%                                      Errors inside the callback are
%                                      the caller's, raised undisguised.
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
%                                      dropped without a word. Refused
%                                      with a Panel, whose tiles carry
%                                      their own Options.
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
%       geo:animate:SizeDisagrees   - element k of a row has a different
%                                     grid size from element 1 of that
%                                     row, or frame k rendered a
%                                     different pixel size from frame 1;
%                                     one video has one frame size
%       geo:animate:RowsNeedPanel   - the stack has rows and there is no
%                                     Panel to put them in
%       geo:animate:ClimDisagrees   - frame k, or one of its tiles, was
%                                     drawn under different colour
%                                     limits from the first. One video
%                                     has one colour scale, so one
%                                     reported CLim would describe only
%                                     the first frame
%       geo:animate:LabelCount      - FrameLabels given but not one per
%                                     frame
%       geo:animate:LabelDisagrees  - two rows name one frame
%                                     differently; the stacks are out of
%                                     step
%     Projection:
%       geo:animate:BadCrs          - CRS is neither a projection name
%                                     nor a struct; a struct that is not
%                                     a GEO.CRS is refused by
%                                     geo:crs:NotACrs
%       geo:animate:CrsInGeoArgs    - GeoArgs carries CRS, which would be
%                                     dropped in favour of this
%                                     function's own CRS option; say it
%                                     once, as CRS = ...
%     Panel:
%       geo:animate:PanelRowsDisagree - the number of tiles filled from
%                                     the stack is not the number of
%                                     rows the stack has
%       geo:animate:AnimatedTileNotAMap - a series tile left its Data
%                                     empty. A film draws its series
%                                     complete in every frame and marks
%                                     the instant with a cursor
%       geo:animate:StatedTwiceWithPanel - one fact in two places: a
%                                     page, a projection or GeoArgs here
%                                     while the panel owns them, or
%                                     SharedCLim, Page, Ink, Visible,
%                                     Export or Title in PanelOptions
%                                     while this function states them
%     Cursor:
%       geo:animate:BadEpochs       - Epochs is neither a real numeric
%                                     vector nor a datetime vector
%       geo:animate:EpochCount      - Epochs given but not one per frame
%       geo:animate:EpochsNeedSeries - Epochs with no series tile to
%                                     carry the cursor
%       geo:animate:CursorStatedTwice - a series tile states Cursor
%                                     while Epochs walks one per frame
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
%     % The polar film: two hemispheres, a series with a cursor, one
%     % scale over all of it, 1920 x 1080 frames.
%     % spec = struct('Type', {"map","map","series"}, ...
%     %               'Data', {[], [], curves}, ...
%     %               'CRS',  {north, south, []}, ...
%     %               'Tile', {[1 1 1], [2 1 1], [3 1 2]});
%     % H = geo.animate([greenland; antarctica], "ice.mp4", ...
%     %         Panel = spec, Epochs = epochs, Page = [0 0 0], ...
%     %         PanelOptions = {'Layout', [2 2], ...
%     %                         'TileSize', [460.8 259.2], ...
%     %                         'Colorbar', "shared"});
%
%   LIMITATIONS
%     Sequential by nature: one frame is drawn after another, and there
%     is no parallel form - a video's frames share one figure lifecycle
%     and one encoder. shSeries objects are consumed by shAnalysis's
%     writeAnimation, which delegates here; this function knows grids,
%     not spherical harmonics (D-025).
%
%     EVERY FRAME IS BUILT FROM NOTHING, and for a panel that is the
%     dominant cost: 1.917 s a frame at 1920 x 1080 on the bridge, of
%     which 1.633 s is building and 0.283 s printing - 41 minutes for
%     the reference film's 1280 frames. Keeping one figure and changing
%     only the field and the cursor was measured at 0.310 s a frame,
%     6.2 times faster, and is not done: it needs an element that can
%     refresh a basemap's field in place, and there is none (PV-243).
%
%   See also GEO.MAP, GEO.PANEL, GEO.TIMECURSOR, GEO.EXPORT,
%   GEO.SYMMETRICLIMITS, GEO.GRID.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Oct-2026 | Claude Opus 5 (Anthropic)

arguments
    stack (:, :) struct
    file (1, 1) string
    options.FrameRate (1, 1) double {mustBePositive} = 4
    options.CLim double = []
    options.FrameLabels string = string.empty
    % EMPTY (R5, PV-234): no panel, so the frame is one map exactly as
    % it always was. A spec here changes what a frame IS, which is why
    % it is not a flag beside one.
    options.Panel struct = struct.empty(1, 0)
    options.PanelOptions (1, :) cell = {}
    % UNCONSTRAINED so the refusal carries its own identifier: an
    % arguments-block rejection would say MATLAB:validators:... and
    % nothing about what a cursor needs (PV-231's precedent).
    options.Epochs = []
    % A NAME OR A STRUCT (PV-235), and EMPTY rather than the name
    % itself (R5, PV-234). Declared (1,1) string, the option could not
    % carry a hemisphere, so a south polar animation was unreachable;
    % declared "equirectangular", an omission could not be told from a
    % statement, and a panel film has to tell them apart. Both are
    % checked in GEO.INTERNAL.FILMPLAN, where the refusal can carry its
    % own identifier.
    options.CRS = []
    % EMPTY (R5, PV-234): resolves to 12, the documented default.
    options.Width double {mustBeScalarOrEmpty, mustBePositive} = []
    % EMPTY (R5): an omission takes the host's aspect, as it always has,
    % and a number determines the page. See the OPTIONS block.
    options.Height double {mustBeScalarOrEmpty, mustBePositive} = []
    % EMPTY (R5, PV-234): resolves to "centimeters".
    options.Units (1, 1) string = ""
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

% THE WHOLE FILM IS DECIDED BEFORE IT STARTS, AND NO FIGURE EXISTS WHILE
% IT IS. Every refusal this function can raise about what the caller said
% - the projection, the page, the pairing of tiles to stack rows, the
% epochs, the labels - belongs to GEO.INTERNAL.FILMPLAN, which creates
% nothing; the render then has nothing left to refuse except what it
% MEASURES off a drawn frame. That ordering used to be a property of how
% the body happened to be written, and PV-233 measured what it costs to
% lose it; here it is structural, because the body is these two lines.
plan = geo.internal.filmPlan(stack, options);
H = geo.internal.filmFrames(plan, file, options);
end
