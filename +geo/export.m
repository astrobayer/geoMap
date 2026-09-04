function H = export(figs, files, options)
%GEO.EXPORT  Write figures to files at an exact physical size.
%
%   SYNTAX
%     H = GEO.EXPORT(FIG, FILE)
%     H = GEO.EXPORT(FIG, FILE, Name, Value)
%     H = GEO.EXPORT(FIGS, FILES, Name, Value)
%     H = GEO.EXPORT(BUILDERS, FILES, UseParallel = "auto")
%
%   DESCRIPTION
%     The export tail, and it exists as its own function for one reason:
%     a figure that is going into a journal has a width in CENTIMETRES,
%     and neither of MATLAB's two export routes delivers one by itself.
%
%     WHY THIS IS NOT A CALL TO EXPORTGRAPHICS. v1's whole export path
%     was one line - EXPORTGRAPHICS(fig, path, 'Resolution', dpi) - with
%     the figure sized in SCREEN PIXELS. Two things follow, and both were
%     measured rather than reasoned about:
%
%       1. EXPORTGRAPHICS CROPS TO CONTENT. A figure set to 17 x 12 cm
%          exported to PNG at 300 dpi came back 1486 x 711 pixels, which
%          is 12.58 x 6.02 cm - 26% narrow, and narrow by an amount that
%          depends on how much margin the axes happened to leave. The
%          same call to PRINT gave 2008 x 1418 pixels: 17.00 x 12.01 cm.
%       2. A PIXEL IS NOT A LENGTH. v1's FigureSize is in pixels and its
%          export takes a DPI, so the centimetres you receive are a
%          function of the machine's ScreenPixelsPerInch. There was no
%          way to ask v1 for 17.0 cm at all.
%
%     So PRINT is the primary route here, driven by PaperPosition and
%     PaperSize, which is what makes the size a contract instead of a
%     side effect. Measured on the produced files: a 17.0 cm request
%     yields a PDF page of 482 pt = 17.004 cm and a PNG of 2008 px at
%     300 dpi = 17.007 cm. The residual is one point and one pixel of
%     rounding-up, in that order, and it is asserted rather than assumed.
%
%     EXPORTGRAPHICS IS STILL USED where it is the better instrument:
%     when Crop = true, and for .gif, which PRINT has no driver for
%     (measured: MATLAB:print:InvalidDeviceOption). It is also the
%     fallback if PRINT fails, and H.Method reports which route wrote
%     each file - an export that silently changed instrument has
%     silently changed size. The routing lives in
%     GEO.INTERNAL.WRITEFIGUREFILE, one decision in one place.
%
%     THE FIGURE IS RESTORED. PaperUnits, PaperPosition, PaperSize,
%     PaperPositionMode, Units, Position and Color are saved before the
%     write and put back after it, through ONCLEANUP so that a failed
%     write restores them too. An export is a read of the figure; a
%     caller who exports and then keeps working must not find the figure
%     changed.
%
%     POSITION IS ON THAT LIST BECAUSE MATLAB MOVES IT. Both write
%     routes leave the figure at its OUTER rectangle - measured, with no
%     geoMap code involved: a bare EXPORTGRAPHICS took
%     [583 398 560 337.4462] to [583 646 576 398] and a bare PRINT to
%     [583 337 576 398.4462]. Until this was restored, the SECOND export
%     of a figure sized its page from the wrong aspect (a 327 px image
%     where the next two gave 285) and PaperPosition read back changed
%     under PaperPositionMode = 'auto', which derives it from the
%     figure.
%
%     THE PARALLEL FORM TAKES BUILDERS, NOT HANDLES, and this is the
%     design point worth reading. Graphics handles cannot cross a worker
%     boundary - a figure exists in one MATLAB's graphics system and
%     nowhere else. So the batch form accepts a CELL ARRAY OF FUNCTION
%     HANDLES, each of which creates its own figure on the worker and
%     returns it. Passing live handles with UseParallel = "always" is an
%     error rather than a silent serialisation, because the failure it
%     replaces is obscure.
%
%     THIS IS AN L4 UTILITY AND NOT AN L4 FRONT: it draws nothing and
%     orchestrates nothing, so it declares no L4 marker and is not held
%     to the 200-line orchestration budget. Declaring one would have
%     meant a false pass or a raised limit, and 4.6 forbids the second.
%
%   INPUTS
%     figs   Either graphics figure handles, (1,:), or a cell array of
%            function handles, (1,:), each returning one figure. The
%            second form is the only one that can be run in parallel.
%     files  (1,:) string  One path per figure. The extension chooses
%                          the format: .pdf .eps .svg .emf .png .jpg
%                          .tif .bmp go through PRINT, .gif through
%                          EXPORTGRAPHICS.
%
%   OPTIONS
%     Width        []          Page width, in Units. EMPTY means 17 -
%                              unless Scale or MapWidth fixes it instead.
%     Scale        []          The map at 1:N on the page - a number N or
%                              the string "1:N", GMT's -Jm1:N. The page
%                              width follows from the map's plotted
%                              extent in metres over N and its share of
%                              the figure, read at export - so nothing on
%                              screen moves and a later resize cannot
%                              undo it. Two regional maps exported at one
%                              Scale share one scale (PV-181). Needs
%                              exactly one map in the figure.
%     MapWidth     []          The MAP's width on the page, in Units -
%                              GMT's -JM12c. Same mechanism; the achieved
%                              scale is reported.
%                              Width, Scale and MapWidth: one at a time.
%     Height       []          Page height. Empty takes it from the
%                              figure's own aspect ratio.
%     Units        "centimeters"  "centimeters" | "inches" | "points".
%     Resolution   300         DPI, for raster formats and for rasterised
%                              content inside a vector file.
%     ContentType  "auto"      "auto" | "vector" | "image". "auto" is
%                              vector for .pdf .eps .svg .emf and image
%                              for everything else.
%     BackgroundColor   []       Empty keeps the figure's own Color.
%     Crop         false       True content-crops via EXPORTGRAPHICS, in
%                              which case Width and Height no longer
%                              describe the file and H.Cropped says so.
%     UseParallel  "never"     "never" | "auto" | "always". "auto" goes
%                              parallel only if builders were given,
%                              there is more than one, and Parallel
%                              Computing Toolbox is present; "always"
%                              raises if any of those is missing.
%     CloseAfter   false       Close each figure once written. A figure
%                              made by a BUILDER is always closed, on a
%                              worker or not: this function created it,
%                              so this function disposes of it, and a
%                              batch of 200 would otherwise leak 200.
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Files       (1,:) string   As written.
%          Method      (1,:) string   "print" | "exportgraphics", per file.
%          Width       (1,N) double   The page width applied, per
%                                      figure, in Units - one number per
%                                      figure since Scale and MapWidth
%                                      size each figure's page by its
%                                      own map.
%          Scale       (1,N) double   The denominator N of the scale
%                                      achieved, per figure; NaN where
%                                      neither Scale nor MapWidth was
%                                      given.
%          Height      (1,:) double   Per file; differs when taken from
%                                     each figure's aspect ratio.
%          Units       (1,1) string
%          Resolution  (1,1) double
%          Cropped     (1,1) logical
%          Parallel    (1,1) logical  Whether the batch actually ran on
%                                     workers, which is not the same as
%                                     what was asked for.
%          NumWritten  (1,1) double
%
%   ACCURACY
%     One claim, on the file the operating system wrote and not on the
%     figure: a PDF asked for at W centimetres has a MediaBox width of
%     W +/- 0.05 cm, and a PNG at R dpi has round(W/2.54*R) pixels to
%     within one pixel. Both are read back out of the produced file.
%
%   ERRORS
%     geo:export:BadFigures        - not figures and not builder handles
%     geo:export:InvalidFigure     - a figure handle that has been deleted
%     geo:export:SizeOverspecified - two of Width, Scale, MapWidth
%     geo:export:BadScale          - Scale is not 1:N
%     geo:export:ScaleNeedsOneMap  - Scale or MapWidth on a figure with
%                                    no map, or more than one
%     geo:export:CountMismatch     - numel(files) ~= numel(figs)
%     geo:export:HandlesCannotCross - UseParallel="always" with live handles
%     geo:export:NoParallel        - UseParallel="always" without the pool
%     geo:export:BuilderReturnedNothing - a builder gave back no figure
%     geo:export:WorkerFailed      - a builder failed on a worker
%     geo:export:CannotWrite       - the folder is missing, or both routes
%                                    failed to write the file
%
%   EXAMPLE
%     % One figure, exactly 17 cm wide for a two-column journal.
%     H = geo.export(fig, "figure3.pdf", Width = 17);
%
%     % A batch, built on workers. Note the handles, not the figures.
%     builders = { @() makeMap(2003), @() makeMap(2004) };
%     files    = ["y2003.png" "y2004.png"];
%     geo.export(builders, files, Width = 9, UseParallel = "auto");
%
%   LIMITATIONS
%     EXPORTING ONE FIGURE MOVES THE OTHERS, and nothing here can stop
%     it. MATLAB's write path resizes and repositions figures it was not
%     given: measured, exporting one figure took a second, untouched,
%     invisible figure from [583 398 560 337.446198] to
%     [583 646 576 398] - its OUTER rectangle. The figure handed to this
%     function IS restored, exactly and repeatably; the others are not,
%     because restoring objects the caller did not pass would be a worse
%     trespass than the one being reported. A caller holding several
%     figures should read their Position after an export rather than
%     assume it, or give Height explicitly so the page does not depend
%     on an aspect that may have moved. THE PARALLEL PATH EXPORTS THE
%     MAIN PROCESS'S DEFAULT FIGURE POSITION INTO EACH WORKER (D-044),
%     so a builder figure born on a worker inherits the same
%     proportion it would have had serially - serial and parallel
%     agree by construction.
%
%     A BUILDER MUST BE SELF-CONTAINED, and this is the sharp edge of
%     the parallel form. It runs on a worker, so it may not call a local
%     function of the calling script, capture a variable from the base
%     workspace, or read a file off the worker's path. Measured while
%     writing this: a builder calling a local function of the test
%     script failed with "Unrecognized function or variable", which
%     names the symbol and not the cause - hence
%     geo:export:WorkerFailed, which names the cause.
%
%     A vector PDF of a basemap embeds the whole surface as vector art
%     and can be very large; ContentType = "image" rasterises the page
%     at Resolution and is usually what a 2000 x 1000 grid wants.
%     Reading the produced PDF's page box assumes the MediaBox is plain
%     text in the file, which MATLAB's own writer produces; it is not
%     true of PDFs in general.
%
%   See also GEO.MAP, EXPORTGRAPHICS, PRINT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    figs
    files (1,:) string
    options.Width double {mustBeScalarOrEmpty, mustBePositive, mustBeFinite} = []
    % PV-181. THREE WAYS TO SIZE A PAGE, ONE AT A TIME. Width is the page;
    % Scale is 1:N and MapWidth is the map's own width on the page - GMT's
    % lower-case and upper-case projection arguments - and each of the
    % two resolves to a page width through the map's plotted fraction of
    % the figure. All three EMPTY (R5): nothing said means 17, and two
    % said means a refusal, never a quiet winner.
    options.Scale = []
    options.MapWidth double {mustBeScalarOrEmpty, mustBePositive, mustBeFinite} = []
    options.Height double {mustBePositive} = []
    options.Units (1,1) string {mustBeMember(options.Units, ["centimeters" "inches" "points"])} = "centimeters"
    options.Resolution (1,1) double {mustBePositive, mustBeFinite} = 300
    options.ContentType (1,1) string {mustBeMember(options.ContentType, ["auto" "vector" "image"])} = "auto"
    options.BackgroundColor double = []
    options.Crop (1,1) logical = false
    options.UseParallel (1,1) string {mustBeMember(options.UseParallel, ["never" "auto" "always"])} = "never"
    options.CloseAfter (1,1) logical = false
end

isBuilder = classifyInput(figs);
n = numel(figs);
if numel(files) ~= n
    error('geo:export:CountMismatch', ...
        ['%d file%s for %d figure%s. Every figure needs its own path; ' ...
         'there is no template expansion here.'], ...
        numel(files), plural(numel(files)), n, plural(n));
end

runParallel = decideParallel(options.UseParallel, isBuilder, n);

if runParallel
    [routes, heights, widths, scales] = exportOnWorkers(figs, files, options);
else
    routes = strings(1, n);
    heights = zeros(1, n);
    widths = zeros(1, n);
    scales = nan(1, n);
    for k = 1:n
        [figH, owned] = resolveFigure(figs, k, isBuilder);
        [routes(k), heights(k), widths(k), scales(k)] = writeOne(figH, files(k), options);
        if options.CloseAfter || owned
            close(figH);
        end
    end
end

H = struct('Files', files, 'Method', routes, 'Width', widths, 'Scale', scales, ...
    'Height', heights, 'Units', options.Units, ...
    'Resolution', options.Resolution, 'Cropped', options.Crop, ...
    'Parallel', runParallel, 'NumWritten', n);
end

% ======================================================================
% Input classification
% ======================================================================
function isBuilder = classifyInput(figs)
%CLASSIFYINPUT  Builders or figures, and nothing in between.
if iscell(figs)
    ok = ~isempty(figs) && all(cellfun(@(c) isa(c, 'function_handle'), figs(:)));
    if ~ok
        error('geo:export:BadFigures', ...
            ['A cell array must hold only function handles, each ' ...
             'returning one figure. Live figure handles are passed ' ...
             'directly, not in a cell.']);
    end
    isBuilder = true;
    return
end
isBuilder = false;
if isempty(figs) || ~all(isgraphics(figs(:)))
    if isa(figs, 'matlab.ui.Figure')
        error('geo:export:InvalidFigure', ...
            ['One of the figures has been deleted. A figure closed ' ...
             'before its export leaves a handle that still looks ' ...
             'like a figure and is not one.']);
    end
    error('geo:export:BadFigures', ...
        ['First argument must be figure handles or a cell array of ' ...
         'function handles that build them, and was %s.'], class(figs));
end
if ~all(arrayfun(@(h) isa(h, 'matlab.ui.Figure'), figs(:)))
    error('geo:export:BadFigures', ...
        'Graphics handles were given, but not all of them are figures.');
end
end

function [figH, owned] = resolveFigure(figs, k, isBuilder)
%RESOLVEFIGURE  The k-th figure, built if it does not exist yet.
owned = isBuilder;
if ~isBuilder
    figH = figs(k);
    return
end
figH = figs{k}();
if isempty(figH) || ~isgraphics(figH) || ~isa(figH, 'matlab.ui.Figure')
    error('geo:export:BuilderReturnedNothing', ...
        ['Builder %d returned %s instead of a figure. A builder must ' ...
         'CREATE its figure and RETURN it - one that draws into GCF ' ...
         'and returns nothing cannot be run on a worker.'], ...
        k, class(figH));
end
end

% ======================================================================
% The parallel decision, and the batch
% ======================================================================
function runParallel = decideParallel(want, isBuilder, n)
%DECIDEPARALLEL  Ask for it explicitly and you are told why it cannot.
% PROBED, NOT GUESSED FROM THE FILE SYSTEM. This line read
% exist('parfeval','file') > 0 && exist('gcp','file') > 0, and on CI -
% which has no Parallel Computing Toolbox - it PASSED, so the next line
% died with "Undefined function 'gcp'". A guard written to produce a
% helpful error produced an unhelpful one on the exact configuration it
% existed for (PV-123). EXIST answers a question about files, and MATLAB
% ships stubs for toolboxes it does not have.
havePool = geo.internal.hasParallelPool();
if want == "always"
    if ~isBuilder
        error('geo:export:HandlesCannotCross', ...
            ['UseParallel="always" needs a cell array of builder ' ...
             'function handles. Graphics handles cannot cross a worker ' ...
             'boundary - a figure lives in one MATLAB''s graphics ' ...
             'system and nowhere else - so each worker must build its ' ...
             'own: { @() makeFigure(a), @() makeFigure(b) }.']);
    end
    if ~havePool
        error('geo:export:NoParallel', ...
            ['UseParallel="always", but Parallel Computing Toolbox is ' ...
             'not available. geoMap needs base MATLAB only; the ' ...
             'parallel path is an option, never a requirement. Use ' ...
             '"auto", which falls back silently, or "never".']);
    end
end
runParallel = want ~= "never" && isBuilder && havePool && n > 1;
end

function [routes, heights, widths, scales] = exportOnWorkers(figs, files, options)
%EXPORTONWORKERS  One future per figure, each a serial GEO.EXPORT.
%   The worker re-enters this same function with UseParallel="never", so
%   the parallel path and the serial path cannot drift apart.
n = numel(figs);
nv = namedargs2cell(options);
pool = gcp();
% D-044 / PV-163: THE MAIN PROCESS'S FIGURE CONTEXT TRAVELS INTO THE
% WORKERS. A worker's own DefaultFigurePosition is the headless one,
% so a builder figure born there had a different proportion than the
% same builder run serially - Height differed by 0.145% on the
% machine that found it, deterministically, and CI could never see it
% (headless equals headless there). Exporting the CONTEXT rather than
% a precomputed Height keeps builders that set their own Position
% honest too.
dp = get(groot, 'DefaultFigurePosition');
futures(1, n) = parallel.FevalFuture();
for k = 1:n
    futures(k) = parfeval(pool, @workerExport, 1, dp, figs(k), ...
        files(k), nv{:}, 'UseParallel', "never", 'CloseAfter', true);
end
routes = strings(1, n);
heights = zeros(1, n);
widths = zeros(1, n);
scales = nan(1, n);
for k = 1:n
    try
        [idx, out] = fetchNext(futures);
    catch err
        cancel(futures);
        error('geo:export:WorkerFailed', ...
            ['A builder failed on a worker: %s\n\nThe usual cause is ' ...
             'that the builder reaches something the worker cannot: a ' ...
             'local function of the calling script, a variable captured ' ...
             'from the base workspace, or a file off the worker''s path. ' ...
             'A builder must be self-contained.'], err.message);
    end
    routes(idx) = out.Method;
    heights(idx) = out.Height;
    widths(idx) = out.Width;
    scales(idx) = out.Scale;
end
end

% ======================================================================
% Writing one file
% ======================================================================
function [method, height, width, denom] = writeOne(figH, file, options)
%WRITEONE  Size the page, write it, put the figure back as it was.
folder = fileparts(file);
if strlength(folder) > 0 && ~isfolder(folder)
    error('geo:export:CannotWrite', ...
        'Folder "%s" does not exist, so "%s" cannot be written.', ...
        folder, file);
end

saved = saveState(figH);
restorer = onCleanup(@() restoreState(figH, saved));   %#ok<NASGU>

% The page machinery moved to GEO.INTERNAL.FIGUREPAGE (D-036) so
% GEO.ANIMATE sizes its frames through the SAME authority. The height
% comes BACK because the report carries it - and dropping the return
% errored five export tests across four suites on run 32754845482,
% which is what an extraction that changes a signature costs.
% PV-181: the page width this figure gets, from whichever of Width, Scale
% or MapWidth was said - resolved HERE, per figure, because a scale is a
% property of this figure's map and not of the batch.
[width, denom] = resolvePageWidth(figH, options);
options.Width = width;
height = geo.internal.figurePage(figH, options);

try
    method = geo.internal.writeFigureFile(figH, file, ...
        ContentType = options.ContentType, ...
        Resolution = options.Resolution, Crop = options.Crop);
catch err
    if err.identifier == "geo:writeFigureFile:CannotWrite"
        error('geo:export:CannotWrite', '%s', err.message);
    end
    rethrow(err);
end
end

% ======================================================================
% Page geometry and figure state
% ======================================================================
function [width, denom] = resolvePageWidth(figH, options)
%RESOLVEPAGEWIDTH  Width, Scale or MapWidth into ONE page width (PV-181).
%   A map at a stated scale is a property of the PRINT: on the page, the
%   map's plotted extent in metres must span its extent divided by N.
%   That fixes the map's width on the page, and the map's plotted
%   fraction of the figure fixes the page's. Nothing on screen moves,
%   which is why this survives the layout's resizes: the fraction is
%   read at export, from the figure as it is then. GMT reads the SAME
%   pair from the case of one letter - -Jm1:10000000 is a scale, -JM12c
%   a width - and this is that pair with names.
names = ["Width" "Scale" "MapWidth"];
given = [~isempty(options.Width), ~isempty(options.Scale), ...
         ~isempty(options.MapWidth)];
if nnz(given) > 1
    error('geo:export:SizeOverspecified', ...
        ['Width, Scale and MapWidth each fix the page; give one. ' ...
         'Given: %s.'], strjoin(names(given), ', '));
end
denom = NaN;
if isempty(options.Scale) && isempty(options.MapWidth)
    width = 17;
    if ~isempty(options.Width), width = options.Width(1); end
    return
end
% The map: the one axes in this figure carrying a basemap.
axList = findall(figH, 'Type', 'axes');
isMap = false(size(axList));
for k = 1:numel(axList)
    isMap(k) = ~isempty(geo.internal.layout("data", axList(k), "basemap"));
end
if nnz(isMap) ~= 1
    error('geo:export:ScaleNeedsOneMap', ...
        ['Scale and MapWidth size ONE map on the page; this figure has ' ...
         '%d. A panel at one scale is geo.panel''s business (PV-195).'], ...
        nnz(isMap));
end
ax = axList(isMap);
base = geo.internal.layout("data", ax, "basemap");
pb = geo.internal.plottedBox(ax);
onScreen = getpixelposition(figH);
figPt = onScreen(3) * 72 / get(groot, 'ScreenPixelsPerInch');
fraction = pb(3) / figPt;                    % the map's share of the page
cmPerUnit = struct('centimeters', 1, 'inches', 1 / 2.54, 'points', 72 / 2.54);
toUnits = cmPerUnit.(char(options.Units));
if ~isempty(options.MapWidth)
    mapWidth = options.MapWidth(1);
else
    denom = scaleDenominator(options.Scale);
    % Projected units are radians on the unit sphere; metres are
    % x * Radius * 1000 with Radius in km, and 100 cm to the metre.
    metres = diff(xlim(ax)) * base.Crs.Radius * 1000;
    mapWidth = metres * 100 / denom * toUnits;
end
width = mapWidth / fraction;
if ~isempty(options.MapWidth)
    metres = diff(xlim(ax)) * base.Crs.Radius * 1000;
    denom = metres * 100 * toUnits / mapWidth;    % the scale achieved
end
end

function n = scaleDenominator(s)
%SCALEDENOMINATOR  1:N as a number N or a string "1:N".
if isnumeric(s)
    n = double(s(1));
else
    m = regexp(strtrim(string(s)), '^1\s*:\s*([0-9]+(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?)$', ...
        'tokens', 'once');
    if isempty(m)
        error('geo:export:BadScale', ...
            'Scale is 1:N, as a number N or the string "1:N"; got "%s".', ...
            string(s));
    end
    n = str2double(m{1});
end
if ~isfinite(n) || n <= 0
    error('geo:export:BadScale', 'Scale is 1:N with N a positive number.');
end
end

function s = saveState(figH)
%SAVESTATE  Everything APPLYPAGE touches, PLUS the on-screen rectangle.
%   POSITION IS SAVED BECAUSE MATLAB MOVES IT, not because this
%   function does. Both write routes do it: measured, a figure at
%   [583 398 560 337.4462] came back at [583 646 576 398] from a bare
%   EXPORTGRAPHICS and at [583 337 576 398.4462] from a bare PRINT -
%   the OUTER rectangle, borders and title bar included, with no geoMap
%   code in the picture either time.
%
%   That broke two promises at once. The figure was left resized and
%   moved, so this function's documented "the figure is restored" was
%   false; and with PaperPositionMode = 'auto' the paper rectangle is
%   DERIVED from the figure, so PaperPosition read back different even
%   though nothing here had written it. Restoring Position is exact and
%   stable across repeated cycles - checked twice round, byte for byte.
s = struct('PaperUnits', figH.PaperUnits, ...
    'PaperPosition', figH.PaperPosition, ...
    'PaperSize', figH.PaperSize, ...
    'PaperPositionMode', figH.PaperPositionMode, ...
    'Units', figH.Units, 'Position', figH.Position, ...
    'Color', figH.Color);
end

function restoreState(figH, s)
%RESTORESTATE  Under ONCLEANUP, so a failed write restores too.
if ~isgraphics(figH)
    return
end
% UNITS BEFORE POSITION. Position is expressed IN Units, so putting the
% rectangle back before the unit it is measured in would place the
% figure by reading centimetres as pixels.
figH.Units = s.Units;
figH.Position = s.Position;
figH.PaperUnits = s.PaperUnits;
figH.PaperPosition = s.PaperPosition;
figH.PaperSize = s.PaperSize;
figH.PaperPositionMode = s.PaperPositionMode;
figH.Color = s.Color;
end

function s = plural(n)
if n == 1, s = ""; else, s = "s"; end
end

% ======================================================================
function out = workerExport(dp, fig, file, varargin)
%WORKEREXPORT  A serial GEO.EXPORT inside the main process's context.
%   The default figure position is set BEFORE the builder runs and
%   restored by cleanup on every exit path, so the worker figure
%   inherits the same proportion the serial path would have given it
%   (D-044) and nothing leaks into the worker's later tasks.
old = get(groot, 'DefaultFigurePosition');
restore = onCleanup(@() set(groot, 'DefaultFigurePosition', old));
set(groot, 'DefaultFigurePosition', dp);
out = geo.export(fig, file, varargin{:});
end
