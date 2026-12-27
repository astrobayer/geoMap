function H = orbitProfile(axH, T, varargin)
%GEO.ORBITPROFILE  Along-track values against latitude, arc by arc.
%
%   SYNTAX
%     H = GEO.ORBITPROFILE(AX, T)
%     H = GEO.ORBITPROFILE(AX, T, Name, Value)
%
%   DESCRIPTION
%     Draws the observation of an orbit against where on the orbit it was
%     taken: against latitude, or against the argument of latitude. What
%     repeats with every revolution lies on top of itself there, which it
%     does not against time.
%
%     ASCENDING AND DESCENDING ARCS HAVE THEIR OWN COLOURS, because at
%     one latitude they are half a day of local time and half a
%     revolution apart. An error that depends on either shows as two
%     bundles.
%
%     ONE LINE PER DIRECTION, broken at the turns and at the gaps, so
%     that a month of arcs is two objects.
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes  Any axes; no basemap.
%     T    (1,:) struct  GEO.TRACKs carrying Obs. Time is used to find
%          the gaps and may be missing.
%
%   OPTIONS
%     Against      "latitude"  or "argument": the argument of latitude,
%                              0 to 360 degrees from the ascending node.
%     Inclination  []       Degrees, for "argument". Empty: the highest
%                           latitude, which needs a track that goes over
%                           its northernmost or southernmost point.
%     GapFactor    5        Passed to GEO.SPLITTRACKS as TimeGapFactor.
%     Offset       0        Added to Obs before drawing, for stacking.
%     Colors       [0.84 0.37 0; 0 0.45 0.7]  Ascending, descending. The
%                           two hold for readers who do not see red and
%                           green apart.
%     LineWidth    0.5
%     Key          true     The two words, each in its colour, in the
%                           upper corners of the axes.
%     FontName     ""  Empty: Helvetica.
%     FontSize     []  Empty: derived from the axes by
%                GEO.INTERNAL.TEXTSTYLE; a number is obeyed.
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Ascending   (1,1) Line
%          Descending  (1,1) Line
%          Key         (1,2) Text or empty
%          Inclination (1,1) double  Used for the argument; NaN against
%                      latitude.
%          All         (1,:)
%
%   ACCURACY
%     The drawn ordinate is Obs plus Offset, exactly, and the abscissa is
%     the track's own latitude, exactly. The argument of latitude is that
%     of a circular orbit; GEO.INTERNAL.ORBITARCS states what geodetic
%     latitudes and an estimated inclination cost.
%
%   ERRORS
%     Input:
%       geo:orbitProfile:NoObs - a track carries no Obs
%     Propagated:
%       geo:orbitArcs:InclinationUnknown - no track turns, and
%                                          Inclination is not given
%       geo:orbitArcs:InclinationTooLow  - the track goes higher
%
%   EXAMPLE
%     T = geo.track(lon, lat, Time = t, Obs = residual, Units = "nm/s");
%     geo.orbitProfile(axes, T, Against = "argument");
%
%   LIMITATIONS
%     It draws the samples and does not average them.
%
%   See also GEO.ORBITDIAGRAM, GEO.SPLITTRACKS, GEO.SERIES, GEO.TRACK.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 27-Dec-2026 | Claude (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    T (1,:) struct
end
arguments (Repeating)
    varargin
end
options = geo.internal.optionsEntry("orbitProfile", string.empty, varargin);
[options.FontSize, options.FontName] = geo.internal.textStyle(axH, "annotation", ...
    FontSize = options.FontSize, FontName = options.FontName);
T = arrayfun(@geo.track, T);
if any(arrayfun(@(s) isempty(s.Obs), T))
    error('geo:orbitProfile:NoObs', ...
        'A profile needs Obs on every track. Build them with Obs = .');
end

isArgument = options.Against == "argument";
A = geo.internal.orbitArcs(T, "arcs", Argument = isArgument, ...
    Inclination = options.Inclination, GapFactor = options.GapFactor);
if isArgument
    x = A.Argument;
else
    x = A.Latitude;
end

both = gobjects(1, 2);
wanted = [1 -1];
for k = 1:2
    y = A.Obs + options.Offset;
    y(A.Direction ~= wanted(k)) = NaN;
    both(k) = line('Parent', axH, 'XData', x, 'YData', y, ...
        'Color', options.Colors(k, :), 'LineWidth', options.LineWidth);
end
key = gobjects(1, 0);
if options.Key
    key = [cornerWord(axH, "ascending", 0.02, 'left', options.Colors(1, :), options), ...
        cornerWord(axH, "descending", 0.98, 'right', options.Colors(2, :), options)];
end
labelAxes(axH, isArgument, max(abs(A.Latitude)), T(1).Units);

H = struct('Ascending', both(1), 'Descending', both(2), 'Key', key, ...
    'Inclination', A.Inclination, 'All', [both key]);
end

% ======================================================================
function h = cornerWord(axH, word, x, side, colour, options)
%CORNERWORD  One word of the key, in the colour it explains.
h = text('Parent', axH, 'Units', 'normalized', 'Position', [x 0.98 0], ...
    'String', char(word), 'Color', colour, 'HorizontalAlignment', side, ...
    'VerticalAlignment', 'top', 'FontName', char(options.FontName), ...
    'FontSize', options.FontSize);
end

function labelAxes(axH, isArgument, highest, units)
%LABELAXES  Degrees at the quarters, and labels the caller has not written.
%   The whole range where the orbit covers most of it. A regional track
%   keeps the limits MATLAB finds.
if isArgument
    axH.XLim = [0 360];
    axH.XTick = 0:90:360;
    name = ['argument of latitude (' char(176) ')'];
else
    if highest > 60
        axH.XLim = [-90 90];
        axH.XTick = -90:30:90;
    end
    name = ['latitude (' char(176) ')'];
end
if isempty(axH.XLabel.String)
    axH.XLabel.String = name;
end
if isempty(axH.YLabel.String)
    axH.YLabel.String = char(units);
end
end
