function out = dataRect(axH, rect, to)
%GEO.INTERNAL.DATARECT  A rectangle between data units and figure points.
%
%   SYNTAX
%     out = GEO.INTERNAL.DATARECT(axH, rect, "points")
%     out = GEO.INTERNAL.DATARECT(axH, rect, "data")
%
%   DESCRIPTION
%     The layout's obstacle registry speaks figure points, because a
%     colorbar and an inset live there; a scale bar and a north arrow
%     are placed in DATA units, because they draw into the map. Both
%     must publish their footprint to the one registry and read the
%     others' from it (PV-169b), so one conversion is the authority for
%     both directions - through GEO.INTERNAL.PLOTBOXPOINTS and the
%     axes' limits. The limits span the box the axes DRAWS in, not the
%     rectangle it was given: under `axis equal` the two differ, and until
%     6.1.0 this function used the second (PV-275).
%
%   INPUTS
%     axH   (1,1) Axes
%     rect  (1,4) double  [x y w h] in the FROM units.
%     to    (1,1) string  "points" or "data": the units to return.
%
%   OUTPUTS
%     out   (1,4) double  The same rectangle in the TO units.
%
%   ACCURACY
%     Exact to the arithmetic: a scale and an offset per axis. Round
%     trip is the identity to roundoff, asserted.
%
%   ERRORS
%     Codes:
%       MATLAB:validators:mustBeMember - TO is neither unit
%
%   EXAMPLE
%     pt = geo.internal.dataRect(ax, [0 0 1 1], "points");
%
%   See also GEO.INTERNAL.PLOTBOXPOINTS, GEO.INTERNAL.AVOIDRECTCOLLISIONS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 04-Sep-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    rect (1,4) double
    to (1,1) string {mustBeMember(to, ["points" "data"])}
end

p = geo.internal.plotBoxPoints(axH);
xl = axH.XLim;
yl = axH.YLim;
sx = p(3) / (xl(2) - xl(1));                 % points per data unit, x
sy = p(4) / (yl(2) - yl(1));
if to == "points"
    out = [p(1) + (rect(1) - xl(1)) * sx, p(2) + (rect(2) - yl(1)) * sy, ...
           rect(3) * sx, rect(4) * sy];
else
    out = [xl(1) + (rect(1) - p(1)) / sx, yl(1) + (rect(2) - p(2)) / sy, ...
           rect(3) / sx, rect(4) / sy];
end
end
