function H = timeBands(axH, options)
%GEO.TIMEBANDS  Alternating period bands behind a time series.
%
%   SYNTAX
%     H = GEO.TIMEBANDS(AX)
%     H = GEO.TIMEBANDS(AX, Name, Value)
%
%   DESCRIPTION
%     Paints every other calendar period across a time axis, behind
%     everything drawn on it, so a reader can count years along the
%     series without reading a tick label. The reference film this was
%     built for alternates years; a decade is the same mechanism with a
%     different boundary.
%
%     BEHIND BY Z, NOT BY CALL ORDER, and that is measured rather than
%     assumed. A band drawn at z = -1 AFTER a line at z = 0 took 0 of
%     that line's 1610 pixels on the raster while adding 58490 of its
%     own, so the bands may be added to a figure that is already drawn.
%     Call order would have been the fragile answer: it survives until
%     somebody draws one more thing.
%
%     THE BANDS OUTLIVE THE LIMITS THEY WERE DRAWN UNDER. Each patch is
%     wider and taller than the view and carries XLimInclude = "off"
%     and YLimInclude = "off", so it neither drags the automatic limits
%     out to meet it nor stops covering the axes when the limits move
%     (measured: with the limits on automatic, a band from -1e4 covered
%     297 of 300 raster rows and still covered 298 of 300 after YLim
%     was changed, the axes' own limits unmoved at [1 10]). The
%     alternative - clipping each band to the limits of the moment -
%     would have been correct when drawn and wrong after the first zoom.
%
%     A BAND NARROWER THAN A POINT IS REFUSED. Three centuries of year
%     bands on a 400-point axis is 1.3 points each: a figure of grey
%     hatching, not of years. The width is measured against the box the
%     axes DRAWS in (GEO.INTERNAL.PLOTBOXPOINTS, PV-215), not against
%     Position, because data coordinates map onto the plot box.
%
%     THE CONVENTION IS THE AXES', NOT THIS CALL'S - see
%     GEO.INTERNAL.TIMESCALE. A year boundary cannot be found in the
%     numbers themselves, so TimeFormat says what they mean, once, and
%     GEO.TIMECURSOR on the same axes reads the same answer.
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes  Any axes.
%
%   OPTIONS
%     TimeFormat  ""   "datenum", "posixtime" or "decimalyear". Empty
%                 reads whatever the axes already states.
%     Period      ""   EMPTY (R5): "year" unless said otherwise.
%                 "year" | "decade". Refused together with Edges, which
%                 would state the same fact twice.
%     Edges       []   Period boundaries in the axes' own units, given
%                 rather than derived. Needs no convention: a caller
%                 who knows where the boundaries are has already
%                 answered the question TimeFormat asks.
%     Span        []   Empty: the axes' current x limits.
%     Color       []  Empty: the band ink in force (PV-233), which is
%                 [0.92 0.92 0.92] - pale enough to sit under a line
%                 without competing with it.
%     Alpha       1    Face alpha. 1 because the band is already pale;
%                 transparency over a white page only pales it further.
%     Parity      ""   EMPTY (R5): "odd". "odd" paints the first,
%                 third, fifth period of the span; "even" the others.
%     ZLevel      -1   Base z. Below GEO.SERIES' band (ZLevel - 0.1)
%                 and its line (ZLevel), which is what puts it behind.
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Bands       (1,:) Patch   One per painted period.
%          Edges       (1,:) double  Every boundary, as applied -
%                      derived or given, reported either way.
%          Period      (1,1) string  "year", "decade", or "" when the
%                      edges were given.
%          TimeFormat  (1,1) string  The convention in force, "" when
%                      the edges were given and none was needed.
%          Span        (1,2) double  As applied.
%          All         (1,:)
%
%   ACCURACY
%     The edges are the calendar's own, exactly: GEO.INTERNAL.TIMESCALE
%     round-trips 1 January of 2016 to 2020 to 0 s under "datenum" and
%     "posixtime", and under "decimalyear" the boundaries are integers.
%     Nothing here is interpolated.
%
%   ERRORS
%     Statement:
%       geo:timeBands:EdgesAndPeriod - Edges and Period both state
%                                      where the boundaries are
%       geo:timeBands:BadEdges       - fewer than two edges, or not
%                                      finite and strictly ascending
%       geo:timeBands:BadSpan        - a span that is not two
%                                      ascending finite numbers
%     Drawability:
%       geo:timeBands:BandsNarrowerThanAPoint - the narrowest band
%                                      would be under one point wide
%     Raised by GEO.INTERNAL.TIMESCALE and propagated:
%       geo:timeScale:BadFormat      - TimeFormat is not one of the
%                                      three conventions
%       geo:timeScale:FormatConflict - the axes states another one
%       geo:timeScale:FormatUnstated - the edges have to be derived and
%                                      no convention is known
%       geo:timeScale:BadPeriod      - not "year" or "decade"
%
%   EXAMPLE
%     ax = axes(figure);
%     geo.series(ax, T);
%     geo.timeBands(ax, TimeFormat = "datenum");
%     geo.timeCursor(ax, datetime(2017, 7, 1));
%
%   LIMITATIONS
%     Calendar periods only: a band every eleven days is an Edges list,
%     not a Period. One set of bands per axes - a second call replaces
%     the first, because the band count changes with the span and
%     stale bands are worse than none. The oversized patches extend
%     5000 times the view's height above and below it, which covers any
%     later zoom a reader would make and nothing beyond it.
%
%   See also GEO.TIMECURSOR, GEO.SERIES, GEO.TIMESERIES.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 27-Oct-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    options.TimeFormat (1,1) string = ""
    options.Period (1,1) string = ""
    options.Edges double = []
    options.Span double = []
    % EMPTY (R5, PV-233): the colour resolves through
    % GEO.INTERNAL.PAGESTYLE, which hands back today's literal unless a
    % page or an ink has been stated on this figure; a colour given
    % here is obeyed exactly, on any page.
    options.Color double = []
    options.Alpha (1,1) double {mustBeInRange(options.Alpha, 0, 1)} = 1
    options.Parity (1,1) string ...
        {mustBeMember(options.Parity, ["" "odd" "even"])} = ""
    options.ZLevel (1,1) double {mustBeFinite} = -1
end

options.Color = geo.internal.pageStyle("of", axH, "band", options.Color);
span = spanOf(options, axH);
[edges, period, fmt] = edgesOf(options, axH, span);
mustBeWideEnough(edges, span, axH);

prior = geo.internal.layout("data", axH, "timeBands");
if isstruct(prior) && isfield(prior, 'Bands')
    delete(prior.Bands(isvalid(prior.Bands)));
end

wasHeld = ishold(axH);
hold(axH, 'on');
bands = drawBands(axH, edges, span, options);
if ~wasHeld
    hold(axH, 'off');
end

H = struct('Bands', bands, 'Edges', edges, 'Period', period, ...
    'TimeFormat', fmt, 'Span', span, 'All', bands);
geo.internal.layout("register", axH, "timeBands", @(~) []);
geo.internal.layout("setData", axH, "timeBands", H);
end

% ======================================================================
function span = spanOf(options, axH)
%SPANOF  What stretch of time the bands have to cover.
span = options.Span;
if isempty(span)
    span = axH.XLim;
end
span = double(span(:)).';
if numel(span) ~= 2 || any(~isfinite(span)) || span(2) <= span(1)
    error('geo:timeBands:BadSpan', ...
        ['A span is two ascending finite numbers on the time axis, ' ...
         'and this is %s. An axes with nothing drawn on it has the ' ...
         'default limits, so draw the series first or give Span.'], ...
        mat2str(span, 8));
end
end

function [edges, period, fmt] = edgesOf(options, axH, span)
%EDGESOF  Given, or derived - and never both, which is the point.
%   TWO STATEMENTS OF ONE FACT ARE REFUSED rather than ordered by
%   precedence. Period defaults to EMPTY precisely so that "year" by
%   omission and "year" by request are distinguishable here (R5);
%   otherwise an Edges list would silently outrank a Period the caller
%   had deliberately named.
if ~isempty(options.Edges) && strlength(options.Period) > 0
    error('geo:timeBands:EdgesAndPeriod', ...
        ['Edges gives %d boundaries and Period says "%s" derives ' ...
         'them. Both state where the bands begin, and neither is ' ...
         'ranked above the other: give one.'], ...
        numel(options.Edges), options.Period);
end
if ~isempty(options.Edges)
    edges = double(options.Edges(:)).';
    if numel(edges) < 2 || any(~isfinite(edges)) || any(diff(edges) <= 0)
        error('geo:timeBands:BadEdges', ...
            ['Edges must be at least two finite numbers, strictly ' ...
             'ascending. This is %d value(s)%s.'], numel(edges), ...
            ascendingNote(edges));
    end
    period = "";
    % NO CONVENTION IS ASKED FOR, because none is needed: a caller who
    % can name the boundaries has already answered the question
    % TimeFormat exists to ask. Whatever the axes states stands.
    fmt = geo.internal.timeScale("of", axH);
    return
end
fmt = geo.internal.timeScale("resolve", axH, options.TimeFormat);
period = options.Period;
if strlength(period) == 0
    period = "year";
end
edges = geo.internal.timeScale("periodEdges", fmt, span, period);
end

function note = ascendingNote(edges)
%ASCENDINGNOTE  Say WHICH way it failed, not merely that it did.
note = "";
if numel(edges) >= 2 && any(diff(edges) <= 0)
    k = find(diff(edges) <= 0, 1);
    note = sprintf(', and edge %d (%.10g) does not come after edge %d (%.10g)', ...
        k + 1, edges(k + 1), k, edges(k));
end
end

function mustBeWideEnough(edges, span, axH)
%MUSTBEWIDEENOUGH  A band under a point wide is hatching, not a year.
box = geo.internal.plotBoxPoints(axH);
pointsPerUnit = box(3) / (span(2) - span(1));
narrowest = min(diff(edges)) * pointsPerUnit;
if narrowest >= 1
    return
end
error('geo:timeBands:BandsNarrowerThanAPoint', ...
    ['The narrowest of these %d bands would be %.3g points wide on ' ...
     'an axes %.1f points across, which is grey hatching rather than ' ...
     'a readable period. Use Period = "decade", give fewer Edges, or ' ...
     'draw a shorter span.'], numel(edges) - 1, narrowest, box(3));
end

function bands = drawBands(axH, edges, span, options)
%DRAWBANDS  Every other period, each one larger than the view.
%   COLLECTED AND JOINED ONCE: the painted count is not known until the
%   parity has been walked, and an array grown in a loop is F13.
yr = tallerThanTheView(axH);
first = 1 + double(options.Parity == "even");
idx = first:2:(numel(edges) - 1);
parts = cell(1, numel(idx));
for k = 1:numel(idx)
    i = idx(k);
    xs = [edges(i) edges(i + 1) edges(i + 1) edges(i)];
    ys = [yr(1) yr(1) yr(2) yr(2)];
    parts{k} = patch(axH, 'XData', xs, 'YData', ys, ...
        'ZData', options.ZLevel * ones(1, 4), ...
        'FaceColor', options.Color, 'FaceAlpha', options.Alpha, ...
        'EdgeColor', 'none', 'XLimInclude', 'off', ...
        'YLimInclude', 'off');
    % ZLIMINCLUDE IS LEFT ON while X and Y are off, and the raster is
    % the only reason: with it off as well, ZLim stayed at its default
    % [-1 1] and 291 of the series' 1037 pixels were painted over; with
    % it on, ZLim became [-1 0] and none were. Both ranges contain -1,
    % so why the two differ is not visible from outside the renderer -
    % which is exactly why this is settled by printing the figure and
    % guarded by a point that prints it again (theBandsDrawBehindThe
    % Series). The property went on in the first place to keep the
    % bands out of the limit calculation; z is the one limit they have
    % to be in, because z is the claim.
end
bands = [parts{:}];
if isempty(bands)
    bands = gobjects(1, 0);
end
% SPAN IS NOT USED TO CLIP, deliberately: the patches are allowed past
% the view because XLimInclude keeps them out of the limit calculation,
% and a band clipped to today's limits would be short tomorrow.
end

function yr = tallerThanTheView(axH)
%TALLERTHANTHEVIEW  A y range no later zoom will see the end of.
%   5000 TIMES THE HEIGHT, which covers a reader zooming out by three
%   orders of magnitude and stays far from the renderer's own clipping
%   range. A fixed huge number would not: it has to be in the data's
%   own scale to mean anything.
yl = axH.YLim;
height = yl(2) - yl(1);
if ~isfinite(height) || height <= 0
    height = 1;
end
centre = mean(yl);
if ~isfinite(centre)
    centre = 0;
end
yr = centre + [-1 1] * 5e3 * height;
end
