function [figH, axH, H] = basemap(G, varargin)
%GEO.BASEMAP  Draw a projected raster: one surface, no lights.
%
%   SYNTAX
%     [figH, axH, H] = GEO.BASEMAP(G, CRS)
%     [figH, axH, H] = GEO.BASEMAP(G, CRS, Name, Value)
%
%   DESCRIPTION
%     The one raster engine. v1 had three near-copies of it inside a
%     3413-line function and its two clones (defect F8); every element in
%     Stage D composes with this one instead.
%     THE FILL BREAKS WHERE THE LINES BREAK (D-042, PV-158): no filled
%     cell spans a projection's branch cut - faces whose projected
%     edges jump are masked undrawable, the same break the graticule
%     draws with NaN.
%
%
%     THE SHADING IS COMPUTED, NOT LIT, and this is the largest single
%     departure from v1. v1 drew a genuine three-dimensional surface
%     whose ZData was exaggerated topography, then called `light`,
%     `material` and `shading interp` and let OpenGL shade it. The result
%     depended on the renderer, the graphics driver and the view, which
%     is defect F9: two machines produced different figures from the same
%     data and neither was reproducible in a test. Here GEO.HILLSHADE
%     computes an intensity array, GEO.COLORMAPS composites it into
%     truecolor, and the surface is flat at z = 0 with `FaceColor` flat.
%     The output is a deterministic array of numbers, which is why the
%     shading can be asserted at all. D-009, and the static audit rejects
%     `light`, `material` and `shading` anywhere in +geo.
%
%     A FIELD IS NOT SHADED BY ITS OWN SLOPE UNLESS ASKED (PV-272, 6.0.0).
%     That was the default, and it changed every colour while the bar
%     stayed unshaded: on a synthetic global field a value read back
%     through the bar was wrong by 5 to 7 per cent of the range on
%     average and by up to 46. The exaggeration is relative, so a field
%     of 0.25 mm was shaded exactly as one of 25 cm. Terrain under a
%     field is a different statement, and a grid makes it with Topo.
%
%     ONE SURFACE, DRAWN FLAT AT z = 0. Everything else in the toolbox
%     stacks above it on the documented z-ladder: contours and polygons
%     at 2, graticule 3, coastline 4, overlays 5, frame 6. With `view(2)`
%     that ladder is what decides occlusion, so an element's z is part of
%     its contract rather than a drawing-order accident.
%
%     THE LADDER NOW HAS ONE RUNG BELOW ZERO. `Underlay` draws a
%     caller-supplied picture at z = -0.5, under the field, and that is
%     the only thing in the toolbox that goes beneath the basemap
%     (PV-231). It is the z-stack R-070 measured the whole layered look
%     through before any of it was designed. Everything above zero is
%     untouched, and without `Underlay` there is still exactly one
%     surface.
%
%     NOTHING HERE CLIPS. Every out-of-domain point is already NaN when
%     GEO.PROJECT returns it, because CRS.Domain declares the limit and
%     GEO.PROJECT reads it. v1 carried a private `localVisibleRadiusDeg`
%     table that had to be kept in step with a second copy inside its
%     frame function, and the two drifted - defect F12. There is one
%     table now and it is in GEO.CRS.
%
%     NaN IS TRANSPARENT, NOT COLOURED. Missing cells get `FaceAlpha`
%     flat with zero alpha and the axes background shows through, so
%     NaNColor is the axes colour. This was unsafe in v1 because
%     `shading interp` interpolated colour across the boundary of a
%     transparent cell; with flat faces it is exact - a cell is either
%     drawn or it is not.
%
%     IDEMPOTENT. A second call on the same axes REPLACES the surface
%     rather than drawing a second one over it. The previous handle comes
%     from the layout registry, not from a tag search: §2.7 bans
%     `findobj`, because a tag search finds whatever else carries that
%     tag. Asserted by a constant handle count, not described.
%
%   INPUTS
%     G    (1,1) struct  A GEO.GRID, or a GEO.IMAGEGRID for a
%                        true-colour backdrop (D-024). A bare matrix is rejected by
%                        GEO.GRID rather than guessed at.
%     crs  (1,1) struct  A GEO.CRS, or a projection name.
%
%   OPTIONS
%     Colormap        (:,3) double  []      Explicit RGB; overrides the
%                                           name when non-empty.
%     ColormapName    (1,1) string  ""      "" is "vik" for a grid whose
%                                           FieldKind is "anomaly", where
%                                           the limits are symmetric about
%                                           zero, and "viridis" otherwise
%                                           (D-083).
%     CLim            (1,2) double  [NaN NaN]  Explicit colour limits.
%     CLimMode        (1,1) string  "auto"  "auto" | "percentile".
%     CLimPercentile  (1,2) double  [2 98]
%     DiscreteLevels  (1,1) double  NaN     Quantise into N blocks.
%     Divergent       (1,1) logical []      Symmetric limits about zero,
%                                           via GEO.SYMMETRICLIMITS. EMPTY
%                                           is true for a grid whose
%                                           FieldKind is "anomaly", false
%                                           otherwise (D-083). NEW
%                                           in v2: v1 had no such option,
%                                           only a diverging colormap
%                                           name, so a signed anomaly
%                                           field got asymmetric limits
%                                           and a false zero.
%     Hillshade       (1,1) string  "auto"  "auto" | "single" | "multi" |
%                                           "off". "auto" shades with one
%                                           light where the grid carries
%                                           topography (Topo) and does not
%                                           shade otherwise; "single" and
%                                           "multi" without Topo shade the
%                                           field by its own slope.
%     Azimuth         (1,1) double  315     Light direction, deg cw of N.
%     Elevation       (1,1) double  45      Light height above horizon.
%     Ambient         (1,1) double  0.35    Shade floor.
%     ZFactor         (1,1)         "auto"  Vertical exaggeration
%                                            handed to GEO.HILLSHADE.
%                                            PV-190a: it was reachable
%                                            on GEO.HILLSHADE and
%                                            nowhere else, so the
%                                            remedy that function's own
%                                            LIMITATIONS prescribes -
%                                            *give ZFactor explicitly*
%                                            so two grids share one -
%                                            could not be taken through
%                                            any map path. "auto"
%                                            derives it per grid, which
%                                            is why adjacent tiles of
%                                            one panel shaded the same
%                                            terrain differently.
%     Normalize          (1,1) string  "none"   Forwarded whole to
%                                                GEO.HILLSHADE, which
%                                                documents it. OFF by
%                                                default (D-063).
%     NormalizeAmplitude  (1,1) double  1       Forwarded to GEO.HILLSHADE.
%     NormalizeOffset     []                    Forwarded to GEO.HILLSHADE;
%                                                a panel sets it (PV-190b).
%     NormalizeSigma      []                    Forwarded to GEO.HILLSHADE;
%                                                a panel sets it (PV-190b).
%     NaNColor        (1,3) double  [1 1 1] Axes background.
%     Mask            logical       []      True where MaskColor applies.
%     MaskMethod      (1,1) string  "explicit"  "explicit" | "threshold"
%                                           | "polygon".
%     MaskThreshold   (1,1) double  NaN     Mask where Z < this.
%     MaskPolygon     (:,2) double  []      Lon/lat outline.
%     MaskPolygonSide   (1,1) string  "outside"  Which side is masked.
%     MaskColor       (1,3) double  [0.7 0.7 0.7]
%     Underlay        []            A GEO.IMAGEGRID drawn UNDER the field
%                                   at z = -0.5, on the field's own grid
%                                   (PV-231). The two must share that
%                                   grid: resampling one onto the other
%                                   is processing, which belongs to
%                                   shAnalysis and not here (D-028), and
%                                   sharing it lets the backdrop ride the
%                                   field's own rolled index map so one
%                                   seam implementation serves both. The
%                                   colour bar still describes the FIELD;
%                                   a backdrop has no colour scale.
%     Opacity         []            How opaque the field is, cell by
%                                   cell, so a backdrop can show through
%                                   it (PV-231). Either the mode
%                                   "magnitude" - transparent where the
%                                   field is zero, opaque at the colour
%                                   limit, each side of the scale
%                                   normalised by its own end, which
%                                   needs limits that span zero - or an
%                                   alpha grid the size of Z with values
%                                   in [0 1]. Multiplied into the
%                                   transparency the map already has, so
%                                   NaN stays a hole rather than being
%                                   painted back in.
%     Parent          []            Axes to draw into; a new figure
%                                   otherwise.
%
%   OUTPUTS
%     figH  (1,1) matlab.ui.Figure
%     axH   (1,1) matlab.graphics.axis.Axes
%     H     (1,1) struct  Named handles and the numbers behind them:
%             Surface      the one Surface object
%             CLim         (1,2) double  as used, after every rule
%             Colormap     (:,3) double  as used, after discretising
%             Shade        (M,N) double  the intensity array, or []
%             DataLimits   (1,1) struct  XLim/YLim of the projected data
%                                        BEFORE any element widened them.
%                                        The frame sets rather than
%                                        unions from these - see
%                                        LIMITATIONS.
%             LonLimit     (1,2) double  Geographic extent actually
%             LatLimit     (1,2) double  drawn, AFTER the longitude roll.
%                                    back to the first, so the extent is
%                                    a full turn even though LonLimit
%                                    spans 360 minus one step (PV-138).
%                                        GEO.GRATICULE and GEO.FRAME read
%                                        these rather than asking the
%                                        axes, because the axes knows
%                                        only projected units by then.
%             HasUnder     (1,1) logical  Data lies below CLim(1), and
%             HasOver      (1,1) logical  above CLim(2). GEO.COLORBAR
%                                        draws an end cap only where one
%                                        of these is true, because a cap
%                                        MEANS the data continues.
%             Crs          (1,1) struct
%             Registration (1,1) string   as carried by the grid
%             CreatedFigure (1,1) logical True when THIS call created the
%                                        figure, false when it drew into
%                                        an axes the caller supplied. A
%                                        front that fails after this call
%                                        reads it to decide whether the
%                                        figure is its to discard, rather
%                                        than testing Parent a second
%                                        time (PV-149, CODING_GUIDE R1).
%             Underlay     handle        The backdrop's surface, empty
%                                        when no Underlay was given. The
%                                        HANDLE and not a flag: what the
%                                        backdrop is can then be read off
%                                        the thing that was drawn, and a
%                                        stored copy of the grid would be
%                                        a second authority for one fact
%                                        (PV-231).
%
%   ACCURACY
%     No numerical claim of its own beyond arithmetic already asserted
%     elsewhere: the projection is Stage B's and is certified against
%     PROJ, the shading is Stage B's and is certified against
%     `gdaldem hillshade`, and the colour mapping is Stage B's. What this
%     function adds is composition, and the property asserted for it is
%     exact: with Hillshade = "off" the CData equals
%     GEO.COLORMAPS("truecolor", ...) called without Shade, bit for bit.
%
%   ERRORS
%     Input:
%       geo:basemap:MaskSizeMismatch    - Mask is not the size of Z
%       geo:basemap:MaskMethodMismatch  - the MaskMethod given needs an
%                                         input that was not supplied
%       geo:basemap:NothingToDraw       - every cell projected to NaN, so
%                                         the extent lies wholly outside
%                                         the projection's domain
%       geo:basemap:ImageHasNoColourScale - CLim, Colormap or Mask was
%                                         given for a GEO.IMAGEGRID,
%                                         whose colours are its data.
%                                         ColormapName, Hillshade and
%                                         Divergent are NOT refused; they
%                                         are not read for an image.
%     Layers (PV-231):
%       geo:basemap:UnderlayOnImage     - Underlay given for a basemap
%                                         that is itself an image, so
%                                         there is no data layer to draw
%                                         over the backdrop
%       geo:basemap:BadUnderlay         - Underlay is not a GEO.IMAGEGRID
%       geo:basemap:UnderlayGridMismatch - the backdrop is on a different
%                                         grid from the field; resampling
%                                         either onto the other is
%                                         processing (D-028)
%       geo:basemap:OpacityOnImage      - Opacity given for an image,
%                                         which has no values to follow
%                                         and no colour scale to measure
%                                         them against
%       geo:basemap:OpacitySizeMismatch - the alpha grid is not the size
%                                         of Z
%       geo:basemap:OpacityOutOfRange   - the alpha grid holds values
%                                         outside [0 1]; clamping quietly
%                                         would hide a scaling mistake
%       geo:basemap:BadOpacity          - Opacity is neither "magnitude"
%                                         nor an alpha grid
%       geo:basemap:OpacityNeedsZero    - Opacity = "magnitude" on colour
%                                         limits that do not span zero,
%                                         where "transparent at zero"
%                                         says nothing. Refused rather
%                                         than quietly given a second
%                                         rule
%     A bare matrix, a non-monotone axis or a transposed Z is rejected by
%     GEO.GRID, and an unknown projection by GEO.CRS; neither is
%     re-checked here.
%
%   WARNINGS
%     geo:basemap:MaskCoversEverything  - the mask is true everywhere, so
%                                         the map is one flat colour
%     geo:basemap:MaskCoversNothing     - the mask is false everywhere,
%                                         so it had no effect at all
%     geo:basemap:WindowSplit           - the grid's longitude window is
%                                         contiguous but the CRS centre
%                                         splits it at the antimeridian,
%                                         so most of the world is drawn
%                                         in place of the strip asked
%                                         for. The message names the
%                                         CenterLongitude that draws it
%                                         correctly. It warns rather
%                                         than refuses because the world
%                                         view is legitimate to want
%   EXAMPLE
%     G = geo.readGrid("builtin", Units = "m");
%     [f, ax, H] = geo.basemap(G, geo.crs("robinson"), ...
%                              ColormapName = "cividis");
%     H.CLim
%
%   LIMITATIONS
%     THE AXIS LIMITS THIS FUNCTION SETS ARE THE DATA LIMITS, and later
%     elements may widen them - a frame is drawn outside the map. They
%     are therefore recorded in H.DataLimits and every element that
%     redraws on resize must recompute from THOSE rather than from the
%     current limits. v1 unioned the current limits on every redraw, so
%     shrinking a window widened the limits, which lowered the
%     points-per-data-unit, which widened them again: the map ratcheted
%     smaller inside its own axes over repeated resizes.
%
%     One grid per call. A mosaic of several is Stage E's job.
%
%   See also GEO.GRID, GEO.CRS, GEO.HILLSHADE, GEO.COLORMAPS, GEO.FRAME.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    G
    % PV-189: forwarded whole, so the map paths can ask for what
    % geo.hillshade offers - PV-190a's lesson, learned once.
    % PV-231. BOTH EMPTY BY DEFAULT, so an omission is a different thing
    % from a choice and today's render is untouched (R5, and the
    % D-063/D-065 pattern - measurement can say a path is better, which
    % argues for making it AVAILABLE; making it automatic is a separate
    % decision, because a default reaches every stored figure).
    % Unconstrained here because each takes more than one type, and the
    % refusal belongs in the body where it can carry its own identifier.
end
arguments (Repeating)
    varargin
end
[options, dataPairs, leading] = geo.internal.optionsEntry( ...
    "basemap", ["Mask" "Underlay" "Opacity" "Parent"], varargin, 1);
crs = leadingArguments_basemap(leading{:});
data = dataArguments_basemap(dataPairs{:});
for dataName = string(fieldnames(data))'
    options.(dataName) = data.(dataName);
end
[G, image, options] = resolveKind(G, options);
crs = resolveCrs(crs);

% PV-231. THE LAYERS RIDE THE SAME ROLL AS THE DATA. Both extras are
% grids the size of Z, and ROLLTOCENTRE does two things to Z that a
% parallel grid cannot be allowed to miss: it PERMUTES the columns, and
% it DROPS one when the half-open wrap lands both rims of the world on
% each other. Carried through it, neither can move the picture and leave
% the transparency or the backdrop behind - which is the lesson the image
% branch's own index map already records a few lines below.
extras = struct();
[underIdx, opacitySpec] = resolveLayers(options, G, image);
if ~isempty(underIdx), extras.UnderIdx = underIdx; end
if isnumeric(opacitySpec) && ~isempty(opacitySpec)
    extras.Opacity = opacitySpec;
end
extras = withExplicitMask(extras, options, G);   % PV-240, and it rolls
[lon, lat, Z, topo, extras] = ...
    rollToCentre(G, crs.CenterLongitude, extras);

% The cell-edge mesh, projected, and the refusal when none of it lands
% inside the projection's domain. Split out whole for D-003's length rule
% (PV-231, following C-108's ruling that a split is the right answer to
% that rule and a justification line is not); same statements, same order.
[X, Y, LON, LAT, lonE, latE, colIdx] = cellMesh(lon, lat, G, crs);

% What each face is coloured, and the scale it was coloured against - one
% answer for a field, another for an image. Split out for D-003 (PV-231).
[CData, cLim, cmap, shade] = ...
    faceColours(options, image, Z, LON, LAT, lon, lat, topo, extras);
alphaGrid = opacityFrom(opacitySpec, extras, Z, cLim);

[figH, axH, createdFigure] = resolveAxes(options.Parent, options.NaNColor);
% FROM HERE ON A FAILURE MUST NOT LEAVE THE FIGURE BEHIND (PV-149). Every
% statement below can raise - the surface, the layout registration, the
% axes styling - and until this guard existed each of them leaked a
% visible, half-drawn figure on the way out.
try
% THE FACE ARRAYS, on the padded mesh: CDATA, the field's transparency
% and the backdrop's. This is the block PV-231 grew, and it stays in the
% caller so what the two layers are made of is still visible here.
[CData, drawable, uC, uA] = faceArrays(CData, Z, colIdx, X, Y, ...
    image, alphaGrid, options.Underlay, extras);

% Everything from here is the DRAWING and the registry entry, split out
% for D-003's length rule (PV-231). The three structs keep the signature
% short: a long positional list on a local function is the shape F7 was
% filed about, even where the arity check does not reach.
faces = struct('CData', CData, 'Drawable', drawable, 'UC', uC, 'UA', uA);
cols = struct('CLim', cLim, 'Colormap', cmap, 'Shade', shade, ...
    'IsImage', ~isempty(image));
meta = struct('Crs', crs, 'LonLimit', [min(lonE) max(lonE)], ...
    'LatLimit', [min(latE) max(latE)], 'Registration', G.Registration, ...
    'CreatedFigure', createdFigure, 'Z', Z);
H = drawAndRegister(axH, X, Y, faces, cols, meta);
catch err
    geo.internal.discardOnFailure(figH, createdFigure);
    rethrow(err);
end
end

% ======================================================================
function crs = resolveCrs(c)
%RESOLVECRS  A GEO.CRS struct, or a name to build one from.
%   GEO.CRS is NOT idempotent - its first argument is declared a string -
%   so the struct case cannot simply be passed through it the way
%   GEO.GRID's is. Rather than change a Stage A contract from Stage D,
%   the two cases are separated here and the struct is validated by the
%   same validator every downstream arguments block uses.
if isstruct(c)
    geo.internal.mustBeCrs(c);
    crs = c;
else
    crs = geo.crs(c);
end
end

function [e, colIdx] = lonEdges(v, reg, isGlobal, lon0)
%LONEDGES  Cell edges around a longitude axis, which is CYCLIC.
%   Returns the edges and, with them, the column each face is painted
%   from. For a bounded axis that is simply 1:n. For a GLOBAL axis the
%   cell that straddles the window edge has to be split in two, and both
%   halves belong to the same node - so the first column is repeated at
%   the end and there are n+1 faces for n nodes.
%
%   That repeat is cartopy's ADD_CYCLIC, arrived at from the other side.
%   GMT reaches the same place through registration: a gridline grid
%   holds both rims and needs no repeat, a pixel grid implies them.
%   Whether a repeat is needed is therefore not a convention question
%   but an arithmetic one - does the seam midpoint fall on the window
%   edge - and it is answered here rather than assumed.
v = double(v(:)).';
if numel(v) < 2
    e = v;
    colIdx = 1:numel(v);
    return
end
v = uniqueSorted(v);
n = numel(v);
if ~isGlobal
    e = edgesOf(v, reg);
    colIdx = 1:n;
    return
end
lo = lon0 - 180;
hi = lon0 + 180;
mid = v(1:end-1) + diff(v) / 2;
seam = (v(end) + v(1) + 360) / 2;
if abs(seam - hi) <= 1e-9 || seam >= hi
    e = [lo, mid, hi];
    colIdx = 1:n;
else
    e = [lo, mid, seam, hi];
    colIdx = [1:n, 1];
end
end

function v = uniqueSorted(v)
%UNIQUESORTED  Drop the duplicate the half-open wrap makes at the rim.
%   A grid written -180:20:180 holds both rims; wrapped, they land on
%   each other. One copy is enough - LONEDGES puts the other back where
%   it belongs, at the far side of the map.
v = sort(v);
v(diff([-Inf, v]) == 0) = [];
end

function e = edgesOf(v, reg)
%EDGESOF  Cell edges for one axis: N nodes give N+1 edges, hence N faces.
%   Interior edges are the midpoints either way. The conventions differ
%   only at the rims: a CELL grid's outermost edges lie half a step
%   beyond its outermost nodes, a POSTING grid's lie on them, so a
%   posting grid's first and last cells are half-width. Both give exactly
%   360 for a global longitude axis, from opposite conventions.
v = double(v(:)).';
if numel(v) < 2
    e = v;
    return
end
d = diff(v);
mid = v(1:end-1) + d / 2;
if reg == "cell"
    e = [v(1) - d(1) / 2, mid, v(end) + d(end) / 2];
else
    e = [v(1), mid, v(end)];
end
end

function A = padLast(A)
%PADLAST  Repeat the last row and column so sizes agree with the edges.
%   Never read by flat shading. It is padding, not a value, and saying so
%   here is cheaper than a reader later wondering whether the rim cells
%   are drawn twice.
A = A([1:end, end], [1:end, end], :);
end

function [CData, drawable, uC, uA] = faceArrays(CData, Z, colIdx, ...
        X, Y, image, alphaGrid, underlay, extras)
%FACEARRAYS  What each face is painted and how far through it shows.
%   Moved out of BASEMAP whole, in the same order, for D-003's length
%   rule (PV-231). UNDERLAY is the caller's GEO.IMAGEGRID or empty, and
%   EXTRAS carries its index map and the opacity already rolled onto Z's
%   grid - which is the reason both travel through ROLLTOCENTRE rather
%   than beside it.
uC = [];
uA = [];
    % One row and column larger than the data, because flat shading reads
    % CData(i,j) for the face and never reads the last of either. The pad is
    % never painted; it exists so the arrays agree in size.
    % COLIDX carries the wrap column when the seam cell had to be split, so
    % the rim cell is painted from the node it belongs to rather than left
    % blank. This is cartopy's add_cyclic, arrived at from the other side.
    CData = padLast(CData(:, colIdx, :));
    if isempty(image)
        drawable = double(padLast(~isnan(Z(:, colIdx))) & isfinite(X) & isfinite(Y));
        if ~isempty(alphaGrid)
            % PV-231. MULTIPLIED IN, NEVER ASSIGNED. `drawable` already
            % carries the NaN cut-out and, below, the branch-cut mask; an
            % opacity that replaced it would paint those holes back in at
            % whatever the value happened to be there. Indexed and padded
            % exactly as CDATA is, because it came through ROLLTOCENTRE on
            % the same grid.
            drawable = drawable .* padLast(alphaGrid(:, colIdx));
        end
    elseif isempty(image.Alpha)
        drawable = double(isfinite(X) & isfinite(Y));
    else
        % The mask is gathered through the SAME index map as the bands, so a
        % roll cannot move the picture and leave the transparency behind.
        A = image.Alpha(Z);
        drawable = padLast(A(:, colIdx)) .* double(isfinite(X) & isfinite(Y));
    end

    % PV-231. THE BACKDROP'S OWN BANDS AND ALPHA, on the same mesh. It shares
    % the field's grid - that is enforced in RESOLVELAYERS, because resampling
    % it would be processing and geoMap does not process (D-028) - so it takes
    % the same X, Y, COLIDX and pad, and no second projection exists to drift.
    if isfield(extras, 'UnderIdx')
        uRGB = underlay.RGB;
        uC = gatherBands(uRGB, extras.UnderIdx, size(uRGB, 1) * size(uRGB, 2));
        uC = padLast(uC(:, colIdx, :));
        if isempty(underlay.Alpha)
            uA = double(isfinite(X) & isfinite(Y));
        else
            uAg = underlay.Alpha(extras.UnderIdx);
            uA = padLast(uAg(:, colIdx)) .* double(isfinite(X) & isfinite(Y));
        end
    end

    % D-042 / PV-158: A FACE WHOSE PROJECTED EDGE SPANS THE BRANCH CUT IS
    % NOT DRAWABLE. The graticule already breaks its lines there with NaN;
    % the fill was still painting quads whose corners project to opposite
    % sides of the cut - the sawtooth fringing in the review image. The
    % jump detector is D-040's, third application: any face edge over 8x
    % the median finite edge masks the face, and line and fill authority
    % agree by construction.
    eH = hypot(diff(X, 1, 2), diff(Y, 1, 2));
    eV = hypot(diff(X, 1, 1), diff(Y, 1, 1));
    allE = [eH(isfinite(eH)); eV(isfinite(eV))];
    if ~isempty(allE)
        cutLen = 8 * median(allE);
        bad = eH(1:end-1, :) > cutLen | eH(2:end, :) > cutLen ...
            | eV(:, 1:end-1) > cutLen | eV(:, 2:end) > cutLen;
        dr = drawable(1:end-1, 1:end-1);
        dr(bad) = 0;
        drawable(1:end-1, 1:end-1) = dr;
        % The backdrop is on the same mesh, so the SAME faces span the cut.
        % Masked from the same `bad` rather than from a second derivation of
        % it, or the two layers would disagree about where the map ends.
        if ~isempty(uA)
            du = uA(1:end-1, 1:end-1);
            du(bad) = 0;
            uA(1:end-1, 1:end-1) = du;
        end
    end
end

function [G, image, options] = resolveKind(G, options)
%RESOLVEKIND  Accept a field or an image, and refuse to confuse them.
%   D-024 keeps GEO.GRID and GEO.IMAGEGRID as separate KINDS, because a
%   field carries a colour scale and an image does not. It does not
%   follow that they need separate RENDERERS: the projection, the seam
%   roll, the rim clamp, the edge mesh and the flat-shading pad are
%   identical for both, and duplicating ~200 lines of that geometry to
%   avoid one branch would be F6 with extra steps. One kind check, here,
%   and everything downstream is shared.
%
%   THE INDEX-MAP TRICK. An image cannot go through ROLLTOCENTRE, which
%   rolls one plane. So the carrier grid's Z is 1:numel, and the bands
%   are gathered THROUGH the rolled result afterwards. The roll is
%   therefore applied to the picture by the same code that applies it to
%   a field, rather than by a second copy that would drift.
%
%   A field's KIND also says what its unstated colours mean (D-083).
if isstruct(G) && isscalar(G) && isfield(G, 'Identity') && ...
        string(G.Identity) == "geo.imageGrid"
    refuseColourOptions(options);
    image = struct('RGB', G.RGB, 'Alpha', G.Alpha);
    idx = reshape(1:(numel(G.Lat) * numel(G.Lon)), numel(G.Lat), numel(G.Lon));
    G = geo.grid(G.Lon, G.Lat, idx, ...
        Registration = G.Registration, Source = G.Source);
else
    image = [];
    G = geo.grid(G);
    options = geo.internal.fieldColours("resolve", options, G);
end
end

function [underIdx, opacitySpec] = resolveLayers(options, G, image)
%RESOLVELAYERS  PV-231's backdrop and opacity, checked before anything draws.
%   Both describe a DATA layer, so both are refused on an image basemap:
%   an image has no values for an opacity to follow and no field to put
%   over a backdrop. Refused HERE, before a figure exists, so a rejected
%   call leaves nothing half-drawn.
underIdx = [];
opacitySpec = options.Opacity;

if ~isempty(options.Underlay)
    if ~isempty(image)
        error('geo:basemap:UnderlayOnImage', ...
            ['Underlay was given, but this basemap is itself an image, ' ...
             'so there is no data layer to draw over the backdrop. ' ...
             'Underlay belongs with a field.']);
    end
    U = options.Underlay;
    if ~(isstruct(U) && isscalar(U) && isfield(U, 'Identity') && ...
            string(U.Identity) == "geo.imageGrid")
        error('geo:basemap:BadUnderlay', ...
            ['Underlay must be a geo.imageGrid - a backdrop is a ' ...
             'picture, not a field, and a field underneath would want a ' ...
             'second colour scale on one axes. It was %s.'], class(U));
    end
    % ONE GRID FOR BOTH LAYERS, and that is a scope decision rather than
    % a convenience. Drawing the backdrop on its own graticule would mean
    % resampling one layer onto the other, and interpolation is
    % processing - shAnalysis's job, not this toolbox's (D-028). Sharing
    % the grid also lets the backdrop ride the field's own rolled index
    % map, so one implementation of the seam serves both and neither can
    % drift from the other.
    if ~isequal(U.Lon(:).', G.Lon(:).') || ...
            ~isequal(U.Lat(:).', G.Lat(:).') || ...
            string(U.Registration) ~= string(G.Registration)
        error('geo:basemap:UnderlayGridMismatch', ...
            ['Underlay is on a different grid from the field: %dx%d, ' ...
             '%s-registered, against %dx%d, %s. The two layers have to ' ...
             'share one grid, because resampling either onto the other ' ...
             'is processing and geoMap draws (D-028). Resample the ' ...
             'image onto the field''s grid before passing it.'], ...
            numel(U.Lat), numel(U.Lon), U.Registration, ...
            numel(G.Lat), numel(G.Lon), G.Registration);
    end
    underIdx = reshape(1:(numel(G.Lat) * numel(G.Lon)), ...
        numel(G.Lat), numel(G.Lon));
end

if isempty(opacitySpec)
    return
end
if ~isempty(image)
    error('geo:basemap:OpacityOnImage', ...
        ['Opacity was given, but this basemap is an image: it has no ' ...
         'values for an opacity to follow and no colour scale to ' ...
         'measure them against. An image carries its own alpha channel ' ...
         'in geo.imageGrid.']);
end
if isnumeric(opacitySpec)
    if ~isequal(size(opacitySpec), size(G.Z))
        error('geo:basemap:OpacitySizeMismatch', ...
            ['Opacity is %dx%d but Z is %dx%d. An alpha grid that does ' ...
             'not match the field cannot be applied to it.'], ...
            size(opacitySpec, 1), size(opacitySpec, 2), ...
            size(G.Z, 1), size(G.Z, 2));
    end
    bad = opacitySpec(~isnan(opacitySpec));
    if any(bad < 0 | bad > 1)
        error('geo:basemap:OpacityOutOfRange', ...
            ['Opacity runs %g .. %g, outside [0 1]. An alpha is a ' ...
             'fraction; clamping it quietly would hide a scaling ' ...
             'mistake in the caller rather than report it.'], ...
            min(bad), max(bad));
    end
elseif isstring(opacitySpec) && isscalar(opacitySpec) || ischar(opacitySpec)
    if string(opacitySpec) ~= "magnitude"
        error('geo:basemap:BadOpacity', ...
            ['Opacity = "%s" is not a mode. The one named mode is ' ...
             '"magnitude"; any other rule is given as an alpha grid ' ...
             'the size of Z.'], string(opacitySpec));
    end
else
    error('geo:basemap:BadOpacity', ...
        ['Opacity must be "magnitude" or an alpha grid the size of Z; ' ...
         'it was %s.'], class(opacitySpec));
end
end

function A = opacityFrom(spec, extras, Z, cLim)
%OPACITYFROM  PV-231's per-cell opacity, on Z's own rolled grid.
%   "MAGNITUDE" IS TRANSPARENT WHERE THE FIELD IS ZERO AND OPAQUE AT THE
%   COLOUR LIMIT, each side of the scale normalised by its OWN end so an
%   asymmetric scale saturates at both. That is what makes the reference
%   film read the way it does - near zero the backdrop shows through, at
%   the far end the colour is solid - and it ties the opacity to the
%   quantity the colour bar already displays instead of to a second
%   number the reader cannot see.
if isempty(spec)
    A = [];
    return
end
if isnumeric(spec)
    A = extras.Opacity;                 % the caller's grid, rolled with Z
    return
end
% REFUSED RATHER THAN REINTERPRETED on a scale that excludes zero.
% "Transparent at zero" says nothing there, and inventing a second rule -
% normalising across the span, say - would make one option mean two
% different things depending on the data, which is the outcome R4 forbids.
if ~(cLim(1) < 0 && cLim(2) > 0)
    error('geo:basemap:OpacityNeedsZero', ...
        ['Opacity = "magnitude" makes the field transparent where it ' ...
         'is zero and opaque at the colour limit, so it needs limits ' ...
         'that span zero; these are [%g %g]. Give an alpha grid ' ...
         'instead, or set CLim across zero.'], cLim(1), cLim(2));
end
L = zeros(size(Z));
L(Z < 0) = -cLim(1);
L(Z >= 0) = cLim(2);
A = min(1, abs(Z) ./ L);
% A NaN cell belongs to neither side and divides by zero. It is cut out
% of `drawable` by the NaN mask regardless, so this only has to be finite.
A(~isfinite(A)) = 0;
end

function refuseColourOptions(options)
%REFUSECOLOUROPTIONS  R4: refuse, never degrade silently.
%   Only the options whose omission is DISTINGUISHABLE from a choice can
%   be refused, which is why the list is these three and not every colour
%   option: CLim defaults to NaN, Colormap to an empty, Mask to an empty,
%   so a caller who supplied one can be told they are asking an image to
%   have a colour scale. HILLSHADE and DIVERGENT default to real values,
%   so an omission cannot be told from a choice and refusing them would
%   reject the ordinary call; they are documented as not applicable
%   instead. That asymmetry is R5's idiom showing its cost, not an
%   oversight.
bad = string.empty(1, 0);
if ~all(isnan(options.CLim))
    bad(end + 1) = "CLim";
end
if ~isempty(options.Colormap)
    bad(end + 1) = "Colormap";
end
if ~isempty(options.Mask)
    bad(end + 1) = "Mask";
end
if ~isempty(bad)
    error("geo:basemap:ImageHasNoColourScale", ...
        "%s cannot apply to a geo.imageGrid: its colours ARE its data. " + ...
        "Setting a colour scale here would also take the axes scale " + ...
        "away from the field drawn on top of the image, which is the " + ...
        "backdrop stealing the colorbar.", strjoin(bad, ", "));
end
end

function CData = gatherBands(RGB, idx, n)
%GATHERBANDS  The three bands, permuted by one index map.
%   N is the STRIDE between bands - one band's element count - and it is
%   passed in rather than taken as NUMEL(IDX) because the two are not
%   always the same number. ROLLTOCENTRE drops a column when a grid holds
%   both rims of the world, and the index map comes back one column short
%   of the picture it indexes; NUMEL(IDX) would then step into the middle
%   of the green band. The two agree whenever nothing is dropped, which
%   is why reading it off IDX worked (PV-231).
CData = cat(3, reshape(RGB(idx), size(idx)), ...
               reshape(RGB(idx + n), size(idx)), ...
               reshape(RGB(idx + 2 * n), size(idx)));
end

function extras = withExplicitMask(extras, options, G)
%WITHEXPLICITMASK  An explicit mask joins the grids that ride the roll.
%   PV-240. A mask is a GRID, and RESOLVEMASK took the caller's as given
%   and checked it against the ROLLED Z - the same SIZE and different
%   CELLS - so on any grid the projection's centre has to permute, the
%   mask landed on the wrong cells. Measured: a band planted at
%   100.5..119.5E of a grid stored 0..360 and centred on 0 was drawn at
%   -79.5..-60.5, half a world away, with every pixel still a plausible
%   colour. ROLLTOCENTRE's own comment already said a duplicated rim
%   node "breaks the step, the midpoints and the mask".
%
%   THE SIZE CHECK LIVES HERE, whole rather than copied (PV-245),
%   because it has to run BEFORE the roll: behind it a wrong-sized mask
%   dies inside the permutation with MATLAB:badsubscript and the
%   documented identifier never fires - measured, not predicted.
%
%   A LOCAL FUNCTION AND NOT TWENTY LINES IN THE BODY: inline, this put
%   BASEMAP's main function at 412 lines against D-003's 400, and the
%   gate said so. The escape hatch is still unused in this project and
%   this is not the row to spend it on (R-076 split instead, for the
%   same reason).
if options.MaskMethod ~= "explicit" || isempty(options.Mask)
    return
end
if ~isequal(size(options.Mask), size(G.Z))
    error('geo:basemap:MaskSizeMismatch', ...
        ['Mask is %dx%d but Z is %dx%d. A mask that does not match ' ...
         'the grid cannot be applied to it.'], ...
        size(options.Mask, 1), size(options.Mask, 2), ...
        size(G.Z, 1), size(G.Z, 2));
end
extras.Mask = logical(options.Mask);
end

function [lon, lat, Z, topo, extras] = rollToCentre(G, lon0, extras)
%ROLLTOCENTRE  Re-order columns so longitude runs monotonically about lon0.
%   EXTRAS is a struct of grids the size of G.Z - PV-231's opacity and
%   underlay index map - every one of which takes the same permutation
%   and the same duplicate-column drop as Z. They go through here rather
%   than beside it so one implementation of the roll serves all of them;
%   a second copy is how a transparency gets left behind while the
%   picture moves.
%   A grid stored 0..360 and a projection centred on 0 disagree about
%   where the map begins. Wrapping the VALUES alone would leave a
%   non-monotone axis and a surface face stretched across the whole map;
%   the columns have to move with them. Sorting the wrapped longitudes
%   does both, and is a no-op for a regional grid that already lies in
%   one window - the permutation comes back as 1:n.
lonW = geo.wrapLongitude(G.Lon, lon0);
[lon, ord] = sort(lonW(:).');

% PV-165. THE ROLL CAN SPLIT A WINDOW THAT WAS CONTIGUOUS, and until now
% it did so in silence. A grid written 160 .. 200 is a 40-degree strip
% across the dateline; wrapped about lon0 = 0 its eastern half lands at
% -175 .. -160, sorting carries it to the far left, and the axis comes
% out spanning 355 degrees - the whole world, with a hole in it, in
% place of the strip that was asked for. R4's forbidden fourth outcome.
%
% THE TEST IS EXACT AND NEEDS NO THRESHOLD: compare the window's own
% span with the rolled one. A global grid is unchanged (360 either way)
% and a regional grid inside one window is unchanged (the permutation is
% 1:n), so only a genuinely split window can grow.
%
% IT WARNS RATHER THAN REFUSES because the world view is a legitimate
% thing to want, and it names the centre that would draw the strip -
% which the toolbox can already do, and nothing said so.
spanOwn = max(G.Lon) - min(G.Lon);
if max(lon) - min(lon) > spanOwn + 1e-9
    suggested = centreToSuggest(min(G.Lon), max(G.Lon));
    warning('geo:basemap:WindowSplit', ...
        ['The grid spans %g .. %g, a window of %g degrees, but the ' ...
         'projection is centred on %g, so the window is split at the ' ...
         'antimeridian and drawn as %g degrees of the world. Set ' ...
         'CenterLongitude = %g on the CRS to draw it as the strip it ' ...
         'is.'], min(G.Lon), max(G.Lon), spanOwn, lon0, ...
         max(lon) - min(lon), suggested);
end
lat = G.Lat;
Z = G.Z(:, ord);
topo = G.Topo;
if ~isempty(topo)
    topo = topo(:, ord);
end
names = string(fieldnames(extras)).';
for nm = names
    extras.(nm) = extras.(nm)(:, ord);
end

% THE RIM DUPLICATE. A grid written -180:20:180 holds both rims of the
% world, and the half-open wrap lands them on each other - so the rolled
% axis carries the same longitude twice, with two columns of data behind
% it. One copy is dropped here rather than in the drawing, because a
% duplicated node also breaks the step, the midpoints and the mask.
% LONEDGES puts the rim back where it belongs, at the far side of the
% map, by repeating the column rather than the node (PV-140).
dup = [false, diff(lon) == 0];
if any(dup)
    lon(dup) = [];
    Z(:, dup) = [];
    if ~isempty(topo)
        topo(:, dup) = [];
    end
    for nm = names
        extras.(nm)(:, dup) = [];
    end
end
end

function mask = resolveMask(options, Z, LON, LAT, extras)
%RESOLVEMASK  One logical mask from whichever of three ways was asked.
%   THE EXPLICIT MASK ARRIVES ROLLED, through EXTRAS, and its size was
%   checked against the grid the caller gave it for, before the roll
%   (PV-240). The other two are DERIVED here from the rolled Z and the
%   rolled LON/LAT, so they are rolled by construction and no permutation
%   can be forgotten for them.
mask = [];
switch options.MaskMethod
    case "explicit"
        if ~isfield(extras, 'Mask')
            return
        end
        mask = extras.Mask;
    case "threshold"
        if isnan(options.MaskThreshold)
            error('geo:basemap:MaskMethodMismatch', ...
                ['MaskMethod = "threshold" needs MaskThreshold, which ' ...
                 'was not given. Masking nothing silently would look ' ...
                 'exactly like a threshold that happened to catch no ' ...
                 'cells.']);
        end
        mask = Z < options.MaskThreshold;
    case "polygon"
        if isempty(options.MaskPolygon)
            error('geo:basemap:MaskMethodMismatch', ...
                'MaskMethod = "polygon" needs MaskPolygon, which was not given.');
        end
        in = inpolygon(LON, LAT, ...
            options.MaskPolygon(:, 1), options.MaskPolygon(:, 2));
        if options.MaskPolygonSide == "outside"
            mask = ~in;
        else
            mask = in;
        end
end

% v1's two warnings, ported: both cases draw something, and both are
% almost always a mistake upstream rather than an intention here.
if isempty(mask)
    return
end
if all(mask(:))
    warning('geo:basemap:MaskCoversEverything', ...
        ['The mask is true for all %d cells, so the map is one flat ' ...
         'colour. The data is still there; only its colour was ' ...
         'replaced.'], numel(mask));
elseif ~any(mask(:))
    warning('geo:basemap:MaskCoversNothing', ...
        ['The mask is false for all %d cells, so it had no effect. ' ...
         'A threshold on the wrong side is the usual cause.'], numel(mask));
end
end

function cmap = resolveColormap(options)
%RESOLVECOLORMAP  Explicit array beats name; discretise last.
if isempty(options.Colormap)
    cmap = geo.colormaps("get", options.ColormapName, 256);
else
    cmap = options.Colormap;
end
if ~isnan(options.DiscreteLevels)
    cmap = geo.colormaps("discretize", cmap, options.DiscreteLevels);
end
end

function shade = resolveShade(options, lon, lat, Z, topo)
%RESOLVESHADE  Hillshade the topography; the field itself only on request.
%   PV-272 / D-081. Topo wins when present because terrain is what a
%   reader expects relief to describe. Shading Z by its own slope is what
%   v1 did and what "single" and "multi" still do without Topo; as the
%   default it changed the colour a value gets (see DESCRIPTION).
if options.Hillshade == "off" || (options.Hillshade == "auto" && isempty(topo))
    shade = [];
    return
end
source = topo;
if isempty(source)
    source = Z;
end
shade = geo.hillshade(lon, lat, source, ...
    Azimuth = options.Azimuth, Elevation = options.Elevation, ...
    Ambient = options.Ambient, ZFactor = options.ZFactor, ...
    Normalize = options.Normalize, ...
    NormalizeAmplitude = options.NormalizeAmplitude, ...
    NormalizeOffset = options.NormalizeOffset, ...
    NormalizeSigma = options.NormalizeSigma, ...
    Multi = options.Hillshade == "multi");
end

function [figH, axH, created] = resolveAxes(parent, nanColor)
%RESOLVEAXES  The axes to draw into, its background, and who made it.
%   CREATED is returned rather than re-derived by each caller. Whether
%   this toolbox owns the figure is one fact, and the only place that
%   can state it without guessing is the branch that took the decision
%   (CODING_GUIDE R1). GEO.MAP reads it from H.CreatedFigure; it does
%   NOT test isempty(Parent) a second time.
created = isempty(parent);
if created
    figH = figure('Color', 'w');
    axH = axes('Parent', figH);
else
    axH = parent;
    figH = ancestor(axH, 'figure');
end
set(axH, 'Color', nanColor);
end

function styleAxes(axH, X, Y)
%STYLEAXES  The AXES draws no tick marks and no box.
%   The map's own ticks, where it has them, are GEO.FRAME's (PV-178):
%   a fancy frame's alternation is the tick and a plain frame draws
%   them along the boundary's outward normals. MATLAB's axes ticks would
%   sit at the axes rectangle, which is not the map's edge, and label
%   projected units nobody reads.
%   Limits are SET from the projected data, never unioned with whatever
%   is already there - see LIMITATIONS for the ratchet that caused.
set(axH, 'XTick', [], 'YTick', [], 'XColor', 'none', 'YColor', 'none');
box(axH, 'off');
axis(axH, 'equal');
view(axH, 2);
finite = isfinite(X) & isfinite(Y);
xr = [min(X(finite)), max(X(finite))];
yr = [min(Y(finite)), max(Y(finite))];
if diff(xr) <= 0, xr = xr(1) + [-0.5 0.5]; end
if diff(yr) <= 0, yr = yr(1) + [-0.5 0.5]; end
xlim(axH, xr);
ylim(axH, yr);
end

% ----------------------------------------------------------------------
function c = centreToSuggest(lo, hi)
%CENTRETOSUGGEST  The window's own centre, in the form a caller types.
%   GEO.WRAPLONGITUDE's window is HALF-OPEN, so wrapping the centre of
%   160 .. 200 returns -180 where every reader expects 180. The two are
%   the same meridian and either works, but a diagnostic that names the
%   one nobody would write is a worse diagnostic (R3: the message is a
%   claim about the world too). This closes at +180 instead.
c = mean([lo, hi]);
if c > 180
    c = c - 360;
elseif c <= -180
    c = c + 360;
end
end

% ======================================================================
function H = drawAndRegister(axH, X, Y, faces, cols, meta)
%DRAWANDREGISTER  Put the layers on the axes and record what was drawn.
%   Moved out of BASEMAP whole for D-003's length rule (PV-231). FACES
%   holds the per-face arrays, COLS the colour scale the field was drawn
%   against, and META what the registry entry has to carry. It runs
%   inside BASEMAP's try, so a failure here still discards the figure.
    prior = geo.internal.layout("data", axH, "basemap");
    if ~isempty(prior) && isgraphics(prior.Surface)
        delete(prior.Surface);              % replace, never accumulate
    end
    % PV-231. THE UNDERLAY IS PART OF THE BASEMAP, so it is replaced with it.
    % Deleting only the field's surface would leave the previous backdrop
    % under the new one, and basemap is idempotent per axes (R-070, C1) - the
    % second call must leave one basemap behind, not one and a half.
    if ~isempty(prior) && isfield(prior, 'Underlay') && ...
            ~isempty(prior.Underlay) && isgraphics(prior.Underlay)
        delete(prior.Underlay);
    end


    % PV-231. THE BACKDROP IS DRAWN AT z = -0.5, which is the z-stack R-070's
    % C4 measured the whole look through. The field stays at z = 0, so nothing
    % that already works moves; what covers what is decided by ZDATA, not by
    % the order these two statements run in.
    underH = matlab.graphics.GraphicsPlaceholder.empty;
    if ~isempty(faces.UC)
        underH = surface('Parent', axH, 'XData', X, 'YData', Y, ...
            'ZData', -0.5 * ones(size(X)), 'CData', faces.UC, ...
            'FaceColor', 'flat', 'EdgeColor', 'none', 'FaceLighting', 'none', ...
            'FaceAlpha', 'flat', 'AlphaDataMapping', 'none', ...
            'AlphaData', faces.UA);
    end

    s = surface('Parent', axH, 'XData', X, 'YData', Y, ...
        'ZData', zeros(size(X)), 'CData', faces.CData, ...
        'FaceColor', 'flat', 'EdgeColor', 'none', 'FaceLighting', 'none', ...
        'FaceAlpha', 'flat', 'AlphaDataMapping', 'none', ...
        'AlphaData', faces.Drawable);

    if ~cols.IsImage
        colormap(axH, cols.Colormap);
        clim(axH, cols.CLim);                    % clim(), never caxis (F11)
    end
    styleAxes(axH, X, Y);
    dataLimits = struct('XLim', xlim(axH), 'YLim', ylim(axH));

    H = struct('Surface', s, 'CLim', cols.CLim, 'Colormap', cols.Colormap, ...
        'Shade', cols.Shade, 'DataLimits', dataLimits, ...
        'Crs', meta.Crs, 'LonLimit', meta.LonLimit, ...
        'LatLimit', meta.LatLimit, 'Registration', meta.Registration, ...
        'CreatedFigure', meta.CreatedFigure, 'IsImage', cols.IsImage, ...
        'HasUnder', false, 'HasOver', false);
    if ~cols.IsImage
        H.HasUnder = any(meta.Z(:) < cols.CLim(1));
        H.HasOver = any(meta.Z(:) > cols.CLim(2));
    end
    % PV-231. THE HANDLE, not a flag saying there is one. A consumer or a
    % point that wants to know what the backdrop is can read its CDATA,
    % ZDATA and ALPHADATA off the thing that was drawn; a stored copy of the
    % grid would be a second authority for one fact. Assigned after the
    % struct is built, because STRUCT() given an empty value in a field is a
    % trap worth not setting. Named UNDERLAY and not HASUNDER - that name is
    % already taken here, and it means values below the colour limit.
    H.Underlay = underH;

    geo.internal.layout("register", axH, "basemap", @(~) []);
    geo.internal.layout("setData", axH, "basemap", H);
end

% ======================================================================
function [X, Y, LON, LAT, lonE, latE, colIdx] = cellMesh(lon, lat, G, crs)
%CELLMESH  The projected cell-edge mesh, and the refusal when none lands.
%   Moved out of BASEMAP whole for D-003's length rule (PV-231); the
%   statements and their order are unchanged.

% EVERY VALUE OWNS A CELL, so the surface is drawn on cell EDGES rather
% than on the nodes. Measured: with FaceColor flat MATLAB paints the face
% between vertices (i,j) and (i+1,j+1) entirely from CData(i,j) - 100% of
% one face on a 2x2 mesh, the other three elements contributing no
% pixels. Drawn on nodes, the last row and column are therefore never
% painted and every cell sits half a step from where its value belongs.
% On a global grid the missing column is the seam, which is the
% antimeridian wedge (PV-140).
[lonE, colIdx] = lonEdges(lon, G.Registration, G.IsGlobalLon, ...
    crs.CenterLongitude);
latE = edgesOf(lat(:).', G.Registration);

% Clamp the RIM vertices to what the projection can show. A cell grid at
% -87.5:5:87.5 covers the poles, and its edges therefore land on them -
% where Mercator's y is infinite. Unclamped, that made the axes limits
% non-finite, the map diagonal meaningless, and the graticule's
% densification criterion read 0.708 against a bound of 0.005 on a run
% that had nothing to do with graticules (PV-140). The REGION is what
% the grid covers; the vertices are that region clipped to what can be
% drawn, which is the same rule GEO.INTERNAL.ELEMENTEXTENT already
% applies to every element's extent.
latE = min(max(latE, crs.Domain.LatLimit(1)), crs.Domain.LatLimit(2));
[LONE, LATE] = meshgrid(lonE, latE);

% Window = "closed" for the VERTICES only. A global grid's eastern rim is
% +180 and its western rim -180; the half-open wrap folds the first onto
% the second and collapses the map's right edge onto its left. The DATA
% keeps the half-open default, which is F2's fix.
[X, Y] = geo.project(LONE, LATE, crs, Window = "closed");
[LON, LAT] = meshgrid(lon, lat);
if ~any(isfinite(X(:)) & isfinite(Y(:)))
    error('geo:basemap:NothingToDraw', ...
        ['Every cell of this grid projects outside %s''s domain, so ' ...
         'there is nothing to draw. The grid covers longitude %g to %g ' ...
         'and latitude %g to %g; the projection is centred on %g, %g.'], ...
        crs.Name, min(lon), max(lon), min(lat), max(lat), ...
        crs.CenterLongitude, crs.CenterLatitude);
end
end

% ======================================================================
function [CData, cLim, cmap, shade] = faceColours(options, image, Z, ...
        LON, LAT, lon, lat, topo, extras)
%FACECOLOURS  What each face is painted, and the scale it was painted on.
%   Moved out of BASEMAP whole for D-003's length rule (PV-231). A field
%   resolves a colour scale; an image has none and says so in the values
%   it returns, which is what PV-236 later refused a colour bar over.
if isempty(image)
    mask = resolveMask(options, Z, LON, LAT, extras);
    cLim = geo.internal.resolveCLim(options, Z);   % PV-245: one rule, two renderers
    cmap = resolveColormap(options);
    shade = resolveShade(options, lon, lat, Z, topo);
    CData = geo.colormaps("truecolor", Z, cmap, ...
        CLim = cLim, Mask = mask, MaskColor = options.MaskColor, ...
        NaNColor = options.NaNColor, Shade = shade);
else
    % AN IMAGE HAS NO COLOUR SCALE, so none is computed and none is put
    % on the axes. Z here is the index map RESOLVEKIND substituted for
    % the data, already permuted by ROLLTOCENTRE, so gathering through it
    % applies the identical column roll to all three bands - the seam
    % moves the picture exactly as it moves a field, without a second
    % implementation of the roll.
    cLim = [NaN NaN];
    cmap = double.empty(0, 3);
    shade = [];
    CData = gatherBands(image.RGB, Z, size(image.RGB, 1) * size(image.RGB, 2));
end
end

function crs = leadingArguments_basemap(crs)
% The optional positional arguments, as the arguments block declared them.
arguments
    crs = "equirectangular"
end
end

function data = dataArguments_basemap(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Mask = []
    data.Underlay = []
    data.Opacity = []
    data.Parent = []
end
end
