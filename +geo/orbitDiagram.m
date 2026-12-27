function H = orbitDiagram(axH, T, varargin)
%GEO.ORBITDIAGRAM  Along-track values over time and argument of latitude.
%
%   SYNTAX
%     H = GEO.ORBITDIAGRAM(AX, T)
%     H = GEO.ORBITDIAGRAM(AX, T, Name, Value)
%
%   DESCRIPTION
%     Time runs to the right, the argument of latitude upwards from the
%     ascending node, and the colour is the observation. Every revolution
%     is one steep line, and a month of them is an image. This is how
%     residuals of an inter-satellite range rate or of an accelerometer
%     are read: what is fixed to the orbit is a horizontal band, what is
%     fixed to an epoch a vertical one, and what follows the Earth's
%     shadow or a tide is slanted.
%
%     THE SAMPLES THEMSELVES ARE DRAWN, not bins of them, so nothing is
%     averaged and no bin width has to be chosen. A line is as wide as
%     the distance between two revolutions, and that follows the axes
%     when its size changes.
%
%     THE COLOURS are the track's own, as in GEO.OVERLAYTRACK: symmetric
%     about zero, in "vik".
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes  Any axes; no basemap.
%     T    (1,:) struct  GEO.TRACKs carrying Obs and Time. A datetime
%          Time gives a dated axis (GEO.SERIES).
%
%   OPTIONS
%     CLim         []       Empty: GEO.SYMMETRICLIMITS of Obs.
%     Colormap     []       Nx3. Empty: "vik".
%     Inclination  []       Degrees. Empty: the highest latitude, which
%                           needs a track that goes over its northernmost
%                           or southernmost point.
%     GapFactor    5        Passed to GEO.SPLITTRACKS as TimeGapFactor.
%     LineWidth    []       Points. Empty: the distance between two
%                           revolutions, but at least 0.5.
%     Colorbar     true     GEO.NATIVECOLORBAR beside the axes.
%     Label        ""       The bar's label. Empty: the track's Units.
%     FontName     ""  Empty: Helvetica.
%     FontSize     []  Empty: derived from the axes by
%                GEO.INTERNAL.TEXTSTYLE; a number is obeyed.
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Strip       (1,1) Surface  All revolutions, NaN between them.
%          Bar         (1,1) ColorBar or empty
%          CLim        (1,2) double
%          Period      (1,1) double   One revolution in units of the time
%                      axis; NaN below two ascending nodes.
%          Inclination (1,1) double   Given or found, degrees.
%          All         (1,:)
%
%   ACCURACY
%     Time and colour are the samples', exactly. The argument of latitude
%     is that of a circular orbit; GEO.INTERNAL.ORBITARCS states what
%     geodetic latitudes and an estimated inclination cost.
%
%   ERRORS
%     Input:
%       geo:orbitDiagram:NoTime - a track carries no Time
%       geo:orbitDiagram:NoObs  - a track carries no Obs
%     Propagated:
%       geo:orbitArcs:InclinationUnknown - no track turns, and
%                                          Inclination is not given
%       geo:orbitArcs:InclinationTooLow  - the track goes higher
%       geo:timeScale:BadTrackTime       - Time is a duration
%
%   EXAMPLE
%     T = geo.track(lon, lat, Time = t, Obs = residual, Units = "nm/s");
%     geo.orbitDiagram(axes, T, Inclination = 89);
%
%   LIMITATIONS
%     One diagram per axes; a second call replaces the first. Where two
%     revolutions are less than 0.5 points apart they cover each other -
%     about 40 days of GRACE on a page 17 cm wide.
%
%   See also GEO.ORBITPROFILE, GEO.OVERLAYTRACK, GEO.SPLITTRACKS,
%   GEO.NATIVECOLORBAR.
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
options = geo.internal.optionsEntry("orbitDiagram", string.empty, varargin);
T = arrayfun(@geo.track, T);
if any(arrayfun(@(s) isempty(s.Time), T))
    error('geo:orbitDiagram:NoTime', ...
        'The diagram has a time axis. Build every track with Time = .');
end
if any(arrayfun(@(s) isempty(s.Obs), T))
    error('geo:orbitDiagram:NoObs', ...
        'The colour is Obs. Build every track with Obs = .');
end
isDated = isdatetime(T(1).Time);
T = arrayfun(@(s) geo.internal.timeScale("track", axH, s), T);
A = geo.internal.orbitArcs(T, "revolutions", Inclination = options.Inclination, ...
    GapFactor = options.GapFactor);

prior = geo.internal.layout("data", axH, "orbitDiagram");
if ~isempty(prior)
    delete(prior.All(isgraphics(prior.All)));
end
cLim = options.CLim;
if isempty(cLim), cLim = geo.symmetricLimits(A.Obs); end
cmap = options.Colormap;
if isempty(cmap), cmap = geo.colormaps("get", "vik", 256); end

x = A.Time;
x(isnan(A.Obs)) = NaN;                  % no value, no colour, no line
revolutions = surface('Parent', axH, 'XData', [x; x], 'YData', [A.Argument; A.Argument], ...
    'ZData', zeros(2, numel(x)), 'CData', [A.Obs; A.Obs], 'FaceColor', 'none', ...
    'EdgeColor', 'interp', 'FaceLighting', 'none');
axH.Colormap = cmap;
axH.CLim = cLim;
axH.YLim = [0 360];
axH.YTick = 0:90:360;
if isempty(axH.YLabel.String)
    axH.YLabel.String = ['argument of latitude (' char(176) ')'];
end
if isDated
    geo.internal.timeScale("ruler", axH);
elseif axH.XLimMode == "auto"
    axH.XLimitMethod = 'tight';
end
colourBar = drawBar(axH, T(1).Units, options);

H = struct('Strip', revolutions, 'Bar', colourBar, 'CLim', cLim, 'Period', periodOf(A), ...
    'Inclination', A.Inclination, 'All', [revolutions colourBar]);
if isempty(options.LineWidth)
    fitWidth(axH, H);
    geo.internal.layout("register", axH, "orbitDiagram", @(a) fitWidth(a, H));
else
    revolutions.LineWidth = options.LineWidth;
    geo.internal.layout("register", axH, "orbitDiagram", @(~) []);
end
geo.internal.layout("setData", axH, "orbitDiagram", H);
end

% ======================================================================
function colourBar = drawBar(axH, units, options)
%DRAWBAR  MATLAB's own bar, which moves the axes aside for itself.
colourBar = gobjects(1, 0);
if ~options.Colorbar
    return
end
label = options.Label;
if label == "", label = string(units); end
B = geo.nativeColorbar(axH, Location = "eastoutside", Label = label, ...
    FontName = options.FontName, FontSize = options.FontSize);
colourBar = B.Bar;
end

function p = periodOf(A)
%PERIODOF  The median time from one ascending node to the next.
%   A NaN column separates revolutions, so a node is where the argument
%   starts again below the value it ended on. The median, because a gap
%   makes one of the intervals long.
ok = isfinite(A.Argument);
t = A.Time(ok);
p = median(diff(t(find(diff(A.Argument(ok)) < -180) + 1)));
end

function fitWidth(axH, H)
%FITWIDTH  Neighbouring revolutions touch.
if ~isvalid(H.Strip)
    return
end
width = 1.5;                            % one revolution: a line to look at
if isfinite(H.Period)
    rect = geo.internal.axesRectPoints(axH);
    width = H.Period / diff(axH.XLim) * rect(3);
end
% 0.5 pt is the thinnest line journals print. 30 pt keeps the ends of a
% two-revolution record inside the axes.
H.Strip.LineWidth = min(max(width, 0.5), 30);
end
