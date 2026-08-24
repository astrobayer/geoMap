function [F, windowCentre] = gridInterpolant(src, method)
%GRIDINTERPOLANT  The one interpolation authority (D-035).
%
%   SYNTAX
%     [F, C] = GEO.INTERNAL.GRIDINTERPOLANT(SRC, METHOD)
%
%   DESCRIPTION
%     Builds the
%     griddedInterpolant both consumers evaluate: GEO.REGRID on a tensor
%   of query axes, GEO.SAMPLE on point lists. Extracted VERBATIM from
%   regrid's pointwise local so that sampling could not become a second
%   bilinear implementation - the F6 shape CODING_GUIDE Part 9's worked
%   example exists to forbid. Everything a correct evaluation depends
%   on lives here, once:
%
%     - a descending latitude axis is legitimate input and is flipped
%       HERE, not at any caller;
%     - the F4 seam pad: one wrapped column each side, applied only
%       when IsGlobalLon - which geo.grid MEASURED from the coordinate
%       vector - says the source closes the circle, with the duplicate
%       seam coordinate of a 0:360 source dropped so the interpolant
%       does not refuse;
%     - the public spelling "bilinear" translated to MATLAB's 'linear'
%       once, rather than exposing MATLAB's name in this toolbox's
%       option lists;
%     - extrapolation 'none', so a query outside the grid answers NaN
%       rather than an invented value.
%
%   C is the centre of the (possibly padded) longitude window; callers
%   wrap their query longitudes with GEO.WRAPLONGITUDE(lonQ, C) so that
%   a query of -0.5 against a 0:359 source lands inside the padded
%   hull. The wrap stays at the caller because the two consumers hold
%   their queries in different shapes.
%
%   INPUTS
%     src     (1,1) struct  A geo.grid (validated by the caller).
%     method  (1,1) string  "bilinear" | "nearest".
%
%   OUTPUTS
%     F             (1,1) griddedInterpolant   Evaluate as F(LAT, LON).
%     windowCentre  (1,1) double               Degrees, for the wrap.
%
%   See also GEO.REGRID, GEO.SAMPLE, GEO.WRAPLONGITUDE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 24-Aug-2026 | Claude Fable 5 (Anthropic)

lon = src.Lon(:).';
lat = src.Lat(:);
Z = src.Z;

% Latitude must ascend for griddedInterpolant; a descending axis is
% legitimate input and is flipped here, not at the caller.
if lat(end) < lat(1)
    lat = flipud(lat);
    Z = flipud(Z);
end

% F4: pad one wrapped column each side, but only if the source really
% closes the circle. IsGlobalLon was MEASURED by geo.grid from the
% coordinate vector, so this decision is not a guess either.
if src.IsGlobalLon
    step = abs(src.LonStep);
    lon = [lon(end) - 360, lon, lon(1) + 360];
    Z = [Z(:, end), Z, Z(:, 1)];
    % A source stored 0:360 repeats its seam; the pad then duplicates a
    % coordinate and griddedInterpolant refuses. Drop the duplicate.
    keep = [true, diff(lon) > step * 1e-6];
    lon = lon(keep);
    Z = Z(:, keep);
end

% The PUBLIC name is "bilinear", because that is what it is called on a
% two-dimensional grid and what v1's users will look for. MATLAB's
% interpolant calls the same thing 'linear'. Translated here, once,
% rather than exposing MATLAB's spelling in this toolbox's option list.
if method == "bilinear"
    mlMethod = 'linear';
else
    mlMethod = char(method);
end
F = griddedInterpolant({lat, lon(:)}, Z, mlMethod, 'none');
windowCentre = mean(lon([1 end]));
end
