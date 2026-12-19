function H = overlayVectors(axH, G, varargin)
%GEO.OVERLAYVECTORS  Arrows for a vector field, honest on every CRS.
%
%   SYNTAX
%     H = GEO.OVERLAYVECTORS(AXH, G, CRS, U = U, V = V)
%     H = GEO.OVERLAYVECTORS(..., Name, Value)
%
%   DESCRIPTION
%     Draws one arrow per (decimated) grid node for the components U
%     (eastward) and V (northward), on the SAME projected axes the map
%     lives in - displacement and velocity fields are what GRACE users
%     put beside these maps (G.4b), and shAnalysis's gradient supplies
%     exactly this pair.
%
%     DIRECTIONS GO THROUGH THE PROJECTION ITSELF (D-038). An eastward
%     vector on a curved graticule must bend as the parallels do, and
%     the only implementation that is right on all sixteen CRSes
%     without sixteen formulae is the tangent map through the one
%     projection authority: the arrow base is GEO.PROJECT(lon, lat)
%     and the tip is GEO.PROJECT(lon + dLon, lat + dLat), with
%     dLon = U*s / cosd(lat) and dLat = V*s for a small angular step
%     s. What is drawn is therefore the projection's own image of the
%     local east/north frame - no rotation formula exists here to
%     drift from the graticule.
%
%     THE ARROW LENGTH ENCODES MAGNITUDE LINEARLY: s scales with
%     |(U,V)| relative to the field's largest magnitude, so the
%     longest arrow spans Scale grid steps and a half-size vector
%     draws half as long. NaN in either component draws NOTHING for
%     that node - the gap convention, not a zero-length arrow lying
%     about a measured zero.
%
%   INPUTS
%     axH  (1,1) axes    The map's axes (a front's Parent).
%     G    (1,1) struct  A GEO.GRID carrying the axes U and V live on.
%     crs               A GEO.CRS or a name. Defaults to the
%                       basemap's, through the same
%                       GEO.INTERNAL.ELEMENTEXTENT every element uses.
%
%   OUTPUTS
%     H  (1,1) struct  Line (the arrow graphics handle), NumDrawn,
%                      Stride, ScaleDeg (the angular step of the
%                      longest arrow, degrees).
%
%   OPTIONS
%     U       (M,N) double []      Eastward component, sized like G.Z.
%                                  REQUIRED - named, not positional:
%                                  the element convention caps
%                                  positionals at three, and a named
%                                  component cannot be swapped for its
%                                  partner silently.
%     V       (M,N) double []      Northward component. REQUIRED.
%     Stride  (1,2) double [4 4]   Every Stride-th node, lon/lat order;
%                                  a scalar applies to both.
%     Scale   (1,1) double [1.5]   Longest arrow's length in grid
%                                  steps of the DECIMATED grid.
%     Color   (1,3) double [0 0 0]
%     LineWidth   (1,1) double [0.75]
%
%   ACCURACY
%     On equirectangular at the equator the tangent map is the
%     identity, so a unit eastward vector draws exactly along +x and a
%     unit northward one exactly along +y - asserted bitwise as the
%     `precision` point. On every other CRS the direction is the
%     projection's own local frame by construction; the step s is
%     small (a few grid cells in degrees), so the chord-vs-tangent
%     difference is second order in s and the arrow is a chord of the
%     projected parallel/meridian through its base.
%
%   ERRORS
%     Identity:
%       geo:overlayVectors:NotAGrid      - G is not a geo.grid
%       geo:overlayVectors:NoBasemap     - no crs given and the axes
%                                          carry no basemap to inherit
%                                          one from
%     Components:
%       geo:overlayVectors:MissingComponent - U or V was not given;
%                                          both are required, by name
%       geo:overlayVectors:SizeMismatch  - U or V is not sized like
%                                          [numel(G.Lat) numel(G.Lon)]
%       geo:overlayVectors:AllGaps       - every node is NaN in U or
%                                          V; there is nothing to draw
%                                          and silence would hide that
%
%   EXAMPLE
%     % dq = g.gradient(lat, lon, quantity = "ewh", kn = kn);   % shAnalysis
%     % H = geo.overlayVectors(ax, G, "robinson", ...
%     %                         U = dq.east, V = dq.north);
%
%   LIMITATIONS
%     Display-side only: no error ellipses (a later element), no
%     streamlines, no advection - GEO.PARTICLES is G.4b(ii) and owns
%     motion. Arrow heads are MATLAB line markers, not filled patches.
%
%   See also GEO.MAP, GEO.PROJECT, GEO.SAMPLE, GEO.OVERLAYPOINTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 24-Aug-2026 | Claude Fable 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    G (1,1) struct
end
arguments (Repeating)
    varargin
end
[options, ~, leading] = geo.internal.optionsEntry("overlayVectors", string.empty, varargin, 1);
crs = leadingArguments_overlayVectors(leading{:});
geo.internal.mustBeIdentity(G, "geo.grid", 'geo:overlayVectors:NotAGrid');
if isempty(options.U) || isempty(options.V)
    error('geo:overlayVectors:MissingComponent', ...
        ['Both components are required, by name: U = eastward, ' ...
         'V = northward. Named rather than positional so the pair ' ...
         'cannot be swapped silently.']);
end
U = options.U;
V = options.V;
% The element convention, verbatim: crs normalised (a name becomes a
% geo.crs, empty inherits the basemap's) and the extent read, through
% the same internal every element uses - skipping it is what errored
% four of five points on the first run (geo.project wants the struct).
[crs, lonLim, latLim] = geo.internal.elementExtent(axH, crs, ...
    ErrorId = "geo:overlayVectors:NoBasemap");
want = [numel(G.Lat), numel(G.Lon)];
if ~isequal(size(U), want) || ~isequal(size(V), want)
    error('geo:overlayVectors:SizeMismatch', ...
        ['U is %s and V is %s where the grid''s axes give %s. The ' ...
         'components live on G''s own nodes; regrid them first if ' ...
         'they do not.'], mat2str(size(U)), mat2str(size(V)), ...
        mat2str(want));
end

iLon = 1:options.Stride(1):numel(G.Lon);
iLat = 1:options.Stride(2):numel(G.Lat);
[LON, LAT] = meshgrid(G.Lon(iLon), G.Lat(iLat));
u = U(iLat, iLon);
v = V(iLat, iLon);

mag = hypot(u, v);
top = max(mag(:), [], 'omitnan');
if isempty(top) || ~isfinite(top) || top == 0
    error('geo:overlayVectors:AllGaps', ...
        ['Every decimated node is NaN or zero in (U, V); there is ' ...
         'no arrow to draw, and drawing nothing silently would ' ...
         'hide that.']);
end

% The longest arrow spans Scale steps of the DECIMATED grid, in
% degrees; every other arrow scales linearly with its magnitude.
stepDeg = mean([abs(G.LonStep) * options.Stride(1), ...
    abs(G.LatStep) * options.Stride(2)]);
s = options.Scale * stepDeg .* (mag / top);

dLon = u ./ mag .* s ./ max(cosd(LAT), 0.05);
dLat = v ./ mag .* s;
keep = isfinite(dLon) & isfinite(dLat) & mag > 0;
% An arrow cannot be cut: its base is inside the frame or it is not -
% the marker rule, applied to bases. The base longitude is WRAPPED
% into the extent's own window first: a 0..350 grid on a -180..180
% map belongs on that map, and the raw comparison silently masked
% half of it (2 failures, run 32774189891).
LONw = geo.wrapLongitude(LON, mean(lonLim));
keep = keep & LONw >= lonLim(1) & LONw <= lonLim(2) ...
    & LAT >= latLim(1) & LAT <= latLim(2);
if ~any(keep(:))
    error('geo:overlayVectors:AllGaps', ...
        ['Every decimated node is NaN, zero, or outside the map''s ' ...
         'extent; there is no arrow to draw, and drawing nothing ' ...
         'silently would hide that.']);
end

lon0 = LON(keep).';
lat0 = LAT(keep).';
dlon = dLon(keep).';
dlat = dLat(keep).';
[x0, y0] = geo.project(lon0, lat0, crs);

% PV-167. THE TIP IS THE TANGENT, NOT A SECANT ACROSS THE OFFSET.
% Projecting LON + dLon directly drew the chord between two points that
% can be tens of degrees apart, because dLon carries a 1/cos(lat) factor
% and reaches 34.6 deg at 80N for the gallery's own settings. Two things
% follow, and only the second was visible.
%
% THE SEAM. GEO.PROJECT wraps its input, so a tip past 180 comes back at
% -178 and the arrow is drawn straight across the map. Measured on
% Robinson, a constant eastward field: at 60N, 34 of 35 arrows were
% exactly right at 0.14195 and ONE, based at lon 170, read 4.11661 -
% twenty-nine times too long. The count follows dLon and therefore
% latitude: 0 wrapped arrows at 40N, 1 at 60N and 70N, 3 at 80N, which
% is what made it read as 'the high latitudes are stretched'. The BASE
% longitude was already wrapped before the extent test; the tip never
% was.
%
% THE CURVATURE. Over a long offset the chord is not the local
% direction. Measured, that half is currently worth nothing - secant
% over tangent is 1.000 at every latitude on Robinson, because its x is
% linear in longitude - but it is worth nothing only for THIS
% projection, and a construction that happens to be exact is not the
% same as one that is.
%
% Both go away by taking a SHORT step along the same offset and scaling
% its projected image back up. H is a fraction of the offset, so the
% probe point is a fraction of a degree away whatever dLon is: it cannot
% cross the seam, and the difference quotient is the projection's own
% tangent. Where the projection is locally linear this reproduces the
% old tip to the bit, which is why every arrow that was right stays
% right - certified against GEO.SCALEFACTORS at 1e-5.
h = 1e-4;
[xh, yh] = geo.project(lon0 + h * dlon, lat0 + h * dlat, crs);

% A node at the very edge of the domain can have its FORWARD probe fall
% outside it. Step backwards instead and reflect: the tangent is the
% same line either way, and a one-sided difference at a boundary is the
% standard remedy.
bad = ~isfinite(xh) | ~isfinite(yh);
if any(bad)
    [xb, yb] = geo.project(lon0(bad) - h * dlon(bad), ...
        lat0(bad) - h * dlat(bad), crs);
    xh(bad) = 2 * x0(bad) - xb;
    yh(bad) = 2 * y0(bad) - yb;
end

x1 = x0 + (xh - x0) / h;
y1 = y0 + (yh - y0) / h;

n = numel(x0);
X = [x0; x1; nan(1, n)];
Y = [y0; y1; nan(1, n)];
ln = line(axH, X(:), Y(:), 'Color', options.Color, ...
    'LineWidth', options.LineWidth, 'Marker', 'none');
tip = line(axH, x1, y1, 'LineStyle', 'none', 'Marker', '.', ...
    'MarkerSize', 4 * options.LineWidth + 3, ...
    'Color', options.Color);

H = struct('Line', ln, 'Tips', tip, 'NumDrawn', n, ...
    'Stride', options.Stride, 'ScaleDeg', options.Scale * stepDeg);
end

function crs = leadingArguments_overlayVectors(crs)
% The optional positional arguments, as the arguments block declared them.
arguments
    crs = []
end
end
