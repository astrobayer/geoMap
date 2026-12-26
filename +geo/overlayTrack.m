function H = overlayTrack(axH, T, varargin)
%GEO.OVERLAYTRACK  An along-track series, as a wiggle or a coloured line.
%
%   SYNTAX
%     H = GEO.OVERLAYTRACK(AX, T)
%     H = GEO.OVERLAYTRACK(AX, T, CRS)
%     H = GEO.OVERLAYTRACK(AX, T, CRS, Name, Value)
%
%   DESCRIPTION
%     Draws a GEO.TRACK over a basemap at z = 5. Four styles, which are
%     v1's four: a filled wiggle graded along its length, the same wiggle
%     split by sign into two flat colours, a coloured line with no
%     deviation, and markers.
%
%     THE SCALE IS COMPUTED ONCE FOR THE WHOLE TRACK, NOT PER RUN, and
%     this is the defect that matters most here. v1 computed the "auto"
%     amplitude scale inside its per-run drawing function, from that
%     run's own maximum. A track broken by a single missing sample
%     therefore drew two ribbons at two different scales, with nothing on
%     the figure to say so - and a wiggle is a QUANTITATIVE display whose
%     whole content is the amplitude. Two segments of one orbit could not
%     be compared by eye, which is the only way anybody reads them.
%
%     SEVERAL TRACKS GO IN ONE CALL, as an array: [T1 T2], or what
%     GEO.SPLITTRACKS returns. They share one scale, one set of colour
%     limits and one key, so ascending and descending passes can be
%     compared by eye. A SECOND CALL REPLACES THE FIRST, as with every
%     element of a map; it does not add to it.
%
%     THE COLOURS ARE THE TRACK'S OWN, symmetric about zero (PV-271).
%     They used to be the basemap's, and a residual of 2 cm over
%     topography in metres then had one colour from end to end.
%     GEO.COLORBAR with Source = "track" draws the bar for them;
%     GEO.TRACKMAP does so by itself.
%
%     RUNS ARE BROKEN THREE WAYS AND ALL THREE ARE NEEDED. NaN in the
%     coordinates or the observation is a gap in the data. The seam of
%     the projection, 180 degrees from its central meridian, is crossed by
%     every satellite track: the track is cut there with the crossing
%     INTERPOLATED on both sides, so it runs to both edges of the map,
%     whether its longitudes are wrapped or not. And a segment that will not shrink
%     under bisection is a branch cut - which v1 did not test for on
%     tracks at all, though it did on coastlines, so a track crossing a
%     projection's seam drew a ribbon straight across the map.
%
%     THE BAND IS AS DISCONTINUOUS AS THE LINE IT DECORATES (D-040,
%     PV-160/PV-161): ribbon faces never bridge a jump inside a run,
%     and the band's width tapers to ZERO at every vertex the clip
%     invented at the frame - the ribbon ends exactly ON the frame
%     instead of overhanging it by its own amplitude.
%
%     SCATTER3 CLEARS THE AXES, and in a composable toolbox that is a
%     landmine. It is a high-level plotting call, so unless HOLD is on it
%     resets the axes first - measured: a map carrying fifty objects came
%     back with five, the basemap and every element drawn before it gone.
%     v1 never met this because it drew everything inside one function in
%     a fixed order; here any element may be called at any time, so the
%     hold state is saved, forced on, and restored.
%
%     THE NORMAL IS TAKEN IN PROJECTED SPACE, from centred differences of
%     the projected coordinates, so the wiggle stands perpendicular to
%     the track AS DRAWN. A normal computed in lon/lat and then projected
%     would lean, by an amount that varies across the map.
%
%     THE POSITIVE SIDE IS FIXED TO THE FRAME, NOT TO THE TRAVERSE, and
%     this CHANGED in 2.0.639 (D-054). The normal is left-handed, so
%     which side a positive anomaly stands on used to follow the
%     DIRECTION OF TRAVEL. Sound for one run, and wrong for this
%     toolbox's own subject: the ascending and descending arcs of one
%     orbit run opposite ways, so an identical positive anomaly pointed
%     east on one and west on the other, and a reader comparing two
%     crossing arcs saw an asymmetry that was not in the data.
%
%     PositiveAzimuth adopts GMT's -A rule - normals are flipped into
%     the -90/+90 degree window centred on it - and it is ON by
%     default, at 90, because a near-polar ground track runs roughly
%     north-south so its normal is roughly east-west. Pass EMPTY for
%     the old traverse-relative behaviour; that is also what makes the
%     invariant testable from both sides, since the same track reversed
%     end to end must draw the same ribbon and with EMPTY it does not.
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes  An axes with a basemap.
%     T    (1,:) struct  A GEO.TRACK, or an array of them in one unit.
%                        The Obs field is what is drawn;
%                        without one there is nothing to make a wiggle
%                        from and only "line" and "markers" are possible.
%     crs  A GEO.CRS or a name. Defaults to the basemap's.
%
%   OPTIONS
%     Style          "gradient"  "gradient" | "bicolor" | "line" | "markers".
%     Scale          "auto"      Three spellings. A NUMBER is map units
%                                per observation unit. "auto" makes the
%                                largest |Obs| reach ScaleFraction of the
%                                map diagonal. A STRING with a paper unit
%                                - "500cm", "200in", "1000pt" - is
%                                OBSERVATION UNITS PER PAPER UNIT, GMT's
%                                -Z with c, i or p: 500 nT to the
%                                centimetre gives the ribbon a height a
%                                reader can measure with a ruler, the
%                                same on figures of different size or
%                                extent (PV-201, D-051).
%     ScaleFraction  0.06
%     Key            []          A bar of this many observation units
%                                at the ribbon's own Scale, its unit
%                                beside it - GMT's -D+w<length>+l, the
%                                key a quantitative display needs.
%                                EMPTY draws none (PV-199).
%     KeyReference   "MR"        Where the key sits: GMT's justification
%                                code, inside the map, with a margin.
%     KeyOffset      [0 0]       Points, positive right and up.
%     Colormap       []          EMPTY: "vik", a diverging map with zero
%                                in the middle. A track without Obs is
%                                drawn in BaselineColor.
%     CLim           []          EMPTY: GEO.SYMMETRICLIMITS of the
%                                track's own Obs. Give the basemap's
%                                limits and colormap to read both off
%                                one bar.
%     BicolorColors  [0 0.35 0.7; 0.75 0.1 0.1]  Negative, positive.
%     Baseline       true        Draw the undeviated path underneath.
%     BaselineColor  [0.2 0.2 0.2]
%     LineWidth      1.2
%     PositiveAzimuth  90        Degrees clockwise from north. Normals
%                                are flipped into the -90/+90 window
%                                centred on it, so positive gravitates
%                                one way across the map however the
%                                platform was heading (GMT's -A). EMPTY
%                                restores the traverse-relative normal.
%     MarkerSize     24          Points squared, for "markers".
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%          Objects     (1,:)         One per run, plus baselines.
%          Style       (1,1) string
%          Scale       (1,1) double  Map units per observation unit, as
%                                    used - ONE number for the whole
%                                    call, whatever it was broken into.
%          NumTracks   (1,1) double  How many tracks the call was given.
%          NumRuns     (1,1) double
%          NumCuts     (1,1) double  Seam crossings and branch cuts broken.
%          ExtentCuts  (1,1) double  Cuts made where the track LEAVES
%                                    the frame. Distinct from NumCuts,
%                                    which counts seam crossings: one
%                                    name carrying two meanings is the
%                                    aliasing one-name-per-thing forbids.
%                                    A track that leaves the frame and
%                                    returns is two runs afterwards, and
%                                    that is the cut working.
%          CLim        (1,2) double
%          Colormap    (:,3) double
%          ColoursObs  (1,1) logical True where a colour means a value:
%                                    not for "bicolor", nor without Obs.
%          HasUnder    (1,1) logical Observations lie below CLim(1), and
%          HasOver     (1,1) logical above CLim(2).
%          Key         (1,2) graphics The key's bar (Line) and label
%                                    (Text), or empty when no Key.
%          KeyRect     (1,4) double   Its footprint in figure points,
%                                    as published to the registry; 0x4
%                                    when no Key.
%          NormalScatterDeg (1,1) double  RMS turn between consecutive
%                                    traverse normals, degrees, worst
%                                    run - the measure of whether the
%                                    ribbon stands on a heading or on
%                                    rounding (PV-202). Zero for the
%                                    line style, which has no normal.
%          All         (1,:)
%
%   ACCURACY
%     The amplitude of the wiggle at a sample is exactly
%     Obs * Scale in projected units, measured along the unit normal.
%     That is asserted rather than described, and it is the property that
%     makes the display quantitative.
%
%   ERRORS
%     geo:overlayTrack:NoBasemap   - no crs and no basemap
%     geo:overlayTrack:NoObs       - a wiggle style without Obs
%     geo:overlayTrack:BadScale    - Scale is neither "auto", a positive
%                                    finite number, nor a string carrying
%                                    a paper unit. A unit this overlay
%                                    does not read is refused by
%                                    GEO.INTERNAL.PARSELENGTH.
%     geo:joinTracks:MixedUnits    - the tracks name different units
%     geo:joinTracks:MixedObs      - some tracks carry Obs, some do not
%
%   WARNINGS
%     geo:overlayTrack:JitteryNormal - the traverse normal swings more
%                                      than 10 degrees RMS between
%                                      consecutive samples: the
%                                      coordinates were printed with too
%                                      few digits and the ribbon stands
%                                      on rounding. GMT names this trap
%                                      and leaves it as advice; here it
%                                      is measured (PV-202). Smooth the
%                                      track before overlaying it.
%
%   EXAMPLE
%     T = geo.track(lon, lat, Obs = residual, Units = "cm");
%     H = geo.overlayTrack(ax, T, Style = "bicolor");
%     H.Scale
%
%   LIMITATIONS
%     A paper-unit Scale is redrawn on resize so its physical height
%     holds, as GEO.FRAME's width does; the two other spellings depend
%     on nothing a resize changes and are left alone. The redraw is the
%     same call again, so an overlay with a paper-unit Scale costs one
%     full draw per resize.
%
%     The wiggle is drawn in projected space, so on a strongly distorting
%     projection a constant observation makes a ribbon of varying width
%     on the ground. That is the honest behaviour for a display measured
%     against a scale bar in map units, and it is why the returned Scale
%     is in map units per observation unit rather than in kilometres.
%
%   See also GEO.TRACK, GEO.SPLITTRACKS, GEO.OVERLAYPOINTS, GEO.BASEMAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    T
    % PV-199. A wiggle is a QUANTITATIVE display and this is the key to
    % read it by: a vertical bar of Key observation units at the same
    % Scale as the ribbon, its unit beside it - GMT's -D+w<length>+l.
    % Placed by the same grammar as every element (PV-168). EMPTY is no
    % key; the display is then a picture of a shape, which the help says.
end
arguments (Repeating)
    varargin
end
[options, ~, leading] = geo.internal.optionsEntry("overlayTrack", string.empty, varargin, 1);
crs = leadingArguments_overlayTrack(leading{:});
numTracks = numel(T);
T = geo.internal.joinTracks(T);
[crs, lonLim, latLim, ~, ~, ~, diag] = geo.internal.elementExtent(axH, ...
    crs, ErrorId = "geo:overlayTrack:NoBasemap");

% CUT AT THE FRAME, like every other overlay since PV-142 - which left
% this one out because a track carries a value PER VERTEX and the clip
% could not say where it had invented a point. It can now: the clip's
% SourceIndex is fractional at a crossing, so the observation there is
% INTERPOLATED along the segment rather than guessed or dropped
% (PV-144). D-040 rides the same marker: the fractional index is also
% where the ribbon's amplitude is forced to zero, so the band ENDS at
% the frame the clip pinned it to (PV-161), and its faces never bridge
% the exit/re-entry jump a centred normal would flip across (PV-160).
% geo.trackmap derives the extent from the track, so on the
% common path this finds nothing to cut; it is the track drawn over
% somebody else's map that was wrong.
B = geo.internal.mapBoundary(crs, [lonLim(1) lonLim(2)], ...
    [latLim(1) latLim(2)]);

needsObs = any(options.Style == ["gradient" "bicolor"]);
obs = T.Obs;
hasObs = ~isempty(obs);
if ~hasObs
    if needsObs
        error('geo:overlayTrack:NoObs', ...
            ['Style "%s" draws the observation as a deviation from the ' ...
             'track, and this geo.track carries no Obs. Use "line" or ' ...
             '"markers", or build the track with Obs.'], options.Style);
    end
    obs = zeros(size(T.Lon));
end

[cLim, cmap] = trackColours(obs, hasObs, options);
scale = resolveScale(options, obs, diag, axH);

prior = geo.internal.layout("data", axH, "track");
if ~isempty(prior)
    delete(prior.All(isgraphics(prior.All)));
end

target = diag / 200;
[lonT, latT, obsT, atSeam, nCuts] = cutAtSeam(T.Lon(:).', T.Lat(:).', ...
    obs(:).', crs, target);
runs = contiguousRuns(lonT, latT, obsT);
% Collected into cells and joined once: the number of drawn pieces is
% not known until every run has been projected and cut (F13).
groups = cell(1, 0);
scat = nan(1, 0);
nRuns = 0;
nExtentCuts = 0;
for k = 1:numel(runs)
    idx = runs{k};
    obsK = obsT(idx);
    invK = atSeam(idx);
    [lonK, latK, cinfo] = geo.internal.clipToBoundary(lonT(idx), latT(idx), B);
    if cinfo.Clipped
        obsK = interpObs(obsK, cinfo.SourceIndex);
        % D-040: a FRACTIONAL source index IS the invented-vertex
        % marker - the clip already says which points it made up at
        % the frame, and the ribbon tapers to zero exactly there. A
        % vertex invented at the seam keeps its own marker.
        src = cinfo.SourceIndex(:).';
        kept = mod(src, 1) == 0;
        wasSeam = invK;
        invK = ~kept;
        invK(kept) = wasSeam(src(kept));
        nExtentCuts = nExtentCuts + cinfo.NumCuts;
    end
    if numel(lonK) < 1
        continue
    end
    [x, y, info] = geo.internal.projectPolyline(lonK, latK, ...
        crs, Target = target, Densify = false);
    nCuts = nCuts + info.NumCuts;
    o = alignObs(obsK, info.SourceIndex);
    % Invented at the extent (aligned like obs) OR invented at a wrap
    % cut (the projection's own fractional indices): both are seam
    % vertices the band must reach with zero width (D-040).
    inv = alignObs(double(invK), info.SourceIndex) > 0 ...
        | mod(info.SourceIndex(:).', 1) ~= 0;
    for sub = subRuns(x, y)
        s = sub{1};
        if numel(s) < 2 && options.Style ~= "markers"
            continue
        end
        nRuns = nRuns + 1;
        [groups{nRuns}, scat(nRuns)] = drawRun(axH, x(s), y(s), o(s), inv(s), ...
            scale, cLim, cmap, options);
    end
end
objects = [groups{:}];

H = struct('Objects', objects, 'Style', options.Style, 'Scale', scale, ...
    'NumTracks', numTracks, ...
    'NumRuns', nRuns, 'NumCuts', nCuts, 'ExtentCuts', nExtentCuts, ...
    'CLim', cLim, 'Colormap', cmap, ...
    'ColoursObs', hasObs && options.Style ~= "bicolor", ...
    'HasUnder', any(obs(:) < cLim(1)), 'HasOver', any(obs(:) > cLim(2)), ...
    'NormalScatterDeg', max([scat, 0], [], 'omitnan'), 'All', objects);
% PV-202. WARN ABOVE A STATED THRESHOLD, once per call. TEN DEGREES,
% derived (R6): a smooth sinusoidal track at 0.25-degree spacing reads
% 0.84 degrees RMS; the same track with its coordinates quantised to
% 0.05, 0.1, 0.2 and 0.5 degrees reads 2.9, 5.2, 11.1 and 26.5. The
% swing crosses ten where the quantisation approaches the spacing,
% which is GMT's 'too few significant digits' case exactly. The number
% is on H whether or not this fires: measured, reported, then judged.
if H.NormalScatterDeg > 10
    warning('geo:overlayTrack:JitteryNormal', ...
        ['The ribbon''s normal swings %.1f degrees RMS between ' ...
         'consecutive samples, so it is standing on noise rather than on ' ...
         'a heading: the coordinates were probably printed with too few ' ...
         'digits. Smooth the track before overlaying it. GMT names this ' ...
         'trap and leaves it with you; this figure says so itself.'], ...
        H.NormalScatterDeg);
end
% PV-199. THE KEY: a bar of Key observation units at the ribbon's own
% scale, so the reader converts height to number by eye. Placed inside
% the plotted map by the grammar, with a margin, and its footprint
% published so the next element dodges it.
key = gobjects(1, 0);
keyRect = zeros(0, 4);
if ~isempty(options.Key) && scale > 0
    [key, keyRect] = drawKey(axH, T, scale, options);
end
H.Key = key;
H.KeyRect = keyRect;
objects = [objects, key];
H.Objects = objects;
H.All = objects;
% PV-201, the other half. A paper-unit Scale is a physical height, and
% a physical height must survive a resize - the frame's ThicknessPt
% does (PV-176). The overlay is its own redraw: the same call with the
% same arguments, which deletes the prior drawing above and derives the
% scale again from the axes as it now is. Registered only when there is
% something to preserve: "auto" and a number depend on nothing the
% resize changes, and a no-op keeps the entry's footprint and state.
if isPaperScale(options.Scale)
    nv = namedargs2cell(rmfield(options, "meta"));
    geo.internal.layout("register", axH, "track", ...
        @(a) geo.overlayTrack(a, T, crs, nv{:}));
else
    geo.internal.layout("register", axH, "track", @(~) []);
end
if ~isempty(H.KeyRect)
    geo.internal.layout("setRect", axH, "track", H.KeyRect);
end
geo.internal.layout("setData", axH, "track", H);
end

function [key, rectPt] = drawKey(axH, T, scale, options)
%DRAWKEY  A vertical bar of Key observation units, capped, labelled.
%   Its height in map units is Key * scale by definition - the same
%   number the ribbon deviates by - which is the whole of what makes it
%   a key. Anchored by the grammar against the plotted map with a
%   margin of 0.05 of the diagonal, the caller's KeyOffset in points.
mapBox = geo.internal.dataRect(axH, geo.internal.plottedBox(axH), "data");
hgt = options.Key * scale;
p = geo.internal.axesRectPoints(axH);
dataPerPoint = diff(axH.XLim) / p(3);
cap = 4 * dataPerPoint;                      % 4 pt end caps
diag = hypot(mapBox(3), mapBox(4));
r = geo.internal.anchorRect(mapBox, [2 * cap, hgt], ...
    Reference = options.KeyReference, Margin = 0.05 * diag, ...
    Offset = options.KeyOffset * dataPerPoint);
xc = r(1) + cap;
unit = "";
if isfield(T, 'Units') && strlength(string(T.Units)) > 0
    unit = " " + string(T.Units);
end
bar = line('Parent', axH, ...
    'XData', [xc xc NaN xc - cap xc + cap NaN xc - cap xc + cap], ...
    'YData', [r(2) r(2) + hgt NaN r(2) r(2) NaN r(2) + hgt r(2) + hgt], ...
    'ZData', 5 * ones(1, 8), 'Color', [0 0 0], 'LineWidth', 1);
[keyFs, keyFn] = geo.internal.textStyle(axH, "inline");
lab = text('Parent', axH, 'Position', [xc + 2 * cap, r(2) + hgt / 2, 5], ...
    'String', sprintf('%g%s', options.Key, unit), ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', ...
    'FontName', char(keyFn), 'FontSize', keyFs, 'Clipping', 'off');
key = [bar, lab];
lr = geo.internal.textRects(lab);
br = geo.internal.dataRect(axH, [r(1) r(2) 2 * cap hgt], "points");
lo = min([br(1:2); lr(1:2)], [], 1);
hi = max([br(1:2) + br(3:4); lr(1:2) + lr(3:4)], [], 1);
rectPt = [lo, hi - lo];
end

function [cLim, cmap] = trackColours(obs, hasObs, options)
%TRACKCOLOURS  The track's own scale: diverging, symmetric about zero.
%   PV-271. GEO.INTERNAL.COLOURSCALE still answers for a degenerate range;
%   it is given no basemap, because the basemap's limits describe another
%   quantity on almost every map a track is drawn on.
cmap = options.Colormap;
if isempty(cmap) && hasObs
    cmap = geo.colormaps("get", "vik", 256);
elseif isempty(cmap)
    cmap = repmat(options.BaselineColor, 2, 1);     % nothing to decode
end
cLim = options.CLim;
if isempty(cLim)
    cLim = geo.symmetricLimits(obs);
end
[cLim, cmap] = geo.internal.colourScale([], obs, Colormap = cmap, CLim = cLim);
end

function tf = isPaperScale(scale)
%ISPAPERSCALE  The one spelling whose meaning depends on the axes' size.
tf = (isstring(scale) || ischar(scale)) && string(scale) ~= "auto";
end

% ======================================================================
function scale = resolveScale(options, obs, diag, axH)
%RESOLVESCALE  ONE number for the whole track. See DESCRIPTION.
%   PV-201 / D-051. Three spellings and one grammar. "auto" is the map
%   diagonal's fraction, as it always was. A NUMBER is map units per
%   observation unit, as it always was. A STRING carrying a paper unit -
%   "500cm", "200in", "1000pt" - is OBSERVATION UNITS PER PAPER UNIT,
%   GMT's -Z with c, i or p appended: 500 nT to the centimetre gives the
%   ribbon a height a reader can measure with a ruler, the same on two
%   figures of different size or extent. Converted through the axes'
%   own points-per-data-unit, and redrawn on resize so the height holds
%   (see the registration at the end of the main function).
if isstring(options.Scale) || ischar(options.Scale)
    s = string(options.Scale);
    if s == "auto"
        peak = max(abs(obs(:)), [], 'omitnan');
        if ~isfinite(peak) || peak <= 0
            scale = 0;                  % nothing to deviate by
        else
            scale = options.ScaleFraction * diag / peak;
        end
        return
    end
    % This function's own refusal for anything that is not one of its
    % three spellings; only a genuine unit question reaches the parser.
    if isempty(regexp(s, '^\s*[0-9]*\.?[0-9]+\s*[A-Za-z]+\s*$', 'once'))
        error('geo:overlayTrack:BadScale', ...
            ['Scale = "%s" is none of the three spellings: "auto", a ' ...
             'number (map units per observation unit), or a number ' ...
             'with a paper unit as in "500cm".'], s);
    end
    [perUnit, unit] = geo.internal.parseLength(s, "cm", ["cm" "in" "pt"]);
    ptPer = struct('cm', 72 / 2.54, 'in', 72, 'pt', 1);
    pos = geo.internal.axesRectPoints(axH);
    dataPerPoint = diff(xlim(axH)) / pos(3);
    % obs/paper -> map/obs: one paper unit is ptPer points is
    % ptPer*dataPerPoint map units, and it holds perUnit observations.
    scale = ptPer.(unit) * dataPerPoint / perUnit;
    return
end
if ~isscalar(options.Scale) || ~isfinite(options.Scale) || options.Scale <= 0
    error('geo:overlayTrack:BadScale', ...
        ['Scale must be "auto", a positive finite number, or a string ' ...
         'carrying a paper unit such as "500cm".']);
end
scale = options.Scale;
end

function [lon, lat, obs, atSeam, nSeam] = cutAtSeam(lon, lat, obs, crs, target)
%CUTATSEAM  Break the track where it crosses the projection's seam.
%   PV-268. The seam lies 180 degrees from the central meridian, on the
%   left AND the right edge of a cylindrical map. Between two samples the
%   track goes the short way round; where that crosses the seam, one
%   vertex is put on each edge, with latitude and observation interpolated
%   along the segment, and a gap between them. ATSEAM marks the invented
%   vertices, as the clip marks its own, so the ribbon ends on the edge
%   (D-040).
%
%   ONLY WHERE THE TWO EDGES ARE APART ON THE MAP. Around a pole the seam
%   is an ordinary meridian and the track must not be touched; the test is
%   the projected distance between the two vertices, not a list of
%   projections.
n = numel(lon);
atSeam = false(1, n);
nSeam = 0;
rel = geo.wrapLongitude(lon - crs.CenterLongitude, 0);
i = find(abs(diff(rel)) > 180);
if isempty(i)
    return
end
step = rel(i + 1) - rel(i);
step = step - 360 * sign(step);          % the short way; + is eastward
side = sign(step);
f = (180 * side - rel(i)) ./ step;       % where along the segment, 0..1
% GEO.PROJECT folds +180 onto -180, so the edge itself would land on the
% wrong side. 1e-9 degree is 0.1 mm on the ground.
edge = 180 - 1e-9;
latC = lat(i) + f .* (lat(i + 1) - lat(i));
obsC = obs(i) + f .* (obs(i + 1) - obs(i));
[xa, ya] = geo.project(crs.CenterLongitude + side * edge, latC, crs);
[xb, yb] = geo.project(crs.CenterLongitude - side * edge, latC, crs);
apart = hypot(xa - xb, ya - yb) > target;
nSeam = nnz(apart);
if nSeam == 0
    return
end
i = i(apart);  side = side(apart);  f = f(apart);
latC = latC(apart);  obsC = obsC(apart);
% A sample that lies exactly on the seam is one of the two vertices
% already; a second copy would be a point without a direction.
out = f > 0;
in = f < 1;
gap = nan(1, nSeam);
[~, order] = sort([1:n, i(out) + 0.25, i + 0.5, i(in) + 0.75]);
lon = [lon, crs.CenterLongitude + side(out) * edge, gap, ...
       crs.CenterLongitude - side(in) * edge];
lat = [lat, latC(out), gap, latC(in)];
obs = [obs, obsC(out), gap, obsC(in)];
atSeam = [atSeam, true(1, nnz(out)), false(1, nSeam), true(1, nnz(in))];
lon = lon(order);
lat = lat(order);
obs = obs(order);
atSeam = atSeam(order);
end

function runs = contiguousRuns(lon, lat, obs)
%CONTIGUOUSRUNS  Index ranges with no gap in coordinate or observation.
%   The projection's own breaks are handled later; this is the DATA's
%   gap convention, which GEO.TRACK guarantees is preserved.
good = isfinite(lon) & isfinite(lat) & isfinite(obs);
starts = find(diff([false, good]) == 1);
stops = find(diff([good, false]) == -1);
runs = cell(1, numel(starts));
for k = 1:numel(starts)
    runs{k} = starts(k):stops(k);
end
end

function o = interpObs(obs, sourceIndex)
%INTERPOBS  One observation per clipped vertex, invented ones included.
%   SourceIndex is INTEGER where a vertex was kept and FRACTIONAL where
%   the clip invented one at the frame, so a linear interpolation on it
%   gives the observation at the crossing. Dropping the value instead
%   would put a NaN in the middle of a gradient; carrying the neighbour's
%   would place a measurement where none was taken (PV-144).
o = NaN(1, numel(sourceIndex));
ok = isfinite(sourceIndex);
if any(ok) && numel(obs) > 1
    o(ok) = interp1(1:numel(obs), obs, sourceIndex(ok));
elseif any(ok)
    o(ok) = obs(1);
end
end

function o = alignObs(obs, sourceIndex)
%ALIGNOBS  One observation per projected point, breaks carried as NaN.
%   SourceIndex is why GEO.INTERNAL.PROJECTPOLYLINE reports it: an
%   inserted break and a point that projected to NaN look identical in
%   the output, and only one of them consumes an input.
o = NaN(1, numel(sourceIndex));
ok = isfinite(sourceIndex);
o(ok) = obs(sourceIndex(ok));
end

function parts = subRuns(x, y)
%SUBRUNS  Index ranges of the projected polyline that are drawable.
good = isfinite(x) & isfinite(y);
starts = find(diff([false, good]) == 1);
stops = find(diff([good, false]) == -1);
parts = cell(1, numel(starts));
for k = 1:numel(starts)
    parts{k} = starts(k):stops(k);
end
end

function [objs, scatterDeg] = drawRun(axH, x, y, obs, inv, scale, cLim, cmap, options)
scatterDeg = NaN;                          % styles without a normal report none
%DRAWRUN  One unbroken piece of track, in the chosen style.
z = 5;
objs = gobjects(1, 0);
if options.Baseline && numel(x) > 1
    objs(end + 1) = line('Parent', axH, 'XData', x, 'YData', y, ...
        'ZData', (z - 0.01) * ones(size(x)), ...
        'Color', options.BaselineColor, ...
        'LineWidth', max(options.LineWidth * 0.5, 0.5));
end

switch options.Style
    case "markers"
        rgb = geo.colormaps("truecolor", obs, cmap, CLim = cLim);
        wasHeld = ishold(axH);
        hold(axH, 'on');
        objs(end + 1) = scatter3(axH, x, y, z * ones(size(x)), ...
            options.MarkerSize, reshape(rgb, [], 3), 'filled');
        if ~wasHeld
            hold(axH, 'off');
        end
    case "line"
        rgb = geo.colormaps("truecolor", obs, cmap, CLim = cLim);
        C = reshape(rgb, 1, [], 3);
        objs(end + 1) = surface('Parent', axH, ...
            'XData', [x; x], 'YData', [y; y], ...
            'ZData', z * ones(2, numel(x)), 'CData', [C; C], ...
            'FaceColor', 'none', 'EdgeColor', 'interp', ...
            'LineWidth', options.LineWidth, 'FaceLighting', 'none');
    case "bicolor"
        [nx, ny, jump, scatterDeg] = unitNormals(x, y, options.PositiveAzimuth);
        amp = obs * scale;
        amp(inv) = 0;              % D-040: the band ENDS at the frame
        objs(end + 1) = ribbon(axH, x, y, nx, ny, max(amp, 0), z, ...
            jump, options.BicolorColors(2, :), []);
        objs(end + 1) = ribbon(axH, x, y, nx, ny, min(amp, 0), z, ...
            jump, options.BicolorColors(1, :), []);
    otherwise
        [nx, ny, jump, scatterDeg] = unitNormals(x, y, options.PositiveAzimuth);
        rgb = reshape(geo.colormaps("truecolor", obs, cmap, CLim = cLim), [], 3);
        amp = obs * scale;
        amp(inv) = 0;              % D-040: the band ENDS at the frame
        objs(end + 1) = ribbon(axH, x, y, nx, ny, amp, z, ...
            jump, 'interp', rgb);
end
end

function [nx, ny, jump, scatterDeg] = unitNormals(x, y, azimuth)
%UNITNORMALS  Left-hand normal from centred differences, IN PROJECTED
%   SPACE - but never ACROSS a jump (D-040). A boundary exit and its
%   re-entry land in one run with nothing between them, and a centred
%   difference over that jump flips the normal, which is exactly the
%   bow-tie PV-160's image shows. JUMP marks segments longer than 5x
%   the run's median segment; normals go one-sided at their ends, and
%   the ribbon deletes the faces that would bridge them.
n = numel(x);
d = hypot(diff(x), diff(y));
med = median(d(d > 0));
if isempty(med) || ~isfinite(med) || med == 0
    jump = false(1, max(n - 1, 0));
else
    jump = d > 5 * med;
end
pIdx = [1, 1:n-1];
nIdx = [2:n, n];
brk = find(jump);
pIdx(brk + 1) = brk + 1;                % first after a jump: forward only
nIdx(brk) = brk;                        % last before a jump: backward only
tx = x(nIdx) - x(pIdx);
ty = y(nIdx) - y(pIdx);
len = hypot(tx, ty);
len(len == 0) = 1;                      % a repeated point has no direction
nx = -ty ./ len;
ny = tx ./ len;

% PV-202. THE OBSERVABLE THAT SAYS A RIBBON STANDS ON NOISE. GMT names
% MEASURED ON THE TRAVERSE NORMAL, BEFORE THE PREFERRED-AZIMUTH FLIP
% BELOW: an eastward track's left normal points north, on the boundary
% of the east-centred window, and the flip then swings it 180 degrees
% on tiny oscillations - a sign choice, not jitter. Measured after the
% flip, a smooth track read 16 degrees RMS; before it, 0.7.
% the trap - coordinates printed with too few digits make the local
% perpendicular swing around - and leaves it as advice to the reader.
% Here it is MEASURED (R3): the RMS turn between one normal and the
% next, in degrees, across a jump or a repeated point excluded. RMS and
% not the median: a staircase turns sharply at a few points and not at
% all between, and the median read zero where the eye saw the swing.
% A smooth track turns a fraction of a degree per sample; a rounded one
% swings tens. The caller reports it and warns above a documented
% threshold (R4), so the figure says so itself.
%
% NAN, NOT ZERO, WHERE A TURN WAS SKIPPED (PV-269). Growing TURN inside
% the loop filled the skipped places with zero, which lowered the RMS,
% and a run in which EVERY pair is skipped - two identical positions -
% never created it: the next line then failed on an undefined variable.
turn = nan(1, n - 1);
for k = 1:n - 1
    if jump(k) || len(k) == 1 && tx(k) == 0 && ty(k) == 0, continue, end   % a jump, or a repeated point
    if len(k + 1) == 1 && tx(k + 1) == 0 && ty(k + 1) == 0, continue, end
    turn(k) = atan2d(nx(k) * ny(k + 1) - ny(k) * nx(k + 1), ...
                     nx(k) * nx(k + 1) + ny(k) * ny(k + 1));
end
scatterDeg = sqrt(mean(turn.^2, 'omitnan'));      % RMS: feels the swing the median hides
if ~isfinite(scatterDeg), scatterDeg = 0; end

% PV-200 / D-054. THE TRAVERSE NORMAL IS LEFT-HANDED, so which side the
% positive anomaly stands on is a function of the DIRECTION OF TRAVEL.
% Sound for one run; wrong for this toolbox's own subject, because the
% ascending and descending arcs of one orbit run opposite ways and an
% identical positive anomaly then points east on one and west on the
% other. A reader comparing two crossing arcs sees an asymmetry that is
% not in the data.
%
% GMT fixes the FRAME rather than the traverse: -A sets a preferred
% positive azimuth and the normals are flipped into the -90/+90 window
% centred on it. That is one dot product - outside the window means the
% projection onto the preferred direction is negative - and it makes
% positive gravitate one way across a whole map however the platform was
% heading.
%
% EMPTY MEANS NO PREFERENCE, and restores the traverse-relative normal
% for a caller who wants it. The default is 90 (east) because a
% near-polar ground track runs roughly north-south, so its normal is
% roughly east-west and east is the side a reader expects positive on.
if ~isempty(azimuth)
    px = sind(azimuth);
    py = cosd(azimuth);
    wrongSide = (nx * px + ny * py) < 0;
    nx(wrongSide) = -nx(wrongSide);
    ny(wrongSide) = -ny(wrongSide);
end
end

function h = ribbon(axH, x, y, nx, ny, amp, z, jump, faceColour, rgb)
%RIBBON  The filled band between the track and its deviated copy.
%   Faces that would bridge a jump are DELETED (D-040): the band is as
%   discontinuous as the clipped line it decorates.
n = numel(x);
xw = x + nx .* amp;
yw = y + ny .* amp;
verts = [x(:), y(:), z * ones(n, 1); xw(:), yw(:), z * ones(n, 1)];
faces = [(1:n-1).', (2:n).', (n+2:2*n).', (n+1:2*n-1).'];
faces(jump(:), :) = [];
if isempty(rgb)
    h = patch('Parent', axH, 'Vertices', verts, 'Faces', faces, ...
        'FaceColor', faceColour, 'EdgeColor', 'none', ...
        'FaceLighting', 'none');
else
    h = patch('Parent', axH, 'Vertices', verts, 'Faces', faces, ...
        'FaceVertexCData', [rgb; rgb], 'FaceColor', faceColour, ...
        'EdgeColor', 'none', 'FaceLighting', 'none');
end
end

function crs = leadingArguments_overlayTrack(crs)
% The optional positional arguments, as the arguments block declared them.
arguments
    crs = []
end
end
