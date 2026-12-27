function S = gmtScript(G, varargin)
%GEO.GMTSCRIPT  geo.map's call, compiled to a GMT script - no GMT needed.
%
%   SYNTAX
%     S = GEO.GMTSCRIPT(G)
%     S = GEO.GMTSCRIPT(G, CRS)
%     S = GEO.GMTSCRIPT(LON, LAT, Z, CRS = ...)
%     S = GEO.GMTSCRIPT(..., Name, Value)
%
%   DESCRIPTION
%     Takes exactly what GEO.MAP takes - a grid, a CRS, and one option per
%     element that is false, true or a struct of that element's own
%     name-value pairs - and returns the GMT 6 modern-mode script that
%     draws the same map, with the two data files it reads. Nothing is
%     drawn and GMT is not needed; GEO.GMTRENDER runs the script. D-072.
%
%       geo.map(G, crs, Graticule = struct(StepLon = 30), Title = "EWH")
%       S = geo.gmtScript(G, crs, Graticule = struct(StepLon = 30), Title = "EWH");
%       file = geo.gmtRender(S);
%
%     WHY COMPILE AND RUN ARE TWO FUNCTIONS. Every claim this file makes
%     can then be tested on a machine without GMT, and the script is an
%     artefact in its own right: a reader can copy it, diff it, and rerun
%     it without MATLAB.
%
%     GEOMAP RESOLVES, GMT IS TOLD. The colour limits
%     (GEO.INTERNAL.RESOLVECLIM), the colormap (as explicit colours, never
%     a GMT palette name), the graticule interval (GEO.NICETICKS), the
%     colour-bar arrows and every placement (GEO.INTERNAL.PLACEMENTOF
%     through GEO.INTERNAL.PLACEMENTSUGAR) are decided by geoMap's own
%     rules and written into the script as numbers, so GMT applies no
%     rule of its own where geoMap has one. The SHADING is the exception:
%     geoMap's hillshade is not GMT's, so a shaded basemap is drawn with
%     GMT's illumination and a warning says so. By default only a grid
%     that carries Topo is shaded, as in GEO.BASEMAP; where Topo is not
%     the field itself GMT has no equivalent, and the script is unshaded.
%
%     REFUSE, DON'T DROP (R4). An element or a field this file cannot
%     express raises an error naming it. A GMT figure that silently lost
%     the stippling the native one had would be worse than no GMT figure.
%     Two refusals are GMT's limits rather than this file's, each
%     measured on 6.5.0 and 6.7.0:
%       - equalearth: GMT has no native code; the PROJ string projects
%         (oracle O24) but GMT cannot clip a coastline to it.
%       - a north arrow on a whole-world pseudocylindrical or azimuthal
%         map: GMT orients its rose by inverse-projecting the rose's own
%         position, and those frames have their corners OFF the globe -
%         Robinson aborts on a NaN, Mollweide draws an arrow that points
%         at nothing.
%
%     OBLIQUE MERCATOR IS DRAWN, and it is the one projection whose
%     REGION is not its extent (PV-248). GMT reads a lon/lat -R in the
%     ROTATED system for -JO, so the extent is translated into GMT's
%     corner form, -R<ll>/<ur>+r: the two GEOGRAPHIC corners of the
%     PROJECTED rectangle, which is the rectangle geoMap itself draws.
%     The lon/lat form is not a worse map here, it is a different one -
%     measured, it put the centre of a Europe strip 15 cm below a
%     15.2 cm page.
%
%     THE SPHERE IS SET ONCE. geoMap projects on a sphere; GMT's default
%     is WGS-84 and it honours that for the transverse Mercator, the
%     conics and the azimuthals, so the second line of every script is
%     PROJ_ELLIPSOID Sphere.
%
%     THE ORDER IS GEO.MAP'S: basemap, graticule lines, coastline,
%     rivers, frame with annotations and title, colour bar, scale bar,
%     north arrow. GMT draws grid lines and frame from one -B, so they are
%     split over two BASEMAP calls and the coastline lands between them.
%
%   INPUTS
%     G    A GEO.GRID or anything GEO.GRID accepts; LON in the triplet.
%     crs  A GEO.CRS or a projection name [equirectangular]; LAT in the
%          triplet.
%     Z    The field, in the triplet form only.
%
%   OUTPUTS
%     S  (1,1) struct  Fields:
%          Identity  (1,1) string  "geo.gmtScript".
%          Lines     (:,1) string  The script, "gmt begin" to "gmt end";
%                                  it reads field.nc and field.cpt.
%          Grid      (1,1) struct  The GEO.GRID written as field.nc.
%          Cpt       (:,1) string  field.cpt (GEO.INTERNAL.COLORMAPTOCPT).
%          CLim      (1,2) double  Data units: the limits resolved.
%          Crs       (1,1) struct  The GEO.CRS compiled.
%          Output    (1,1) string  The file "gmt end" writes.
%
%   OPTIONS
%     Each element option takes false, true, or a struct of the owning
%     element's name-value pairs, as GEO.MAP. The fields read are listed;
%     any other field is refused.
%     CRS         []     The projection in the triplet form, as GEO.MAP.
%     Basemap     true   Colormap ColormapName CLim CLimMode
%                        CLimPercentile Divergent DiscreteLevels Hillshade
%                        Azimuth NaNColor. Cannot be false.
%     Graticule   true   StepLon StepLat GridStepLon GridStepLat Color
%                        LineStyle LineWidth Labels LabelFormat LabelSign
%                        LonLabelEdge LatLabelEdge
%     Coastline   true   Color LineWidth LineStyle Resolution
%     Rivers      false  As Coastline.
%     Frame       true   Type TickLength FrameStepLon FrameStepLat
%     Colorbar    true   Location Reference Justify Offset Outside
%                        Orientation Label Length Thickness Arrows
%     Title       ""     A string, or a struct with Text FontSize
%                        FontWeight Color.
%     ScaleBar    false  Units Length Location Reference Justify Offset
%                        Outside. Length is required.
%     NorthArrow  false  Location Reference Justify Offset Outside
%     Contours    false  Not compiled; anything but false is refused.
%     Polygons    false  Not compiled; anything but false is refused.
%     Stipple     false  Not compiled; anything but false is refused.
%     Region      false  Not compiled; anything but false is refused.
%     Track       false  Not compiled; anything but false is refused.
%     Points      false  Not compiled; anything but false is refused.
%     Inset       false  Not compiled; anything but false is refused.
%     Export      ""     Refused: GEO.GMTRENDER writes the file.
%     Width       "15c"  (1,1) string. Map width, GMT units c, i or p.
%     Output      "map.pdf"  (1,1) string. Name and format GMT END
%                        writes: pdf, png, jpg, eps or tif.
%
%   ACCURACY
%     Projection: GEO.INTERNAL.GMTPROJECTIONFLAG's, oracle O24. Colour
%     limits: GEO.INTERNAL.RESOLVECLIM itself, the function GEO.BASEMAP
%     calls, so the two renderers cannot disagree. Colours: integer RGB,
%     <= 0.5/255 per channel (GEO.INTERNAL.COLORMAPTOCPT). Placement
%     offsets: the sign table GEO.INTERNAL.GMTANCHOR measured. Oblique
%     region: GMT's page and geoMap's agree to 1e-10 cm - the printing
%     precision of both, not a tolerance - over seven control points on
%     a Europe strip and five across the antimeridian (PV-248). The
%     oblique translation O24 records between geoMap's oblique Mercator
%     and GMT's cancels, because it is stated GEOGRAPHICALLY and GMT
%     re-derives its own projected frame from it. The coastline is GMT's
%     GSHHG, not geoMap's builtin set, so the two differ in detail at
%     small scale.
%
%   ERRORS
%     Elements:
%       geo:gmtScript:Unsupported         - an element not compiled
%       geo:gmtScript:UnsupportedOption   - a field not compiled
%       geo:gmtScript:BadElement          - not false, true or a struct
%       geo:gmtScript:ScaleBarLength      - a scale bar without Length
%       geo:gmtScript:NorthArrowOffGlobe  - a rose GMT cannot orient
%       geo:gmtScript:BadLocation         - a Location word the element
%                                           does not take
%       geo:gmtScript:PlacementOverspecified - Location beside the grammar
%     Projection:
%       geo:gmtScript:ProjectionNotDrawn  - equalearth (obliquemercator
%                                           is drawn since PV-248)
%     Input:
%       geo:gmtScript:BadWidth            - Width not "<n>[cip]"
%       geo:gmtScript:BadOutput           - an output GMT END cannot write
%       geo:gmtScript:QuoteInText         - a double quote in a title or
%                                           label, which no shell passes
%                                           portably
%     Warnings:
%       geo:gmtScript:ShadingNotEquivalent - drawn with GMT's illumination
%
%   EXAMPLE
%     lon = -179.5:179.5; lat = (-89.5:89.5)';
%     G = geo.grid(lon, lat, cosd(lat) * sind(2 * lon));
%     S = geo.gmtScript(G, geo.crs("mollweide"), ...
%         Basemap = struct(Hillshade = "off"), Title = "Test field");
%     disp(S.Lines)
%
%   LIMITATIONS
%     One grid, graticule, coastline, rivers, frame, title, colour bar,
%     scale bar and north arrow. A title is top-centre only. The colour
%     bar is GMT's; Style "half" and "dual" are not options here. GMT's
%     fancy frame falls back to plain on a non-rectangular map, and GMT
%     annotates no longitude on a curved boundary such as Mollweide's.
%
%   See also GEO.GMTRENDER, GEO.MAP, GEO.INTERNAL.GMTPROJECTIONFLAG.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Nov-2026 | Claude Opus 5.5 (Anthropic)
%   Reviewed by a human before release. Updates append below this line.

arguments
    G
end
arguments (Repeating)
    varargin
end
[options, dataPairs, leading] = geo.internal.optionsEntry( ...
    "gmtScript", ...
    ["CRS", "Basemap", "Contours", "Polygons", "Stipple", "Graticule", "Coastline", "Rivers", ...
     "Region", "Track", "Points", "Frame", "Colorbar", "Title", "ScaleBar", "NorthArrow", ...
     "Inset"], varargin, 2);
[crs, Z] = leadingArguments_gmtScript(leading{:});
data = dataArguments_gmtScript(dataPairs{:});
for dataName = string(fieldnames(data))'
    options.(dataName) = data.(dataName);
end
[G, crs] = geo.internal.resolveMapInput(G, crs, Z, CRS = options.CRS);
mustBeWidth(options.Width);
[outName, outFormat] = outputParts(options.Output);

% ---- refusals first: nothing is compiled from a call that will fail ----
if crs.Name == "equalearth"
    error('geo:gmtScript:ProjectionNotDrawn', ...
        ['%s projects under GMT (oracle O24) but GMT cannot draw it from ' ...
         'this call: GMT has no native Equal Earth, and cannot clip a ' ...
         'coastline to a PROJ string. Draw it natively with geo.map.'], ...
        crs.Name);
end
for name = ["Contours" "Polygons" "Stipple" "Region" "Track" "Points" "Inset"]
    if ~isequal(options.(name), false)
        error('geo:gmtScript:Unsupported', ...
            ['%s is not compiled to GMT (D-072 scope). Draw it natively ' ...
             'with geo.map, or set %s = false.'], name, name);
    end
end
if ~(isequal(options.Export, "") || isequal(options.Export, false))
    error('geo:gmtScript:Unsupported', ...
        'Export is not an option here: geo.gmtRender writes the file named by Output.');
end
supported = supportedFields();
bm = element(options.Basemap, "Basemap", supported);
if isempty(bm)
    bm = struct();          % Basemap cannot be off, as in geo.map
end
gr = element(options.Graticule, "Graticule", supported);
co = element(options.Coastline, "Coastline", supported);
ri = element(options.Rivers, "Rivers", supported);
fr = element(options.Frame, "Frame", supported);
cb = element(options.Colorbar, "Colorbar", supported);
sb = element(options.ScaleBar, "ScaleBar", supported);
na = element(options.NorthArrow, "NorthArrow", supported);
ti = titleElement(options.Title, supported);
if ~isempty(sb) && (~isfield(sb, 'Length') || isnan(sb.Length))
    error('geo:gmtScript:ScaleBarLength', ...
        ['ScaleBar needs an explicit Length under GMT: geo.scalebar''s ' ...
         'automatic length is a native layout decision with no GMT form.']);
end
if ~isempty(na) && G.IsGlobalLon ...
        && any(crs.Class == ["pseudocylindrical" "azimuthal"])
    error('geo:gmtScript:NorthArrowOffGlobe', ...
        ['NorthArrow cannot be oriented by GMT on a whole-world %s map: ' ...
         'its anchor lies off the globe. Draw it natively, or use a ' ...
         'regional grid.'], crs.Name);
end

% ---- colours: geoMap's rules, resolved here -----------------------------
bmo = withDefaults(bm, struct('Colormap', [], 'ColormapName', "", ...
    'CLim', [NaN NaN], 'CLimMode', "auto", 'CLimPercentile', [2 98], ...
    'Divergent', [], 'DiscreteLevels', NaN, 'Hillshade', "auto", ...
    'Azimuth', 315, 'NaNColor', [1 1 1]));
bmo = geo.internal.fieldColours("resolve", bmo, G);     % D-083
cLim = geo.internal.resolveCLim(bmo, G.Z);
cmap = bmo.Colormap;
if isempty(cmap)
    cmap = geo.colormaps("get", bmo.ColormapName);
end
if ~isnan(bmo.DiscreteLevels)
    cmap = geo.colormaps("discretize", cmap, bmo.DiscreteLevels);
end
cpt = geo.internal.colormapToCpt(cmap, cLim, NaNColor = bmo.NaNColor);

% ---- the script ------------------------------------------------------------
lonLim = lonLimits(G, crs);
latLim = [max(G.LatRegion(1), crs.Domain.LatLimit(1)), ...
          min(G.LatRegion(2), crs.Domain.LatLimit(2))];
settings = ["PROJ_ELLIPSOID", "Sphere"];
lines = "gmt begin " + outName + " " + outFormat;
img = "gmt grdimage field.nc " + regionFlag(crs, lonLim, latLim) + " " ...
    + geo.internal.gmtProjectionFlag(crs, options.Width) + " -Cfield.cpt";
% PV-272. "auto" shades where geo.basemap would. GMT's illumination is
% taken from the field that is drawn, so it stands in for the native
% relief only where the field IS the topography; over any other field it
% would shade the field by its own slope, and the warning alone remains.
isRelief = isequaln(G.Topo, G.Z);
hasShade = bmo.Hillshade ~= "off" && ...
    (bmo.Hillshade ~= "auto" || ~isempty(G.Topo));
if hasShade && bmo.Hillshade == "auto" && ~isRelief
    warning('geo:gmtScript:ShadingNotEquivalent', ...
        ['The grid carries Topo and geo.map shades by it; GMT can only ' ...
         'shade this field by its own slope, so the script does not ' ...
         'shade. Set Basemap = struct(Hillshade = "off") for a native ' ...
         'figure that matches.']);
elseif hasShade
    warning('geo:gmtScript:ShadingNotEquivalent', ...
        ['Basemap Hillshade = "%s" is drawn with GMT''s illumination ' ...
         '(-I+a%g+nt1), not geoMap''s hillshade. Set Basemap = ' ...
         'struct(Hillshade = "off") for a figure that matches the native ' ...
         'one.'], bmo.Hillshade, bmo.Azimuth);
    img = img + sprintf(" -I+a%g+nt1", bmo.Azimuth);
end
lines(end + 1) = img;

if ~isempty(gr)
    gro = withDefaults(gr, struct('StepLon', "auto", 'StepLat', "auto", ...
        'GridStepLon', [], 'GridStepLat', [], 'Color', [0 0 0], ...
        'LineStyle', "--", 'LineWidth', 0.5, 'Labels', true, ...
        'LabelFormat', "auto", 'LabelSign', "letters", ...
        'LonLabelEdge', "bottom", 'LatLabelEdge', "left"));
    stepLon = resolveStep(gro.StepLon, lonLim);
    stepLat = resolveStep(gro.StepLat, latLim);
    settings = [settings, "MAP_GRID_PEN_PRIMARY", ...
        pen(gro.LineWidth, gro.Color, gro.LineStyle), ...
        "FORMAT_GEO_MAP", geoFormat(gro.LabelFormat, gro.LabelSign)];
    lines(end + 1) = sprintf("gmt basemap -Bxg%g -Byg%g -B+n", ...
        pick(gro.GridStepLon, stepLon), pick(gro.GridStepLat, stepLat));
end
if ~isempty(co)
    lines(end + 1) = "gmt coast " + coastArgs(co, "-W");
end
if ~isempty(ri)
    lines(end + 1) = "gmt coast " + coastArgs(ri, "-I1/");
end
if ~isempty(fr) || ~isempty(gr) || ~isempty(ti)
    [b, settings] = frameLine(fr, gr, ti, settings, lonLim, latLim);
    lines(end + 1) = b;
end
if ~isempty(cb)
    lines(end + 1) = colorbarLine(cb, G.Z, cLim);
end
if ~isempty(sb)
    P = placement(sb, "scalebar");
    u = "k";
    if isfield(sb, 'Units') && sb.Units == "mi", u = "M"; end
    % +c: the scale is true at the MAP CENTRE, as geo.scalebar's is. Left
    % out, GMT takes the scale at the bar's own position; a bottom-centre
    % bar on a whole-world Robinson then sits on the pole line and the bar
    % degenerates (a 136 530 px page, GMT 6.5.0 and 6.7.0).
    lines(end + 1) = sprintf("gmt basemap -L%s+c%.15g/%.15g+w%g%s+f", ...
        geo.internal.gmtAnchor(P), mean(lonLim), mean(latLim), sb.Length, u);
end
if ~isempty(na)
    P = placement(na, "northarrow");
    lines(end + 1) = "gmt basemap -Td" + geo.internal.gmtAnchor(P) + "+w1.2c+l,,,N";
end
lines(end + 1) = "gmt end";
lines = [lines(1); "gmt set " + strjoin(settings, " "); lines(2:end).'];

S = struct('Identity', "geo.gmtScript", 'Lines', lines, 'Grid', G, ...
    'Cpt', cpt, 'CLim', cLim, 'Crs', crs, 'Output', outName + "." + outFormat);
end

% ===== option handling ======================================================

function f = supportedFields()
%SUPPORTEDFIELDS  The one table of what is compiled, per element.
coast = ["Color" "LineWidth" "LineStyle" "Resolution"];
place = ["Location" "Reference" "Justify" "Offset" "Outside"];
f = struct( ...
    'Basemap', ["Colormap" "ColormapName" "CLim" "CLimMode" "CLimPercentile" ...
                "Divergent" "DiscreteLevels" "Hillshade" "Azimuth" "NaNColor"], ...
    'Graticule', ["StepLon" "StepLat" "GridStepLon" "GridStepLat" "Color" ...
                  "LineStyle" "LineWidth" "Labels" "LabelFormat" "LabelSign" ...
                  "LonLabelEdge" "LatLabelEdge"], ...
    'Coastline', coast, 'Rivers', coast, ...
    'Frame', ["Type" "TickLength" "FrameStepLon" "FrameStepLat"], ...
    'Colorbar', [place "Orientation" "Label" "Length" "Thickness" "Arrows"], ...
    'Title', ["Text" "FontSize" "FontWeight" "Color"], ...
    'ScaleBar', [place "Units" "Length"], ...
    'NorthArrow', place);
end

function s = element(v, name, supported)
%ELEMENT  false -> [], true -> struct(), struct -> itself after a field check.
if isequal(v, false)
    s = [];
elseif isequal(v, true)
    s = struct();
elseif isstruct(v) && isscalar(v)
    bad = setdiff(string(fieldnames(v))', supported.(name));
    if ~isempty(bad)
        error('geo:gmtScript:UnsupportedOption', ...
            '%s.%s is not compiled to GMT; the fields read are: %s.', ...
            name, bad(1), strjoin(supported.(name), ", "));
    end
    s = v;
else
    error('geo:gmtScript:BadElement', ...
        '%s must be false, true or a scalar struct of %s options.', name, name);
end
end

function t = titleElement(v, supported)
if isstring(v) || ischar(v)
    if strlength(string(v)) == 0
        t = [];
        return
    end
    t = struct('Text', string(v));
else
    t = element(v, "Title", supported);
    if isempty(t), return, end
end
mustHaveNoQuote(t.Text);
end

function mustHaveNoQuote(s)
if contains(string(s), """")
    error('geo:gmtScript:QuoteInText', ...
        'A double quote cannot be passed through a GMT command line portably: "%s".', s);
end
end

function o = withDefaults(o, d)
for k = string(fieldnames(d))'
    if ~isfield(o, k), o.(k) = d.(k); end
end
end

% ===== region, steps, pens ===================================================

function R = regionFlag(crs, lonLim, latLim)
if crs.Class == "azimuthal"
    R = "-Rg";      % the horizon in -J bounds the map, not the region
    return
end
if crs.Name == "obliquemercator"
    % PV-248. GMT reads -R in the ROTATED system for -JO, so the lon/lat
    % form names a different map, not a worse one: measured, it put the
    % centre of a Europe strip 15 cm below a 15.2 cm page. The corner
    % form states the two GEOGRAPHIC corners of the PROJECTED rectangle,
    % which is the rectangle geoMap draws, and GMT then reproduces that
    % page to 1e-10 cm.
    %
    % NOT A SECOND AUTHORITY, and the alternative is named because it
    % was the obvious one. GEO.REGION(Corners = true) reads this same
    % correspondence in the other direction (PV-186b). R1 permits the
    % pair only with a mechanical comparison between them, and
    % theCornerFormIsGeoRegionsCornerForm in TestE6_gmt is that
    % comparison. A shared GEO.INTERNAL would have been the other way,
    % and it would owe all seven test categories - a speed ratio among
    % them - for four lines of geometry.
    c = obliqueCorners(crs, lonLim, latLim);
    R = sprintf("-R%.15g/%.15g/%.15g/%.15g+r", c(1), c(2), c(3), c(4));
    return
end
if crs.Name == "mercator"
    latLim = max(min(latLim, 85), -85);   % GMT refuses the poles
end
R = sprintf("-R%.15g/%.15g/%.15g/%.15g", lonLim(1), lonLim(2), latLim(1), latLim(2));
end

function c = obliqueCorners(crs, lonLim, latLim)
%OBLIQUECORNERS  The projected rectangle's corners, back in lon/lat.
%   The perimeter is walked DENSELY rather than through the four
%   vertices: a straight edge in lon/lat is a curve in the map, and
%   under a rotation the extremes of x and y fall BETWEEN the corners -
%   the Europe strip's minimum x is attained at 10W/35N, a vertex, but
%   its maximum y is not. 200 points an edge, the density GEO.REGION
%   uses walking the other way.
%
%   NO REFUSAL FOR A CORNER THAT WILL NOT COME BACK, and that is
%   measured rather than assumed: oblique Mercator is cylindrical in its
%   rotated frame, so every finite (x, y) unprojects. Three hostile
%   extents - a global-longitude polar band, a 0.2-degree square, and a
%   160-degree-tall strip - project 800 of 800 perimeter points and
%   return finite corners.
n = 200;
t = linspace(0, 1, n);
lon = [lonLim(1) + diff(lonLim) * t, repmat(lonLim(2), 1, n), ...
       lonLim(2) - diff(lonLim) * t, repmat(lonLim(1), 1, n)];
lat = [repmat(latLim(1), 1, n), latLim(1) + diff(latLim) * t, ...
       repmat(latLim(2), 1, n), latLim(2) - diff(latLim) * t];
[x, y] = geo.project(lon, lat, crs);
ok = isfinite(x) & isfinite(y);
[lonLL, latLL] = geo.unproject(min(x(ok)), min(y(ok)), crs);
[lonUR, latUR] = geo.unproject(max(x(ok)), max(y(ok)), crs);
c = [lonLL latLL lonUR latUR];
end

function lon = lonLimits(G, crs)
if G.IsGlobalLon && crs.IsWholeWorld
    lon = crs.CenterLongitude + [-180 180];
else
    lon = G.LonRegion;
end
end

function step = resolveStep(step, lim)
%RESOLVESTEP  "auto" by geoMap's rule: GEO.NICETICKS in graticule mode.
if isstring(step) || ischar(step)
    t = geo.niceTicks(lim(1), lim(2), Mode = "graticule");
    step = t(2) - t(1);
end
end

function v = pick(v, fallback)
if isempty(v), v = fallback; end
end

function p = pen(width, rgb, style)
styles = dictionary(["-" "--" ":" "-."], ["solid" "dashed" "dotted" "dashdot"]);
p = sprintf("%gp,%d/%d/%d,%s", width, round(255 * rgb), styles(string(style)));
end

function f = geoFormat(fmt, sign)
switch fmt
    case "dms",     f = "ddd:mm:ss";
    case "dm",      f = "ddd:mm";
    case "decimal", f = "ddd.xx";
    otherwise,      f = "ddd:mm:ss";   % "auto": GMT drops zero minutes
end
if sign == "letters"
    f = f + "F";
else
    f = "+" + f;
end
end

function a = coastArgs(c, flag)
c = withDefaults(c, struct('Color', [0 0 0], 'LineWidth', 0.5, ...
    'LineStyle', "-", 'Resolution', "c"));
a = flag + pen(c.LineWidth, c.Color, c.LineStyle) + " -D" + c.Resolution;
end

function [b, settings] = frameLine(fr, gr, ti, settings, lonLim, latLim)
%FRAMELINE  Annotations, frame and title: GMT's one -B, after the coast.
axesSpec = "+n";
xs = "";
ys = "";
if ~isempty(fr)
    fro = withDefaults(fr, struct('Type', "fancy", 'TickLength', 5, ...
        'FrameStepLon', [], 'FrameStepLat', []));
    settings = [settings, "MAP_FRAME_TYPE", fro.Type, ...
        "MAP_TICK_LENGTH_PRIMARY", sprintf("%gp", fro.TickLength)];
    axesSpec = "wsen";
end
if ~isempty(gr)
    gro = withDefaults(gr, struct('StepLon', "auto", 'StepLat', "auto", ...
        'Labels', true, 'LonLabelEdge', "bottom", 'LatLabelEdge', "left"));
    if gro.Labels
        axesSpec = edges(gro.LonLabelEdge, gro.LatLabelEdge, ~isempty(fr));
        xs = sprintf("a%g", resolveStep(gro.StepLon, lonLim));
        ys = sprintf("a%g", resolveStep(gro.StepLat, latLim));
    end
end
if ~isempty(fr)
    stepLon = resolveStep("auto", lonLim);
    stepLat = resolveStep("auto", latLim);
    if ~isempty(gr) && isfield(gr, 'StepLon') && isnumeric(gr.StepLon)
        stepLon = gr.StepLon;
    end
    if ~isempty(gr) && isfield(gr, 'StepLat') && isnumeric(gr.StepLat)
        stepLat = gr.StepLat;
    end
    xs = xs + sprintf("f%g", pick(fro.FrameStepLon, stepLon));
    ys = ys + sprintf("f%g", pick(fro.FrameStepLat, stepLat));
end
b = "gmt basemap -B" + axesSpec;
if ~isempty(ti)
    b = b + "+t""" + ti.Text + """";
    t = withDefaults(ti, struct('FontSize', 14, 'FontWeight', "bold", ...
        'Color', [0 0 0]));
    face = "Helvetica";
    if t.FontWeight == "bold", face = "Helvetica-Bold"; end
    settings = [settings, "FONT_TITLE", ...
        sprintf("%gp,%s,%d/%d/%d", t.FontSize, face, round(255 * t.Color))];
end
if strlength(xs) > 0
    b = b + " -Bx" + xs + " -By" + ys;
end
end

function a = edges(lonEdge, latEdge, framed)
sides = ["S" "N" "W" "E"];
on = [any(lonEdge == ["bottom" "both"]), any(lonEdge == ["top" "both"]), ...
      any(latEdge == ["left" "both"]), any(latEdge == ["right" "both"])];
a = "";
for k = 1:4
    if on(k)
        a = a + sides(k);
    elseif framed
        a = a + lower(sides(k));
    end
end
end

% ===== embellishments ========================================================

function P = placement(o, elem)
%PLACEMENT  The element's vocabulary, from the one table (PV-246).
s = geo.internal.placementSugar(elem);
o = withDefaults(o, struct('Location', "", 'Reference', "", 'Justify', "", ...
    'Offset', [0 0], 'Outside', [], 'Orientation', ""));
P = geo.internal.placementOf(o, Sugar = s.Sugar, SugarOutside = s.SugarOutside, ...
    DefaultCode = s.DefaultCode, DefaultOutside = s.DefaultOutside, ...
    Ids = struct('BadLocation', 'geo:gmtScript:BadLocation', ...
                 'Overspecified', 'geo:gmtScript:PlacementOverspecified'));
end

function cbLine = colorbarLine(cb, Z, cLim)
cbo = withDefaults(cb, struct('Label', "", 'Length', 0.6, 'Thickness', 12, ...
    'Arrows', "auto"));
mustHaveNoQuote(cbo.Label);
P = placement(cb, "colorbar");
hv = "+v";
if P.Horizontal, hv = "+h"; end
under = any(Z(:) < cLim(1));
over = any(Z(:) > cLim(2));
switch cbo.Arrows
    case "on",  e = "+e";
    case "off", e = "";
    otherwise
        e = "";
        if under && over, e = "+e"; elseif under, e = "+eb"; elseif over, e = "+ef"; end
end
cbLine = sprintf("gmt colorbar -Cfield.cpt -D%s+w%g%%/%gp%s%s -Baf", ...
    geo.internal.gmtAnchor(P), 100 * cbo.Length, cbo.Thickness, hv, e);
if strlength(cbo.Label) > 0
    cbLine = cbLine + "+l""" + cbo.Label + """";
end
end

% ===== units =================================================================

function mustBeWidth(width)
if isempty(regexp(width, '^\d+(\.\d+)?[cip]$', 'once'))
    error('geo:gmtScript:BadWidth', ...
        'Width is a GMT length, a number and c, i or p; got "%s".', width);
end
end

function [name, fmt] = outputParts(output)
[~, name, ext] = fileparts(output);
fmt = lower(erase(string(ext), "."));
if ~any(fmt == ["pdf" "png" "jpg" "eps" "tif"])
    error('geo:gmtScript:BadOutput', ...
        'Output must end in .pdf, .png, .jpg, .eps or .tif; got "%s".', output);
end
name = string(name);
end

function [crs, Z] = leadingArguments_gmtScript(crs, Z)
% The optional positional arguments, as the arguments block declared them.
arguments
    crs = []
    Z = []
end
end

function data = dataArguments_gmtScript(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.CRS = []
    data.Basemap = true
    data.Contours = false
    data.Polygons = false
    data.Stipple = false
    data.Graticule = true
    data.Coastline = true
    data.Rivers = false
    data.Region = false
    data.Track = false
    data.Points = false
    data.Frame = true
    data.Colorbar = true
    data.Title = ""
    data.ScaleBar = false
    data.NorthArrow = false
    data.Inset = false
end
end
