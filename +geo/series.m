function H = series(axH, T, options)
%GEO.SERIES  One time series: line, gaps, and an uncertainty band.
%
%   SYNTAX
%     H = GEO.SERIES(AX, T)
%     H = GEO.SERIES(AX, T, Name, Value)
%
%   DESCRIPTION
%     Draws one station's record into an ordinary axes: Time against
%     Obs, broken at gaps, optionally inside a shaded uncertainty band
%     and offset vertically so several can be stacked.
%
%     WHY THIS EXISTS. GEO.TIMESERIES is one of Stage E's six fronts,
%     and a front draws nothing - it orchestrates public elements. There
%     was no element that drew a series, so the rule fired exactly as it
%     did for the title: the missing capability belongs at L3. This is
%     it. Without it, GEO.TIMESERIES would have been v1's
%     geoImagescTimeSeries with the plotting inlined, which is where
%     every one of F8's 3413 lines came from.
%
%     THE GAP LOGIC IS GEO.SPLITTRACKS', NOT A SECOND COPY. A break is
%     where the sampling stops, and deciding that from the median step
%     is a real algorithm with real edge cases - repeated timestamps, a
%     single sample, an unsorted record. v1 wrote it twice, once here
%     and once in the track plotter, and the two used different
%     thresholds. Handover 4.1 names this as the thing not to repeat.
%
%     THE BAND IS DRAWN FIRST AND SITS BEHIND, at a lower z than the
%     line it belongs to, so an uncertainty envelope never hides the
%     measurement it describes. Both are drawn per segment, so a gap in
%     the record is a gap in the band as well - a band that bridged a
%     gap would assert a confidence over an interval with no data.
%
%     A BRIDGE IS A CONNECTOR, NOT DATA (PV-232). GapBridge draws a
%     line from the last sample before each gap to the first after it,
%     in its own style and - by default - its own grey rather than the
%     series' colour, so the eye follows the record across the GRACE to
%     GRACE-FO hiatus without reading eleven months of invented values.
%     THE GAP STAYS A GAP: the line is still broken, the band is still
%     absent, nothing is interpolated, and omitting the option leaves
%     the break that GEO.SPLITTRACKS found exactly as it was. The
%     connector's ends are the samples either side of the break, taken
%     from where the break was MADE rather than found again afterwards
%     - a NaN in the drawn array is not proof of a gap, since a record
%     may carry its own.
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes  Any axes. Unlike the map
%          elements this needs no basemap, because a series is not on a
%          map.
%     T    (1,1) struct  A GEO.TRACK carrying Time and Obs. Lon and Lat
%          are ignored here; the same value struct describes where a
%          record was taken and what it recorded, and a series uses the
%          second half.
%
%   OPTIONS
%     Offset       0        Added to Obs before drawing, for stacking.
%     Color        [0 0 0]
%     LineWidth    1
%     LineStyle    "-"
%     Marker       "none"
%     MarkerSize   4
%     Uncertainty  []       Half-width of the band, one value per
%                           sample or one for all. Empty draws no band.
%     BandAlpha    0.25
%     BandColor    []       Empty uses Color.
%     GapThreshold   "auto"   Passed to GEO.SPLITTRACKS as
%                           TimeGapThreshold; "none" never breaks.
%     GapFactor    5        Passed as TimeGapFactor.
%     GapBridge    ""       EMPTY (R5): no connector, which is what
%                           every figure drawn before PV-232 got. A
%                           line style - ":", "--", "-." or "-" - draws
%                           one across each gap. Refused together with
%                           GapThreshold = "none", which says there
%                           are no gaps to cross.
%     BridgeColor  []       Empty uses [0.6 0.6 0.6], NOT Color: a
%                           connector in the series' own colour reads
%                           as data, which is the one thing it is not.
%     Label        ""       Drawn at the end of the trace, in the
%                           series' own colour. AT THE TRACE, not in a
%                           legend: a legend makes the reader match a
%                           colour to a name across the figure, which is
%                           the task stacking was meant to remove.
%     LabelSide    "right"  "right" | "left".
%     FontName     ""  Empty: Helvetica.
%     FontSize     []  Empty: derived from the axes by
%                GEO.INTERNAL.TEXTSTYLE (PV-173); a number is obeyed.
%     ZLevel       0        Base z. The band sits 0.1 below it.
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Line      (1,1) Line
%          Band      (1,1) Patch or empty
%          Bridge    (1,1) Line or empty  ONE line carrying every
%                    connector, NaN-separated, so the handle count does
%                    not grow with the number of gaps.
%          Label     (1,1) Text or empty
%          NumGaps   (1,1) double  Breaks the gap rule found.
%          Offset    (1,1) double  As applied.
%          All       (1,:)
%
%   ACCURACY
%     One claim, and it is exact: the drawn ordinate equals Obs plus
%     Offset at every sample. A stacked plot whose offsets were not
%     exactly what it reported would be unreadable, because the reader
%     subtracts them by eye.
%
%   ERRORS
%     geo:series:NoTime         - the track carries no Time
%     geo:series:TimeNotNumeric - Time is a datetime or a duration; a
%                                 series plots numbers and cannot pick
%                                 the convention (PV-241)
%     geo:series:NoObs          - the track carries no Obs
%     geo:series:UncertaintySize - Uncertainty is neither scalar nor one
%                                  value per sample
%     geo:series:BridgeWithoutGaps - GapBridge asks for a connector
%                                  across each gap and GapThreshold =
%                                  "none" says there are none
%
%   EXAMPLE
%     T = geo.track(lon, lat, Time = t, Obs = ewh, Units = "cm");
%     geo.series(ax, T, Uncertainty = sigma, Color = [0.8 0.1 0.1]);
%
%   LIMITATIONS
%     Time is drawn as whatever numeric value it holds - a datenum, a
%     posixtime, a year. Formatting the axis is GEO.TIMESERIES' job,
%     because only a front knows how many series share the axis.
%
%   See also GEO.TIMESERIES, GEO.TRACK, GEO.SPLITTRACKS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 20-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    T
    options.Offset (1,1) double {mustBeFinite} = 0
    options.Color (1,3) double {mustBeInRange(options.Color, 0, 1)} = [0 0 0]
    options.LineWidth (1,1) double {mustBePositive} = 1
    options.LineStyle (1,1) string = "-"
    options.Marker (1,1) string = "none"
    options.MarkerSize (1,1) double {mustBePositive} = 4
    options.Uncertainty double = []
    options.BandAlpha (1,1) double {mustBeInRange(options.BandAlpha, 0, 1)} = 0.25
    options.BandColor double = []
    options.GapThreshold (1,1) string = "auto"
    options.GapFactor (1,1) double {mustBePositive} = 5
    options.GapBridge (1,1) string ...
        {mustBeMember(options.GapBridge, ["" ":" "--" "-." "-"])} = ""
    options.BridgeColor double = []
    options.Label (1,1) string = ""
    options.LabelSide (1,1) string {mustBeMember(options.LabelSide, ["right" "left"])} = "right"
    % EMPTY (R5, PV-173): size and face resolve through GEO.INTERNAL.TEXTSTYLE
    % from the axes unless the caller names them; a number or a face is obeyed.
    options.FontName string {mustBeScalarOrEmpty} = ""
    options.FontSize double {mustBeScalarOrEmpty, mustBePositive} = []
    options.ZLevel (1,1) double = 0
end

[options.FontSize, options.FontName] = geo.internal.textStyle(axH, "annotation", ...
    FontSize = options.FontSize, FontName = options.FontName);

T = geo.track(T);
if isempty(T.Time)
    error('geo:series:NoTime', ...
        ['A series is Obs against Time and this geo.track carries no ' ...
         'Time. Build it with Time = , or draw it on a map with ' ...
         'geo.overlayTrack.']);
end
if ~isnumeric(T.Time)
    % PV-241. GEO.TRACK documents Time as datetime, duration OR numeric
    % and accepts all three; a datetime track draws on a MAP perfectly
    % well, because GEO.OVERLAYTRACK never reads Time. Here it reaches
    % double() and MATLAB raises
    % MATLAB:datetime:InvalidNumericConversion - an identifier that is
    % not this toolbox's and says nothing in its terms. Refused by name
    % instead, and the conversion is named: the axis stays NUMBERS
    % because a datetime ruler loses the uncertainty band (patch
    % refuses one - geo.internal.timeScale measured it), so the caller
    % picks the convention rather than this function guessing it.
    error('geo:series:TimeNotNumeric', ...
        ['Time is %s and a series plots numbers. 736696, 1483228800 ' ...
         'and 2017.0 are one instant under three conventions and this ' ...
         'function cannot tell which you mean, so convert first - ' ...
         'datenum, posixtime or decimalyear - and tell the dated ' ...
         'elements which you chose with TimeFormat (geo.timeBands, ' ...
         'geo.timeCursor). A datetime track still draws on a map with ' ...
         'geo.overlayTrack, which does not read Time.'], class(T.Time));
end
if isempty(T.Obs)
    error('geo:series:NoObs', ...
        'A series needs Obs. Build the track with Obs = .');
end

mustNotStateBothGapRules(options);
sigma = expandUncertainty(options.Uncertainty, T.NumPoints);
[t, y, s, nGaps, holes] = brokenAt(T, sigma, options);
y = y + options.Offset;

wasHeld = ishold(axH);
hold(axH, 'on');
band = drawBand(axH, t, y, s, options);
ln = plot3(axH, t, y, options.ZLevel * ones(size(t)), ...
    'Color', options.Color, ...
    'LineWidth', options.LineWidth, ...
    'LineStyle', char(options.LineStyle), ...
    'Marker', char(options.Marker), ...
    'MarkerSize', options.MarkerSize, ...
    'MarkerFaceColor', options.Color);
bridge = drawBridge(axH, t, y, holes, options);
label = drawLabel(axH, t, y, options);
if ~wasHeld
    hold(axH, 'off');
end

H = struct('Line', ln, 'Band', band, 'Bridge', bridge, 'Label', label, ...
    'NumGaps', nGaps, 'Offset', options.Offset, ...
    'All', [band ln bridge label]);
end

% ======================================================================
function mustNotStateBothGapRules(options)
%MUSTNOTSTATEBOTHGAPRULES  A connector across gaps declared not to exist.
if options.GapBridge ~= "" && options.GapThreshold == "none"
    error('geo:series:BridgeWithoutGaps', ...
        ['GapBridge draws a connector across each gap and ' ...
         'GapThreshold = "none" says this record has none to cross. ' ...
         'Both cannot be honoured and neither is ranked above the ' ...
         'other, so neither is guessed: drop one of them.']);
end
end

% ======================================================================
function sigma = expandUncertainty(u, n)
%EXPANDUNCERTAINTY  Scalar or per-sample, and nothing in between.
if isempty(u)
    sigma = [];
    return
end
u = double(u(:)).';
if isscalar(u)
    sigma = repmat(u, 1, n);
    return
end
if numel(u) ~= n
    error('geo:series:UncertaintySize', ...
        ['Uncertainty has %d values and the track has %d samples. Give ' ...
         'one value per sample, or one for all of them.'], numel(u), n);
end
sigma = u;
end

function [t, y, s, nGaps, holes] = brokenAt(T, sigma, options)
%BROKENAT  NaN-separated at the gaps GEO.SPLITTRACKS finds.
%   The uncertainty rides along by index, which is why the split has to
%   report WHERE the breaks went rather than only the broken series: a
%   band realigned by one sample is worse than no band.
%
%   HOLES IS COMPUTED, NOT SEARCHED FOR (PV-232). It is where the
%   inserted NaNs ended up, and that is arithmetic: break k moves right
%   by the k inserted before it. Looking for NaNs in the result instead
%   would find a record's own NaNs as well and bridge over data that
%   was merely missing rather than over a gap in the sampling.
if options.GapThreshold == "none"
    t = double(T.Time(:)).';
    y = double(T.Obs(:)).';
    s = sigma;
    nGaps = 0;
    holes = [];
    return
end
[~, id] = geo.splitTracks(T, TimeGapThreshold = options.GapThreshold, ...
    TimeGapFactor = options.GapFactor);
breakAfter = find(diff(id) ~= 0 & isfinite(id(1:end-1)) & isfinite(id(2:end)));
nGaps = numel(breakAfter);
t = insertNaN(double(T.Time(:)).', breakAfter);
y = insertNaN(double(T.Obs(:)).', breakAfter);
s = insertNaN(sigma, breakAfter);
holes = breakAfter(:).' + (1:nGaps);
end

function bridge = drawBridge(axH, t, y, holes, options)
%DRAWBRIDGE  One line carrying every connector, NaN-separated.
%   ONE OBJECT RATHER THAN ONE PER GAP, so the handle count does not
%   grow with the record's history: every third slot stays NaN and
%   breaks the line between connectors, which is the same device the
%   series itself is broken with.
bridge = gobjects(1, 0);
if options.GapBridge == "" || isempty(holes)
    return
end
colour = options.BridgeColor;
if isempty(colour)
    % NOT options.Color, deliberately: a connector in the series' own
    % colour reads as data, and eleven months of GRACE to GRACE-FO data
    % is the one thing it must not claim to be.
    colour = [0.6 0.6 0.6];
end
n = numel(holes);
bx = nan(1, 3 * n);
by = nan(1, 3 * n);
bx(1:3:end) = t(holes - 1);
by(1:3:end) = y(holes - 1);
bx(2:3:end) = t(holes + 1);
by(2:3:end) = y(holes + 1);
bridge = plot3(axH, bx, by, options.ZLevel * ones(size(bx)), ...
    'Color', colour, 'LineWidth', options.LineWidth, ...
    'LineStyle', char(options.GapBridge), 'Marker', 'none');
end

function out = insertNaN(v, breakAfter)
%INSERTNAN  One NaN after each named index. Preallocated, never grown.
if isempty(v)
    out = v;
    return
end
out = nan(1, numel(v) + numel(breakAfter));
src = 1;
dst = 1;
for k = 1:numel(breakAfter)
    len = breakAfter(k) - src + 1;
    out(dst:dst+len-1) = v(src:src+len-1);
    dst = dst + len + 1;
    src = src + len;
end
out(dst:end) = v(src:end);
end

function band = drawBand(axH, t, y, s, options)
%DRAWBAND  One patch per unbroken run, behind the line.
band = gobjects(1, 0);
if isempty(s)
    return
end
colour = options.BandColor;
if isempty(colour)
    colour = options.Color;
end
ok = isfinite(t) & isfinite(y) & isfinite(s);
runs = runsOf(ok);
% Collected and joined once: the number of runs is not known until the
% mask has been walked (F13).
parts = cell(1, numel(runs));
for k = 1:numel(runs)
    idx = runs{k};
    if numel(idx) < 2
        continue
    end
    xs = [t(idx), fliplr(t(idx))];
    ys = [y(idx) - s(idx), fliplr(y(idx) + s(idx))];
    parts{k} = patch(axH, 'XData', xs, 'YData', ys, ...
        'ZData', (options.ZLevel - 0.1) * ones(size(xs)), ...
        'FaceColor', colour, 'FaceAlpha', options.BandAlpha, ...
        'EdgeColor', 'none');
end
band = [parts{:}];
end

function label = drawLabel(axH, t, y, options)
%DRAWLABEL  The station's name, at the end of its own trace.
%   AT THE TRACE, NOT IN A LEGEND, and that is the right answer for a
%   stacked plot rather than a stylistic one: a legend makes the reader
%   match a colour to a name across the figure, which is exactly the
%   task that stacking the series was meant to remove. It also keeps
%   the label inside the element - GEO.TIMESERIES then draws nothing at
%   all, which is what lets it be a front.
label = gobjects(1, 0);
if strlength(options.Label) == 0
    return
end
ok = find(isfinite(t) & isfinite(y));
if isempty(ok)
    return
end
if options.LabelSide == "right"
    at = ok(end);
    align = 'left';
    pad = 1;
else
    at = ok(1);
    align = 'right';
    pad = -1;
end
span = max(t(ok)) - min(t(ok));
if span == 0
    span = 1;
end
label = text(axH, t(at) + pad * 0.01 * span, y(at), options.ZLevel, ...
    char(options.Label), ...
    'HorizontalAlignment', align, 'VerticalAlignment', 'middle', ...
    'Color', options.Color, 'FontName', char(options.FontName), ...
    'FontSize', options.FontSize, 'Clipping', 'off');
end

function runs = runsOf(mask)
%RUNSOF  Index ranges of the true runs in a logical vector.
d = diff([false, mask, false]);
starts = find(d == 1);
stops = find(d == -1) - 1;
runs = arrayfun(@(a, b) a:b, starts, stops, 'UniformOutput', false);
end
