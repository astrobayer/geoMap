function flag = gmtProjectionFlag(crs, size)
%GEO.INTERNAL.GMTPROJECTIONFLAG  GMT's -J option for a GEO.CRS, from one table.
%
%   SYNTAX
%     FLAG = GEO.INTERNAL.GMTPROJECTIONFLAG(CRS)
%     FLAG = GEO.INTERNAL.GMTPROJECTIONFLAG(CRS, SIZE)
%
%   DESCRIPTION
%     Translates the one struct that carries all projection state into the
%     -J option GMT reads. This file IS the translation table: nothing
%     else in the GMT backend composes a -J string, so a projection that
%     draws wrongly under GMT has exactly one place to be wrong in (R1).
%     PV-247, D-072.
%
%     WHY UPPERCASE WIDTH BY DEFAULT. geoMap sizes a map by its page, not
%     by a ratio to the ground, and GMT's width form -JW0/15c says the
%     same thing. The scale form ("1:1", lowercase codes) exists for the
%     reference test, where GEO.PROJECT's Earth-radius units must be
%     compared with GMT's MAPPROJECT output without a page in between.
%
%     WHY THE ELLIPSOID IS NOT IN THE FLAG. geoMap projects on a sphere;
%     GMT's default is WGS-84 and it honours that for the transverse
%     Mercator, the conics and the azimuthals. The compiler therefore sets
%     PROJ_ELLIPSOID = Sphere once per script (GEO.GMTSCRIPT). That
%     sphere is GMT's mean radius, 6371008.7714 m, against GEO.CRS's
%     Radius; the relative difference is ~2.5e-7 and affects only the
%     scale bar's ground length, never the shape - with the width form
%     GMT derives the scale from the page size.
%
%     EQUAL EARTH GOES THROUGH PROJ. GMT 6.5 has no native Equal Earth
%     code, so the flag is a +proj=eqearth string carrying the radius.
%
%     OBLIQUE MERCATOR GOES BY ITS POLE, -JOc lon0/lat0/lonp/latp,
%     because GEO.CRS has already resolved all three definition forms
%     into the true pole (GEO.INTERNAL.OBLIQUEPOLE) and GMT's pole form
%     takes exactly that. GMT puts the projection centre at its origin
%     and geoMap does not, so the two agree up to a constant translation,
%     and x modulo 2*pi (geoMap wraps at the cut). Measured 06-Nov-2026,
%     after PV-244: 2.8e-15 R. Before PV-244 they differed by a
%     REFLECTION, which is how that defect was found.
%
%   INPUTS
%     crs   (1,1) struct   A GEO.CRS.
%     size  (1,1) string   ["15c"]   Map width with a GMT unit (c, i, p),
%                                    or a scale "1:N". A scale switches to
%                                    the lowercase (scale) codes.
%
%   OUTPUTS
%     flag  (1,1) string   The -J option, e.g. "-JW20/15c".
%
%   ACCURACY
%     Oracle O24, GMT MAPPROJECT in scale form on a sphere, 25 points per
%     projection, values frozen from 6.5.0 and re-derived on 6.7.0: 18 of
%     the 19 projections agree with GEO.PROJECT to <= 1e-12 Earth radii
%     at every in-domain point, oblique Mercator up to its translation
%     (TestE6_gmt/everyFlagProjectsLikeGeoProject). Winkel tripel differs
%     by <= 5.1e-5 Earth radii - GMT's -JR standard parallel against
%     PROJ's - which on a 15 cm map is under 2 micrometres.
%
%   ERRORS
%     Projection:
%       geo:gmtProjectionFlag:Unsupported  - a projection with no row here
%     Size:
%       geo:gmtProjectionFlag:BadSize      - neither a GMT length nor 1:N
%
%   EXAMPLE
%     flag = geo.internal.gmtProjectionFlag(geo.crs("mollweide", CenterLongitude = 20))
%     flag = geo.internal.gmtProjectionFlag(geo.crs("robinson"), "18c")
%
%   LIMITATIONS
%     Spherical only, like GEO.CRS. The azimuthal horizon is GEO.CRS's
%     declared clip, passed through for -JA, -JE, -JF and -JS (width form
%     only for -JS: GMT 6.5.0 parses "154/1:1" as a true-scale latitude
%     and refuses it). -JG takes none; its 90 equals GEO.CRS's clip.
%
%   See also GEO.CRS, GEO.PROJECT, GEO.GMTSCRIPT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Nov-2026 | Claude Opus 5.5 (Anthropic)
%   Reviewed by a human before release. Updates append below this line.

arguments
    crs (1,1) struct {geo.internal.mustBeCrs}
    size (1,1) string = "15c"
end

isScale = startsWith(size, "1:");
if ~(isScale && ~isnan(str2double(extractAfter(size, 2)))) ...
        && isempty(regexp(size, '^\d+(\.\d+)?[cip]$', 'once'))
    error('geo:gmtProjectionFlag:BadSize', ...
        'Size must be a width such as "15c", "6i", "400p" or a scale "1:N"; got "%s".', size);
end

lon0 = crs.CenterLongitude;
lat0 = crs.CenterLatitude;
horizon = crs.Domain.MaxAngularDistanceDeg;

switch crs.Name
    case "equirectangular",      code = "Q"; parts = lon0;
    case "mercator",             code = "M"; parts = lon0;
    case "transversemercator",   code = "T"; parts = [lon0 lat0];
    case "cylindricalequalarea", code = "Y"; parts = [lon0 zeroIfNaN(crs.StandardParallel)];
    case "robinson",             code = "N"; parts = lon0;
    case "mollweide",            code = "W"; parts = lon0;
    case "hammer",               code = "H"; parts = lon0;
    case "winkeltripel",         code = "R"; parts = lon0;
    case "sinusoidal",           code = "I"; parts = lon0;
    case "lambert",              code = "A"; parts = withHorizon([lon0 lat0], horizon);
    case "stereographic"
        % GMT reads "<horizon>/1:N" as "<true-scale lat>/1:N", so the scale
        % form carries no horizon; it changes the extent, not x and y.
        code = "S"; parts = [lon0 lat0];
        if ~isScale, parts = withHorizon(parts, horizon); end
    case "orthographic"
        % GMT's -JG takes no horizon: it is the hemisphere, 90, always.
        code = "G"; parts = [lon0 lat0];
    case "azimuthalequidistant", code = "E"; parts = withHorizon([lon0 lat0], horizon);
    case "gnomonic",             code = "F"; parts = withHorizon([lon0 lat0], horizon);
    case "polarstereographic"
        % Hemisphere decides the pole; the true-scale parallel changes the
        % scale only, which the width form recomputes from the page.
        code = "S";
        parts = withHorizon([lon0 90 * (1 - 2 * (crs.Hemisphere == "south"))], horizon);
    case {"lambertconformal", "albers"}
        sp2 = crs.StandardParallel2;
        if isnan(sp2), sp2 = crs.StandardParallel; end   % tangent cone
        code = "L";
        if crs.Name == "albers"
            code = "B";
        end
        parts = [lon0 lat0 crs.StandardParallel sp2];
    case "equalearth"
        flag = sprintf("-J+proj=eqearth+lon_0=%s+R=%s", num(lon0), num(crs.Radius * 1000));
        if isScale
            flag = flag + "+units=m";
        else
            flag = flag + "+width=" + size;
        end
        return
    case "obliquemercator"
        code = "O"; parts = [lon0 lat0 crs.ObliquePole];
        if isScale, code = "o"; end
        flag = "-J" + code + "c" + strjoin(arrayfun(@num, parts), "/") + "/" + size;
        return
    otherwise
        % A projection added to geo.crs reaches here until it has a row:
        % refused by name rather than failing on an unset variable (R4).
        error('geo:gmtProjectionFlag:Unsupported', ...
            ['%s has no row in the GMT table yet. Add one here and to the ' ...
             'O24 fixture together (D-072).'], crs.Name);
end

if isScale
    code = lower(code);
end
flag = "-J" + code + strjoin(arrayfun(@num, parts), "/") + "/" + size;
end

function v = zeroIfNaN(v)
if isnan(v), v = 0; end
end

function p = withHorizon(p, horizon)
if isfinite(horizon)
    p = [p horizon];
end
end

function s = num(v)
%NUM  Shortest exact decimal: %.15g round-trips every value a CRS holds.
s = string(sprintf('%.15g', v));
end
