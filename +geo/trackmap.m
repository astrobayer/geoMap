function H = trackmap(T, crs, varargin)
%GEO.TRACKMAP  A track over topography, with the extent worked out for you.
%
%   L4-FRONT
%
%   SYNTAX
%     H = GEO.TRACKMAP(T)
%     H = GEO.TRACKMAP(T, CRS)
%     H = GEO.TRACKMAP(T, CRS, Name, Value)
%
%   DESCRIPTION
%     The one-call front for along-track data. It decides where the map
%     is, fetches a background, and hands the whole thing to GEO.MAP -
%     which draws it. It adds an extent and a backdrop and nothing else.
%
%     IT IS GEO.MAP PLUS TWO DECISIONS, and that is deliberate. v1's
%     geoImagescTrack was a 75-option near-clone of geoImagesc; the two
%     shared a defect list and had to be repaired twice, which is F8
%     seen from the side. Here every option this file does not own is
%     forwarded to GEO.MAP untouched, so the option surface has one home
%     and this file has no table of its own.
%
%     THE COLOUR BAR DESCRIBES THE TRACK, with its units as the label,
%     wherever the track's colours carry a value. For "bicolor", and for a
%     track without Obs, they do not, and the bar is the backdrop's.
%
%     THE EXTENT HAS A PRECEDENCE: explicit LonLimit/LatLimit beat
%     Region, and Region beats the track's own bounding box padded by
%     Pad. The pad applies only to the automatic box - limits and a
%     Region are what the caller asked for, and enlarging those would
%     mean the map does not show the extent its own arguments name.
%
%   INPUTS
%     T    A GEO.TRACK, or an array of them in one unit, drawn at one
%          scale (see GEO.OVERLAYTRACK).
%     crs  A GEO.CRS or a projection name. Empty gives equirectangular
%          centred on the map, which is a neutral choice for a regional
%          extent and is stated rather than assumed.
%
%   OPTIONS
%     Owned by this function:
%
%     Pad         0.05   Margin around the track's bounding box, as a
%                        fraction of its span, applied through
%                        GEO.REGION's own Padding.
%     Region      []     A GEO.REGION or anything it accepts. Overrides
%                        the automatic box.
%     LonLimit    []     Explicit limits. Override everything.
%     LatLimit    []
%     Background  true   true for the builtin topography, false for a
%                        flat backdrop, or a GEO.GRID of your own.
%     BackgroundResolution 300  Target cells across the longer side. The
%                        resample never asks for more cells than the
%                        source window has.
%
%     Everything else is GEO.MAP's - Graticule, Coastline, Colorbar,
%     Frame, ScaleBar, NorthArrow, Inset, Title, Export and the rest -
%     and is forwarded unchanged, including Track itself, so
%     Track = struct(Style = "bicolor") configures the overlay while
%     this function supplies its data.
%
%   OUTPUTS
%     H  (1,1) struct  GEO.MAP's, with two fields added:
%          Region  (1,1) struct  The GEO.REGION the map covers.
%          Grid    (1,1) struct  The background GEO.GRID drawn.
%
%   ACCURACY
%     One claim, and it is asserted on the returned limits: the
%     automatic extent CONTAINS every finite track point, and the margin
%     on each side equals Pad times that side's span. A DEGENERATE box -
%     a constant-latitude track has ~zero height - is widened so the
%     shorter side is at least an eighth of the longer (D-043): a
%     legibility floor, not a measurement. Explicit limits stay literal. A map that clipped
%     the track it was built for would be worse than no map.
%
%   ERRORS
%     geo:mapBackdrop:NoFinitePoints - the track has no finite position
%     geo:joinTracks:MixedUnits      - the tracks name different units
%     geo:joinTracks:MixedObs        - some tracks carry Obs, some do not
%     (everything else is raised by GEO.MAP or by the elements)
%
%   EXAMPLE
%     T = geo.track(lon, lat, Obs = residual, Units = "cm");
%     H = geo.trackmap(T, Title = "Ascending pass 042", ...
%         Track = struct(Style = "bicolor"), ScaleBar = true);
%
%   LIMITATIONS
%     The automatic box is min-to-max in longitude, so a track crossing
%     the antimeridian gets a box the wide way round the world. Give
%     LonLimit = [170 190] for those; GEO.REGION documents the
%     convention and it passes through unchanged.
%
%   See also GEO.MAP, GEO.TRACK, GEO.OVERLAYTRACK, GEO.POINTMAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 20-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    T
    crs = []
end
arguments (Repeating)
    varargin
end

if mod(numel(varargin), 2) == 1
    varargin = [{crs}, varargin];       % no CRS was given: CRS holds a name
    crs = [];
end
joined = geo.internal.joinTracks(T);
[own, rest] = geo.internal.splitOptions(varargin, ...
    geo.internal.backdropOptions());
[R, G, crs] = geo.internal.mapBackdrop([joined.Lon(:) joined.Lat(:)], crs, own);
% The braces keep an ARRAY of tracks one value: struct('T', T) makes one
% struct per track.
rest = geo.internal.withData(rest, "Track", struct('T', {T}));
rest = barForTrack(rest, joined);

H = geo.map(G, crs, rest{:});
H.Region = R;
H.Grid = G;
end

function rest = barForTrack(rest, T)
%BARFORTRACK  Point the colour bar at the track, where its colours decode.
%   PV-271. The backdrop is topography, and a bar for it beside a track
%   of residuals is read as the residuals' bar. Colorbar = false stays
%   off, and a Source or Label the caller named stays theirs.
names = string(rest(1:2:end));
bar = find(names == "Colorbar", 1);
spec = rest{2 * find(names == "Track", 1)};
isFlat = isempty(T.Obs) || ...
    (isfield(spec, 'Style') && string(spec.Style) == "bicolor");
if isFlat
    return
end
if ~isempty(bar)
    given = rest{2 * bar};
    if isequal(given, false) || (isstruct(given) && ...
            isfield(given, 'Source') && string(given.Source) ~= "track")
        return
    end
end
rest = geo.internal.withData(rest, "Colorbar", ...
    struct('Source', "track", 'Label', string(T.Units)));
end
