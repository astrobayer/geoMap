function T = joinTracks(tracks)
%GEO.INTERNAL.JOINTRACKS  Several tracks as one, a gap between each two.
%
%   SYNTAX
%     T = GEO.INTERNAL.JOINTRACKS(TRACKS)
%
%   DESCRIPTION
%     GEO.OVERLAYTRACK draws one amplitude scale, one set of colour limits
%     and one key per call. For several passes to be comparable they must
%     therefore go through ONE call, and every rule there already treats a
%     NaN as "nothing is drawn across this". So the array becomes one
%     GEO.TRACK with a NaN sample between each two members, and the
%     drawing code needs no second path for it.
%
%     WHAT CANNOT BE SHARED IS REFUSED. One scale over centimetres and
%     micrometres per second is a wrong figure, and a member without Obs
%     would vanish from a wiggle without a word.
%
%   INPUTS
%     tracks  (1,:) struct  One GEO.TRACK or several.
%
%   OUTPUTS
%     T  (1,1) struct  A GEO.TRACK. One member is returned as it is;
%                      several are joined WITHOUT their Time, which no map
%                      reads and which need not increase from one member
%                      to the next.
%
%   ACCURACY
%     Exact: values are copied, none is computed.
%
%   ERRORS
%     geo:track:NotATrack       - a member is not a GEO.TRACK
%     geo:joinTracks:MixedUnits - two members name different units
%     geo:joinTracks:MixedObs   - some members carry Obs and some do not
%
%   EXAMPLE
%     T = geo.internal.joinTracks(geo.splitTracks(orbit));
%
%   See also GEO.TRACK, GEO.OVERLAYTRACK, GEO.TRACKMAP, GEO.SPLITTRACKS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 26-Dec-2026 | Claude (Anthropic)

arguments
    tracks
end

if ~isstruct(tracks) || numel(tracks) <= 1
    T = geo.track(tracks);
    return
end

n = numel(tracks);
lon = cell(1, n);
lat = cell(1, n);
obs = cell(1, n);
units = strings(1, n);
for k = 1:n
    geo.internal.mustBeIdentity(tracks(k), "geo.track", 'geo:track:NotATrack');
    lon{k} = [tracks(k).Lon(:).', NaN];
    lat{k} = [tracks(k).Lat(:).', NaN];
    if ~isempty(tracks(k).Obs)
        obs{k} = [tracks(k).Obs(:).', NaN];
    end
    units(k) = string(tracks(k).Units);
end

units = unique(units(strlength(units) > 0));
if numel(units) > 1
    error('geo:joinTracks:MixedUnits', ...
        ['The tracks are in %s. One call draws them at one scale, which ' ...
         'has a meaning only in one unit; convert them first.'], ...
        strjoin(units, " and "));
end
if isempty(units)
    units = "";
end
hasObs = ~cellfun(@isempty, obs);
if any(hasObs) && ~all(hasObs)
    error('geo:joinTracks:MixedObs', ...
        ['%d of %d tracks carry no Obs. They would vanish from a wiggle ' ...
         'beside the others; draw them in a call of their own on another ' ...
         'axes, or leave them out.'], nnz(~hasObs), n);
end

lon = [lon{:}];
lat = [lat{:}];
obs = [obs{:}];
last = numel(lon);
obs(last:end) = [];                     % the separator after the last member
T = geo.track(lon(1:last - 1), lat(1:last - 1), Obs = obs, ...
    Units = units, Source = tracks(1).Source);
end
