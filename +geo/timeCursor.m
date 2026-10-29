function H = timeCursor(axH, epoch, options)
%GEO.TIMECURSOR  Where in time the figure is: one line, with its date.
%
%   SYNTAX
%     H = GEO.TIMECURSOR(AX, EPOCH)
%     H = GEO.TIMECURSOR(AX, EPOCH, Name, Value)
%
%   DESCRIPTION
%     Marks one instant on a time axis with a vertical line and, beneath
%     it, the date it stands for. Called again with another epoch, it
%     MOVES - the same object, a new value - and the series it stands
%     over is not redrawn.
%
%     WHY MOVING MATTERS ENOUGH TO BE THE DESIGN. An animation sets the
%     cursor once per frame: about 1280 times for the film this was
%     built for. Measured on the bridge, three mechanisms cost
%     2.6 ms (one ConstantLine, moved by its Value), 24.2 ms (delete
%     the objects and draw them again) and 19.0 ms (redraw the whole
%     series). Delete-and-redraw is the slowest of the three - creating
%     two graphics objects costs more than re-creating the series' three
%     - so this function REUSES the line it drew last time, and 1280
%     moves cost 3.3 s rather than 31 s.
%
%     ONE OBJECT, NOT TWO, and that is a measurement too. A ConstantLine
%     carries its own label, spans the y limits by itself, and follows a
%     later YLim change with nothing to re-derive. A line plus a text
%     would need the span recomputed and the label repositioned every
%     time the axes changed shape, which is the staleness F15 was about.
%
%     AN EPOCH OUTSIDE THE VIEW IS REFUSED, not drawn. A ConstantLine
%     participates in the x limits whatever is asked of it: measured, a
%     cursor at 500 on a view of [1 10] drags XLim to [0 500], and
%     neither XLimInclude = "off" nor re-asserting XLimMode = "auto"
%     undoes it. A cursor that rescales the axis to reach an instant
%     off-screen is not a cursor; it is a change of view, and an
%     animation that did it once per frame would rescale every frame.
%
%     THE CONVENTION IS THE AXES', NOT THIS CALL'S. TimeFormat says what
%     the numbers on the axis mean, and GEO.INTERNAL.TIMESCALE registers
%     it on the axes so that GEO.TIMEBANDS and any later cursor read the
%     same answer instead of being told again. State it once; a second,
%     different statement is refused rather than resolved by precedence.
%
%   INPUTS
%     axH    (1,1) matlab.graphics.axis.Axes  Any axes. A series needs
%            no basemap, and neither does its cursor.
%     epoch  (1,1) double or datetime  The instant to mark. A number is
%            in the axes' own time units and needs no convention; a
%            datetime is converted, which needs TimeFormat.
%
%   OPTIONS
%     TimeFormat  ""   "datenum", "posixtime" or "decimalyear". Empty
%                 reads whatever the axes already states, and states
%                 nothing itself.
%     Label       ""   A literal label, used verbatim. Empty derives
%                 the date instead.
%     DateLabel   []   EMPTY (R5): derive the date if the convention is
%                 known and draw no label if it is not. true derives it
%                 and REFUSES when no convention is known, rather than
%                 leaving a cursor silently undated. false draws none.
%     DateFormat  ""   A datetime display format. Empty uses "uuuu-MM":
%                 a monthly mass field is dated to the month, and a day
%                 would claim a precision the solution has not got.
%     Color       []  Empty: the cursor ink in force (PV-233), which
%                 is [0.2 0.2 0.2] unless a page has been stated.
%     LineWidth   1
%     LineStyle   "-"
%     Layer       "top"  "top" | "bottom". The cursor is over the data
%                 by default, because it is the thing being read.
%     FontName    ""  Empty: Helvetica.
%     FontSize    []  Empty: derived from the axes by
%                 GEO.INTERNAL.TEXTSTYLE (PV-173); a number is obeyed.
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Cursor      (1,1) ConstantLine
%          Epoch       (1,1) double  Where it was drawn, in axes units.
%          TimeFormat  (1,1) string  The convention in force, "" if
%                      none is - reported, not assumed.
%          Label       (1,1) string  As drawn.
%          All         (1,:)
%
%   ACCURACY
%     Exact. The drawn Value equals the epoch in axes units bit for bit:
%     a number passes through untouched, and a datetime is converted by
%     GEO.INTERNAL.TIMESCALE, whose datenum and posixtime round trips
%     were measured at 0 s.
%
%   ERRORS
%     Epoch:
%       geo:timeCursor:EpochNotScalar   - more than one instant
%       geo:timeCursor:EpochNotFinite   - NaN or Inf
%       geo:timeCursor:EpochOutsideView - outside the axes' x limits
%     Label:
%       geo:timeCursor:LabelTwice       - Label and DateLabel both
%                                         state what the label is
%     Raised by GEO.INTERNAL.TIMESCALE and propagated:
%       geo:timeScale:BadWhen           - an epoch of another type
%       geo:timeScale:BadFormat         - TimeFormat is not one of the
%                                         three conventions
%       geo:timeScale:FormatConflict    - the axes states another one
%       geo:timeScale:FormatUnstated    - a date was asked for and no
%                                         convention is known
%
%   EXAMPLE
%     ax = axes(figure);
%     geo.series(ax, T, Color = [0.8 0.1 0.1]);
%     H = geo.timeCursor(ax, datetime(2017, 7, 1), TimeFormat = "datenum");
%     geo.timeCursor(ax, datetime(2018, 5, 1));   % moves it; no redraw
%
%   LIMITATIONS
%     One cursor per axes: a second call moves the first rather than
%     adding another, because two cursors are two claims about where
%     "now" is. The label is the ConstantLine's own, so it is placed by
%     MATLAB relative to the line and not by the layout manager - it
%     takes no footprint and dodges nothing.
%
%   See also GEO.TIMEBANDS, GEO.SERIES, GEO.TIMESERIES, GEO.ANIMATE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 27-Oct-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    % UNCONSTRAINED so the refusal carries its own identifier: an
    % arguments-block rejection would say MATLAB:validators:... and
    % nothing about what a cursor needs (PV-231's precedent).
    epoch
    options.TimeFormat (1,1) string = ""
    options.Label (1,1) string = ""
    options.DateLabel {mustBeScalarOrEmpty} = []
    options.DateFormat (1,1) string = ""
    % EMPTY (R5, PV-233): the colour resolves through
    % GEO.INTERNAL.PAGESTYLE, which hands back today's literal unless a
    % page or an ink has been stated on this figure; a colour given
    % here is obeyed exactly, on any page.
    options.Color double = []
    options.LineWidth (1,1) double {mustBePositive} = 1
    options.LineStyle (1,1) string = "-"
    options.Layer (1,1) string ...
        {mustBeMember(options.Layer, ["top" "bottom"])} = "top"
    % EMPTY (R5, PV-173): size and face resolve through
    % GEO.INTERNAL.TEXTSTYLE from the axes unless the caller names them.
    options.FontName string {mustBeScalarOrEmpty} = ""
    options.FontSize double {mustBeScalarOrEmpty, mustBePositive} = []
end

options.Color = geo.internal.pageStyle("of", axH, "cursor", options.Color);
[options.FontSize, options.FontName] = geo.internal.textStyle(axH, ...
    "annotation", FontSize = options.FontSize, ...
    FontName = options.FontName);

fmt = geo.internal.timeScale("resolve", axH, options.TimeFormat);
x = epochOf(epoch, fmt);
mustBeInView(x, axH);
labelText = labelFor(options, fmt, x);

wasHeld = ishold(axH);
hold(axH, 'on');
cl = reuseOrCreate(axH, x);
set(cl, 'Value', x, 'Color', options.Color, ...
    'LineWidth', options.LineWidth, ...
    'LineStyle', char(options.LineStyle), ...
    'Layer', char(options.Layer), ...
    'Label', char(labelText), ...
    'FontName', char(options.FontName), ...
    'FontSize', options.FontSize, ...
    'LabelHorizontalAlignment', 'center', ...
    'LabelVerticalAlignment', 'bottom', ...
    'LabelOrientation', 'horizontal');
if ~wasHeld
    hold(axH, 'off');
end

H = struct('Cursor', cl, 'Epoch', x, 'TimeFormat', fmt, ...
    'Label', labelText, 'All', cl);
geo.internal.layout("register", axH, "timeCursor", @(~) []);
geo.internal.layout("setData", axH, "timeCursor", H);
end

% ======================================================================
function x = epochOf(epoch, fmt)
%EPOCHOF  One finite number on the time axis, whatever was handed in.
if ~isscalar(epoch)
    error('geo:timeCursor:EpochNotScalar', ...
        ['A cursor marks ONE instant and this is %s of them. Several ' ...
         'instants are several claims about where now is; draw the ' ...
         'one the frame is at.'], mat2str(size(epoch)));
end
x = geo.internal.timeScale("toAxes", fmt, epoch);
if ~isfinite(x)
    % %g, NOT string(x): string(NaN) is <missing>, which error() cannot
    % format, so the refusal became MATLAB:string:MissingNotSupported
    % and said nothing about cursors. Measured on the first smoke run.
    error('geo:timeCursor:EpochNotFinite', ...
        ['The epoch is %g. A cursor is a statement about when, and ' ...
         'there is no such instant.'], x);
end
end

function mustBeInView(x, axH)
%MUSTBEINVIEW  The refusal C11 and C12 earned, with their numbers in it.
xl = axH.XLim;
if x >= xl(1) && x <= xl(2)
    return
end
error('geo:timeCursor:EpochOutsideView', ...
    ['The epoch %.10g is outside this axes'' x limits [%.10g %.10g], ' ...
     'so the cursor would not be visible - and on automatic limits it ' ...
     'would not stay invisible either: a ConstantLine claims the x ' ...
     'limits whatever is asked of it, so the axis would rescale to ' ...
     'reach it (measured: a cursor at 500 on a view of [1 10] gives ' ...
     '[0 500], and XLimInclude = "off" does not undo it). Draw the ' ...
     'series that covers this epoch, or set XLim.'], x, xl(1), xl(2));
end

function labelText = labelFor(options, fmt, x)
%LABELFOR  The date beneath the line, or nothing, or a refusal.
%   R5 IN ONE FUNCTION. An omitted DateLabel is not a request for no
%   label and not a request for one: it means "date it if you can". An
%   explicit true is a request, so a convention that cannot be derived
%   is an error rather than a cursor that quietly says nothing.
stated = ~isempty(options.DateLabel) && logical(options.DateLabel);
if strlength(options.Label) > 0 && ~isempty(options.DateLabel)
    error('geo:timeCursor:LabelTwice', ...
        ['Label says the label is "%s" and DateLabel says it is the ' ...
         'date. Two statements of one fact are not resolved by ' ...
         'precedence here: give one of them.'], options.Label);
end
if strlength(options.Label) > 0
    labelText = options.Label;
    return
end
if ~isempty(options.DateLabel) && ~logical(options.DateLabel)
    labelText = "";
    return
end
if fmt == "" && ~stated
    labelText = "";
    return
end
when = geo.internal.timeScale("toDatetime", fmt, x);
fmtString = options.DateFormat;
if strlength(fmtString) == 0
    fmtString = "uuuu-MM";
end
when.Format = char(fmtString);
labelText = string(when);
end

function cl = reuseOrCreate(axH, x)
%REUSEORCREATE  The line this axes already has, or its first one.
%   REUSED, NOT REPLACED, and the 9x cost difference is why (measured:
%   2.6 ms against 24.2 ms). The handle comes out of the layout
%   registry, so nothing is found by tag - the Stage 0 audit bans that,
%   and a tag search finds whatever else carries the tag.
prior = geo.internal.layout("data", axH, "timeCursor");
if isstruct(prior) && isfield(prior, 'Cursor') && ...
        isscalar(prior.Cursor) && isvalid(prior.Cursor)
    cl = prior.Cursor;
    return
end
cl = xline(axH, x);
end
