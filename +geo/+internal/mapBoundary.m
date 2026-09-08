function B = mapBoundary(crs, lonBreaks, latBreaks, options)
%GEO.INTERNAL.MAPBOUNDARY  Where the map is: one ring, one authority.
%
%   SYNTAX
%     B = GEO.INTERNAL.MAPBOUNDARY(CRS, LONBREAKS, LATBREAKS)
%     B = GEO.INTERNAL.MAPBOUNDARY(..., Densify = 12)
%
%   DESCRIPTION
%     Traces the extent once round in longitude and latitude, projects
%     it, and hands back both the vertex ring the frame bands are built
%     on and the densified polygon everything else is clipped against.
%
%     WHY IT IS ONE FUNCTION. v1 kept the map's outline in its frame
%     routine and a second copy wherever anything needed to know what was
%     on the map; the two drifted, which is defect F12. A boundary is a
%     single fact about a figure. Two consumers reading two traversals is
%     the same defect waiting, however carefully the second is written.
%
%     COINCIDENT VERTICES ARE COLLAPSED FIRST. mollweide, hammer and
%     sinusoidal map the pole to a POINT, and so does a conic at its
%     apex: every vertex of that edge projects to the same place. Left
%     in, a run of them hands a mitre calculation zero-length segments,
%     the band offsets by nothing and the frame tapers away - reported
%     from GettingStarted as a frame collapsing to a triangle (PV-135).
%     The survivor is the LAST of each run, because its outgoing edge is
%     the real one. Keeping the first would leave an edge running from
%     the pole across every longitude; edges are densified in lon/lat, so
%     that edge would draw a sweep which is not part of the boundary.
%
%     THE TOLERANCE IS RELATIVE. cos(pi/2) evaluates to 6.1e-17 rather
%     than 0, so a pole does not project to a bitwise-identical point -
%     the images are merely very close, and how close scales with the
%     map. Measured across mollweide, hammer, sinusoidal and a conic
%     apex, degenerate separations sit at 5e-18 of the map diagonal and
%     the smallest legitimate edge at 2.8e-2, sixteen orders apart. 1e-9
%     sits in the middle with seven orders of headroom each side, and is
%     3.6 cm on a 36 000 km map.
%
%     AN INCOMPLETE RING SAYS SO. Where part of the extent leaves the
%     projection's domain, GEO.PROJECT returns NaN and those points are
%     dropped from the polygon - which would close it with a chord across
%     the gap. Complete is returned false in that case, and a caller
%     clipping against the ring is expected to decline rather than clip
%     against a chord it invented. A gap beats a wrong half.
%
%   INPUTS
%     crs        (1,1) struct  A GEO.CRS.
%     lonBreaks  (1,:) double  Degrees East, ascending. The traversal
%                              turns at each one, so the frame's bands
%                              and the ring share their corners.
%     latBreaks  (1,:) double  Degrees North, ascending.
%
%   OPTIONS
%     Densify  (1,1) double  12  Samples per boundary edge for RingX and
%                                RingY. Not used for the vertex ring.
%
%   OUTPUTS
%     B  (1,1) struct
%          Lon        (:,1) double   Vertex ring, degrees East, runs
%                                    collapsed.
%          Lat        (:,1) double   Degrees North, same size.
%          X          (1,:) double   Projected Lon/Lat.
%          Y          (1,:) double
%          ColourIdx  (:,1) double   Break interval each outgoing edge
%                                    spans, for a banded frame.
%          RingX      (1,:) double   Densified projected polygon, not
%                                    closed - MATLAB's INPOLYGON closes
%                                    it - and finite throughout.
%          RingY      (1,:) double
%          Complete   (1,1) logical  False when any boundary sample left
%                                    the domain.
%          Tolerance  (1,1) double   Projected units; two points closer
%                                    than this are the same point.
%          Crs        (1,1) struct   The CRS the ring was built with, so
%                                    a consumer cannot pair the ring with
%                                    a different projection by accident.
%
%   ACCURACY
%     Two projected points closer than 1e-9 of the map diagonal are one
%     point. Measured across mollweide, hammer, sinusoidal and a conic
%     apex: degenerate separations sit at 5e-18 of the diagonal, the
%     smallest legitimate edge at 2.8e-2. Seven orders of headroom each
%     side, and 3.6 cm on a 36 000 km map.
%
%     RingX and RingY carry no error of their own beyond GEO.PROJECT's,
%     which is certified against PROJ as oracle O4. Densify sets how
%     closely the polygon follows a curved boundary between corners: at
%     the default of 12 the chord error on a global mollweide edge is
%     under a thousandth of the map width.
%
%   ERRORS
%     None of its own. An extent whose ring does not project is ORDINARY
%     rather than exceptional - an orthographic hemisphere shows a global
%     extent every time - so that case is REPORTED through Complete and
%     not raised. The identifier this block used to advertise was removed
%     when the throw was, because a documented identifier that nothing
%     raises makes a test asserting it unfailable, which reads as
%     coverage and is not (audit check identifierAgreement, PV-137).
%     Malformed arguments are rejected by the arguments block.
%
%   EXAMPLE
%     B = geo.internal.mapBoundary(geo.crs("mollweide"), ...
%             -180:60:180, -90:30:90);
%     if B.Complete, plot(B.RingX, B.RingY); end
%
%   See also GEO.FRAME, GEO.COASTLINE, GEO.INTERNAL.CLIPTOBOUNDARY.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 21-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    crs (1,1) struct
    lonBreaks (1,:) double
    latBreaks (1,:) double
    options.Densify (1,1) double {mustBePositive} = 12
end

[V, colourIdx] = traceExtent(lonBreaks, latBreaks);
% PV-228. ON A POLAR PROJECTION THE TWO MERIDIONAL EDGES ARE THE SAME
% LINE. A full turn of longitude puts the extent's eastern and western
% edges on -180 and +180, which a polar azimuthal projection sends to
% ONE radial line; the traced rectangle then runs out along it, round
% the inner parallel and back in along it. Measured on the shipped
% gallery: 68 of the polar stereographic ring's 330 vertices sat exactly
% on another vertex of the same ring, and the frame drew a needle from
% the rim to the centre and back.
%
% IT IS DETECTED, NOT DECLARED (R3). Whether the two meridians coincide
% is a fact about the PROJECTION, not about the extent: on mollweide the
% same two meridians are the left and right halves of the ellipse and
% are the whole outline. So both edges are projected and compared, and
% the ring is rebuilt from the outer parallel alone only when they land
% on top of each other.
[V, colourIdx] = dropDegenerateMeridians(V, colourIdx, ...
    lonBreaks, latBreaks, crs);

% THE RING IS A MAP EDGE, so it is projected in the CLOSED window. A
% global extent runs -180 .. 180 since registration (PV-140), and the
% half-open default folds +180 onto -180 - so the ring's EASTERN
% meridian landed on top of its western one, PV-135's coincident-vertex
% collapse then removed the duplicates, and the frame was drawn on the
% west side only. Measured on the target machine: frame x -2.911 .. -1.7e-16
% against a surface spanning -2.828 .. 2.828 (PV-145).
%
% GEO.BASEMAP already projects its surface vertices this way. The frame
% is the same kind of thing - the boundary of the drawn map - and was
% left on the default when the option was introduced.
[xv, yv] = geo.project(V(:, 1).', V(:, 2).', crs, Window = "closed");
ok = isfinite(xv) & isfinite(yv);
if nnz(ok) < 3
    % REPORTED, NOT THROWN. An extent whose ring does not project is
    % ordinary rather than exceptional: an orthographic hemisphere shows
    % a global extent every time, and most of that extent's ring is on
    % the far side of the sphere. GEO.FRAME's predecessor returned no
    % patches here and drew nothing, so raising instead turned a
    % drawable map into a hard failure and took fourteen GEO.MAP tests
    % with it (PV-137). The limits are still returned, because they are
    % what a clip needs and they are always well defined.
    B = emptyBoundary(V, xv, yv, colourIdx, lonBreaks, latBreaks, crs);
    B = withHorizon(B, crs, lonBreaks, latBreaks);
    return
end

tol = coincidenceTolerance(xv(ok), yv(ok));
keepIdx = keepLastOfEachRun(xv, yv, tol);
V = V(keepIdx, :);
colourIdx = colourIdx(keepIdx);
xv = xv(keepIdx);
yv = yv(keepIdx);
if numel(xv) < 3
    B = emptyBoundary(V, xv, yv, colourIdx, lonBreaks, latBreaks, crs);
    B = withHorizon(B, crs, lonBreaks, latBreaks);
    return
end

[ringX, ringY, complete] = densifiedRing(V, crs, options.Densify);

B = struct('Lon', V(:, 1), 'Lat', V(:, 2), 'X', xv, 'Y', yv, ...
    'ColourIdx', colourIdx, 'RingX', ringX, 'RingY', ringY, ...
    'Complete', complete, 'Kind', "extent", 'Tolerance', tol, ...
    'Crs', crs, 'LonLim', [min(lonBreaks) max(lonBreaks)], ...
    'LatLim', [min(latBreaks) max(latBreaks)]);
B = withHorizon(B, crs, lonBreaks, latBreaks);
end

% ======================================================================
function B = withHorizon(B, crs, lonBreaks, latBreaks)
%WITHHORIZON  Where the extent's own ring does not close, try the rim.
%   PV-216. An extent that leaves the projection's domain has no closed
%   ring of its own, and the map's edge is then the DOMAIN's rim rather
%   than the extent's. Measured against the raster: on orthographic the
%   projected rim IS the drawn edge - ink out to 145.56 pt against a rim
%   at 145.31, zero pixels beyond it, at two different centres.
%
%   IT IS THE PROJECTION'S LIMIT AND NOT THE DATA'S, and where the two
%   differ the rim is the outer one. On azimuthalequidistant, whose
%   domain reaches 178 degrees, a 5-degree global grid's furthest cell
%   centre sits 176.4984 degrees from the projection centre, so the ink
%   stops 9.4 pt inside the rim on a 500 px figure. Stated rather than
%   clamped (D-069): a rim measured from the DATA needs the grid, and
%   this function is handed an extent.
%
%   IT DOES NOT WAIT FOR THE EXTENT RING TO FAIL. Where the cap lies
%   inside the extent the map IS the cap, so the rim is the edge whether
%   or not the extent ring happens to close. It sometimes does: measured
%   on stereographic centred (-45, 30), a global extent projects a
%   COMPLETE ring of radius 1.1547 .. 5.8459 inside a map disc of radius
%   8.6630 - the antimeridian and the poles, drawn as a closed curve in
%   the middle of the map. A frame on that is not a frame.
H = horizonRing(crs, lonBreaks, latBreaks);
if isempty(H)
    return
end
B = H;
end

% ======================================================================
function B = horizonRing(crs, lonBreaks, latBreaks)
%HORIZONRING  The projection's own rim, or EMPTY where it is not the edge.
%   Empty rather than a flag beside a ring, so a caller cannot act on a
%   rim that does not apply and an omission is distinguishable from a
%   choice (R5).
B = [];
d = crs.Domain;
if d.MaxAngularDistanceFrom ~= "centre" || ~isfinite(d.MaxAngularDistanceDeg)
    % A cap around a centre is the only rim this builds. The one
    % "centralMeridian" domain - transverse Mercator, 89.5 degrees - is
    % a strip rather than a circle, and "none" has no rim at all.
    return
end
lonLim = [min(lonBreaks) max(lonBreaks)];
latLim = [min(latBreaks) max(latBreaks)];
% ONLY WHERE THE CAP LIES INSIDE THE EXTENT, so the rim is the WHOLE
% edge. Where the extent covers the cap only partly, the edge is a mix
% of extent and rim; this does not build that one, and GEO.FRAME goes
% on refusing it (D-068). A longitude span of a full turn contains every
% meridian, so only the latitude test below can fail there.
if diff(lonLim) < 360 - 1e-9
    return
end
% SAMPLED JUST INSIDE THE LIMIT, NOT ON IT. At exactly
% MaxAngularDistanceDeg the projection drops points, because its domain
% test treats the rim itself as outside: measured 9 of 72 surviving on
% stereographic, 20 of 72 on azimuthalequidistant and 66 of 72 on
% gnomonic, against 72 of 72 on all five at 1 - 1e-9 of the limit. The
% margin bounds no physical quantity - it steps off a boundary - and on
% a 90-degree cap it is 9e-8 degrees, four orders below the coincidence
% tolerance this ring is collapsed with.
inside = 1 - 1e-9;
% ONE SAMPLE PER DEGREE OF BEARING. The chord sag of a 1-degree
% step is 1 - cos(0.5 deg) = 3.8e-5 of the radius, which is 0.006 pt
% on a 145 pt map - below a device pixel, so the drawn rim reads as
% a circle. NSUB is the caller's densification for an EXTENT edge
% and does not apply: nothing interpolates between rim samples,
% because on a cap larger than a hemisphere the chord between two
% of them leaves the cap entirely (PV-216).
n = 360;
bearing = (0:(n - 1))' * (360 / n);
% RADIUS = 180/PI MAKES GEO.GREATCIRCLE'S KILOMETRES DEGREES, so the
% sphere's radius stays that function's business and is not written down
% a second time here (R1). Measured identical to the kilometre form.
V = geo.greatCircle([crs.CenterLongitude crs.CenterLatitude], ...
    Bearing = bearing, Distance = inside * d.MaxAngularDistanceDeg, ...
    Radius = 180 / pi);
if any(V(:, 2) < latLim(1) - 1e-9) || any(V(:, 2) > latLim(2) + 1e-9)
    return
end
[xv, yv] = geo.project(V(:, 1).', V(:, 2).', crs, Window = "closed");
if ~all(isfinite(xv)) || ~all(isfinite(yv))
    return
end
% COLOURIDX IS EMPTY, and that is the fact GEO.FRAME reads to refuse the
% fancy ribbon here: a rim arc spans no graticule interval, so the band
% has nothing to alternate on (D-068, D-069).
B = struct('Lon', V(:, 1), 'Lat', V(:, 2), 'X', xv, 'Y', yv, ...
    'ColourIdx', zeros(0, 1), 'RingX', xv, 'RingY', yv, ...
    'Complete', true, 'Kind', "horizon", ...
    'Tolerance', coincidenceTolerance(xv, yv), 'Crs', crs, ...
    'LonLim', lonLim, 'LatLim', latLim);
end

% ======================================================================
function B = emptyBoundary(V, xv, yv, colourIdx, lonBreaks, latBreaks, crs)
%EMPTYBOUNDARY  A boundary with no drawable ring, but with its limits.
%   Complete is false, so GEO.FRAME draws nothing - which is what it did
%   before this function existed. The limits are present regardless: an
%   extent always has them, and the clip is defined in lon/lat.
B = struct('Lon', V(:, 1), 'Lat', V(:, 2), 'X', xv, 'Y', yv, ...
    'ColourIdx', colourIdx, 'RingX', [], 'RingY', [], ...
    'Complete', false, 'Kind', "extent", 'Tolerance', 0, ...
    'Crs', crs, 'LonLim', [min(lonBreaks) max(lonBreaks)], ...
    'LatLim', [min(latBreaks) max(latBreaks)]);
end

% ======================================================================
function [V, colourIdx] = dropDegenerateMeridians(V, colourIdx, ...
        lonBreaks, latBreaks, crs)
%DROPDEGENERATEMERIDIANS  Rebuild the ring when the two meridians coincide.
%   Returns the input untouched unless the extent spans a full turn AND
%   this projection maps its first and last meridian onto the same curve.
%   In that case the boundary is the two parallels, and the OUTER one is
%   the map's outline; the inner is a hole in the data, not a map edge.
span = abs(lonBreaks(end) - lonBreaks(1));
if abs(span - 360) > 1e-9 || numel(latBreaks) < 2
    return
end
lat = linspace(latBreaks(1), latBreaks(end), 24);
[xW, yW] = geo.project(repmat(lonBreaks(1), 1, 24), lat, crs, ...
    Window = "closed");
[xE, yE] = geo.project(repmat(lonBreaks(end), 1, 24), lat, crs, ...
    Window = "closed");
ok = isfinite(xW) & isfinite(yW) & isfinite(xE) & isfinite(yE);
if nnz(ok) < 3
    return
end
% THE SAME CURVE, relative to the map's own size - an absolute threshold
% on a projected coordinate is a statement about the sphere's radius.
sep = max(hypot(xW(ok) - xE(ok), yW(ok) - yE(ok)));
scale = hypot(max(xW(ok)) - min(xW(ok)), max(yW(ok)) - min(yW(ok)));
if ~isfinite(scale) || scale <= 0 || sep > 1e-6 * scale
    return
end

% The two parallels, each traced once round. Whichever encloses the
% larger area is the outline.
[xA, yA] = geo.project(lonBreaks, repmat(latBreaks(1), 1, numel(lonBreaks)), ...
    crs, Window = "closed");
[xB, yB] = geo.project(lonBreaks, repmat(latBreaks(end), 1, numel(lonBreaks)), ...
    crs, Window = "closed");
if ringExtent(xA, yA) >= ringExtent(xB, yB)
    outer = latBreaks(1);
    [xo, yo] = deal(xA, yA);
else
    outer = latBreaks(end);
    [xo, yo] = deal(xB, yB);
end

% AND THE OUTER PARALLEL MUST ACTUALLY BE THE OUTLINE. Coinciding
% meridians are necessary and not sufficient: an oblique Mercator is
% periodic too, so its two geographic meridians also land together - and
% its boundary is nothing like a parallel. Measured before the guard was
% added, the rebuilt ring there was 0.373 across a map 6.253 wide, a
% closed loop in the middle of nowhere. So the candidate is compared
% against the projected extent it claims to bound, and rejected unless
% it covers it.
[gLon, gLat] = meshgrid(linspace(lonBreaks(1), lonBreaks(end), 24), ...
    linspace(latBreaks(1), latBreaks(end), 24));
[gx, gy] = geo.project(gLon(:).', gLat(:).', crs, Window = "closed");
whole = ringExtent(gx, gy);
if isfinite(whole) && whole > 0 && ringExtent(xo, yo) < 0.9 * whole
    return
end

n = numel(lonBreaks) - 1;               % +180 repeats -180: drop one
V = [lonBreaks(1:n).', repmat(outer, n, 1)];
colourIdx = (1:n).';
end

% ======================================================================
function e = ringExtent(x, y)
%RINGEXTENT  Bounding diagonal of a projected parallel, NaNs ignored.
ok = isfinite(x) & isfinite(y);
if nnz(ok) < 2
    e = -inf;
    return
end
e = hypot(max(x(ok)) - min(x(ok)), max(y(ok)) - min(y(ok)));
end

% ======================================================================
function [V, colourIdx] = traceExtent(lonBreaks, latBreaks)
%TRACEEXTENT  The extent rectangle in lon/lat, once round.
%   The colour index is the BREAK INTERVAL each edge spans, not the
%   traversal position: indexed by position, opposite sides fall out of
%   phase whenever the top edge starts somewhere the bottom edge did not.
nLon = numel(lonBreaks);
nLat = numel(latBreaks);
bottom = [lonBreaks(:), repmat(latBreaks(1), nLon, 1)];
right = [repmat(lonBreaks(end), nLat - 1, 1), latBreaks(2:end).'];
topLon = fliplr(lonBreaks);
top = [topLon(2:end).', repmat(latBreaks(end), nLon - 1, 1)];
leftLat = fliplr(latBreaks);
left = [repmat(lonBreaks(1), max(nLat - 2, 0), 1), ...
        leftLat(2:max(end - 1, 1)).'];
V = [bottom; right; top; left];

colourIdx = zeros(size(V, 1), 1);
for k = 1:size(V, 1)
    kNext = mod(k, size(V, 1)) + 1;
    if abs(V(k, 2) - V(kNext, 2)) > 1e-9
        j = find(abs(latBreaks - min(V(k, 2), V(kNext, 2))) < 1e-9, 1);
    else
        j = find(abs(lonBreaks - min(V(k, 1), V(kNext, 1))) < 1e-9, 1);
    end
    if isempty(j)
        j = k;
    end
    colourIdx(k) = j;
end
end

% ======================================================================
function tol = coincidenceTolerance(x, y)
%COINCIDENCETOLERANCE  "The same point", relative to the map's own size.
%   An absolute threshold on a projected coordinate is a statement about
%   units, because a projected coordinate carries the sphere's radius.
%   See DESCRIPTION for the two measured populations this sits between.
d = hypot(max(x) - min(x), max(y) - min(y));
if ~isfinite(d) || d <= 0
    d = 1;
end
tol = 1e-9 * d;
end

% ======================================================================
function keepIdx = keepLastOfEachRun(x, y, tol)
%KEEPLASTOFEACHRUN  Drop a vertex whose successor lands on the same point.
%   A NON-FINITE vertex is always kept: GEO.PROJECT returns NaN outside
%   the domain and the frame skips those edges deliberately, so merging
%   across one would join two edges the projection had separated.
n = numel(x);
keep = true(1, n);
for k = 1:n
    kNext = mod(k, n) + 1;
    if all(isfinite([x(k) y(k) x(kNext) y(kNext)])) && ...
            hypot(x(kNext) - x(k), y(kNext) - y(k)) < tol
        keep(k) = false;
    end
end
keepIdx = find(keep);
end

% ======================================================================
function [ringX, ringY, complete] = densifiedRing(V, crs, nSub)
%DENSIFIEDRING  The boundary as a polygon dense enough to clip against.
%   Each edge is sampled in lon/lat and then projected, which is the same
%   order the frame's bands use - sampling after projection would cut the
%   corners of every curved boundary.
nV = size(V, 1);
ringX = zeros(1, nV * (nSub - 1));
ringY = zeros(1, nV * (nSub - 1));
m = 0;
complete = true;
for k = 1:nV
    kNext = mod(k, nV) + 1;
    lonA = V(k, 1);
    lonB = V(kNext, 1);
    if abs(lonA - lonB) > 180
        lonB = lonB - 360 * sign(lonB - lonA);
    end
    lonS = linspace(lonA, lonB, nSub);
    latS = linspace(V(k, 2), V(kNext, 2), nSub);
    % Densified points ALONG the ring: same window, or an edge segment
    % would jump the seam its endpoints were kept off (PV-145).
    [xs, ys] = geo.project(lonS, latS, crs, Window = "closed");
    xs = xs(1:end-1);                   % the next edge repeats the corner
    ys = ys(1:end-1);
    good = isfinite(xs) & isfinite(ys);
    complete = complete && all(good);
    n = nnz(good);
    ringX(m + (1:n)) = xs(good);
    ringY(m + (1:n)) = ys(good);
    m = m + n;
end
ringX = ringX(1:m);
ringY = ringY(1:m);
end
