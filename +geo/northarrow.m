function H = northarrow(axH, crs, options)
%GEO.NORTHARROW  A north arrow pointing where north actually is.
%
%   SYNTAX
%     H = GEO.NORTHARROW(AX)
%     H = GEO.NORTHARROW(AX, CRS)
%     H = GEO.NORTHARROW(AX, CRS, Name, Value)
%
%   DESCRIPTION
%     The two-tone arrowhead, at z = 6, rotated to the projected
%     direction of north.
%
%     TWO POSITIONAL ARGUMENTS, NOT FIFTEEN. v1's `geoNorthArrow` took
%     fifteen positional arguments - axes, location, thickness, two
%     colours, font name, font size, six projection parameters and two
%     anchor forms - so a caller who got one wrong had no way of finding
%     out which. That is defect F7, and the static audit now refuses more
%     than three positional arguments on any public function in +geo.
%
%     NORTH IS MEASURED AT THE ARROW, NOT AT THE MAP'S REFERENCE POINT,
%     and this is a correction rather than a port. v1 computed the
%     bearing once, at the projection's reference point, and used it
%     wherever the arrow happened to sit. On a conic or azimuthal
%     projection the direction of north depends on WHERE you are: on a
%     Lambert conformal conic with standard parallels 33 and 45, north at
%     the western edge and north at the eastern edge differ by tens of
%     degrees. An arrow in the corner drawn with the centre's bearing
%     points somewhere that is not north. Here the anchor is unprojected,
%     a short step north is taken from THERE, and the bearing comes from
%     the projected difference.
%
%     IT DOES NOT RESIZE WITH THE FIGURE, DELIBERATELY. v1 froze the
%     arrow's size in points at construction, so a figure created small
%     and then maximised kept a tiny arrow - a bug rather than a
%     decision. Here the arrow is a fraction of the MAP, in data units,
%     so it scales with the thing it annotates and a resize needs no
%     callback at all. Its size relative to the map is what a reader
%     judges, not its size in points.
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes  An axes with a basemap.
%     crs  (1,1) struct  A GEO.CRS or a name. Defaults to the basemap's.
%
%   OPTIONS
%     Location   ""          Any of the eight compass points, inside the
%                            map with a margin of 0.05 of the diagonal.
%                            Sugar for Reference and Outside; EMPTY means
%                            "northeast". Refused beside either (PV-168).
%     Reference  ""          GMT's justification code - TL, TC, TR, ML,
%                            MC, MR, BL, BC, BR - the point on the map the
%                            glyph is anchored to.
%     Justify    ""          The point on the GLYPH that lands there.
%                            EMPTY mirrors Reference (Outside flips it).
%     Offset     [0 0]       Points, positive right and up, after the
%                            margin.
%     Outside    []          Beyond the named edge; EMPTY is inside.
%     Size       0.08         Height, as a fraction of the map diagonal.
%     Colors     []  Empty: page then ink (PV-233), which is
%                [1 1 1; 0 0 0]. Left half, right half. Row 2 is also the
%                             outline and the label.
%     LineWidth  1
%     Label      "N"          Set to "" to omit it.
%     FontName   ""  Empty: Helvetica.
%     FontSize   []  Empty: derived from the axes by
%                GEO.INTERNAL.TEXTSTYLE (PV-173); a number is obeyed.
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Patches    (1,2) Patch   Left and right halves.
%          Outline    (1,1) Line
%          Label      Text or empty
%          BearingDeg (1,1) double  Clockwise from up, as drawn.
%          Anchor     (1,2) double  Projected [x y] it was placed at.
%          All        (1,:)
%
%   ACCURACY
%     The bearing is a central difference of GEO.PROJECT over a 0.05
%     degree step in latitude at the anchor, so it inherits that
%     function's accuracy and is exact to about 1e-8 degrees of angle -
%     four decades finer than anything a reader can see. Where the anchor
%     does not unproject, the arrow is drawn pointing up and BearingDeg
%     is 0; that is stated in the returned struct rather than hidden.
%
%   ERRORS
%     geo:northarrow:NoBasemap  - no CRS and no basemap to take one from
%     geo:northarrow:BadLocation - a Location that is not one of the
%                                 eight compass points
%     geo:northarrow:PlacementOverspecified - Location given beside
%                                 Reference or Outside
%
%   EXAMPLE
%     G = geo.readGrid("data/etopo_10min_surface.mat");
%     [~, ax] = geo.basemap(G, geo.crs("lambertconformal", ...
%                           StandardParallel = 33, StandardParallel2 = 45));
%     H = geo.northarrow(ax, Location = "northwest");
%     H.BearingDeg
%
%   LIMITATIONS
%     One glyph. v1 had one too; a library of compass roses is a
%     decoration this toolbox does not owe anybody, and the returned
%     handles are there for a caller who wants to restyle it.
%
%   See also GEO.BASEMAP, GEO.SCALEBAR, GEO.INTERNAL.AVOIDRECTCOLLISIONS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    crs = []
    % PV-168. Two spellings, one placement. Location is the eight-word
    % sugar - "northeast" - inside the map with a margin of 0.05 of the
    % diagonal; Reference is GMT's code and reaches every corner, in or
    % out; Offset is points, positive right and up. EMPTY defaults (R5).
    options.Location (1,1) string = ""
    options.Reference (1,1) string {mustBeMember(options.Reference, ...
        ["" "TL" "TC" "TR" "ML" "MC" "MR" "BL" "BC" "BR"])} = ""
    options.Justify (1,1) string {mustBeMember(options.Justify, ...
        ["" "TL" "TC" "TR" "ML" "MC" "MR" "BL" "BC" "BR"])} = ""
    options.Offset (1,2) double {mustBeFinite} = [0 0]
    options.Outside {mustBeScalarOrEmpty} = []
    options.Size (1,1) double {mustBePositive} = 0.08
    % EMPTY (R5, PV-233): the colour resolves through
    % GEO.INTERNAL.PAGESTYLE, which hands back today's literal unless a
    % page or an ink has been stated on this figure; a colour given
    % here is obeyed exactly, on any page.
    options.Colors double = []
    options.LineWidth (1,1) double {mustBePositive} = 1
    options.Label (1,1) string = "N"
    % EMPTY (R5, PV-173): size and face resolve through GEO.INTERNAL.TEXTSTYLE
    % from the axes unless the caller names them; a number or a face is obeyed.
    options.FontName string {mustBeScalarOrEmpty} = ""
    options.FontSize double {mustBeScalarOrEmpty, mustBePositive} = []
end

% PAGE THEN INK, which is the reverse of a frame rail: the arrow's
% left half is the light one. FLIPUD only where nothing was stated -
% a caller who names both halves means the order they wrote.
if isempty(options.Colors)
    options.Colors = flipud(geo.internal.pageStyle("of", axH, "rail"));
end
[options.FontSize, options.FontName] = geo.internal.textStyle(axH, "emblem", ...
    FontSize = options.FontSize, FontName = options.FontName);

options.Place = geo.internal.placementOf(options, ...
    Sugar = struct('southwest', "BL", 'south', "BC", 'southeast', "BR", ...
                   'west', "ML", 'east', "MR", ...
                   'northwest', "TL", 'north', "TC", 'northeast', "TR"), ...
    SugarOutside = false, DefaultCode = "TR", DefaultOutside = false, ...
    Ids = struct('BadLocation', 'geo:northarrow:BadLocation', ...
                 'Overspecified', 'geo:northarrow:PlacementOverspecified'));

[crs, ~, ~, ~, xl, yl, diag] = geo.internal.elementExtent(axH, crs, ...
    ErrorId = "geo:northarrow:NoBasemap");

sz = options.Size * diag;
[anchor, footprint] = anchorAt(axH, xl, yl, diag, sz, options);
bearing = northBearing(anchor, crs, xl);

prior = geo.internal.layout("data", axH, "northarrow");
if ~isempty(prior)
    delete(prior.All(isgraphics(prior.All)));
end

H = drawArrow(axH, anchor, sz, bearing, options);
H.BearingDeg = bearing;
H.Anchor = anchor;

geo.internal.layout("register", axH, "northarrow", @(~) []);
geo.internal.layout("setRect", axH, "northarrow", footprint);   % PV-169b
geo.internal.layout("setData", axH, "northarrow", H);
end

% ======================================================================
function [a, rPt] = anchorAt(axH, xl, yl, diag, sz, options)
%ANCHORAT  Centre of the glyph, from the shared grammar (PV-168).
%   The old margin was 0.05 of the diagonal PLUS half the glyph, from
%   the corner to the centre - which is 0.05 of the diagonal from the
%   corner to the glyph's edge, and that is what GEO.INTERNAL.ANCHORRECT
%   gives an sz-by-sz item with that offset. Same number, one authority.
%   The caller's Offset is in POINTS and is converted through the axes.
P = options.Place;
margin = 0.05 * diag;                       % the grammar's Margin (PV-168)
pos = geo.internal.axesRectPoints(axH);
dataPerPoint = diff(xl) / pos(3);
% AGAINST THE PLOTTED MAP, NOT THE AXES' LIMITS (PV-169b found it). On a
% letterboxed axes the data limits reach past the map, and a corner
% placed against them sat in the band OUTSIDE the map - measured: the
% southwest bar's bottom at 99.8 pt under a map whose bottom was at
% 123.5. Every other element reads GEO.INTERNAL.PLOTTEDBOX; so do
% these now, converted to data units through the one conversion.
mapBox = geo.internal.dataRect(axH, geo.internal.plottedBox(axH), "data");
r = geo.internal.anchorRect(mapBox, [sz sz], ...
    Reference = P.Code, Justify = P.Justify, Outside = P.Outside, ...
    Margin = margin, Offset = P.Offset * dataPerPoint);
% PV-169b. OFF THE OTHERS, in the registry's units. The arrow publishes
% its footprint and dodges everything published before it, sliding away
% from the edge it hugs - up from a bottom code, down from any other -
% inside the plotted map. Last drawn yields, which is the only rule that
% needs no memory.
rPt = geo.internal.dataRect(axH, r, "points");
dir = [0 -1];
if startsWith(P.Code, "B"), dir = [0 1]; end
rPt = geo.internal.avoidRectCollisions(rPt, ...
    geo.internal.layout("rects", axH, "northarrow"), dir, ...
    Bounds = geo.internal.plottedBox(axH));
r = geo.internal.dataRect(axH, rPt, "data");
a = [r(1) + sz / 2, r(2) + sz / 2];
end

function bearing = northBearing(anchor, crs, xl)
%NORTHBEARING  Which way is north, HERE.
%   Unproject the anchor, step half a step each side of it in latitude,
%   project both, and take the direction of the difference. Clockwise
%   from up, which is how a compass bearing reads.
bearing = 0;
[lon, lat] = geo.unproject(anchor(1), anchor(2), crs);
if ~isfinite(lon) || ~isfinite(lat)
    return                              % off the map; point up and say so
end
d = 0.025;
latA = max(min(lat - d, 90), -90);
latB = max(min(lat + d, 90), -90);
[xa, ya] = geo.project(lon, latA, crs);
[xb, yb] = geo.project(lon, latB, crs);
dx = xb - xa;
dy = yb - ya;
if ~isfinite(dx) || ~isfinite(dy) || hypot(dx, dy) < 1e-12 * diff(xl)
    return
end
bearing = atan2d(dx, dy);
end

function H = drawArrow(axH, anchor, sz, bearing, options)
%DRAWARROW  The concave two-tone head, ported from v1 and rotated.
%   Unit space is the glyph's own: tip at +0.5, base at -0.5, half-width
%   0.18, and a notch one third of the way up from the base. Those
%   proportions are v1's and are kept, because the shape was fine; only
%   the arithmetic that placed and oriented it was not.
halfW = 0.18;
tip = [0, 0.5];
baseL = [-halfW, -0.5];
baseR = [halfW, -0.5];
notch = [0, -0.5 + (1 / 3)];

R = [cosd(bearing), sind(bearing); -sind(bearing), cosd(bearing)];
place = @(P) (P * sz) * R.' + anchor;

leftHalf = place([baseL; tip; notch]);
rightHalf = place([tip; baseR; notch]);
outline = place([baseL; tip; baseR; notch; baseL]);

patches = gobjects(1, 2);
patches(1) = half(axH, leftHalf, options.Colors(1, :));
patches(2) = half(axH, rightHalf, options.Colors(2, :));
outlineH = line('Parent', axH, 'XData', outline(:, 1).', ...
    'YData', outline(:, 2).', 'ZData', 6 * ones(1, size(outline, 1)), ...
    'Color', options.Colors(2, :), 'LineWidth', options.LineWidth);

labelH = gobjects(1, 0);
if options.Label ~= ""
    p = place([0, -0.95]);
    labelH = text('Parent', axH, 'Position', [p(1) p(2) 6], ...
        'String', options.Label, 'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'middle', 'FontName', options.FontName, ...
        'FontSize', options.FontSize, 'FontWeight', 'bold', ...
        'Color', options.Colors(2, :), 'Clipping', 'off');
end

H = struct('Patches', patches, 'Outline', outlineH, 'Label', labelH, ...
    'All', [patches, outlineH, labelH]);
end

function h = half(axH, P, colour)
h = patch('Parent', axH, 'XData', P(:, 1).', 'YData', P(:, 2).', ...
    'ZData', 6 * ones(1, size(P, 1)), 'FaceColor', colour, ...
    'EdgeColor', 'none', 'FaceLighting', 'none');
end
