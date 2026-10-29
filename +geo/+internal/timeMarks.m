function [bands, cursor] = timeMarks(axH, options)
%GEO.INTERNAL.TIMEMARKS  The time elements a series axes can carry.
%
%   SYNTAX
%     [BANDS, CURSOR] = GEO.INTERNAL.TIMEMARKS(AX, OPTIONS)
%
%   DESCRIPTION
%     Declares GEO.TIMEBANDS and GEO.TIMECURSOR on an axes that has
%     already been filled, and draws nothing itself.
%
%     THE ORDER IS THE ANSWER THIS FUNCTION EXISTS TO STATE, and both
%     halves of it were measured rather than assumed (R-074). The bands
%     take their span from the axes' x limits, so they have to be drawn
%     after the data that set them; the cursor REFUSES an epoch outside
%     those limits, for the same reason. Called before the series, both
%     would be describing an empty axes - the bands would paint the
%     factory [0 1] and the cursor would refuse every real epoch.
%
%     AND THE CONVENTION COMES BEFORE BOTH. Because the bands draw
%     first, a TimeFormat given only in CursorOptions reached the axes
%     too late to be read - measured: GEO.TIMEBANDS refused with
%     geo:timeScale:FormatUnstated inside a film whose cursor had been
%     told the answer. Which of the two elements a caller happens to
%     tell is not a fact about their figure, so the statement is lifted
%     out of both and made to the axes here, once.
%
%     IT IS A SEPARATE FILE FOR THE REASON GEO.INTERNAL.PANELSHAREDLIMITS
%     IS. GEO.TIMESERIES is an L4 front with a 200 executable line
%     budget and stood at 183 when PV-234 needed room in it for this.
%     Deciding WHICH time marks an axes carries is not orchestration of
%     a figure's z-order; it is one small rule about two elements, and
%     it moves out so the front stays a declaration (F8).
%
%   INPUTS
%     axH      (1,1) matlab.graphics.axis.Axes  A filled series axes.
%     options  (1,1) struct  GEO.TIMESERIES' resolved options. Four
%              fields are read: Bands and BandOptions, Cursor and
%              CursorOptions. EMPTY draws nothing (R5), so a call that
%              says nothing about time marks is indistinguishable from
%              today's.
%
%   OUTPUTS
%     bands   (1,:) struct  GEO.TIMEBANDS' report, or an empty struct
%                           array when none was asked for.
%     cursor  (1,:) struct  GEO.TIMECURSOR's report, or empty.
%
%   ACCURACY
%     Not applicable: nothing is computed here. Every number in either
%     report is the element's own, and both carry their own ACCURACY
%     claims - the cursor's epoch is exact in axes units and the bands'
%     edges are the calendar's.
%
%   ERRORS
%     (none raised here) The elements and the time-scale authority
%     validate what they were given and raise their own documented
%     identifiers, which propagate undisguised:
%       geo:timeCursor:EpochOutsideView
%       geo:timeCursor:EpochNotFinite
%       geo:timeScale:BadFormat
%       geo:timeScale:FormatConflict
%       geo:timeScale:FormatUnstated
%       geo:timeBands:EdgesAndPeriod
%     among others. A front restating a callee's refusals is how two
%     error tables drift apart (R1).
%
%   EXAMPLE
%     [H.Bands, H.Cursor] = geo.internal.timeMarks(axH, options);
%
%   LIMITATIONS
%     One of each. A second cursor would be a second claim about where
%     "now" is, which GEO.TIMECURSOR itself refuses by moving the first
%     one instead.
%
%   See also GEO.TIMESERIES, GEO.TIMECURSOR, GEO.TIMEBANDS,
%   GEO.INTERNAL.TIMESCALE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Oct-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    options (1,1) struct
end

bands = struct([]);
cursor = struct([]);
% THE CONVENTION IS STATED ONCE, HERE, BEFORE EITHER ELEMENT DRAWS - and
% that is a measured repair, not a tidy-up. The bands are drawn first,
% so a TimeFormat given only in CursorOptions reached the axes too late
% and GEO.TIMEBANDS refused the figure with geo:timeScale:FormatUnstated
% while the cursor beside it knew the answer perfectly well. Which
% element a caller happens to tell is not a fact about their figure.
% Whichever struct carries it states it to the one authority here; a
% second, DIFFERENT statement is still refused, by that authority, when
% the element registers its own.
fmt = statedFormat(options);
if strlength(fmt) > 0
    geo.internal.timeScale("resolve", axH, fmt);
end
% BANDS FIRST, because they go behind: GEO.TIMEBANDS paints at a Z below
% the series and the cursor sits on top of it.
if ~isempty(options.Bands) && logical(options.Bands)
    nv = namedargs2cell(options.BandOptions);
    bands = geo.timeBands(axH, nv{:});
end
% NOT A LOGICAL TEST: the cursor's option carries the epoch itself, so
% an empty one is "no cursor" and a 0 is midnight on 31 December 1 BC
% under datenum. Only emptiness means nothing was said (R5).
if ~isempty(options.Cursor)
    nv = namedargs2cell(options.CursorOptions);
    cursor = geo.timeCursor(axH, options.Cursor, nv{:});
end
end

% ======================================================================
function fmt = statedFormat(options)
%STATEDFORMAT  The convention, from whichever element's options say it.
%   NOT a precedence rule: it finds the one statement there is, so that
%   the axes carries it before the first element needs it. Two different
%   statements survive to be refused by GEO.INTERNAL.TIMESCALE, which is
%   the only thing that may arbitrate them.
fmt = "";
for s = {options.BandOptions, options.CursorOptions}
    if isfield(s{1}, 'TimeFormat') && strlength(string(s{1}.TimeFormat)) > 0
        fmt = string(s{1}.TimeFormat);
        return
    end
end
end
