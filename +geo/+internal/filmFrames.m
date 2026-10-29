function H = filmFrames(plan, file, options)
%GEO.INTERNAL.FILMFRAMES  Draw, render and encode a planned film.
%
%   SYNTAX
%     H = GEO.INTERNAL.FILMFRAMES(PLAN, FILE, OPTIONS)
%
%   DESCRIPTION
%     The loop GEO.ANIMATE is: one frame drawn, rendered from the page
%     and written to the container, T times, with the three things that
%     have to hold across frames checked as they go - one colour scale,
%     one pixel size, one container.
%
%     ONE LOOP, TWO FRAMES. A frame is either one map on a page of this
%     function's making, or a whole GEO.PANEL on a page of its own
%     (PV-234). Everything around the frame - the container, the
%     checks, the report - is the same either way, and lives here once;
%     what differs is thirty lines of building, in two locals. The
%     alternative, a second film function beside this one, is how the
%     frame-size check and the colour-scale check would come to differ
%     between the two modes without anyone deciding that they should.
%
%     FRAMES COME FROM THE PAGE, NOT FROM THE SCREEN (D-036). Every
%     frame is PRINT -RGBImage at the page geometry
%     GEO.INTERNAL.FIGUREPAGE applied, so the pixel size follows the
%     page and the resolution BY CONSTRUCTION. getframe was measured by
%     shAnalysis to capture a transient layout 2 times in 20 even after
%     the figure settled; this route does not ask the screen at all.
%
%     AND THE TWO MODES REACH THAT PAGE FROM OPPOSITE ENDS. A single-map
%     frame is given a page and the figure is SIZED TO IT before the map
%     is drawn, because the layout is computed against the on-screen
%     rectangle and the two have to be the same rectangle (PV-212). A
%     panel has already decided its own page, in points, from its rows,
%     columns and TileSize and read back what the window actually holds
%     (PV-195) - so there the page is MEASURED off the built figure and
%     only the paper is set to match it. Resizing a built panel would
%     move every tile the layout had already measured. Verified on the
%     bridge: a [2 2] panel of 460.8 x 259.2 pt tiles prints 1920 x 1080
%     pixels at Resolution = 150, exactly page/72 x r, and a second
%     build of the same spec is byte-identical - 0 of 4000500 pixels
%     differ.
%
%     THE CONTAINER OPENS AFTER FRAME 1, because only a rendered frame
%     knows its pixel size - and for MP4 that size is a CONTRACT: H.264
%     requires even dimensions, and VideoWriter otherwise pads the frame
%     with a warning, so the written file no longer equals the ask
%     (O18). Measured on the bridge, run of 24-Aug: 79x54 frames,
%     mp4FramePadded. An odd dimension is REFUSED with the measurement
%     and the remedy, never silently reshaped.
%
%   INPUTS
%     plan     (1,1) struct  GEO.INTERNAL.FILMPLAN's answer. Every
%                            refusal it can raise has already been
%                            raised, and no figure existed while it was.
%     file     (1,1) string  Destination; the extension picks the
%                            container.
%     options  (1,1) struct  GEO.ANIMATE's resolved options.
%
%   OUTPUTS
%     H  (1,1) struct  GEO.ANIMATE's report; see that function's
%                      OUTPUTS. CLim is read back off the axes rather
%                      than carried from the plan (PV-237).
%
%   ACCURACY
%     Nothing numerical. The claims are contractual and read back from
%     the written file by the suite (oracle O18): frame count, pixel
%     dimensions and, where the container stores it, the frame rate.
%
%   ERRORS
%     geo:animate:ClimDisagrees   - a frame, or a tile, was drawn under
%                                   different colour limits from the
%                                   first. One video has one colour
%                                   scale, so a single reported CLim
%                                   would describe only the first frame
%     geo:animate:SizeDisagrees   - frame k rendered a different pixel
%                                   size from frame 1
%     geo:animate:UnknownFormat   - the extension is not .gif, .avi
%                                   or .mp4
%     geo:animate:OddDimensionForMp4 - odd pixel dimensions for H.264
%     geo:animate:FormatNotOnPlatform - .mp4 where VideoWriter's own
%                                   profile list says this installation
%                                   cannot write it (MEASURED, not
%                                   assumed from the OS name)
%
%   EXAMPLE
%     H = geo.internal.filmFrames(plan, "ewh.gif", options);
%
%   LIMITATIONS
%     Sequential by nature: a video's frames share one figure lifecycle
%     and one encoder, so there is no parallel form.
%
%     EVERY FRAME IS BUILT FROM NOTHING. A panel frame costs 1.917 s at
%     1920 x 1080 on the bridge - 1.633 s of it building, 0.283 s
%     printing - which is 41 minutes for the reference film's 1280
%     frames. Keeping one figure and changing only the field and the
%     cursor was measured at 0.310 s a frame, 6.2 times faster, and is
%     NOT done here: it needs a way to refresh a basemap's field in
%     place, which no element offers, and reaching into GEO.MAP's
%     surface handles from here is exactly the coupling F8 forbids. The
%     measurement is filed as PV-243 rather than acted on.
%
%   See also GEO.ANIMATE, GEO.INTERNAL.FILMPLAN, GEO.INTERNAL.FIGUREPAGE,
%   GEO.PANEL, GEO.MAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Oct-2026 | Claude Opus 5 (Anthropic)

arguments
    plan (1, 1) struct
    file (1, 1) string
    options (1, 1) struct
end

fmt = "";
writeFrame = [];
finish = [];
frameSize = [];
drawnLim = [];
for k = 1:plan.Frames
    % THE CLEANUP COMES OUT OF THE BUILDER, not from this scope: the
    % figure exists for a few statements inside it - a map drawn, a page
    % applied - and a refusal in any of them must take the figure with
    % it. Returned, the object lives as long as this variable does, so
    % the next iteration's assignment closes this frame (PV-149).
    if plan.IsPanel
        [fig, info, closer] = panelFrame(plan, k); %#ok<ASGLU>
    else
        [fig, info, closer] = mapFrame(plan, k, options); %#ok<ASGLU>
    end
    if ~isempty(options.FrameFcn)
        % THE FRAME'S AXES, which is one axes for a map and the panel's
        % own vector for a panel - a composition has no single axes to
        % hand over, and a hook given the first one would be drawing
        % into whichever tile the spec happened to list first.
        options.FrameFcn(info.Axes, k);
    end
    % PV-237. THE REPORTED LIMITS ARE READ OFF THE AXES, not carried from
    % the plan: the pooled range is only INSERTED where the caller did
    % not state limits themselves, so whenever they did, reporting the
    % plan's range described limits nothing was drawn under - measured
    % [-5.97727 1.98901] reported against [-6 2] drawn (R-070, C4). Read
    % HERE rather than at the end of the builder because FRAMEFCN runs in
    % between, and this is the state the frame is printed in.
    drawnLim = agreedLimits(info.MapAxes, drawnLim, k);
    RGB = print(fig, '-RGBImage', sprintf('-r%d', options.Resolution));
    if isempty(frameSize)
        frameSize = size(RGB, 1:2);
        [fmt, writeFrame, finish] = openContainer(file, options, ...
            frameSize, plan.IsPanel);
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

H = struct('File', file, 'Format', fmt, 'NumFrames', plan.Frames, ...
    'FrameSize', frameSize, 'FrameRate', options.FrameRate, ...
    'CLim', drawnLim, 'Width', plan.Width, ...
    'Resolution', options.Resolution);
end

% ======================================================================
function [fig, info, closer] = mapFrame(plan, k, options)
%MAPFRAME  One map on a page of this function's making.
%   PV-212. THE PAGE IS APPLIED FIRST AND THE FIGURE IS SIZED TO IT, so
%   the layout is computed at the geometry it will be rendered at. It
%   used to be applied after the map was drawn, and the map was
%   therefore laid out on the HOST's default figure - which is how the
%   same stack came out different on two machines. Measured on one frame
%   at host defaults 703 x 423 and 1394 x 840: 7793 of 134805 pixels
%   different before, 51 of 134332 after.
%
%   ORDERING ALONE IS NOT THE FIX, and was measured not to be: moving
%   the page call before the draw without sizing the figure changes
%   nothing, 7793 pixels either way to the pixel. GEO.INTERNAL.
%   FIGUREPAGE sets PaperPosition, and the layout is computed against
%   the ON-SCREEN rectangle; the two have to be the same rectangle.
fig = figure('Visible', 'off', 'Color', 'w');
closer = onCleanup(@() close(fig));
% PER FRAME, because the figure is per frame. The statement is the same
% every time, so the page a reader sees cannot drift between frame 1 and
% frame 1280 - and PV-233's row was here because this call used to hand
% figurePage an EMPTY background and no option could reach it.
geo.internal.pageStyle("declare", fig, options.Page, options.Ink);
geo.internal.figurePage(fig, struct('Width', plan.Width, ...
    'Height', plan.Height, 'Units', plan.Units, 'BackgroundColor', []));
sizeToPage(fig, plan.Units);
ax = axes('Parent', fig);
% Built in one expression - F13 forbids growth in +geo, pragma or not,
% and a two-element conditional cell needs none.
if strlength(plan.Labels(k)) > 0
    titleArg = {'Title', char(plan.Labels(k))};
else
    titleArg = {};
end
args = [{'Parent', ax, 'Basemap', plan.Basemap}, titleArg, plan.GeoArgs];
geo.map(plan.Grids{1, k}, plan.Crs, args{:});
info = struct('Axes', ax, 'MapAxes', ax);
end

% ======================================================================
function [fig, info, closer] = panelFrame(plan, k)
%PANELFRAME  A whole composition, once per frame (PV-234).
%   THE SPEC IS THE CALLER'S, with this frame's grids put into the tiles
%   that left their Data empty and this frame's epoch put into the
%   series tiles. Nothing else about the frame changes between frames,
%   which is what makes the film one figure repeated rather than a
%   sequence of different figures.
spec = plan.Spec;
for r = 1:plan.Rows
    spec(plan.TileOf(r)).Data = plan.Grids{r, k};
end
if ~isempty(plan.Epochs)
    % EVERY SERIES TILE, because one figure has one "now". A tile that
    % stated its own Cursor was refused in the plan rather than
    % overruled here (R5).
    for i = plan.Series
        spec(i).Options = [geo.internal.tileSpec("options", spec(i)), ...
            {'Cursor'}, {plan.Epochs(k)}];
    end
end
args = plan.PanelArgs;
if strlength(plan.Labels(k)) > 0
    args = [args, {'Title'}, {plan.Labels(k)}];
end
P = geo.panel(spec, args{:});
fig = P.Figure;
closer = onCleanup(@() close(fig));
% THE PAGE IS MEASURED, NOT IMPOSED. P.Page is what the window actually
% holds, read back by GEO.INTERNAL.PANELPAGE after it set it (PV-195),
% and the paper is set to exactly that in POINTS - so print's pixels are
% page/72 x Resolution and the built layout is not disturbed. Setting a
% page here instead, as the single-map frame does, would resize a figure
% whose tiles have already been measured and matched for height.
geo.internal.figurePage(fig, struct('Width', P.Page(1), ...
    'Height', P.Page(2), 'Units', "points", 'BackgroundColor', []));
info = struct('Axes', P.Axes, 'MapAxes', P.Axes(P.IsMap));
end

% ======================================================================
function drawnLim = agreedLimits(mapAxes, drawnLim, k)
%AGREEDLIMITS  One colour scale, across every frame AND every tile.
%   The row's central claim, and it is checked against the AXES rather
%   than asserted from the pooling: a tile whose own Basemap fixed its
%   limits would otherwise be drawn on its own scale under a shared bar,
%   which is the one failure a shared bar cannot show.
for i = 1:numel(mapAxes)
    lim = mapAxes(i).CLim;
    if isempty(drawnLim)
        drawnLim = lim;
    elseif ~isequal(lim, drawnLim)
        error('geo:animate:ClimDisagrees', ...
            ['Frame %d, map %d of %d, was drawn under colour limits ' ...
             '%s where the first was drawn under %s. One video has one ' ...
             'colour scale, so a single reported CLim would describe ' ...
             'only the first frame. Set CLim, or leave the per-frame ' ...
             'limits alone - a tile''s own Basemap.CLim overrides the ' ...
             'pooled scale, deliberately, and then nothing can share ' ...
             'one bar.'], k, i, numel(mapAxes), mat2str(lim), ...
            mat2str(drawnLim));
    end
end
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
function [fmt, writeFrame, finish] = openContainer(file, options, ...
        frameSize, isPanel)
%OPENCONTAINER  One place that knows which extension means what.
%   MP4 availability is MEASURED from VideoWriter's own profile list
%   rather than assumed from the OS name, so the refusal is about this
%   installation, not about a platform table that goes stale. It is
%   called AFTER the first frame renders, because MP4's even-dimension
%   requirement can only be judged against a measured size.
%
%   AND THE REMEDY IT NAMES HAS TO EXIST IN THIS MODE. A panel film
%   REFUSES Width, so telling its caller to nudge Width would send them
%   at an option that raises an error - and the odd dimension is likelier
%   there: the panel's page is what the WINDOW holds, which
%   GEO.INTERNAL.PANELPAGE accepts within half a device pixel, so a
%   [2 2] panel of 230.4 x 129.6 pt tiles at 150 dpi rendered 960 x 541
%   where the arithmetic says 960 x 540 (measured on the bridge).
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
                if isPanel
                    nudge = ['Nudge TileSize or Resolution until both ' ...
                        'dimensions are even - the panel page is what ' ...
                        'the window holds, so it can land half a ' ...
                        'device pixel off the tile arithmetic'];
                else
                    nudge = 'Nudge Width or Resolution';
                end
                error('geo:animate:OddDimensionForMp4', ...
                    ['The frames render at %d x %d and H.264 requires ' ...
                     'even dimensions - VideoWriter would pad the ' ...
                     'frame, so the written file would no longer ' ...
                     'equal the ask (O18). %s, or ask for .avi or ' ...
                     '.gif, which carry any size.'], ...
                    frameSize(1), frameSize(2), nudge);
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
