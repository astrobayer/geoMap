function pole = obliquePole(lonc, latc, form)
%GEO.INTERNAL.OBLIQUEPOLE  Three ways to say one oblique equator (PV-183).
%
%   SYNTAX
%     pole = GEO.INTERNAL.OBLIQUEPOLE(lonc, latc, Azimuth = a)
%
%   DESCRIPTION
%     GMT's -Jo takes a centre plus an AZIMUTH, a centre plus a SECOND
%     POINT on the oblique equator, or the POLE outright. They are one
%     fact said three ways - a swath is known by its heading, a profile
%     by its endpoints, a rotated frame by its pole - so they resolve to
%     one parameterisation here and nothing downstream knows which was
%     used. Exactly one may be given; two is two statements of one fact
%     and is refused rather than resolved by precedence (PV-185b).
%
%     THE CONVENTION IS THE TRAP. Snyder's forward takes the pole
%     shifted 90 degrees in longitude; a cross product of two position
%     vectors gives the TRUE pole. Pairing one with the other puts the
%     centre 0.55 radians off its own oblique equator, which is what
%     the mirror measured before this was written. Everything here is
%     the TRUE pole, certified against PROJ's omerc at 1.2e-15.
%
%   INPUTS
%     lonc, latc   (1,1) double  The centre, degrees.
%   OPTIONS
%     Azimuth      []            Heading of the oblique equator at the
%                                centre, degrees clockwise from north.
%     SecondPoint  []            [lon lat] of another point on it.
%     Pole         []            [lon lat] of the pole itself.
%                                Exactly one of the three, or none.
%
%   OUTPUTS
%     pole  (1,2) double  [lon lat] of the oblique equator's north pole,
%                         degrees; [NaN NaN] when none was given.
%
%   ACCURACY
%     Exact to the arithmetic. The forms agree with each other to
%     8.5e-07 degrees, measured in the mirror on the equator itself
%     rather than on the pole, because a great circle has TWO poles and
%     the forms need not pick the same one.
%
%   ERRORS
%     Form:
%       geo:crs:ObliqueOverspecified - more than one form given
%       geo:crs:ObliqueDegenerate    - the second point is coincident
%                                      with the centre or antipodal to
%                                      it, so they name no great circle
%
%   EXAMPLE
%     p = geo.internal.obliquePole(10, 45, Azimuth = 30);
%
%   See also GEO.CRS, GEO.PROJECT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 04-Sep-2026 | Claude Opus 5 (Anthropic)

arguments
    lonc (1,1) double
    latc (1,1) double
    form.Azimuth {mustBeScalarOrEmpty, mustBeReal, mustBeFinite} = []
    form.SecondPoint double {mustBeReal} = []
    form.Pole double {mustBeReal} = []
end

azimuth = form.Azimuth;  secondPoint = form.SecondPoint;  poleSpec = form.Pole;
given = [~isempty(azimuth), ~isempty(secondPoint), ~isempty(poleSpec)];
if nnz(given) > 1
    names = ["Azimuth" "SecondPoint" "Pole"];
    error('geo:crs:ObliqueOverspecified', ...
        ['Azimuth, SecondPoint and Pole each fix the oblique equator; ' ...
         'give one. Given: %s.'], strjoin(names(given), ', '));
end
if ~any(given)
    pole = [NaN NaN];
    return
end

if ~isempty(poleSpec)
    pole = [poleSpec(1) poleSpec(2)];
    return
end

if ~isempty(azimuth)
    % The centre must lie ON the oblique equator, which is what fixes
    % the pole's longitude: sin(lonc - lonp) = tan(latp) tan(latc).
    latp = asind(cosd(latc) * sind(azimuth));
    lonp = lonc - asind(tand(latp) * tand(latc)) - 90;
    % geo.wrapLongitude, not wrapTo180: the latter is MAPPING TOOLBOX,
    % and this toolbox draws on base MATLAB alone. TestIntegration
    % caught it - the one point that watches for exactly this.
    pole = [geo.wrapLongitude(lonp, 0) latp];
    return
end

% Two points: the pole of the great circle through them is their cross
% product, normalised, taken northern so one equator has one answer.
a = unitVector(lonc, latc);
b = unitVector(secondPoint(1), secondPoint(2));
n = cross(a, b);
len = norm(n);
if len < 1e-12
    error('geo:crs:ObliqueDegenerate', ...
        ['The second point (%g, %g) is coincident with the centre or ' ...
         'antipodal to it, so the two name no unique great circle and ' ...
         'there is no oblique equator to project onto.'], ...
        secondPoint(1), secondPoint(2));
end
n = n / len;
if n(3) < 0
    n = -n;
end
pole = [atan2d(n(2), n(1)) asind(n(3))];
end

% ======================================================================
function v = unitVector(lon, lat)
%UNITVECTOR  A geographic point as a direction on the unit sphere.
v = [cosd(lat) * cosd(lon), cosd(lat) * sind(lon), sind(lat)];
end
