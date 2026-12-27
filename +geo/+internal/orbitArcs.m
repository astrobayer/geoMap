function A = orbitArcs(tracks, kind, options)
%GEO.INTERNAL.ORBITARCS  An orbit's samples by arc and argument of latitude.
%
%   SYNTAX
%     A = GEO.INTERNAL.ORBITARCS(TRACKS, "arcs")
%     A = GEO.INTERNAL.ORBITARCS(TRACKS, "revolutions", Name, Value)
%
%   DESCRIPTION
%     The one place that turns a ground track into orbit coordinates, for
%     GEO.ORBITPROFILE and GEO.ORBITDIAGRAM. It computes a coordinate to
%     draw at and nothing about the observation (D-028).
%
%     THE ARGUMENT OF LATITUDE FROM THE LATITUDE ALONE:
%     sin(lat) = sin(i) sin(u), and the direction of travel says which of
%     the two solutions it is. The longitude is no help, because the
%     Earth turns under the orbit.
%
%     THE INCLINATION, where it is not given, is the largest latitude
%     the tracks reach. That is one only if a track goes over its
%     northernmost or southernmost point; a regional piece does not, and
%     is refused rather than given a wrong angle.
%
%     A LINE THROUGH THE RESULT BREAKS at gaps, which are
%     GEO.SPLITTRACKS', where the argument goes from 360 back to 0, and
%     for "arcs" also at the turns.
%
%   INPUTS
%     tracks  (1,:) struct  GEO.TRACKs. Time, if any, is numeric for a
%             Time in the result.
%     kind    (1,1) string  "arcs" or "revolutions": where it breaks.
%
%   OPTIONS
%     Inclination   []    Degrees. Empty: from the latitudes, as above.
%     GapFactor     5     GEO.SPLITTRACKS' TimeGapFactor.
%     Argument      true  false leaves the argument NaN and asks for no
%                         inclination.
%
%   OUTPUTS
%     A  (1,1) struct  Fields, all (1,:) double with NaN at the breaks:
%          Latitude  degrees
%          Argument  degrees, 0 to 360, 0 at the ascending node
%          Direction 1 ascending, -1 descending
%          Time      as in the tracks; NaN where they have none
%          Obs       as in the tracks; NaN where they have none
%        and Inclination (1,1) double, NaN where none was needed.
%
%   ACCURACY
%     To rounding for a circular orbit, its inclination and geocentric
%     latitudes, except next to a turn: the highest sample counts as
%     ascending on whichever side of the turn it lies, which is wrong by
%     at most one sampling step. An inclination taken from the samples
%     stays within that step too. Geodetic latitudes differ from
%     geocentric ones by up to 0.19 degree.
%
%   ERRORS
%     geo:orbitArcs:InclinationUnknown - none given, and no track turns
%     geo:orbitArcs:InclinationTooLow  - a latitude is higher than the
%                                        inclination allows
%
%   EXAMPLE
%     A = geo.internal.orbitArcs(T, "revolutions", Inclination = 89);
%
%   LIMITATIONS
%     An orbit. A track that turns more often than twice a revolution
%     gets an argument that means nothing.
%
%   See also GEO.ORBITPROFILE, GEO.ORBITDIAGRAM, GEO.SPLITTRACKS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 27-Dec-2026 | Claude (Anthropic)

arguments
    tracks (1,:) struct
    kind (1,1) string {mustBeMember(kind, ["arcs" "revolutions"])}
    options.Inclination double {mustBeScalarOrEmpty} = []
    options.GapFactor (1,1) double {mustBePositive} = 5
    options.Argument (1,1) logical = true
end

n = numel(tracks);
arcs = cell(1, n);
turns = false(1, n);
for k = 1:n
    [arcs{k}, turns(k)] = directed(tracks(k), kind, options.GapFactor);
end
all4 = [arcs{:}];
incl = NaN;
if options.Argument
    incl = inclinationOf(all4(1, :), any(turns), options.Inclination);
    for k = 1:n
        arcs{k} = withArgument(arcs{k}, incl);
    end
    all4 = [arcs{:}];
end
A = struct('Latitude', all4(1, :), 'Argument', all4(5, :), ...
    'Direction', all4(2, :), 'Time', all4(3, :), 'Obs', all4(4, :), ...
    'Inclination', incl);
end

% ======================================================================
function [rows, hasTurn] = directed(T, kind, gapFactor)
%DIRECTED  Latitude, direction, time, obs and argument, a NaN after each break.
geo.internal.mustBeIdentity(T, "geo.track", 'geo:track:NotATrack');
[~, pass, heading] = geo.splitTracks(T, TimeGapFactor = gapFactor, MinTrackPoints = 1);
isTurn = diff(pass) == 0 & abs(diff(heading)) == 2;
hasTurn = any(isTurn);
isBreak = diff(pass) ~= 0;
if kind == "arcs"
    isBreak = isBreak | isTurn;
end
n = numel(pass);
rows = [double(T.Lat(:)).'; heading; numbersOf(T.Time, n); numbersOf(T.Obs, n); nan(1, n)];
rows = brokenAfter(rows, isBreak);
rows(:, end + 1) = NaN;                 % and before the next track
end

function v = numbersOf(v, n)
%NUMBERSOF  A row of numbers, or NaN where there are none.
if isempty(v) || ~isnumeric(v)
    v = nan(1, n);
end
v = double(v(:)).';
end

function incl = inclinationOf(lat, hasTurn, given)
%INCLINATIONOF  The one given, or the highest latitude of a track that turns.
highest = max(abs(lat));
if isempty(given)
    if ~hasTurn
        error('geo:orbitArcs:InclinationUnknown', ...
            ['None of these tracks goes over its northernmost or ' ...
             'southernmost point, so the highest latitude (%.2f) is not ' ...
             'the inclination. Give Inclination.'], highest);
    end
    incl = highest;
    return
end
incl = given;
% 0.2 degree: geodetic latitudes exceed geocentric ones by up to 0.19.
if highest > min(incl, 180 - incl) + 0.2
    error('geo:orbitArcs:InclinationTooLow', ...
        ['An orbit with an inclination of %.2f degrees does not reach a ' ...
         'latitude of %.2f.'], incl, highest);
end
end

function rows = withArgument(rows, incl)
%WITHARGUMENT  The fifth row, and a break where it passes from 360 to 0.
ratio = sind(rows(1, :)) / sind(incl);
u = asind(max(min(ratio, 1), -1));
u(isnan(ratio)) = NaN;                  % max and min pass over a NaN
isDown = rows(2, :) < 0;
u(isDown) = 180 - u(isDown);
u(isnan(rows(2, :))) = NaN;
rows(5, :) = mod(u, 360);
rows = brokenAfter(rows, diff(rows(5, :)) < -180);
end

function out = brokenAfter(rows, isBreak)
%BROKENAFTER  A column of NaN after each column marked.
n = size(rows, 2);
at = (1:n) + [0, cumsum(isBreak)];
out = nan(size(rows, 1), n + nnz(isBreak));
out(:, at) = rows;
end
