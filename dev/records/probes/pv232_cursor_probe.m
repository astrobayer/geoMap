function R = pv232_cursor_probe(outDir)
%PV232_CURSOR_PROBE  What a time axis can already say about WHEN.
%
%   SYNTAX
%     R = PV232_CURSOR_PROBE()
%     R = PV232_CURSOR_PROBE(OUTDIR)
%
%   DESCRIPTION
%     PV-232 wants three things GEO.SERIES has not got: a cursor at a
%     given epoch that can be MOVED without redrawing the series, year
%     bands behind the axes, and a styled bridge across a gap. Each of
%     the three rests on something unmeasured, and this probe measures
%     it before a line of the row is designed.
%
%     C1-C4 ask WHAT A TIME IS. GEO.TRACK's help says Time may be
%     "Datetime, duration or numeric"; GEO.SERIES and GEO.SPLITTRACKS
%     both do double(T.Time). Those cannot both be true. Which one the
%     code actually does decides whether year bands can be derived from
%     the data at all, or whether the convention has to be STATED.
%
%     C5-C6 ask WHAT DRAWS BEHIND WHAT. A band behind the axes is a
%     z-order claim, and a z-order claim is settled against the raster
%     (PV-215), not against another conversion.
%
%     C7 asks WHAT A MOVE COSTS, because PV-234 multiplies it by about
%     1280 frames, and because "movable without redrawing the series"
%     is a claim about a handle surviving, which a test can hold.
%
%     C8-C9 pre-validate the two pieces of arithmetic the row needs:
%     where a bridge's endpoints are, and where a year boundary falls
%     under each candidate convention.
%
%   INPUTS
%     outDir  (1,1) string  Where rasters are written. Default: tempdir.
%
%   OUTPUTS
%     R  (1,1) struct  One field per case.
%
%   ACCURACY
%     Not applicable: every number here is a measurement of this
%     installation, reported to be read, with no claim asserted.
%
%   ERRORS
%     None raised. Every case catches and reports.
%
%   EXAMPLE
%     R = pv232_cursor_probe(tempdir);
%
%   LIMITATIONS
%     One MATLAB, one screen. The z-order raster is 72 dpi, which is
%     enough to see which object is on top and not enough to judge an
%     edge.
%
%   See also GEO.SERIES, GEO.TIMESERIES, GEO.SPLITTRACKS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 27-Oct-2026 | Claude Opus 5 (Anthropic)

arguments
    outDir (1,1) string = string(tempdir)
end

if ~isfolder(outDir)
    mkdir(outDir);
end
R = struct();

fprintf('\n================ PV-232 PROBE ================\n');
fprintf('MATLAB %s   screen %s\n', version, mat2str(get(groot, 'ScreenSize')));

R.C0 = runCase('C0 numeric baseline', @c0_numeric);
R.C1 = runCase('C1 datetime through geo.series', @c1_datetime);
R.C2 = runCase('C2 duration through geo.series', @c2_duration);
R.C3 = runCase('C3 plot3 with datetime XData', @c3_plot3Datetime);
R.C4 = runCase('C4 patch with datetime XData', @c4_patchDatetime);
R.C5 = runCase('C5 xline behaviour', @c5_xline);
R.C6 = runCase('C6 z-order against the raster', @() c6_zorder(outDir));
R.C7 = runCase('C7 what a move costs', @c7_moveCost);
R.C8 = runCase('C8 bridge endpoints', @c8_bridge);
R.C9 = runCase('C9 year edges per convention', @c9_yearEdges);
R.C10 = runCase('C10 can a band stay out of the limits', @c10_limInclude);
R.C11 = runCase('C11 does a cursor move the limits', @c11_cursorLimits);
R.C12 = runCase('C12 holding the view against a cursor', @c12_holdTheView);

fprintf('\n================ END ================\n');
end

% ======================================================================
function s = runCase(name, fn)
%RUNCASE  One case, its exception caught and reported like a result.
fprintf('\n--- %s ---\n', name);
try
    s = fn();
    s.Status = "ok";
catch err
    s = struct('Status', "error", 'Identifier', string(err.identifier), ...
        'Message', string(err.message));
    fprintf('  ERROR %s\n  %s\n', err.identifier, err.message);
end
close all force
end

function T = numericTrack()
%NUMERICTRACK  Two and a half years of monthly samples, with a hole.
t = datenum(2016, 1:30, 15);
keep = ~(t > datenum(2017, 6, 30) & t < datenum(2018, 5, 1));
t = t(keep);
y = 3 * sin(2 * pi * (t - t(1)) / 365.25) - 0.004 * (t - t(1));
T = geo.track(linspace(-40, -30, numel(t)), linspace(70, 75, numel(t)), ...
    Time = t, Obs = y, Units = "cm");
end

function s = c0_numeric()
%C0_NUMERIC  The path that works today, as the baseline for everything.
T = numericTrack();
fig = figure('Visible', 'off');
ax = axes(fig);
H = geo.series(ax, T, Uncertainty = 0.5, Label = "Greenland");
s = struct('NumGaps', H.NumGaps, 'NumPoints', T.NumPoints, ...
    'LineNaNs', nnz(isnan(H.Line.YData)), 'NumBandPatches', numel(H.Band), ...
    'XLim', ax.XLim, 'Children', numel(ax.Children));
fprintf('  gaps %d   samples %d   NaNs in the line %d   band patches %d\n', ...
    s.NumGaps, s.NumPoints, s.LineNaNs, s.NumBandPatches);
fprintf('  XLim %s   children %d\n', mat2str(s.XLim, 8), s.Children);
end

function s = c1_datetime()
%C1_DATETIME  geo.track accepts a datetime. Does anything downstream?
t = datetime(2016, 1:24, 15);
y = double(1:24);
s = struct();
try
    T = geo.track(linspace(-40, -30, 24), linspace(70, 75, 24), ...
        Time = t, Obs = y);
    s.TrackBuilt = true;
    s.StoredClass = string(class(T.Time));
    fprintf('  geo.track BUILT, Time stored as %s\n', s.StoredClass);
catch err
    s.TrackBuilt = false;
    s.TrackError = string(err.identifier);
    fprintf('  geo.track REFUSED: %s\n', err.identifier);
    return
end
fig = figure('Visible', 'off');
ax = axes(fig);
try
    geo.series(ax, T);
    s.SeriesDrew = true;
    fprintf('  geo.series DREW it. XLim class %s\n', class(ax.XLim));
catch err
    s.SeriesDrew = false;
    s.SeriesError = string(err.identifier);
    s.SeriesMessage = string(err.message);
    fprintf('  geo.series FAILED: [%s] %s\n', err.identifier, err.message);
end
try
    geo.splitTracks(T);
    s.SplitWorked = true;
catch err
    s.SplitWorked = false;
    s.SplitError = string(err.identifier);
    fprintf('  geo.splitTracks FAILED: [%s] %s\n', err.identifier, err.message);
end
end

function s = c2_duration()
%C2_DURATION  The same question for a duration.
t = days(0:23);
y = double(1:24);
s = struct();
try
    T = geo.track(linspace(-40, -30, 24), linspace(70, 75, 24), ...
        Time = t, Obs = y);
    s.TrackBuilt = true;
    s.StoredClass = string(class(T.Time));
    fprintf('  geo.track BUILT, Time stored as %s\n', s.StoredClass);
catch err
    s.TrackBuilt = false;
    s.TrackError = string(err.identifier);
    fprintf('  geo.track REFUSED: %s\n', err.identifier);
    return
end
fig = figure('Visible', 'off');
ax = axes(fig);
try
    geo.series(ax, T);
    s.SeriesDrew = true;
    fprintf('  geo.series DREW it\n');
catch err
    s.SeriesDrew = false;
    s.SeriesError = string(err.identifier);
    fprintf('  geo.series FAILED: [%s] %s\n', err.identifier, err.message);
end
end

function s = c3_plot3Datetime()
%C3_PLOT3DATETIME  Can the element's own drawing call take a datetime?
fig = figure('Visible', 'off');
ax = axes(fig);
t = datetime(2016, 1:12, 1);
s = struct();
try
    plot3(ax, t, 1:12, zeros(1, 12));
    s.Plot3 = true;
    fprintf('  plot3 ACCEPTED datetime\n');
catch err
    s.Plot3 = false;
    s.Plot3Error = string(err.identifier);
    fprintf('  plot3 REFUSED datetime: [%s] %s\n', err.identifier, err.message);
end
try
    plot(ax, t, 1:12);
    s.Plot2 = true;
    fprintf('  plot (2-D) ACCEPTED datetime, ruler %s\n', class(ax.XAxis));
catch err
    s.Plot2 = false;
    fprintf('  plot (2-D) REFUSED datetime: %s\n', err.identifier);
end
end

function s = c4_patchDatetime()
%C4_PATCHDATETIME  And the band's call.
fig = figure('Visible', 'off');
ax = axes(fig);
t = datetime(2016, 1:12, 1);
s = struct();
try
    patch(ax, 'XData', [t fliplr(t)], 'YData', [1:12 12:-1:1], ...
        'FaceColor', [0.5 0.5 0.5]);
    s.Patch = true;
    fprintf('  patch ACCEPTED datetime\n');
catch err
    s.Patch = false;
    s.PatchError = string(err.identifier);
    fprintf('  patch REFUSED datetime: [%s] %s\n', err.identifier, err.message);
end
end

function s = c5_xline()
%C5_XLINE  Does a ConstantLine follow YLim, and where in z does it sit?
fig = figure('Visible', 'off');
ax = axes(fig);
plot3(ax, 1:10, (1:10).^2, zeros(1, 10));
s = struct();
h = xline(ax, 5.5);
s.Class = string(class(h));
s.HasLayer = any(strcmp(properties(h), 'Layer'));
if s.HasLayer
    s.Layer = string(h.Layer);
end
s.InChildren = any(ax.Children == h);
fprintf('  class %s   in ax.Children %d   has Layer %d\n', ...
    s.Class, s.InChildren, s.HasLayer);
if s.HasLayer
    fprintf('  Layer default "%s"\n', s.Layer);
end
before = ax.YLim;
ax.YLim = [-50 200];
s.YLimBefore = before;
h.Value = 7.25;
s.Moved = h.Value;
fprintf('  moved by Value to %g\n', s.Moved);
try
    RGB = print(fig, '-RGBImage', '-r72');
    s.Printed = size(RGB);
    fprintf('  printed %s\n', mat2str(s.Printed));
catch err
    s.PrintError = string(err.identifier);
    fprintf('  print FAILED: %s\n', err.identifier);
end
end

function s = c6_zorder(outDir)
%C6_ZORDER  A band at z = -1 must not cover the line at z = 0.
%   Settled against the RASTER: render with and without the band and
%   count the pixels that were line-coloured and stopped being so.
[fig, ax] = cleanAxes();
t = 1:100;
y = 50 + 30 * sin(t / 8);
ln = plot3(ax, t, y, zeros(size(t)), 'Color', [1 0 0], 'LineWidth', 2);
ax.XLim = [1 100];
ax.YLim = [0 100];
withoutBands = print(fig, '-RGBImage', '-r72');
% Drawn AFTER the line, so painter order cannot be what saves it.
for k = 1:10
    if mod(k, 2) == 0, continue, end
    x0 = (k - 1) * 10 + 1;
    patch(ax, 'XData', [x0 x0+10 x0+10 x0], 'YData', [0 0 100 100], ...
        'ZData', -1 * ones(1, 4), 'FaceColor', [0.85 0.85 0.85], ...
        'EdgeColor', 'none');
end
withBands = print(fig, '-RGBImage', '-r72');
redBefore = isRed(withoutBands);
redAfter = isRed(withBands);
s = struct('RedPixelsBefore', nnz(redBefore), ...
    'RedPixelsAfter', nnz(redAfter), ...
    'RedPixelsLost', nnz(redBefore & ~redAfter), ...
    'BandPixelsGained', nnz(isGrey(withBands)) - nnz(isGrey(withoutBands)), ...
    'LineHandleValid', isvalid(ln), 'AxesLayer', string(ax.Layer));
fprintf('  red line pixels   before %d   after %d   LOST %d\n', ...
    s.RedPixelsBefore, s.RedPixelsAfter, s.RedPixelsLost);
fprintf('  band pixels gained %d\n', s.BandPixelsGained);
imwrite(withBands, fullfile(outDir, 'c6_withBands.png'));
imwrite(withoutBands, fullfile(outDir, 'c6_withoutBands.png'));
end

function s = c7_moveCost()
%C7_MOVECOST  Delete-and-redraw a cursor, against redrawing the series.
T = numericTrack();
[fig, ax] = cleanAxes();
H = geo.series(ax, T, Uncertainty = 0.4);
lineHandle = H.Line;
y0 = H.Line.YData;
ax.XLim = [min(T.Time) max(T.Time)];
drawnow
n = 15;
epochs = min(T.Time) + ((1:n) / (n + 1)) * (max(T.Time) - min(T.Time));
% MECHANISM A: delete the cursor's objects and draw them again.
deleteMs = nan(1, n);
objs = gobjects(1, 0);
for k = 1:n
    tic
    delete(objs(isvalid(objs)));
    objs = drawCursor(ax, epochs(k));
    drawnow
    deleteMs(k) = toc * 1000;
end
delete(objs(isvalid(objs)));
% MECHANISM B: one ConstantLine, moved by its Value, label and all.
cl = xline(ax, epochs(1), '-', labelFor(epochs(1)));
drawnow
valueMs = nan(1, n);
for k = 1:n
    tic
    cl.Value = epochs(k);
    cl.Label = labelFor(epochs(k));
    drawnow
    valueMs(k) = toc * 1000;
end
% THE CLAIM THE ROW MAKES, read before anything is cleared: 30 cursor
% moves later, is the series still the same object with the same data?
s = struct('DeleteMedianMs', median(deleteMs), ...
    'ValueMedianMs', median(valueMs), 'ValueMaxMs', max(valueMs), ...
    'LineHandleStillValid', isvalid(lineHandle), ...
    'LineDataUnchanged', isequaln(lineHandle.YData, y0), ...
    ...  % ISEQUALN, not ISEQUAL: the broken line carries a NaN at the
    ...  % gap, and isequal(NaN, NaN) is false. Measured here first, as
    ...  % 'data unchanged 0' on a mechanism that had changed nothing.
    'LabelTravelled', string(cl.Label) == labelFor(epochs(n)), ...
    'CursorChildren', nnz(arrayfun(@(h) isa(h, ...
        'matlab.graphics.chart.decoration.ConstantLine'), ax.Children)));
fprintf('  series line valid %d, data unchanged %d after 30 moves\n', ...
    s.LineHandleStillValid, s.LineDataUnchanged);
fprintf('  label travelled with Value %d, ConstantLines on the axes %d\n', ...
    s.LabelTravelled, s.CursorChildren);
% The baseline the ratio is against, and it clears the axes, so it is last.
redrawMs = nan(1, n);
for k = 1:n
    tic
    cla(ax);
    geo.series(ax, T, Uncertainty = 0.4);
    drawnow
    redrawMs(k) = toc * 1000;
end
s.SeriesRedrawMedianMs = median(redrawMs);
s.RatioOverDelete = median(redrawMs) / median(deleteMs);
s.RatioOverValue = median(redrawMs) / median(valueMs);
s.Frames1280Seconds = 1280 * median(valueMs) / 1000;
fprintf('  move by delete+redraw %.3f ms   by Value %.3f ms (max %.3f)\n', ...
    s.DeleteMedianMs, s.ValueMedianMs, s.ValueMaxMs);
fprintf('  series redraw %.3f ms   ratio %.1fx over delete, %.1fx over Value\n', ...
    s.SeriesRedrawMedianMs, s.RatioOverDelete, s.RatioOverValue);
fprintf('  1280 moves by Value would cost %.1f s\n', s.Frames1280Seconds);
end

function lab = labelFor(e)
%LABELFOR  The date beneath the cursor, from a datenum.
lab = string(datetime(e, 'ConvertFrom', 'datenum', 'Format', 'yyyy-MM'));
end

function objs = drawCursor(ax, e)
%DRAWCURSOR  The candidate mechanism: one line plus one label.
yl = ax.YLim;
ln = plot3(ax, [e e], yl, [0.5 0.5], 'Color', [0.2 0.2 0.2], ...
    'LineWidth', 1);
txt = text(ax, e, yl(1), 0.5, ...
    char(datetime(e, 'ConvertFrom', 'datenum', 'Format', 'yyyy-MM')), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
    'Clipping', 'off');
objs = [ln txt];
end

function s = c8_bridge()
%C8_BRIDGE  Where a connector's endpoints are, from the broken arrays.
T = numericTrack();
[fig, ax] = cleanAxes();
H = geo.series(ax, T);
t = H.Line.XData;
y = H.Line.YData;
holes = find(isnan(t));
pairs = nan(numel(holes), 4);
for k = 1:numel(holes)
    i = holes(k);
    pairs(k, :) = [t(i-1) y(i-1) t(i+1) y(i+1)];
end
% The same two samples, found independently in the UNBROKEN track.
raw = double(T.Time(:)).';
rawY = double(T.Obs(:)).';
step = diff(raw);
big = find(step > 5 * median(step));
indep = [raw(big).' rawY(big).' raw(big+1).' rawY(big+1).'];
s = struct('NumHoles', numel(holes), 'Pairs', pairs, ...
    'Independent', indep, ...
    'MaxEndpointError', max(abs(pairs(:) - indep(:)), [], 'omitnan'), ...
    'GapMonths', (pairs(:, 3) - pairs(:, 1)).' / 30.44);
fprintf('  holes %d   endpoint error vs an independent find: %g\n', ...
    s.NumHoles, s.MaxEndpointError);
fprintf('  gap spans %s months\n', mat2str(round(s.GapMonths, 2)));
end

function s = c9_yearEdges()
%C9_YEAREDGES  Where 1 January is, under each candidate convention.
yrs = 2016:2020;
ref = datetime(yrs, 1, 1);
s = struct();
dn = datenum(yrs, 1, 1);
back = datetime(dn, 'ConvertFrom', 'datenum');
s.DatenumWorstSeconds = max(abs(seconds(back - ref)));
refZ = datetime(yrs, 1, 1, 'TimeZone', 'UTC');
px = posixtime(refZ);
backZ = datetime(px, 'ConvertFrom', 'posixtime', 'TimeZone', 'UTC');
s.PosixWorstSeconds = max(abs(seconds(backZ - refZ)));
s.DecimalEdges = yrs;
% The inverse is where the ambiguity lives: a decimal year 2016.5 is a
% different instant in a leap year than in a common one.
len2016 = days(datetime(2017, 1, 1) - datetime(2016, 1, 1));
len2017 = days(datetime(2018, 1, 1) - datetime(2017, 1, 1));
s.YearLengthDays = [len2016 len2017];
s.MidYearDriftHours = 0.5 * (len2016 - len2017) * 24;
fprintf('  datenum round trip worst %g s\n', s.DatenumWorstSeconds);
fprintf('  posixtime round trip worst %g s\n', s.PosixWorstSeconds);
fprintf('  year lengths %s days; half a year differs by %g hours\n', ...
    mat2str(s.YearLengthDays), s.MidYearDriftHours);
fprintf('  decimal-year EDGES are integers, exact by construction\n');
end

function s = c12_holdTheView()
%C12_HOLDTHEVIEW  Three ways to stop a cursor redefining the x axis.
%   C11 measured the problem: a ConstantLine at 500 on a view of [1 10]
%   drags XLim to [0 500], and switching XLimInclude off afterwards does
%   not undo it. PV-234 sets a cursor once per frame, so a cursor that
%   rescales the axis would rescale it per frame.
s = struct();
% A: set XLimInclude off, then re-assert auto so the limits recompute.
[fig, ax] = cleanAxes();
plot3(ax, 1:10, 1:10, zeros(1, 10));
drawnow
auto = ax.XLim;
cl = xline(ax, 500);
cl.XLimInclude = 'off';
ax.XLimMode = 'auto';
drawnow
s.A_ReassertAuto = ax.XLim;
s.A_Held = isequal(auto, ax.XLim);
fprintf('  A reassert auto:  %s -> %s   held %d\n', ...
    mat2str(auto), mat2str(ax.XLim), s.A_Held);
% B: set XLimInclude off BEFORE the first drawnow of the new object.
[fig2, ax2] = cleanAxes();
plot3(ax2, 1:10, 1:10, zeros(1, 10));
drawnow
auto2 = ax2.XLim;
cl2 = xline(ax2, 500);
cl2.XLimInclude = 'off';
drawnow
s.B_BeforeDrawnow = ax2.XLim;
s.B_Held = isequal(auto2, ax2.XLim);
fprintf('  B include off at once: %s -> %s   held %d\n', ...
    mat2str(auto2), mat2str(ax2.XLim), s.B_Held);
% C: a cursor INSIDE the view, which is the normal case.
[fig3, ax3] = cleanAxes();
plot3(ax3, 1:10, 1:10, zeros(1, 10));
drawnow
auto3 = ax3.XLim;
xline(ax3, 5);
drawnow
s.C_Inside = ax3.XLim;
s.C_Held = isequal(auto3, ax3.XLim);
fprintf('  C cursor inside:  %s -> %s   held %d\n', ...
    mat2str(auto3), mat2str(ax3.XLim), s.C_Held);
% And the label: does it survive XLimInclude off?
s.LabelAlignments = string(strjoin({cl.LabelHorizontalAlignment, ...
    cl.LabelVerticalAlignment, cl.LabelOrientation}, '/'));
fprintf('  ConstantLine label defaults %s\n', s.LabelAlignments);
end

function s = c10_limInclude()
%C10_LIMINCLUDE  A band wider than the axes, without moving the axes.
%   A year band has to cover the whole height whatever YLim becomes, and
%   it must not drag the limits out to meet it. XLimInclude/YLimInclude
%   are the properties that would allow both; whether they do is a
%   measurement, not a reading.
[fig, ax] = cleanAxes();
plot3(ax, 1:10, 1:10, zeros(1, 10));
ax.XLim = [1 10];
ax.YLim = [1 10];
ax.XLimMode = 'auto';
ax.YLimMode = 'auto';
auto = [ax.XLim ax.YLim];
p = patch(ax, 'XData', [-1e4 5 5 -1e4], 'YData', [-1e4 -1e4 1e4 1e4], ...
    'ZData', -ones(1, 4), 'FaceColor', [0.85 0.85 0.85], ...
    'EdgeColor', 'none', 'XLimInclude', 'off', 'YLimInclude', 'off');
drawnow
s = struct('AutoLimits', auto, 'AfterPatch', [ax.XLim ax.YLim], ...
    'LimitsHeld', isequal(auto, [ax.XLim ax.YLim]), ...
    'XLimMode', string(ax.XLimMode), 'YLimMode', string(ax.YLimMode));
fprintf('  limits %s -> %s   held %d   modes %s/%s\n', ...
    mat2str(auto), mat2str([ax.XLim ax.YLim]), s.LimitsHeld, ...
    s.XLimMode, s.YLimMode);
% Does the oversized band still PAINT the full height of the axes?
RGB = print(fig, '-RGBImage', '-r72');
col = round(size(RGB, 2) * 0.2);
strip = squeeze(RGB(:, col, :));
s.GreyRowsInLeftStrip = nnz(abs(double(strip(:, 1)) - 217) < 6);
s.RowsTotal = size(RGB, 1);
fprintf('  left strip: %d of %d rows grey\n', ...
    s.GreyRowsInLeftStrip, s.RowsTotal);
% And after the limits move, is it still covering?
ax.YLim = [-20 40];
drawnow
RGB2 = print(fig, '-RGBImage', '-r72');
strip2 = squeeze(RGB2(:, col, :));
s.GreyRowsAfterYLimChange = nnz(abs(double(strip2(:, 1)) - 217) < 6);
fprintf('  after YLim %s: %d of %d rows grey\n', ...
    mat2str(ax.YLim), s.GreyRowsAfterYLimChange, size(RGB2, 1));
delete(p);
end

function s = c11_cursorLimits()
%C11_CURSORLIMITS  Does a ConstantLine outside the view drag XLim out?
[fig, ax] = cleanAxes();
plot3(ax, 1:10, 1:10, zeros(1, 10));
ax.XLim = [1 10];
ax.YLim = [1 10];
ax.XLimMode = 'auto';
before = ax.XLim;
cl = xline(ax, 500);
drawnow
s = struct('XLimBefore', before, 'XLimAfter', ax.XLim, ...
    'Held', isequal(before, ax.XLim), ...
    'HasXLimInclude', any(strcmp(properties(cl), 'XLimInclude')));
fprintf('  XLim %s -> %s   held %d\n', mat2str(before), ...
    mat2str(ax.XLim), s.Held);
if ~s.Held
    cl.XLimInclude = 'off';
    drawnow
    s.XLimWithIncludeOff = ax.XLim;
    fprintf('  with XLimInclude off: %s\n', mat2str(ax.XLim));
end
end

% ======================================================================
function [fig, ax] = cleanAxes()
%CLEANAXES  An invisible figure with nothing on the axes but the data.
fig = figure('Visible', 'off', 'Units', 'points', ...
    'Position', [100 100 400 300], 'Color', 'w');
ax = axes(fig, 'Units', 'normalized', 'Position', [0 0 1 1]);
axis(ax, 'off');
hold(ax, 'on');
end

function m = isRed(RGB)
%ISRED  Pixels the red line painted, with room for antialiasing.
R = double(RGB(:, :, 1));
G = double(RGB(:, :, 2));
B = double(RGB(:, :, 3));
m = R > 150 & G < 100 & B < 100;
end

function m = isGrey(RGB)
%ISGREY  The band's own colour, 0.85 of full scale.
R = double(RGB(:, :, 1));
G = double(RGB(:, :, 2));
B = double(RGB(:, :, 3));
m = abs(R - 217) < 6 & abs(G - 217) < 6 & abs(B - 217) < 6;
end
