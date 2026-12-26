function varargout = timeScale(command, varargin)
%GEO.INTERNAL.TIMESCALE  What a number on a time axis means.
%
%   SYNTAX
%     fmt   = GEO.INTERNAL.TIMESCALE("resolve", AX, STATED)
%     fmt   = GEO.INTERNAL.TIMESCALE("of", AX)
%     x     = GEO.INTERNAL.TIMESCALE("toAxes", FMT, WHEN)
%     t     = GEO.INTERNAL.TIMESCALE("toDatetime", FMT, X)
%     edges = GEO.INTERNAL.TIMESCALE("periodEdges", FMT, SPAN, PERIOD)
%     [T, TF] = GEO.INTERNAL.TIMESCALE("track", AX, T)
%     ticks = GEO.INTERNAL.TIMESCALE("ticks", FMT, SPAN)
%             GEO.INTERNAL.TIMESCALE("ruler", AX)
%
%   DESCRIPTION
%     GEO.SERIES draws Time as whatever number it holds and says so:
%     "this does not convert datenums to dates, because it cannot know
%     which convention a caller's numbers follow". That was the right
%     answer while nothing on the axes had to say WHEN. A year band and
%     a dated cursor (PV-232) both have to, and neither can be derived
%     from the numbers themselves - 736696, 1483228800 and 2017.0 are
%     the same instant under three conventions and nothing in the array
%     distinguishes them.
%
%     SO THE CONVENTION IS STATED, ONCE, AND SHARED. The first element
%     that states it registers it on the axes; every later element reads
%     it instead of being told again. A second, DIFFERENT statement is
%     refused rather than resolved by precedence: a figure whose bands
%     were datenums and whose cursor was a decimal year would be wrong
%     in a way no reader could see, because every mark would still land
%     somewhere plausible.
%
%     WHY THE AXIS IS NUMERIC AT ALL, measured rather than assumed. A
%     datetime ruler was the obvious alternative and it does not
%     survive the element: PLOT3 accepts a datetime, and PATCH refuses
%     one in the name-value form GEO.SERIES uses for the uncertainty
%     band (MATLAB:handle_graphics:Patch:DatatypeSyntaxMismatch,
%     R2026a Update 4). A datetime axes would therefore draw the line
%     and silently lose the band, which is why the numbers stay numbers
%     and the convention is carried beside them (R2).
%
%     A DATETIME TRACK IS DRAWN ALL THE SAME (PV-279). "track" turns its
%     Time into the axes' convention, "datenum" where none is stated:
%     nothing has to be guessed, because a datetime says what it is. And
%     because the reader should not meet the numbers, "ruler" writes
%     dates at round instants - full hours, days, months, years - and
%     writes them again when the limits change.
%
%     THE THREE CONVENTIONS, and why these three. "datenum" and
%     "posixtime" are what a stored record arrives in; "decimalyear" is
%     what a gravimetry time series is usually plotted against. All
%     three put 1 January where the calendar does - measured at 0 s
%     round trip for 2016 to 2020 - and the first two are exact
%     everywhere. "decimalyear" is exact at the EDGES, which are
%     integers, and defined in between as a fraction of that year's own
%     length; two halves of adjacent years are therefore 12 hours apart
%     in the day count, which is a definition and not an error.
%
%   INPUTS
%     command  (1,1) string  One of the verbs above.
%     AX       (1,1) Axes    The axes whose convention is in question.
%     STATED   (1,1) string  A convention, or "" for "not stated".
%     FMT      (1,1) string  A convention. "" is refused where a
%              conversion needs one.
%     WHEN     numeric or datetime  An instant. A number is already in
%              the axes' own units and passes through untouched; a
%              datetime is converted, which needs FMT.
%     X        numeric  Numbers on the time axis.
%     SPAN     (1,2) double  [first last] on the time axis.
%     PERIOD   (1,1) string  "year" or "decade".
%     T        (1,1) struct  A GEO.TRACK.
%
%   OUTPUTS
%     fmt    (1,1) string  The convention in force, "" if none is.
%     x      numeric   WHEN in the axes' own units, same size as WHEN.
%     t      datetime  X as instants, same size as X.
%     edges  (1,:) double  Period boundaries covering SPAN, in the
%            axes' own units, ascending, first one at or before
%            SPAN(1) and last one at or after SPAN(2).
%     T      (1,1) struct  The track with numbers for Time.
%     TF     (1,1) logical  Its Time was a datetime.
%     ticks  (1,1) struct  At (1,:) double, Label (1,:) string and
%            Context (1,1) string: what the labels leave out, the year
%            of days and the date of hours; "" where nothing is.
%
%   ACCURACY
%     Exact for "datenum" and "posixtime": both round-trip 1 January of
%     2016 to 2020 to 0 s on this installation, and both are a linear
%     map of the instant. Exact at the edges for "decimalyear", whose
%     year boundaries are integers; its interior carries the definition
%     above, under which a round trip is also exact.
%
%   ERRORS
%     Command:
%       geo:timeScale:BadCommand     - not one of the verbs
%     Convention:
%       geo:timeScale:BadFormat      - not one of the three conventions
%       geo:timeScale:FormatConflict - the axes already states another
%       geo:timeScale:FormatUnstated - a conversion needs one and has
%                                      none
%     Values:
%       geo:timeScale:BadWhen        - an instant that is neither
%                                      numeric nor a datetime
%       geo:timeScale:BadSpan        - a span that is not two
%                                      ascending finite numbers
%       geo:timeScale:BadPeriod      - not "year" or "decade"
%       geo:timeScale:BadTrackTime   - a track's Time is neither
%                                      numeric nor a datetime
%
%   EXAMPLE
%     fmt = geo.internal.timeScale("resolve", ax, "datenum");
%     e = geo.internal.timeScale("toAxes", fmt, datetime(2017, 7, 1));
%     edges = geo.internal.timeScale("periodEdges", fmt, ax.XLim, "year");
%
%   LIMITATIONS
%     "datenum" and "decimalyear" read a datetime's clock face as it
%     stands, zone and all; "posixtime" is an instant, so an unzoned
%     datetime is read as UTC and the datetimes it returns are UTC.
%     Leap seconds are MATLAB's: none of the three carries them.
%
%   See also GEO.SERIES, GEO.TIMECURSOR, GEO.TIMEBANDS,
%   GEO.INTERNAL.LAYOUT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 27-Oct-2026 | Claude Opus 5 (Anthropic)

arguments
    command (1,1) string
end
arguments (Repeating)
    varargin
end

varargout = cell(1, max(nargout, 1));
switch command
    case "resolve"
        varargout{1} = doResolve(varargin{1}, string(varargin{2}));
    case "of"
        varargout{1} = doOf(varargin{1});
    case "toAxes"
        varargout{1} = doToAxes(string(varargin{1}), varargin{2});
    case "toDatetime"
        varargout{1} = doToDatetime(string(varargin{1}), varargin{2});
    case "periodEdges"
        varargout{1} = doPeriodEdges(string(varargin{1}), varargin{2}, ...
            string(varargin{3}));
    case "track"
        [varargout{1:2}] = doTrack(varargin{1:2});
    case "ticks"
        varargout{1} = doTicks(string(varargin{1}), varargin{2});
    case "ruler"
        doRuler(varargin{1});
        varargout = {};
    otherwise
        error('geo:timeScale:BadCommand', ...
            ['"%s" is not a time-scale command. Known: resolve, of, ' ...
             'toAxes, toDatetime, periodEdges, track, ticks, ruler.'], command);
end
end

% ======================================================================
function names = known()
%KNOWN  The conventions, in one place.
names = ["datenum" "posixtime" "decimalyear"];
end

function fmt = doResolve(ax, stated)
%DORESOLVE  The convention in force, refusing a second, different one.
%   REGISTERED ON THE AXES rather than passed between elements, because
%   the convention is a property of the axes and not of the element that
%   happened to be drawn first. The registry is the layout manager's -
%   the same store GEO.BASEMAP keeps its surface in - so there is no
%   second place where per-axes state lives (F15).
held = doOf(ax);
if stated == ""
    fmt = held;
    return
end
mustBeKnown(stated);
if held ~= "" && held ~= stated
    error('geo:timeScale:FormatConflict', ...
        ['These axes already carry time as %s and this call says %s. ' ...
         'One axes has one time convention, and two statements of it ' ...
         'cannot both be honoured, so neither is guessed: a figure ' ...
         'whose bands were %s and whose cursor was %s would put every ' ...
         'mark somewhere plausible and none of them right. Draw this ' ...
         'element as %s, or start a new axes.'], ...
        held, stated, held, stated, held);
end
if held == ""
    geo.internal.layout("register", ax, "timeFormat", @(~) []);
    geo.internal.layout("setData", ax, "timeFormat", stated);
end
fmt = stated;
end

function fmt = doOf(ax)
%DOOF  What these axes already state, or "".
v = geo.internal.layout("data", ax, "timeFormat");
if isempty(v)
    fmt = "";
else
    fmt = string(v);
end
end

function x = doToAxes(fmt, when)
%DOTOAXES  An instant as a number on this axis.
%   A NUMBER PASSES THROUGH UNTOUCHED and needs no convention, because
%   it is already in the axes' own units - that is what lets a caller
%   who never states a convention still place a cursor.
if isnumeric(when)
    x = double(when);
    return
end
if ~isdatetime(when)
    error('geo:timeScale:BadWhen', ...
        ['An instant is a number on the time axis or a datetime, and ' ...
         'this is a %s.'], class(when));
end
mustBeStated(fmt, "an epoch given as a datetime");
switch fmt
    case "datenum"
        x = datenum(when);
    case "posixtime"
        x = posixtime(asUTC(when));
    case "decimalyear"
        x = decimalOf(when);
end
end

function t = doToDatetime(fmt, x)
%DOTODATETIME  A number on this axis as an instant.
mustBeStated(fmt, "a date read off the time axis");
x = double(x);
switch fmt
    case "datenum"
        t = datetime(x, 'ConvertFrom', 'datenum');
    case "posixtime"
        t = datetime(x, 'ConvertFrom', 'posixtime', 'TimeZone', 'UTC');
    case "decimalyear"
        y = floor(x);
        t = startOfYear(y, '') + (x - y) .* yearLength(y, '');
end
end

function edges = doPeriodEdges(fmt, span, period)
%DOPERIODEDGES  Where the calendar's own boundaries fall across a span.
%   DERIVED THROUGH DOTOAXES, not by a second conversion per
%   convention: the edges are calendar dates, and there is exactly one
%   place in this file that turns a date into a number (R1).
mustBeStated(fmt, "a period edge");
span = double(span);
if numel(span) ~= 2 || any(~isfinite(span)) || span(2) <= span(1)
    error('geo:timeScale:BadSpan', ...
        ['A span is two ascending finite numbers on the time axis, ' ...
         'and this is %s.'], mat2str(span, 8));
end
t = doToDatetime(fmt, span);
switch period
    case "year"
        years = year(t(1)):lastEdgeYear(t(2), 1, zoneOf(fmt));
    case "decade"
        first = floor(year(t(1)) / 10) * 10;
        years = first:10:lastEdgeYear(t(2), 10, zoneOf(fmt));
    otherwise
        error('geo:timeScale:BadPeriod', ...
            '"%s" is not a period. Known: year, decade.', period);
end
edges = doToAxes(fmt, startOfYear(years, zoneOf(fmt)));
end

function [T, isDated] = doTrack(ax, T)
%DOTRACK  A track whose Time is numbers on this axis.
isDated = isdatetime(T.Time);
if isDated
    fmt = doOf(ax);
    if fmt == ""
        fmt = doResolve(ax, "datenum");
    end
    T.Time = doToAxes(fmt, T.Time);
elseif ~isempty(T.Time) && ~isnumeric(T.Time)
    error('geo:timeScale:BadTrackTime', ...
        ['Time is a %s. A time axis takes datetimes, or numbers under ' ...
         'one of the conventions; a %s has no date to put on it.'], ...
        class(T.Time), class(T.Time));
end
end

function ticks = doTicks(fmt, span)
%DOTICKS  Round instants across a span, and what to write at them.
%   AT MOST SEVEN. The candidates are the steps a calendar has; the first
%   that needs no more than six intervals is taken.
mustBeStated(fmt, "a dated axis");
t = doToDatetime(fmt, double(span));
nDays = days(t(2) - t(1));
%        step  unit  days
steps = [1 1 1/1440;  2 1 2/1440;  5 1 5/1440;  10 1 10/1440; 15 1 15/1440
         30 1 30/1440];
steps = [steps; 1 2 1/24; 2 2 2/24; 3 2 3/24; 6 2 6/24; 12 2 12/24
         1 3 1; 2 3 2; 5 3 5; 10 3 10; 1 4 30; 2 4 61; 3 4 91; 6 4 182
         1 5 365; 2 5 730; 5 5 1826; 10 5 3652; 20 5 7305; 50 5 18262];
k = find(nDays ./ steps(:, 3) <= 6, 1);
if isempty(k), k = size(steps, 1); end
n = steps(k, 1);
switch steps(k, 2)
    case 1
        first = dateshift(t(1), 'start', 'day');
        at = first + minutes(0:n:1440 * (nDays + 1));
        shape = 'HH:mm';
    case 2
        first = dateshift(t(1), 'start', 'day');
        at = first + hours(0:n:24 * (nDays + 1));
        shape = 'HH:mm';
    case 3
        % FROM THE FIRST OF THE MONTH, and again in the next one, so the
        % days written are 1, 6, 11 and not whatever the record starts on.
        first = dateshift(t(1), 'start', 'month') + calmonths(0:ceil(nDays / 28));
        in = reshape(0:n:30, [], 1);
        in(n > 1 & in > 30 - n / 2) = [];   % none crowds the next month's first
        at = first + days(in);
        at = reshape(at(month(at) == month(first)), 1, []);
        shape = 'd MMM';
    case 4
        first = dateshift(t(1), 'start', 'year');
        at = first + calmonths(0:n:12 * (ceil(nDays / 365) + 1));
        shape = 'MMM uuuu';
    otherwise
        first = floor(year(t(1)) / n) * n;
        at = startOfYear(first:n:year(t(2)) + 1, zoneOf(fmt));
        shape = 'uuuu';
end
at = at(at >= t(1) & at <= t(2));
label = string(at, shape, 'en_US');
context = "";
if steps(k, 2) < 3 && ~isempty(at)
    % Midnight says which day begins there.
    isDay = at == dateshift(at, 'start', 'day');
    label(isDay) = string(at(isDay), 'd MMM', 'en_US');
    context = unique(string(t, 'd MMM uuuu', 'en_US'), 'stable');
elseif steps(k, 2) == 3
    context = unique(string(t, 'uuuu', 'en_US'), 'stable');
end
ticks = struct('At', doToAxes(fmt, at), 'Label', label, ...
    'Context', strjoin(context, " to "));
end

function doRuler(ax)
%DORULER  Dates on the axis, now and whenever its limits change.
%   THE CONTEXT GOES INTO THE X LABEL only while that is empty or still
%   carries the last one written here: a caller's own label stays.
if ax.XLimMode == "auto"
    ax.XLimitMethod = 'tight';      % round datenums are not round dates
end
ticks = doTicks(doOf(ax), ax.XLim);
ax.XTick = ticks.At;
ax.XTickLabel = cellstr(ticks.Label);
written = geo.internal.layout("data", ax, "timeRuler");
if isempty(written)
    written = "";
    geo.internal.layout("register", ax, "timeRuler", @(~) []);
    ax.XAxis.LimitsChangedFcn = @(~, ~) doRuler(ax);
end
if string(ax.XLabel.String) == written
    ax.XLabel.String = ticks.Context;
    geo.internal.layout("setData", ax, "timeRuler", ticks.Context);
end
end

% ======================================================================
function mustBeKnown(fmt)
%MUSTBEKNOWN  One of the three, named in the message.
if ~any(fmt == known())
    error('geo:timeScale:BadFormat', ...
        ['"%s" is not a time convention. Known: %s.'], ...
        fmt, strjoin(known(), ", "));
end
end

function mustBeStated(fmt, what)
%MUSTBESTATED  The refusal that names BOTH ways out of it.
if fmt == ""
    error('geo:timeScale:FormatUnstated', ...
        ['%s needs to know what the numbers on this time axis mean, ' ...
         'and nothing has said. The numbers cannot say: 736696, ' ...
         '1483228800 and 2017.0 are all 1 January 2017. State ' ...
         'TimeFormat = "datenum", "posixtime" or "decimalyear" on this ' ...
         'call, or on whichever element draws first - it is then ' ...
         'registered on the axes and the rest read it.'], what);
end
mustBeKnown(fmt);
end

function t = asUTC(t)
%ASUTC  An instant. An unzoned clock face is read as UTC, and says so.
t.TimeZone = 'UTC';
end

function x = decimalOf(when)
%DECIMALOF  A year plus the fraction of THAT year that has elapsed.
%   The fraction is of the year's OWN length, which is what makes the
%   edges exact and makes 2016.5 and 2017.5 twelve hours apart in days.
y = year(when);
x = double(y) + days(when - startOfYear(y, zoneOfDatetime(when))) ./ ...
    days(yearLength(y, zoneOfDatetime(when)));
end

function y = lastEdgeYear(t, step, zone)
%LASTEDGEYEAR  The first boundary at or after the span's end.
%   AT OR AFTER, not always after. A span ending exactly on 1 January
%   is already covered by that boundary, and adding one more would
%   paint a band nobody can see and make the band count depend on
%   whether the span happened to land on a boundary - which is the kind
%   of number a test then has to assert around rather than state.
y = floor(double(year(t)) / step) * step;
if t > startOfYear(y, zone)
    y = y + step;
end
end

function t = startOfYear(y, zone)
%STARTOFYEAR  1 January, in the zone the caller is working in.
t = datetime(double(y), 1, 1, 'TimeZone', zone);
end

function d = yearLength(y, zone)
%YEARLENGTH  How long that year actually is, leap year and all.
d = startOfYear(double(y) + 1, zone) - startOfYear(double(y), zone);
end

function zone = zoneOf(fmt)
%ZONEOF  The zone a convention's dates are built in.
%   Only posixtime is an instant rather than a clock face, so only
%   posixtime needs one.
if fmt == "posixtime"
    zone = 'UTC';
else
    zone = '';
end
end

function zone = zoneOfDatetime(t)
%ZONEOFDATETIME  A datetime's own zone, as a char for the constructor.
zone = char(t.TimeZone);
end
