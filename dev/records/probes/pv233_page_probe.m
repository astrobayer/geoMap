function R = pv233_page_probe(outDir)
%PV233_PAGE_PROBE  What stops geoMap drawing on a dark page.
%
%   SYNTAX
%     R = PV233_PAGE_PROBE()
%     R = PV233_PAGE_PROBE(OUTDIR)
%
%   DESCRIPTION
%     PV-233 wants one statement of page and ink colour that every
%     element reads. Before designing it, three things have to be
%     measured rather than assumed.
%
%     C1-C3 ask WHETHER A PAGE COLOUR SURVIVES AT ALL. MATLAB's
%     InvertHardcopy defaults to 'on', which forces a white background
%     when a figure is printed; the word appears NOWHERE in +geo or in
%     the suite, while GEO.EXPORT documents a BackgroundColor option
%     that writes figH.Color. If the invert wins, that option does
%     nothing to the file it was asked about, and the row's first job is
%     not a colour authority at all.
%
%     C4-C5 ask WHAT THE INK DOES on a dark page: which marks disappear,
%     and which of them have no option to rescue them. The answer is the
%     list of elements the authority has to reach.
%
%     C6-C7 ask what GEO.ANIMATE's frames actually take. The row says
%     every frame takes the default colour of the invisible figure and
%     that the only route in is a FrameFcn setting ax.Parent.Color,
%     untested - so this tests it.
%
%   INPUTS
%     outDir  (1,1) string  Where rasters are written. Default: tempdir.
%
%   OUTPUTS
%     R  (1,1) struct  One field per case.
%
%   ACCURACY
%     Not applicable: every number is a measurement of this
%     installation, reported to be read, with no claim asserted.
%
%   ERRORS
%     None raised. Every case catches and reports.
%
%   EXAMPLE
%     R = pv233_page_probe(tempdir);
%
%   LIMITATIONS
%     One MATLAB, one renderer. Pixel counts are at 72 dpi, enough to
%     see whether a mark is there and not enough to judge an edge.
%
%   See also GEO.EXPORT, GEO.ANIMATE, GEO.INTERNAL.FIGUREPAGE,
%   GEO.INTERNAL.TEXTSTYLE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Oct-2026 | Claude Opus 5 (Anthropic)

arguments
    outDir (1,1) string = string(tempdir)
end

if ~isfolder(outDir)
    mkdir(outDir);
end
R = struct();

fprintf('\n================ PV-233 PROBE ================\n');
fprintf('MATLAB %s\n', version);
fprintf('groot default InvertHardcopy: %s\n', ...
    string(get(groot, 'DefaultFigureInvertHardcopy')));

R.C1 = runCase('C1 does figure Color survive print', @() c1_invert(outDir));
R.C2 = runCase('C2 geo.export BackgroundColor to a file', @() c2_export(outDir));
R.C3 = runCase('C3 print -RGBImage against the same question', @c3_rgbimage);
R.C4 = runCase('C4 what disappears on a dark page', @() c4_ink(outDir));
R.C5 = runCase('C5 which marks have no colour option', @c5_options);
R.C6 = runCase('C6 what colour animate frames take', @() c6_animate(outDir));
R.C7 = runCase('C7 page colour changed between frames', @c7_perFrame);

fprintf('\n================ END ================\n');
end

% ======================================================================
function s = runCase(name, fn)
%RUNCASE  One case, with the WARNING it raised as part of the result.
%   The warning matters here as much as the value: the gate's inventory
%   allows exactly one identifier in a clean run, so a page colour that
%   makes `print` warn is a finding about the row and not a detail.
fprintf('\n--- %s ---\n', name);
lastwarn('');
try
    s = fn();
    s.Status = "ok";
catch err
    s = struct('Status', "error", 'Identifier', string(err.identifier), ...
        'Message', string(err.message));
    fprintf('  ERROR %s\n  %s\n', err.identifier, err.message);
end
[~, wid] = lastwarn;
s.Warning = string(wid);
if ~isempty(wid)
    fprintf('  (case raised warning [%s])\n', wid);
end
close all force
end

function s = c1_invert(outDir)
%C1_INVERT  A black figure, printed to a file, both ways.
s = struct();
for mode = ["on" "off"]
    fig = figure('Visible', 'off', 'Color', [0 0 0], ...
        'InvertHardcopy', char(mode), 'Units', 'points', ...
        'Position', [100 100 200 150]);
    axes(fig, 'Units', 'normalized', 'Position', [0.2 0.2 0.6 0.6], ...
        'Color', [0 0 0]);
    f = fullfile(outDir, sprintf('c1_invert_%s.png', mode));
    lastwarn('');
    print(fig, '-dpng', '-r72', f);
    [~, id] = lastwarn;
    s.("Warning_" + mode) = string(id);
    if ~isempty(id)
        fprintf('  print WARNED [%s]\n', id);
    end
    A = imread(f);
    corner = squeeze(A(3, 3, :)).';
    s.("Corner_" + mode) = double(corner);
    fprintf('  InvertHardcopy %-3s -> corner pixel %s\n', mode, ...
        mat2str(double(corner)));
    close(fig);
end
s.InvertWins = ~isequal(s.Corner_on, [0 0 0]);
fprintf('  the invert overrides the page: %d\n', s.InvertWins);
end

function s = c2_export(outDir)
%C2_EXPORT  The documented option, on the file it is documented about.
G = grid4();
f = fullfile(outDir, 'c2_dark.png');
host = figure('Visible', 'off', 'Units', 'points', ...
    'Position', [100 100 420 300]);
ax = axes(host);
H = geo.map(G, geo.crs("equirectangular"), Parent = ax, Export = f, ...
    ExportOptions = struct('Width', 8, 'BackgroundColor', [0 0 0]));
A = imread(f);
corner = double(squeeze(A(3, 3, :)).');
s = struct('Corner', corner, 'FigureColor', host.Color, ...
    'InvertHardcopy', string(host.InvertHardcopy), ...
    'PageReachedTheFile', all(corner < 20));
fprintf('  figure Color %s, InvertHardcopy %s\n', ...
    mat2str(s.FigureColor), s.InvertHardcopy);
fprintf('  corner pixel of the WRITTEN FILE %s -> page reached it: %d\n', ...
    mat2str(corner), s.PageReachedTheFile);
close(host);
end

function s = c3_rgbimage()
%C3_RGBIMAGE  The instrument the suite uses, asked the same question.
s = struct();
for mode = ["on" "off"]
    fig = figure('Visible', 'off', 'Color', [0 0 0], ...
        'InvertHardcopy', char(mode));
    lastwarn('');
    RGB = print(fig, '-RGBImage', '-r72');
    [~, wid] = lastwarn;
    corner = double(squeeze(RGB(3, 3, :)).');
    s.("Corner_" + mode) = corner;
    s.("Warning_" + mode) = string(wid);
    fprintf('  InvertHardcopy %-3s -> -RGBImage corner %s\n', mode, ...
        mat2str(corner));
    close(fig);
end
end

function s = c4_ink(outDir)
%C4_INK  A full map on a dark page: what is still legible?
G = grid4();
fig = figure('Visible', 'off', 'Units', 'points', ...
    'Position', [100 100 420 300], 'Color', [0 0 0], ...
    'InvertHardcopy', 'off');
ax = axes(fig);
crs = geo.crs("equirectangular");
geo.basemap(G, crs, Parent = ax);
geo.graticule(ax, crs);
geo.frame(ax, crs);
geo.colorbar(ax);
geo.scalebar(ax, crs);
geo.northarrow(ax);
geo.title(ax, "Greenland mass change");
RGB = print(fig, '-RGBImage', '-r72');
% Black ink on a black page: count the pixels that are almost exactly
% the page colour where a mark was asked for.
dark = all(RGB < 20, 3);
s = struct('Size', size(RGB), 'NearBlackPixels', nnz(dark), ...
    'NearBlackShare', nnz(dark) / numel(dark) * 3);
imwrite(RGB, fullfile(outDir, 'c4_dark_page.png'));
fprintf('  %d of %d pixels are within 20/255 of black (%.1f%%)\n', ...
    s.NearBlackPixels, size(RGB, 1) * size(RGB, 2), ...
    100 * s.NearBlackShare);
% The same figure on a white page, for the difference.
fig2 = figure('Visible', 'off', 'Units', 'points', ...
    'Position', [100 100 420 300], 'Color', [1 1 1]);
ax2 = axes(fig2);
geo.basemap(G, crs, Parent = ax2);
geo.graticule(ax2, crs);
geo.frame(ax2, crs);
geo.colorbar(ax2);
geo.scalebar(ax2, crs);
geo.northarrow(ax2);
geo.title(ax2, "Greenland mass change");
RGB2 = print(fig2, '-RGBImage', '-r72');
dark2 = all(RGB2 < 20, 3);
s.NearBlackOnWhitePage = nnz(dark2);
imwrite(RGB2, fullfile(outDir, 'c4_white_page.png'));
fprintf('  on a WHITE page %d pixels are near-black: that is the ink\n', ...
    s.NearBlackOnWhitePage);
fprintf('  so about %d ink pixels are now page-coloured\n', ...
    s.NearBlackOnWhitePage);
close(fig);
close(fig2);
end

function s = c5_options()
%C5_OPTIONS  Which furniture can be recoloured at all today?
names = ["title" "graticule" "frame" "colorbar" "scalebar" ...
         "northarrow" "inset" "timeCursor" "timeBands"];
s = struct();
rows = strings(0, 3);
for n = names
    f = which("geo." + n);
    txt = string(fileread(f));
    hasColour = contains(txt, "options.Color ") || ...
        contains(txt, "options.Colors ") || ...
        contains(txt, "options.TextColor ");
    literals = numel(regexp(txt, "'Color', \[0 0 0\]", 'match'));
    rows(end + 1, :) = [n, string(double(hasColour)), string(literals)]; %#ok<AGROW>
    fprintf('  %-12s colour option %d   black literals %d\n', ...
        n, hasColour, literals);
end
s.Rows = rows;
end

function s = c6_animate(outDir)
%C6_ANIMATE  What colour does a frame of geo.animate come out?
G = grid4();
stack = [G G G];
f = fullfile(outDir, 'c6_frames.gif');
geo.animate(stack, f, Width = 6, FrameRate = 4);
A = imread(f, 'Frames', 'all');
first = A(:, :, :, 1);
if size(first, 3) == 1
    [~, map] = imread(f);
    first = ind2rgb(first, map);
    first = uint8(255 * first);
end
corner = double(squeeze(first(3, 3, :)).');
s = struct('Corner', corner, 'Frames', size(A, 4));
fprintf('  %d frames, first frame corner pixel %s\n', s.Frames, ...
    mat2str(corner));
% And with the only route the row says a caller has.
f2 = fullfile(outDir, 'c6_frames_dark.gif');
geo.animate(stack, f2, Width = 6, FrameRate = 4, ...
    FrameFcn = @darken);
B = imread(f2, 'Frames', 'all');
firstB = B(:, :, :, 1);
if size(firstB, 3) == 1
    [~, map2] = imread(f2);
    firstB = uint8(255 * ind2rgb(firstB, map2));
end
cornerB = double(squeeze(firstB(3, 3, :)).');
s.CornerWithFrameFcn = cornerB;
% WITHIN PALETTE ERROR, not equal: a GIF is indexed colour, and
% the first run read [6 10 3] for a page set to black -
% quantisation, not a failure to reach the page.
s.FrameFcnReachedThePage = all(cornerB < 20);
fprintf('  with a FrameFcn setting the page black: %s -> reached: %d\n', ...
    mat2str(cornerB), s.FrameFcnReachedThePage);
end

function darken(ax, ~, ~)
%DARKEN  The route the row says is a caller's only one.
fig = ancestor(ax, 'figure');
fig.Color = [0 0 0];
ax.Color = [0 0 0];
end

function s = c7_perFrame()
%C7_PERFRAME  Can the page change between prints of one figure?
fig = figure('Visible', 'off', 'InvertHardcopy', 'off');
axes(fig);
got = nan(3, 3);
want = [0 0 0; 1 1 1; 0.2 0.2 0.3];
for k = 1:3
    fig.Color = want(k, :);
    RGB = print(fig, '-RGBImage', '-r72');
    got(k, :) = double(squeeze(RGB(3, 3, :)).');
end
s = struct('Wanted', want, 'Got', got, ...
    'Followed', isequal(round(got), round(255 * want)));
fprintf('  wanted %s\n  got    %s\n  followed: %d\n', ...
    mat2str(255 * want), mat2str(got), s.Followed);
close(fig);
end

% ======================================================================
function G = grid4()
%GRID4  A small field, four degrees, with a bump in it.
lon = -75:4:-5;
lat = 58:4:86;
[LON, LAT] = meshgrid(lon, lat);
Z = -12 * exp(-((LON + 42).^2 / 180 + (LAT - 72).^2 / 60));
G = geo.grid(lon, lat, Z, Units = "cm");
end
