function V = sample(G, varargin)
%GEO.SAMPLE  The value of a grid under a point set or a track.
%
%   SYNTAX
%     V = GEO.SAMPLE(G, LON, LAT)
%     V = GEO.SAMPLE(G, T)
%     V = GEO.SAMPLE(..., Method = "nearest")
%
%   DESCRIPTION
%     Reads the displayed array at the queried coordinates, so that a
%     map and the profile drawn beside it CANNOT disagree: both come
%     from the same Z through the same interpolation authority. This is
%     the display-side answer to "what does the grid say under this
%     track" (G.3); it samples what is drawn and does no analysis -
%     basin averages, filtering and anything physical belong in
%     shAnalysis (D-025).
%
%     ONE INTERPOLATION AUTHORITY, SHARED WITH GEO.REGRID (D-035). The
%     kernel - the flip of a descending latitude axis, the F4 seam pad
%     applied only when IsGlobalLon was MEASURED true, the
%     bilinear-to-'linear' spelling, extrapolation 'none' - lives in
%     GEO.INTERNAL.GRIDINTERPOLANT and is evaluated here at points
%     where GEO.REGRID evaluates it on a tensor. A profile therefore
%     agrees with a regrid of the same grid not by coincidence but by
%     construction: there is no second bilinear to drift.
%
%     QUERIES WRAP INTO THE SOURCE'S OWN WINDOW, so asking for -0.5
%     against a 0:359 grid lands on the padded seam rather than
%     answering NaN, and a track crossing the antimeridian samples
%     straight through on a global grid. On a REGIONAL grid nothing is
%     padded, and a query outside the coverage answers NaN - the
%     honest value for "the map does not show anything here", and the
%     gap convention every consumer in this toolbox already speaks.
%
%     A GEO.TRACK IS ACCEPTED WHOLE, and the values return in the
%     track's own shape. Along-track distance is deliberately NOT
%     computed here: it is a property of the track, not of the grid
%     under it, and belongs where the track lives.
%
%   INPUTS
%     G    (1,1) struct  A GEO.GRID. A GEO.IMAGEGRID is refused:
%                        colours are not a quantity a profile can read.
%     lon  double        Query longitudes [deg], any shape - or a
%                        GEO.TRACK given alone.
%     lat  double        Query latitudes [deg], same size as lon.
%
%   OUTPUTS
%     V    double        Sampled values, the same size as the query.
%                        NaN where the query falls outside the grid,
%                        and NaN where a query coordinate is NaN - a
%                        gap in the question is a gap in the answer.
%
%   OPTIONS
%     Method  (1,1) string  ["bilinear"]  "bilinear" | "nearest". The
%                           same two the interpolation authority offers
%                           GEO.REGRID, with the same default, so a
%                           profile and a regrid of one grid agree
%                           without either caller choosing carefully.
%
%   ACCURACY
%     Sampling AT a grid node returns that node's stored value exactly
%     - bitwise, both methods - because the interpolant's weights
%     collapse to the node itself (asserted as a `precision` point).
%     Between nodes, bilinear interpolation is exact for any field that
%     is separately linear in longitude and latitude, and its error for
%     a smooth field is second order in the grid step. Certified
%     against GMT grdtrack on an analytically known surface (oracle
%     O17): the mirror derives the expected values from the closed
%     form, and grdtrack's independent read of the same grid confirms
%     them where GMT is installed.
%
%   ERRORS
%     Identity:
%       geo:sample:NotAGrid      - G is not a geo.grid; a geo.imageGrid
%                                  lands here too, on purpose
%       geo:track:NotATrack      - a struct query that is not a
%                                  geo.track (raised by GEO.TRACK's own
%                                  validation, one authority)
%     Query geometry:
%       geo:sample:SizeMismatch  - lon and lat differ in size
%       geo:sample:LatOutOfRange - a finite query latitude outside
%                                  [-90 90]; longitudes wrap, latitudes
%                                  do not
%
%   EXAMPLE
%     G = geo.readGrid("builtin");
%     T = geo.track([-30 -20 -10], [10 25 38]);
%     V = geo.sample(G, T);          % the profile the map would show
%
%   LIMITATIONS
%     Display-side only: no basin averaging, no gap filling, no
%     physical interpretation (D-025). NaN cells in Z propagate into
%     any bilinear stencil that touches them, which is the gap
%     convention, not a defect.
%
%   See also GEO.REGRID, GEO.TRACK, GEO.GRID, GEO.MAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 24-Aug-2026 | Claude Fable 5 (Anthropic)

arguments
    G (1,1) struct
end
arguments (Repeating)
    varargin
end
[options, ~, leading] = geo.internal.optionsEntry("sample", string.empty, varargin, 2);
[lon, lat] = leadingArguments_sample(leading{:});
geo.internal.mustBeIdentity(G, "geo.grid", 'geo:sample:NotAGrid');

% A track given alone: unpack through geo.track's own validation, so a
% wrong struct earns the track's documented identifier, not a new one.
if isstruct(lon)
    T = geo.track(lon);
    lon = T.Lon;
    lat = T.Lat;
end

if ~isequal(size(lon), size(lat))
    error('geo:sample:SizeMismatch', ...
        ['lon is %s and lat is %s; a query is a list of points, so ' ...
         'the two must share a size.'], mat2str(size(lon)), ...
        mat2str(size(lat)));
end
bad = ~isnan(lat) & (lat < -90 | lat > 90);
if any(bad(:))
    error('geo:sample:LatOutOfRange', ...
        ['%d query latitude(s) fall outside [-90 90] (first: %.6g). ' ...
         'Longitudes wrap; latitudes do not.'], nnz(bad), ...
        lat(find(bad, 1)));
end

[F, ctr] = geo.internal.gridInterpolant(G, options.Method);
V = nan(size(lon));
ok = ~isnan(lon) & ~isnan(lat);
V(ok) = F(double(lat(ok)), geo.wrapLongitude(double(lon(ok)), ctr));
end

function [lon, lat] = leadingArguments_sample(lon, lat)
% The optional positional arguments, as the arguments block declared them.
arguments
    lon = []
    lat double = []
end
end
