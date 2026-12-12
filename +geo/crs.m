function c = crs(name, options)
%GEO.CRS  Validated projection spec with a queryable domain.
%
%   SYNTAX
%     C = GEO.CRS(NAME)
%     C = GEO.CRS(NAME, Name, Value)
%
%   DESCRIPTION
%     Builds the one struct that carries all projection state. Every later
%     layer reads it and nothing re-derives it: forward projection, inverse
%     projection, scale factors, domain clipping and the graticule all take
%     their parameters from here.
%
%     WHY A STRUCT AND NOT A CLASSDEF (decision D-002). Save and load are
%     trivial, arrays of them are idiomatic, and there are no copy-semantics
%     surprises for numerical users. The trade is that nothing stops a caller
%     assigning a field by hand; GEO.INTERNAL.MUSTBECRS exists so that every
%     consumer at least checks it was built here. Revisit if these structs
%     ever acquire behaviour rather than just fields.
%
%     WHY THE CONE CONSTANT IS COMPUTED HERE. v1 recomputed it inside each
%     conic branch of the projection, so a change had to be made twice and
%     was made once. It is computed exactly once, in this function.
%
%     THE DOMAIN, AND WHY IT HAS TWO NUMBERS RATHER THAN ONE. Defect F12
%     was not that v1 clipped - it is that v1's literals (cosc < -0.9,
%     cosc < 0.1, cosc < -0.9994) served simultaneously as a mathematical
%     guard and a cosmetic clip, and nothing said which was which.
%     Declaring the same rounded numbers in a tidier struct would have
%     reproduced that defect with better manners. So DOMAIN carries both:
%
%       MaxAngularDistanceDeg  what geo.project actually clips at
%       SingularityDeg         where the mathematics genuinely fails
%       ClipIsCosmetic         true when the two differ
%
%     Measured (mirror `stage_a.check_declared_domains`, finding PV-038):
%     of the four clipped projections only ORTHOGRAPHIC has a clip that is
%     the singularity. Gnomonic is clipped 6 degrees inside a divergence
%     at 90; stereographic 26 degrees inside a singularity at 180; and
%     azimuthal equidistant has no forward singularity at all - its 178 is
%     a conditioning guard for the inverse, where the antipode maps to a
%     whole circle.
%
%     The clip VALUES are v1's, deliberately: keeping them means a v2
%     figure covers the same extent as the v1 figure it replaces, and no
%     existing plot silently changes. They are inherited cosmetic choices,
%     recorded as such rather than presented as derivations. v1's literals
%     in degrees are 154.158, 84.261, 178.015 and 90.000; the declared
%     values round each one INWARD.
%
%   INPUTS
%     name  (1,1) string  One of the nineteen supported projections:
%                         equirectangular, mercator, transversemercator,
%                         cylindricalequalarea, robinson, mollweide,
%                         hammer, winkeltripel, sinusoidal, equalearth,
%                         obliquemercator, lambert, stereographic,
%                         orthographic, azimuthalequidistant, gnomonic,
%                         polarstereographic, lambertconformal, albers.
%                         GEO.INTERNAL.PROJECTIONNAMES is the authority
%                         and this list is checked against it by
%                         TestA1_crs; it read "sixteen" and omitted
%                         stereographic and orthographic until PV-184
%                         added a nineteenth and made the gap visible.
%
%   OPTIONS
%     CenterLongitude    (1,1) double  [0]         Degrees East.
%     CenterLatitude     (1,1) double  [NaN]       Degrees North; NaN
%                                                  resolves per class.
%     Hemisphere         (1,1) string  ["north"]   "north" | "south";
%                                                  polar stereographic only.
%     StandardParallel   (1,1) double  [NaN]       Degrees; conics and
%                                                  polar stereographic.
%     StandardParallel2  (1,1) double  [NaN]       Degrees; conics. NaN
%     Azimuth      []       obliquemercator only: heading of the oblique
%                           equator at the centre, degrees clockwise
%                           from north - GMT's -Jo form A.
%     SecondPoint  []       [lon lat] of another point on the oblique
%                           equator - form B, for a profile known by its
%                           endpoints.
%     Pole         []       [lon lat] of the oblique equator's pole -
%                           form C. Exactly one of the three; they are
%                           one fact said three ways (PV-183).
%     Horizon          []       Angular radius of the map, degrees, for
%                               the azimuthal family and
%                               transversemercator - GMT's third -JF
%                               field. EMPTY takes the table's default,
%                               which sits short of the singularity on
%                               cosmetic grounds (84 of 90 for
%                               gnomonic, 154 of 180 for stereographic).
%                               A value at or past the singularity is
%                               REFUSED rather than clamped.
%                                                  means the tangent case.
%     Radius             (1,1) double  [6371.0072] km, authalic (D-001).
%
%   OUTPUTS
%     c  (1,1) struct  Fields:
%          Identity          (1,1) string   Always "geo.crs".
%          Name              (1,1) string   As validated.
%          CenterLongitude   (1,1) double   Degrees East.
%          CenterLatitude    (1,1) double   Degrees North, resolved.
%          Hemisphere        (1,1) string   "north" | "south".
%          StandardParallel  (1,1) double   Degrees, NaN if unused.
%          StandardParallel2 (1,1) double   Degrees, NaN if unused.
%          Radius            (1,1) double   km.
%          ConeConstant      (1,1) double   NaN unless conic.
%          Class             (1,1) string   "cylindrical" |
%                                           "pseudocylindrical" |
%                                           "azimuthal" | "conic".
%          IsWholeWorld      (1,1) logical  True if the whole sphere maps
%                                           to a bounded image.
%          Domain            (1,1) struct   Fields:
%            MaxAngularDistanceDeg   (1,1) double  Clip; NaN unlimited.
%            MaxAngularDistanceFrom  (1,1) string  "centre" |
%                                                  "centralMeridian" |
%                                                  "none".
%            SingularityDeg          (1,1) double  NaN if none.
%            ClipIsCosmetic          (1,1) logical
%            LatLimit                (1,2) double  Degrees, inclusive.
%
%   ACCURACY
%     Cone constants, oracle O4 (pyproj/PROJ) and O3 (analytic), values
%     from tools/mirror/geomap_mirror/out/reference_values.json:
%       LCC 33/45      n = 0.6304776973 (spherical). NOT 0.6304962, which
%                      is the ELLIPSOIDAL Clarke-1866 value for a model
%                      geoMap does not use - finding PV-011, and the purest
%                      example in this project of a real number from the
%                      wrong world.
%       Albers 29.5/45.5 recorded in the same file.
%     Degeneracy is EXACT, not approximate (mirror, finding PV-039):
%     p1 = -p2 gives n identically 0 for both conics, at every pair
%     measured. LCC returns negative zero; -0 == 0 in MATLAB, so the guard
%     below reads |n| and is insensitive to the sign.
%
%   ERRORS
%     Projection identity:
%       geo:crs:UnknownProjection    - name is not one of the sixteen
%     Conic parameters:
%       geo:crs:MissingParallel      - a conic without StandardParallel
%       geo:crs:DegenerateConic      - |cone constant| < 1e-12, i.e. the
%                                      cone has opened into a plane
%     Horizon:
%       geo:crs:HorizonNotUsed          - Horizon given to a projection
%                                         with no angular horizon
%       geo:crs:HorizonBeyondSingularity - Horizon at or past where the
%                                          projection diverges
%     Parameter applicability:
%       geo:crs:ParallelNotUsed      - StandardParallel or
%                                      StandardParallel2 given to a
%     Oblique equator:
%       geo:crs:ObliqueNotUsed       - a form given to a projection with
%                                      no oblique equator
%       geo:crs:ObliqueUnspecified   - obliquemercator with no form at
%                                      all, which has no equator to
%                                      project onto
%       geo:crs:ObliqueOverspecified - more than one form
%       geo:crs:ObliqueDegenerate    - a second point coincident with
%                                      the centre or antipodal to it
%                                      projection that does not read it
%     Domain parameters:
%       geo:crs:BadStandardParallel  - a standard parallel outside
%                                      (-90, 90), where cos or tan is
%                                      singular
%       geo:crs:PolarParallelSign    - polar stereographic standard
%                                      parallel in the wrong hemisphere
%
%   EXAMPLE
%     c = geo.crs("mollweide", CenterLongitude = 0);
%     c = geo.crs("lambertconformal", CenterLongitude = -96, ...
%                 CenterLatitude = 23, StandardParallel = 33, ...
%                 StandardParallel2 = 45);
%     c.Domain.ClipIsCosmetic
%
%   LIMITATIONS
%     Spherical only (D-001), authalic radius. Geometric error against a
%     WGS84 ellipsoid is at most about 0.3%, measured at -0.268% on the
%     Paris-New York great circle - invisible at figure scale and quite
%     unsuitable for survey work. This is a visualisation tool.
%
%   See also GEO.WRAPLONGITUDE, GEO.SPLITANTIMERIDIAN,
%   GEO.INTERNAL.MUSTBECRS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    name (1,1) string
    options.CenterLongitude (1,1) double {mustBeReal, mustBeFinite} = 0
    options.CenterLatitude (1,1) double {mustBeReal} = NaN
    options.Hemisphere (1,1) string ...
        {mustBeMember(options.Hemisphere, ["north" "south"])} = "north"
    options.StandardParallel (1,1) double {mustBeReal} = NaN
    options.StandardParallel2 (1,1) double {mustBeReal} = NaN
    % PV-183. The oblique equator, said one of three ways - GMT's -Jo
    % forms. EMPTY throughout per R5, so the resolver can tell which was
    % given and refuse two at once rather than pick.
    options.Azimuth {mustBeScalarOrEmpty, mustBeReal, mustBeFinite} = []
    options.SecondPoint double {mustBeReal} = []
    options.Pole double {mustBeReal} = []
    % PV-182. EMPTY, not the table's value, so an omission stays
    % distinguishable from a caller who named the same number (R5).
    % The table supplies it when nothing was said; a caller who says
    % something is obeyed or refused, never quietly clamped.
    options.Horizon {mustBeScalarOrEmpty, mustBeReal, mustBePositive} = []
    options.Radius (1,1) double {mustBeReal, mustBePositive} = 6371.0072
end

name = lower(strtrim(name));
if ~any(name == geo.internal.projectionNames())
    error('geo:crs:UnknownProjection', ...
        ['"%s" is not a supported projection. The sixteen are: %s.'], ...
        name, strjoin(geo.internal.projectionNames(), ', '));
end

cls = classOf(name);

% --- standard parallels ---------------------------------------------
sp1 = options.StandardParallel;
sp2 = options.StandardParallel2;
% --- an option that cannot be honoured is REFUSED, not stored --------
% PV-185b. StandardParallel was validated here, recorded in the struct
% and read by exactly three sites - the two conics and the polar case -
% so geo.crs("equirectangular", StandardParallel = 45) was accepted,
% stored, and had no effect whatever. That is R4's forbidden fourth
% outcome, degrading silently, and R5's exact failure mode: the caller's
% intention sat in the struct next to a result that ignored it.
%
% The cost is not hypothetical. A caller asking for a standard parallel
% is asking to fix the 1/cos(phi) stretch - about 2.9x at 70N, which is
% the Greenland window - and got a Plate Carree with their parameter
% filed beside it.
%
% REFUSING IS NOT HONOURING, and the other half of PV-185 stays open:
% PV-185a. equirectangular NOW TAKES IT, as GMT's -Jq does. The
% parallel is where the scale is true: x = lam * cos(sp1), so one
% degree of longitude there is drawn as one degree of latitude.
% Without it the projection is Plate Carree, sp1 = 0, and a
% high-latitude window is stretched by 1/cos(phi) - about 2.9x at
% 70N, which is the Greenland case.
%
% THIS RUNS BEFORE THE RANGE CHECK on purpose. Telling a caller that 95
% is beyond a pole, when the projection would not have used the number
% at all, names the wrong problem and sends them to fix the value
% instead of the option.
% PV-183. THE THREE FORMS INTO ONE POLE. GMT offers a centre plus an
% AZIMUTH, a centre plus a SECOND POINT on the oblique equator, or the
% POLE outright, and the choice among them is the useful part: a swath
% is known by its heading, a profile by its endpoints, a rotated frame
% by its pole. They are one fact said three ways, so they resolve here
% and nothing downstream knows which was used.
%
% THE CONVENTION IS THE TRAP, and the mirror found it three times
% before this was written: Snyder's forward takes the pole shifted 90
% degrees in longitude, a cross product gives the TRUE pole, and
% pairing them puts the centre off its own oblique equator. Everything
% here is the true pole, certified against PROJ's omerc at 1.2e-15.
obliquePole = [NaN NaN];
if name == "obliquemercator"
    obliquePole = geo.internal.obliquePole(options.CenterLongitude, ...
        options.CenterLatitude, Azimuth = options.Azimuth, ...
        SecondPoint = options.SecondPoint, Pole = options.Pole);
    if any(isnan(obliquePole))
        error('geo:crs:ObliqueUnspecified', ...
            ['obliquemercator is DEFINED by its oblique equator, so one ' ...
             'of Azimuth, SecondPoint or Pole must be given. Without ' ...
             'one there is no equator to project onto and every point ' ...
             'would come back NaN - a projection that silently maps ' ...
             'nothing is worse than one that refuses to be built.']);
    end
elseif ~isempty(options.Azimuth) || ~isempty(options.SecondPoint) || ...
        ~isempty(options.Pole)
    error('geo:crs:ObliqueNotUsed', ...
        ['Azimuth, SecondPoint and Pole define the oblique equator and ' ...
         'only obliquemercator has one; %s does not. Refused rather ' ...
         'than stored and ignored, for the reason StandardParallel is ' ...
         '(PV-185b).'], name);
end

% PV-184. The cylindrical equal-area family is ONE projection whose
% standard parallel names the member - 0 is Lambert's, 30 Behrmann's,
% 45 Gall-Peters' - so it reads the parallel like the others here.
readsParallel = (cls == "conic") || any(name == ["polarstereographic" ...
    "equirectangular" "cylindricalequalarea"]);
if ~isnan(sp1) && ~readsParallel
    error('geo:crs:ParallelNotUsed', ...
        ['StandardParallel = %g was given for %s, which does not read ' ...
         'it: only the conics, polarstereographic, equirectangular ' ...
         'and cylindricalequalarea do. ' ...
         'rather than stored and ignored, because an option that had ' ...
         'no effect is indistinguishable in the result from one that ' ...
         'worked. Drop it, or choose a projection that has a standard ' ...
         'parallel.'], sp1, name);
end
if ~isnan(sp2) && cls ~= "conic"
    error('geo:crs:ParallelNotUsed', ...
        ['StandardParallel2 = %g was given for %s. Only a conic has a ' ...
         'second standard parallel - it is what makes the cone secant ' ...
         'rather than tangent - so there is nothing here for it to ' ...
         'mean.'], sp2, name);
end

for p = [sp1 sp2]
    if ~isnan(p) && abs(p) >= 90
        error('geo:crs:BadStandardParallel', ...
            ['Standard parallel %g is at or beyond a pole. cos and tan ' ...
             'are singular there, so no cone or scale factor exists. ' ...
             'Use a parallel strictly inside (-90, 90).'], p);
    end
end

if cls == "conic" && isnan(sp1)
    error('geo:crs:MissingParallel', ...
        ['%s is a conic and needs at least StandardParallel. With one ' ...
         'parallel the cone is tangent; with two it is secant.'], name);
end

if name == "polarstereographic"
    if isnan(sp1)
        sp1 = 90 * hemiSign(options.Hemisphere);
    elseif sign(sp1) ~= hemiSign(options.Hemisphere) && sp1 ~= 0
        error('geo:crs:PolarParallelSign', ...
            ['Hemisphere is "%s" but StandardParallel is %g. A polar ' ...
             'stereographic true-scale parallel lies in the hemisphere ' ...
             'being mapped; the mismatch is almost always a dropped ' ...
             'minus sign rather than an intention.'], ...
            options.Hemisphere, sp1);
    end
end

% --- cone constant, computed exactly once ----------------------------
n = NaN;
if cls == "conic"
    n = coneConstant(name, sp1, sp2);
    if abs(n) < 1e-12
        error('geo:crs:DegenerateConic', ...
            ['Standard parallels %g and %g give a cone constant of %g. ' ...
             'Symmetric parallels open the cone into a plane, where the ' ...
             'projection is undefined. This is exact rather than ' ...
             'approximate: p1 = -p2 gives identically zero.'], ...
            sp1, sp2, n);
    end
end

% --- centre latitude, resolved per class -----------------------------
lat0 = options.CenterLatitude;
if isnan(lat0)
    switch name
        case "polarstereographic"
            lat0 = 90 * hemiSign(options.Hemisphere);
        otherwise
            % Cylindrical, pseudocylindrical, azimuthal and conic all
            % default to the equator. Stated rather than assumed: an
            % azimuthal centred on the equator is a legitimate default,
            % not a placeholder.
            lat0 = 0;
    end
end

c = struct( ...
    'Identity', "geo.crs", ...
    'Name', name, ...
    'CenterLongitude', options.CenterLongitude, ...
    'CenterLatitude', lat0, ...
    'Hemisphere', options.Hemisphere, ...
    'StandardParallel', sp1, ...
    'StandardParallel2', sp2, ...
    'Radius', options.Radius, ...
    'ConeConstant', n, ...
    'ObliquePole', obliquePole, ...
    'Class', cls, ...
    'IsWholeWorld', isWholeWorld(name), ...
    'Domain', domainOf(name, options.Hemisphere, n, options.Horizon));
end

% ======================================================================
function cls = classOf(name)
%CLASSOF  The four families, one authority.
%   Hammer and Winkel Tripel are modified azimuthals by construction and
%   pseudocylindrical in use and in shape; they are filed with the
%   pseudocylindricals because that is the grouping every consumer needs
%   (the global equal-area integral, the whole-world flag, the graticule
%   densification), and the handover's Stage B accuracy table groups them
%   the same way.
%
%   CELL arrays in the case labels, not string arrays. MATLAB's SWITCH
%   treats a cell as a list of alternatives and a string ARRAY as a single
%   value to compare against, so `case ["a" "b"]` matches nothing and
%   falls silently through to OTHERWISE. Measured on the first run: every
%   conic was classified "azimuthal", its cone constant was therefore
%   never computed, and geo.crs("lambertconformal", ...) returned
%   ConeConstant = NaN without complaint.
switch name
    case {"equirectangular", "mercator", "transversemercator", ...
          "obliquemercator", "cylindricalequalarea"}
        cls = "cylindrical";
    case {"robinson", "mollweide", "hammer", "winkeltripel", "sinusoidal", "equalearth"}
        cls = "pseudocylindrical";
    case {"lambertconformal", "albers"}
        cls = "conic";
    otherwise
        cls = "azimuthal";
end
end

function tf = isWholeWorld(name)
%ISWHOLEWORLD  Does the entire sphere map to a bounded image?
%   Mercator is excluded although it is a whole-world projection in
%   common speech: its poles are at infinity, which is why it needs a
%   latitude limit at all.
tf = any(name == ["equirectangular" "robinson" "mollweide" "hammer" ...
                  "winkeltripel" "sinusoidal" "equalearth" ...
                  "cylindricalequalarea"]);
end

function d = domainOf(name, hemisphere, coneN, horizon)
%DOMAINOF  The single authority for every projection limit (F12).
%
%   The four clip values are v1's, in degrees, rounded inward from the
%   angle its cos-threshold actually meant. Kept deliberately so a v2
%   figure covers the same extent as the v1 figure it replaces.
%
%   THREE OF THESE DOMAINS DEPEND ON A PARAMETER, NOT ONLY ON THE NAME,
%   and the first version of this table did not, which is why it takes
%   three arguments now. Polar stereographic diverges at the pole
%   OPPOSITE its own, so north and south have mirror-image domains; a
%   conformal conic diverges at whichever pole its cone does not wrap,
%   which is decided by the SIGN OF THE CONE CONSTANT and therefore by
%   the standard parallels the caller chose. A table keyed on the name
%   alone cannot express any of that, and silently returned [-90 90].
%
%   WHAT THAT COST, MEASURED. `geo.project(0, -90, polarstereographic
%   north)` returned 3.266e+16 - not NaN, not an error, a finite number.
%   Drawn, it set the axis limits to 3e16 and the map became one pixel.
%   Lambert conformal was subtler and worse: its longest projected
%   graticule segment GREW with sampling, 7.1 at 64 points to 98.6 at
%   4096, because a finer sample lands closer to the pole it diverges
%   at. Anything that refines until a length criterion is met would
%   never terminate.
%
%   The clip is set five degrees short of the divergence, which is the
%   margin Mercator already used for the same reason. It is cosmetic:
%   the mathematics is fine right up to the pole, and nobody draws a
%   polar stereographic map of the far hemisphere.
maxDist = NaN;
distFrom = "none";
singular = NaN;
latLim = [-90 90];

switch name
    case "stereographic"
        maxDist = 154;      distFrom = "centre";    singular = 180;
    case "gnomonic"
        maxDist = 84;       distFrom = "centre";    singular = 90;
    case "azimuthalequidistant"
        maxDist = 178;      distFrom = "centre";    singular = NaN;
    case "orthographic"
        maxDist = 90;       distFrom = "centre";    singular = 90;
    case "lambert"
        % Lambert azimuthal equal-area is defined everywhere including
        % the antipode; only the INVERSE is ill-conditioned there, which
        % is why its round-trip tolerance is 1e-8 and not 1e-9 (PV-010).
        %
        % DEFINED IS NOT DRAWABLE, and the difference cost a graticule
        % (PV-141). The antipode maps to the whole BOUNDARY CIRCLE, so a
        % line crossing it leaves one rim and arrives at the opposite
        % one: two samples either side land a full diameter apart, and
        % refining never closes that gap because it converges on a
        % diameter rather than on zero. Measured through a graticule at
        % the antipodal meridian: worst segment 0.7080 of the map
        % diagonal against a criterion of 0.005, while all fifteen other
        % projections sat at or under it.
        %
        % This is the azimuthal branch cut, the exact analogue of the
        % antimeridian on a cylinder. Every azimuthal projection has
        % one; the others simply clip far short of theirs and never
        % reach it - azimuthal equidistant stops at 178 for this reason
        % and no other. Lambert now stops at 179.5, half a degree short,
        % on the same cosmetic grounds Mercator and the conics use.
        %
        % It was invisible until PV-140: the extent used to stop one
        % cell short of the world, so no graticule tick ever landed on
        % the antipodal meridian.
        maxDist = 179.5;    distFrom = "centre";    singular = 180;
    case "transversemercator"
        % Distance from the central meridian's great circle, not from a
        % point: the singularity is a line, 90 degrees away, where the
        % cylinder's seam runs.
        maxDist = 89.5;     distFrom = "centralMeridian";  singular = 90;
    case "mercator"
        latLim = [-85 85];  singular = 90;
    case "polarstereographic"
        singular = 90;
        latLim = farPoleClip(hemisphere == "north");
    case "lambertconformal"
        % Albers is NOT here on purpose: its rho is bounded at both
        % poles - it is an equal-area conic - so it has no singularity
        % to clip and adding one would remove map for no reason.
        singular = 90;
        latLim = farPoleClip(coneN > 0);
end

% PV-182. THE HORIZON IS THE CALLER'S IF THEY NAMED ONE. GMT makes it a
% projection parameter - -JF-120/35/60/12c is a gnomonic centred at
% 120W/35N with a SIXTY-degree horizon - and this table used to be the
% only voice on the subject, so a regional azimuthal map had to be
% framed by a lon/lat rectangle, which is a different shape from the
% circular horizon the projection actually has.
%
% REFUSED, NOT CLAMPED, beyond the singularity. The defaults sit short
% of it on cosmetic grounds - 154 against 180, 84 against 90 - and a
% caller who asks for more is asking for something the mathematics does
% not have, which R4 says to reject rather than silently satisfy with a
% different number. A projection with no horizon at all is refused for
% a different reason: there is nothing for the value to mean.
if ~isempty(horizon)
    if isnan(maxDist)
        error('geo:crs:HorizonNotUsed', ...
            ['Horizon = %g was given for %s, which has no angular ' ...
             'horizon: it is not an azimuthal projection and clips ' ...
             'by latitude or not at all. Only the azimuthal family ' ...
             'and transversemercator read it.'], horizon, name);
    end
    if ~isnan(singular) && horizon >= singular
        error('geo:crs:HorizonBeyondSingularity', ...
            ['Horizon = %g is at or beyond %s''s singularity at %g ' ...
             'degrees, where the projection diverges. The default ' ...
             '%g sits short of it on cosmetic grounds; a larger ' ...
             'horizon is a choice, but this one is not available.'], ...
            horizon, name, singular, maxDist);
    end
    maxDist = horizon;
end

d = struct( ...
    'MaxAngularDistanceDeg', maxDist, ...
    'MaxAngularDistanceFrom', distFrom, ...
    'SingularityDeg', singular, ...
    'ClipIsCosmetic', ~isnan(maxDist) && ...
                      (isnan(singular) || maxDist < singular), ...
    'LatLimit', latLim);
end

function latLim = farPoleClip(divergesAtSouth)
%FARPOLECLIP  Stop five degrees short of the pole that diverges.
if divergesAtSouth
    latLim = [-85 90];
else
    latLim = [-90 85];
end
end

function n = coneConstant(name, sp1, sp2)
%CONECONSTANT  Snyder's cone constants, computed once for the toolbox.
p1 = deg2rad(sp1);
if isnan(sp2)
    p2 = p1;                    % tangent case
else
    p2 = deg2rad(sp2);
end
if name == "lambertconformal"
    if abs(p1 - p2) < 1e-9
        n = sin(p1);            % the tangent-case limit
    else
        n = log(cos(p1) / cos(p2)) / ...
            log(tan(pi/4 + p2/2) / tan(pi/4 + p1/2));
    end
else
    n = (sin(p1) + sin(p2)) / 2;
end
end

function s = hemiSign(hemisphere)
s = 1;
if hemisphere == "south"
    s = -1;
end
end
