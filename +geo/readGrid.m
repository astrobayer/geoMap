function G = readGrid(source, varargin)
%GEO.READGRID  Read a raster, or a window of one, into a validated GEO.GRID.
%
%   SYNTAX
%     G = GEO.READGRID(SOURCE)
%     G = GEO.READGRID(SOURCE, Name, Value)
%
%   DESCRIPTION
%     Extracts the topography-reading locals v1 buried inside its
%     3413-line plotting function and gives them a name, a contract and
%     tests. NetCDF, MATLAB .mat, and raw arrays are supported.
%
%     VARIABLE AUTO-DETECTION NAMES WHAT IT TRIED. A NetCDF file whose
%     data variable is not one of the usual names fails with a message
%     LISTING the candidates it looked for and the variables the file
%     actually holds. v1's equivalent failed with "variable not found",
%     which tells a user nothing they can act on.
%
%     REGION AND STRIDE READ LESS, THEY DO NOT TRIM AFTERWARDS - and on
%     NetCDF that is the whole point. A global one-arc-minute relief
%     model is 21600x10800; MATLAB's NCREAD returns double, so the whole
%     field is 1.74 GB in memory and the half-arc-minute version is
%     6.95 GB. A regional map needs a few thousand cells of it. REGION is
%     turned into NCREAD start/count bounds, so the bytes for the rest
%     are never read, decompressed or allocated.
%
%     STRIDE IS SUBSAMPLING, NOT AVERAGING, and for topography that
%     matters: taking every Nth cell of a relief model keeps whichever
%     peaks and trenches happen to land on the sampled indices and
%     discards their neighbours, so a hillshade computed from a strided
%     grid is noisier than one computed from an averaged grid of the same
%     size. Use it for an overview, not for a measurement. GEO.REGRID is
%     the function that averages.
%
%     STRIDE IS ALSO SLOW ON A COMPRESSED FILE, and this was measured
%     rather than assumed. ETOPO 2022 stores z in deflated 2700x1350
%     chunks; a strided read still decompresses every chunk it touches,
%     so it moves 0.242 Mcell/s against 44.5 Mcell/s for a contiguous
%     window on the same file - 184 times slower per cell delivered. A
%     decimated global overview is therefore something to compute once
%     and put in GEO.CACHE, not something to re-read.
%
%     A REGION MAY CROSS THE ANTIMERIDIAN, expressed the way GEO.REGION
%     requires it: [170 190 -10 10], not [170 -170 -10 10]. The two
%     index blocks either side of the seam are read separately and joined,
%     and the returned longitude axis continues past 180 rather than
%     wrapping, because GEO.GRID requires a strictly monotone axis and a
%     seam in the middle of one is not something a downstream consumer
%     should have to rediscover.
%
%     ORIENTATION IS READ, NOT GUESSED, when the file says. A NetCDF
%     variable declares its dimensions by name, so whether z is stored
%     (lon,lat) or (lat,lon) is a fact in the file - ETOPO 2022 stores it
%     (lon,lat) - and it is used both to orient the result and to put
%     start/count in the right order. Only when that metadata is absent,
%     and for .mat, does the size-comparison fallback run; that fallback
%     cannot resolve a square grid and says so rather than guessing.
%
%     IMAGES REGISTER FROM THE FILE, NEVER FROM AN ARGUMENT (D-031). A
%     GeoTIFF answers through its own tags - ModelPixelScale plus
%     ModelTiepoint, with GeoKeyDirectory read for the two keys that
%     change the meaning: GTModelType (a projected model is refused,
%     because geoMap consumes geographic axes and reprojection is
%     processing, D-025) and GTRasterType (PixelIsArea puts the tiepoint
%     on the pixel CORNER, so centres are half a step inside;
%     PixelIsPoint puts it on the centre and the axes are postings). A
%     .png/.jpg, or a .tif without tags, answers through the world file
%     beside it (.pgw/.pngw, .jgw/.jpgw, .tfw/.tifw, or .wld) - six
%     numbers whose x/y reference PIXEL CENTRES, mapping to
%     Registration = "cell" verbatim; rotation terms are refused. When a
%     GeoTIFF carries scale and tiepoint but no GeoKeyDirectory, the
%     axes are TAKEN AS geographic and the documented warning
%     geo:readGrid:AssumedGeographic says so once, because an omission
%     must stay distinguishable from a choice.
%
%     THE .tif AND THE .nc OF ONE PRODUCT NEED NOT AGREE ON ROW ORDER,
%     and this reader does not make them: ETOPO's NetCDF ascends because
%     NCO flipped it, while the GeoTransform inside the same product's
%     .tif still describes a north-up raster with a negative step. The
%     file's order is preserved through selection on every branch, and
%     the consumer canonicalises: GEO.GRID for data, GEO.IMAGEGRID -
%     which records `Flipped` - for pictures.
%
%   INPUTS
%     source  A filename (.nc, .nc4, .cdf, .mat, .tif, .tiff, .png,
%             .jpg, .jpeg) by its absolute path or as a bare name that
%             WHICH finds on the MATLAB path (4.1.0), or a GEO.GRID. A grid is
%             returned unchanged, unless Region or Stride is given, in
%             which case the selection is applied to it in memory - the
%             same two arguments mean the same thing whether the source
%             is still on disk or already read. Topo is carried through
%             the same indices as Z. "builtin" is the shipped topography,
%             and its Topo is its Z, so GEO.BASEMAP shades it.
%
%   OPTIONS
%     Variable  (1,1) string  [""]  NetCDF variable name; auto-detected
%                                   when empty.
%     Region    []                  A GEO.REGION, or anything GEO.REGION
%                                   accepts, e.g. [lonMin lonMax latMin
%                                   latMax]. Only the covered cells are
%                                   read. The result is guaranteed to
%                                   COVER the region and may exceed it by
%                                   up to one cell on each edge; cells are
%                                   never split or interpolated. A region
%                                   narrower than one cell returns the
%                                   cells around it, not nothing.
%     Stride    (1,2) double  [1 1] [lonStride latStride], or one scalar
%                                   for both. Positive integers. Applied
%                                   inside the region when both are given.
%     Lon       (1,:) double  []    Override the file's longitude axis.
%                                   Rejected together with Region.
%     Lat       (:,1) double  []    Override the file's latitude axis.
%                                   Rejected together with Region.
%     Units     (1,1) string  [""]  Recorded in the grid.
%
%   OUTPUTS
%     G  (1,1) struct  A GEO.GRID carrying Source and Units - or a
%                      GEO.IMAGEGRID when the file is a colour image that
%                      converts without loss (D-032). `Identity` says
%                      which, and the choice follows the file's CONTENT,
%                      never its extension: a grayscale .tif is data and
%                      returns a GEO.GRID; an 8-bit RGB .tif is a picture
%                      and returns a GEO.IMAGEGRID.
%
%   ACCURACY
%     No arithmetic beyond reading: values arrive as stored, and the only
%     transformations are orientation, which GEO.GRID canonicalises, and
%     the longitude offset applied to the far side of an antimeridian
%     window, which is an exact multiple of 360 and therefore exact in
%     binary floating point below 2^43 degrees. Any scale_factor and
%     add_offset attributes are applied by MATLAB's own NCREAD, not
%     re-implemented here. A subset is bit-identical to the same cells of
%     a full read; that is a metamorphic test, not a hope.
%
%   ERRORS
%     Source:
%       geo:readGrid:PathNotAbsolute   - SOURCE (a file name) is neither
%                                        absolute nor a bare name found
%                                        on the MATLAB path. A name with
%                                        a folder part is refused, not
%                                        resolved against the current
%                                        folder (docs/DATA_POOL.md 1)
%       geo:readGrid:FileNotFound      - no such file
%       geo:readGrid:NotReadable       - the file is there and NCINFO
%                                        refused it. The underlying
%                                        error is attached as a CAUSE,
%                                        so a corrupt file, an
%                                        unsupported filter and a
%                                        permissions failure stay
%                                        distinguishable (A-4)
%       geo:readGrid:UnknownFormat     - extension not recognised
%       geo:readGrid:VariableNotFound  - no candidate matched; the message
%                                        lists what was tried and what the
%                                        file holds
%       geo:readGrid:NoAxes            - the file has data but no
%                                        recognisable coordinate vectors
%     Selection:
%       geo:readGrid:RegionOutsideFile - the region selects no cell; the
%                                        message gives both coverages
%       geo:readGrid:AxisOverrideWithRegion - Lon or Lat was given
%                                        together with Region, which
%                                        would renumber the axis of a
%                                        window and mean nothing
%     Image registration (D-031):
%       geo:readGrid:NoRegistration    - an image with neither GeoTIFF
%                                        tags nor a world file beside it;
%                                        the message lists the names that
%                                        were tried
%       geo:readGrid:RotatedRegistration - the world file carries
%                                        rotation/shear terms; a geoMap
%                                        axes pair is axis-aligned, and
%                                        resampling is processing (D-025)
%       geo:readGrid:ProjectedCRS      - the GeoTIFF declares a projected
%                                        model (GTModelType = 1); geoMap
%                                        consumes geographic axes only
%     Image content (D-032):
%       geo:readGrid:LossyImage        - colour deeper than 8 bits per
%                                        sample, or a sample layout that
%                                        uint8 RGB(A) would truncate; the
%                                        message names depth and layout
%       geo:readGrid:OptionNotForImage - Variable with any image, or
%                                        Units with a colour image; both
%                                        describe data a picture does not
%                                        carry
%     A bad Region specification is rejected by GEO.REGION, which raises
%     its own identifiers rather than duplicated ones here. That includes
%     the antimeridian box written the wrong way round.
%
%   EXAMPLE
%     G = geo.readGrid("E:\work\ewh_trend.nc", Units = "cm/yr");
%
%     % Europe out of a global relief model, without reading the globe
%     f = fullfile("E:\DATAPOOL", "ETOPO", "2022", ...
%                  "ETOPO_2022_v1_60s_N90W180_surface.nc");
%     E = geo.readGrid(f, Region = [-25 45 30 72], Units = "m");
%
%     % A global overview, subsampled 20:1
%     O = geo.readGrid(f, Stride = 20);
%
%   LIMITATIONS
%     Rectilinear grids only, matching GEO.GRID. A NetCDF holding a
%     curvilinear mesh has two-dimensional coordinate arrays and is
%     rejected by GEO.GRID's axis validation rather than flattened.
%
%     ON .mat, REGION AND STRIDE SAVE MEMORY BUT NOT READING. A .mat is
%     loaded whole by LOAD, so the subset is taken afterwards. The saving
%     is in what is kept, not in what is read, and this is said here
%     rather than left for a user to discover on a file too big to load.
%     The same applies to a NetCDF variable whose dimensions are unnamed.
%
%   See also GEO.GRID, GEO.REGION, GEO.READCOASTLINE, GEO.REGRID.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)
%   geoMap v2.0 | 11-Dec-2026 | Claude Fable 5.2 (Anthropic): absolute
%   paths only (4.0.0, D-078)
%   geoMap v2.0 | 11-Dec-2026 | Claude Opus 5.5 (Anthropic): a bare file
%   name on the MATLAB path is read (4.1.0)

arguments
    source
end
arguments (Repeating)
    varargin
end
[options, dataPairs] = geo.internal.optionsEntry("readGrid", "Region", varargin);
data = dataArguments_readGrid(dataPairs{:});
for dataName = string(fieldnames(data))'
    options.(dataName) = data.(dataName);
end
[lonLim, latLim] = resolveRegion(options.Region);
hasRegion = ~any(isnan([lonLim latLim]));

if isstruct(source)
    G = geo.grid(source);               % idempotent, via geo.grid's own check
    if hasRegion || any(options.Stride > 1)
        % A grid already in memory still answers "give me this window".
        % Ignoring the selection here because there is nothing left to
        % READ would make the same two arguments mean something on a
        % filename and nothing on the grid that filename produced, which
        % is the kind of quiet inconsistency §2.7 exists to prevent.
        G = selectFromGrid(G, lonLim, latLim, options.Stride);
    end
    return
end

if hasRegion && (~isempty(options.Lon) || ~isempty(options.Lat))
    error('geo:readGrid:AxisOverrideWithRegion', ...
        ['Lon or Lat was given together with Region. An override ' ...
         'replaces the whole axis, so applied to a window it would ' ...
         'renumber the cells that survived and silently move them. ' ...
         'Use one or the other.']);
end

source = string(source);
isBuiltin = source == "builtin";
if isBuiltin
    % THE SHIPPED TOPOGRAPHY, NAMED THE WAY GEO.READCOASTLINE ALREADY
    % NAMES ITS OWN. Added when geo.trackmap and geo.pointmap needed a
    % background: without it each front would carry the data path as a
    % literal, which is one filename in three places and a rename away
    % from two of them being wrong. A front should ask for "the builtin
    % topography", not know where it lives.
    source = geo.internal.dataFile("etopo_10min_surface.mat");
else
    % A FILE IS NAMED BY ITS ABSOLUTE PATH, OR BY A BARE NAME ON THE MATLAB
    % PATH (docs/DATA_POOL.md section 1, D-078 as amended in 4.1.0): a
    % name with a folder part is never resolved against the current folder.
    [source, isOk] = geo.internal.resolveFilePath(source);
    if ~isOk
        error('geo:readGrid:PathNotAbsolute', ...
            ['"%s" is neither an absolute path nor a file name found on ' ...
             'the MATLAB path. Give the absolute path, e.g. ' ...
             'fullfile(pwd, "%s"); a name with a folder part is not ' ...
             'resolved against the current folder.'], source, source);
    end
end
[~, ~, ext] = fileparts(source);
sel = struct('LonLim', lonLim, 'LatLim', latLim, 'Stride', options.Stride);
switch lower(ext)
    case {".nc", ".nc4", ".cdf"}
        [lon, lat, Z] = readNetcdf(source, options.Variable, sel);
    case ".mat"
        [lon, lat, Z] = readMat(source, sel);
    case {".tif", ".tiff", ".png", ".jpg", ".jpeg"}
        [lon, lat, Z, imageKind, RGB, alphaBand, reg] = ...
            readImage(source, ext, sel, options);
    otherwise
        error('geo:readGrid:UnknownFormat', ...
            ['Cannot tell what format "%s" is. Recognised: .nc, .nc4, ' ...
             '.cdf, .mat, .tif, .tiff, .png, .jpg, .jpeg.'], source);
end

if exist('imageKind', 'var') && imageKind == "image"
    % THE COLOUR PATH ENDS HERE, NOT IN GEO.GRID (D-032). An image's
    % colours ARE the data, so it becomes the kind that refuses a colour
    % scale (D-024). Row order is NOT normalised on the way: the file's
    % order is preserved through selection exactly as the data branch
    % preserves it, and GEO.IMAGEGRID - the one authority for flipping -
    % measures the direction and records Flipped itself.
    if ~isempty(options.Lon), lon = options.Lon; end
    if ~isempty(options.Lat), lat = options.Lat; end
    G = geo.imageGrid(lon(:).', lat(:).', RGB, Registration = reg, ...
        Source = source, Alpha = alphaBand);
    return
end

if ~isempty(options.Lon), lon = options.Lon; end
if ~isempty(options.Lat), lat = options.Lat; end
if isempty(lon) || isempty(lat)
    error('geo:readGrid:NoAxes', ...
        ['"%s" has data but no recognisable coordinate vectors. Pass ' ...
         'Lon and Lat explicitly.'], source);
end

try
    G = geo.grid(lon, lat, Z, Source = source, Units = options.Units);
catch ME
    % A region smaller than two cells selects correctly and then fails
    % GEO.GRID's two-point axis contract. Both behaviours are right; the
    % message that reaches the caller is not, because it talks about an
    % axis the caller never supplied. Add the missing half and keep the
    % identifier, which is GEO.GRID's and is documented there.
    if ME.identifier == "geo:grid:AxisNotAngular"
        % NAME THE VARIABLES. geo.grid states the rule; only the reader
        % knows which NetCDF variables it matched, and that is the fact
        % that turns "these are not degrees" into "you matched x and y,
        % and they are eastings and northings" (A-3).
        error('geo:grid:AxisNotAngular', '%s', ME.message + " " + ...
            sprintf(['Read from "%s" using the variables matched as ' ...
                     'longitude and latitude; if that file is on a ' ...
                     'projected grid, pass Lon and Lat explicitly or ' ...
                     'reproject it first.'], source));
    end
    if ME.identifier == "geo:grid:TooFewPoints" && ...
            (hasRegion || any(options.Stride > 1))
        why = ME.message + " " + sprintf( ...
            ['The selection kept %d longitude by %d latitude cell(s) ' ...
             'of "%s", at Stride [%d %d]. A coarser stride than the ' ...
             'grid has cells is the usual cause.'], ...
            numel(lon), numel(lat), source, ...
            options.Stride(1), options.Stride(2));
        error('geo:grid:TooFewPoints', '%s', why);
    end
    rethrow(ME);
end
if isBuiltin
    % IT IS TOPOGRAPHY, SO IT SAYS SO: Topo is what GEO.BASEMAP shades by
    % default (PV-272). A file read by name does not get it, because
    % nothing here can tell an elevation from an anomaly.
    G.Topo = G.Z;
end
end

% ======================================================================
function [lonLim, latLim] = resolveRegion(spec)
%RESOLVEREGION  Region option to a pair of limits, NaN NaN when absent.
%   Delegated to GEO.REGION rather than re-validated, so a malformed box
%   is rejected once, in the function whose job that is, with the message
%   that already explains the antimeridian convention.
lonLim = [NaN NaN];
latLim = [NaN NaN];
if isempty(spec), return, end
R = geo.region(spec);
if R.IsEmpty, return, end
lonLim = R.LonLim;
latLim = R.LatLim;
end

function G = selectFromGrid(G, lonLim, latLim, stride)
%SELECTFROMGRID  Apply Region and Stride to a grid already in memory.
%   Topo travels with Z through the same indices, because a hillshade
%   computed from a window of one and the whole of the other would be
%   wrong everywhere and look right in the middle.
label = G.Source;
if label == "", label = "the grid given"; end
[lonIdx, lon] = selectLon(G.Lon(:), lonLim, stride(1), label);
[latIdx, lat] = selectLat(G.Lat, latLim, stride(2), label);
topo = G.Topo;
if ~isempty(topo)
    topo = topo(latIdx, lonIdx);
end
G = geo.grid(lon, lat, G.Z(latIdx, lonIdx), ...
    Topo = topo, Source = G.Source, Units = G.Units);
end

function [lon, lat, Z] = readNetcdf(name, wanted, sel)
%READNETCDF  Read a variable, or a window of it, with its axes.
try
    info = ncinfo(char(name));
catch ME
    % NAMED, NOT SWALLOWED. Audit finding A-4: a bare catch here sent a
    % corrupt file, an unsupported HDF5 filter, a permissions failure
    % and a genuinely absent file to the caller as the same
    % FileNotFound, with the real cause discarded. The rule it broke is
    % this toolbox's own, written eight lines into
    % GEO.INTERNAL.LAYOUT: v1's bare catch made a broken element look
    % like an absent one. The sibling catch forty lines below already
    % does this correctly, which is why this one reads as an oversight
    % rather than a decision.
    %
    % The identifier still distinguishes the case a caller can act on -
    % the file is not there - from every other way an open can fail,
    % because "create it" and "it is corrupt" are different repairs.
    if isfile(name)
        err = MException('geo:readGrid:NotReadable', ...
            ['"%s" exists but could not be opened as NetCDF. The ' ...
             'underlying error is attached as the cause.'], name);
    else
        err = MException('geo:readGrid:FileNotFound', ...
            'Could not open "%s" as NetCDF: no such file.', name);
    end
    err = addCause(err, ME);
    throw(err);
end
have = string({info.Variables.Name});

[lonName, lonFull] = pickAxis(name, have, ...
    ["lon" "longitude" "x" "Longitude" "LON"]);
[latName, latFull] = pickAxis(name, have, ...
    ["lat" "latitude" "y" "Latitude" "LAT"]);
if isempty(lonFull) || isempty(latFull)
    lon = lonFull;  lat = latFull;  Z = [];
    return                              % caller raises NoAxes
end

hit = pickVariable(name, info, have, wanted);
v = info.Variables(have == hit);
dims = string.empty(1, 0);
if ~isempty(v.Dimensions)
    dims = string({v.Dimensions.Name});
end
lonDim = find(dims == lonName, 1);
latDim = find(dims == latName, 1);

[lonIdx, lon] = selectLon(lonFull(:), sel.LonLim, sel.Stride(1), name);
[latIdx, lat] = selectLat(latFull(:), sel.LatLim, sel.Stride(2), name);

runs = arithmeticRuns(lonIdx, sel.Stride(1));
if isempty(lonDim) || isempty(latDim) || numel(dims) ~= 2 || size(runs, 1) > 2
    % Either the file does not name its dimensions, or the selected
    % indices do not form the one or two ascending runs that NCREAD's
    % start/count/stride can describe - which happens only for a
    % descending longitude axis, a case no real product uses but which
    % must still return the right answer. Read whole, orient by size,
    % subset in memory. Slower, correct, and documented under LIMITATIONS
    % rather than left as a silent difference.
    Zfull = double(ncread(char(name), char(hit)));
    Z = orientZ(Zfull, lonFull, latFull);
    Z = Z(latIdx, lonIdx);
    return
end

Z = readBlocks(name, hit, runs, latIdx, lonDim, latDim, sel.Stride);
end

function Z = readBlocks(name, hit, runs, latIdx, lonDim, latDim, stride)
%READBLOCKS  One NCREAD per contiguous longitude run, joined along lon.
%   A window that crosses the antimeridian is two runs; everything else
%   is one. Reading is per run because NCREAD start/count describes a
%   box, and the far side of the seam is a different box.
latStart = latIdx(1);
latCount = numel(latIdx);
parts = cell(size(runs, 1), 1);
for k = 1:size(runs, 1)
    start = zeros(1, 2);
    count = zeros(1, 2);
    step  = ones(1, 2);
    start(lonDim) = runs(k, 1);
    count(lonDim) = runs(k, 2);
    step(lonDim)  = stride(1);
    start(latDim) = latStart;
    count(latDim) = latCount;
    step(latDim)  = stride(2);
    parts{k} = double(ncread(char(name), char(hit), start, count, step));
end
Z = cat(lonDim, parts{:});
if lonDim == 1
    Z = Z.';                            % (lon,lat) stored, (lat,lon) wanted
end
end

function runs = arithmeticRuns(idx, step)
%ARITHMETICRUNS  Split an index vector into [start count] runs of one step.
%   IDX is already strided, so consecutive entries differ by STEP inside a
%   run and by something else across the seam.
brk = find(diff(idx) ~= step);
first = [1; brk(:) + 1];
last  = [brk(:); numel(idx)];
runs = [idx(first) last - first + 1];
end

function [idx, out] = selectLon(lon, lonLim, step, name)
%SELECTLON  Longitude indices for a window that may cross the antimeridian.
%   Every axis value is shifted into a 360-wide interval CENTRED on the
%   region, which turns "which side of the seam is this cell stored on"
%   into a non-question: after the shift the wanted cells are one
%   contiguous ascending run whichever way the file stores them. Sorting
%   gives that run; the sorted values are also what is returned, so the
%   far side of the seam comes back as 180.5 rather than -179.5 and the
%   axis GEO.GRID receives is strictly monotone.
n = numel(lon);
h = halfCell(lon);
if any(isnan(lonLim)) || diff(lonLim) >= 360 - 2 * h
    idx = (1:step:n).';
    out = lon(idx);
    return
end
origin = mean(lonLim) - 180;
[sorted, ord] = sort(origin + mod(lon - origin, 360));
[a, b] = coverRange(sorted, lonLim, h);
if isempty(a)
    error('geo:readGrid:RegionOutsideFile', ...
        ['The region covers longitude %g to %g, and "%s" covers %g to ' ...
         '%g. No cell overlaps both.'], ...
        lonLim(1), lonLim(2), name, min(lon), max(lon));
end
pick = (a:step:b).';
idx = ord(pick);
out = sorted(pick);
end

function [idx, out] = selectLat(lat, latLim, step, name)
%SELECTLAT  Latitude indices. No wrap: latitude does not come round again.
%   Direction is PRESERVED, not sorted away. A file stored north-up keeps
%   its descending axis, because GEO.GRID accepts one and flipping it
%   here would make Z(1,:) mean different things depending on whether a
%   Region happened to be passed.
n = numel(lat);
if any(isnan(latLim))
    idx = (1:step:n).';
    out = lat(idx);
    return
end
if lat(end) >= lat(1)
    [a, b] = coverRange(lat, latLim, halfCell(lat));
else
    [b, a] = coverRange(flipud(lat), latLim, halfCell(lat));
    if ~isempty(a)
        a = n + 1 - a;
        b = n + 1 - b;
    end
end
if isempty(a)
    error('geo:readGrid:RegionOutsideFile', ...
        ['The region covers latitude %g to %g, and "%s" covers %g to ' ...
         '%g. No cell overlaps both.'], ...
        latLim(1), latLim(2), name, min(lat), max(lat));
end
idx = (a:step:b).';
out = lat(idx);
end

function [a, b] = coverRange(sorted, lim, h)
%COVERRANGE  Index range covering LIM, grown one whole cell each side.
%
%   WHY THE GROWTH IS IN INDEX SPACE AND NOT A TOLERANCE. The obvious
%   rule - keep cell c when c+h >= lo and c-h <= hi - is right on paper
%   and unusable in binary. A region boundary that lands exactly on a
%   cell edge makes both sides of that comparison the same real number
%   computed two different ways, so whether the edge cell is kept is
%   decided by the last bit. It was: asking for latitude 30 to 72 of a
%   one-arc-minute grid returned an axis starting at 30.008, one cell
%   short, because 30 - 1/120 came out a half-ulp above the cell centre
%   it should have equalled. Widening by an invented epsilon would have
%   hidden that behind a magic number (F12).
%
%   Instead: take the cells whose CENTRES bracket the region - a
%   comparison whose ties do not matter, because a tie means the centre
%   is exactly on the boundary and that cell is wanted either way - then
%   step one cell outwards on each side. Coverage is then guaranteed by
%   construction rather than by arithmetic, at a cost of at most one
%   surplus cell per edge. A surplus cell is invisible on a map; a
%   missing one is a blank margin along the edge the caller asked to see.
a = [];
b = [];
if lim(2) < sorted(1) - h || lim(1) > sorted(end) + h
    return                              % genuinely disjoint
end
i = find(sorted >= lim(1), 1);
j = find(sorted <= lim(2), 1, 'last');
if isempty(i), i = numel(sorted); end   % region above every centre
if isempty(j), j = 1; end               % region below every centre
a = max(1, min(i, j) - 1);
b = min(numel(sorted), max(i, j) + 1);
end

function h = halfCell(axisVec)
%HALFCELL  Half the cell width. Used only to decide "disjoint or not".
if numel(axisVec) < 2
    h = 0;
    return
end
h = abs(median(diff(axisVec))) / 2;
end

function hit = pickVariable(name, info, have, wanted)
%PICKVARIABLE  The named variable, or the first plausible one.
if wanted ~= ""
    if ~any(have == wanted)
        error('geo:readGrid:VariableNotFound', ...
            'Variable "%s" is not in "%s". It holds: %s.', ...
            wanted, name, strjoin(have, ', '));
    end
    hit = wanted;
    return
end

% Auto-detect: the candidate list v1 used, then the first variable of
% rank 2 that is not an axis. The message names both, because a user
% whose variable is called something else needs to know what was tried.
cands = ["z" "Z" "elevation" "topo" "height" "data" "band1" "Band1" ...
         "ewh" "value" "grid"];
hit = "";
for c = cands
    if any(have == c), hit = c; break, end
end
if hit == ""
    for k = 1:numel(info.Variables)
        v = info.Variables(k);
        if numel(v.Size) == 2 && ~any(string(v.Name) == ...
                ["lon" "lat" "longitude" "latitude" "x" "y"])
            hit = string(v.Name);
            break
        end
    end
end
if hit == ""
    error('geo:readGrid:VariableNotFound', ...
        ['No data variable found in "%s". Tried the names [%s] and then ' ...
         'the first two-dimensional variable. The file holds: %s. Pass ' ...
         'Variable = to name it.'], name, strjoin(cands, ', '), ...
        strjoin(have, ', '));
end
end

function [hitName, v] = pickAxis(name, have, cands)
%PICKAXIS  First matching coordinate variable, with the name it matched.
hitName = "";
v = [];
for c = cands
    if any(have == c)
        hitName = c;
        v = double(ncread(char(name), char(c)));
        return
    end
end
end

function [lon, lat, Z] = readMat(name, sel)
%READMAT  Load a .mat and take the window afterwards.
%   A .mat has no partial-read path, so this cannot save reading the way
%   the NetCDF path does. It saves what is kept. Said plainly in the help
%   rather than left as a performance surprise.
s = load(char(name));
f = string(fieldnames(s));
lon = pickField(s, f, ["lon" "longitude" "x" "coastlon"]);
lat = pickField(s, f, ["lat" "latitude" "y" "coastlat"]);
Z = pickField(s, f, ["Z" "z" "topo" "elevation" "data"]);
if isempty(Z)
    error('geo:readGrid:VariableNotFound', ...
        '"%s" holds no recognisable data field. It has: %s.', ...
        name, strjoin(f.', ', '));
end
if isempty(lon) || isempty(lat)
    [lon, lat] = axesFromLimits(s, f, size(Z));
end
if isempty(lon) || isempty(lat)
    return                              % caller raises NoAxes
end

Z = orientZ(Z, lon, lat);
[lonIdx, lon] = selectLon(lon(:), sel.LonLim, sel.Stride(1), name);
[latIdx, lat] = selectLat(lat(:), sel.LatLim, sel.Stride(2), name);
Z = Z(latIdx, lonIdx);
end

function [lon, lat] = axesFromLimits(s, have, sz)
%AXESFROMLIMITS  Cell-centred axes from a limits pair, as topo.mat stores.
%   MATLAB's own topo.mat carries topolatlim, topolonlim and topolegend
%   instead of coordinate vectors. The centres are derived from the LIMITS
%   and the array size, not from the legend's corner convention, because
%   the limits and the size are two facts that cannot disagree with each
%   other, whereas reading a corner requires knowing which corner - which
%   is exactly the kind of assumption that puts a map upside down.
lon = [];
lat = [];
latLim = pickField(s, have, ["topolatlim" "latlim"]);
lonLim = pickField(s, have, ["topolonlim" "lonlim"]);
if isempty(latLim) || isempty(lonLim), return, end
lat = centres(latLim, sz(1));
lon = centres(lonLim, sz(2));
end

function c = centres(lim, n)
%CENTRES  N cell centres spanning LIM, as a column.
step = (lim(2) - lim(1)) / n;
c = lim(1) + (0.5:1:(n - 0.5)).' * step;
end

function v = pickField(s, have, cands)
v = [];
for c = cands
    if any(have == c)
        v = double(s.(c));
        return
    end
end
end

function Z = orientZ(Z, lon, lat)
%ORIENTZ  Transpose if the file stored it the other way round.
%   The fallback for sources that do not name their dimensions. Rejected
%   rather than guessed when both dimensions match, because there is then
%   no way to tell and a wrong guess draws the world sideways in silence -
%   see GEO.GRID's SizeMismatch message. The NetCDF path does not need
%   this: it reads the dimension names.
if size(Z, 1) == numel(lon) && size(Z, 2) == numel(lat) && ...
        numel(lon) ~= numel(lat)
    Z = Z.';
end
end

% ======================================================================
%  The image branch (G.1c, D-031/D-032)
% ======================================================================
function [lon, lat, Z, kind, RGB, alphaBand, reg] = readImage(name, ext, sel, options)
%READIMAGE  A registered raster to axes plus either data or colour.
%   The classification is MEASURED from IMFINFO before a pixel is
%   decoded (R3), so a refusal costs a header read and names what it
%   saw. IMREAD is the one pixel authority; the Tiff class is consulted
%   for TAGS only, so no file has two readers of the same fact.
if ~isfile(name)
    error('geo:readGrid:FileNotFound', 'No such file: "%s".', name);
end
if strlength(options.Variable) > 0
    error('geo:readGrid:OptionNotForImage', ...
        ['Variable was given, and "%s" is an image. An image has no ' ...
         'named variables to choose between; the option describes ' ...
         'NetCDF data.'], name);
end

R = imageRegistration(name, ext);
reg = R.reg;

info = imfinfo(char(name));
info = info(1);
W = info.Width;
H = info.Height;
lonFull = (R.x0c + (0:W-1) * R.dx).';
latFull = (R.y0c + (0:H-1) * R.dy).';

[iLon, lon] = selectLon(lonFull, sel.LonLim, sel.Stride(1), name);
[iLat, lat] = selectLat(latFull, sel.LatLim, sel.Stride(2), name);

[kind, RGB, Z, alphaBand] = classifyAndRead(name, info, iLat, iLon);
if kind == "image" && strlength(options.Units) > 0
    error('geo:readGrid:OptionNotForImage', ...
        ['Units was given, and "%s" is a colour image. Its colours ' ...
         'ARE the values; there is no quantity for a unit to ' ...
         'describe. For a data raster (single band) Units is ' ...
         'recorded as usual.'], name);
end
end

function [kind, RGB, Z, alphaBand] = classifyAndRead(name, info, iLat, iLon)
%CLASSIFYANDREAD  D-032 verbatim: GEO.IMAGEGRID if no information is lost.
%   8-bit RGB(A), and an indexed image (whose palette expands exactly),
%   are pictures. A single band of ANY depth is data - double holds it
%   without loss. Everything a uint8 picture would truncate is refused
%   with the depth and layout named, never quietly rounded.
RGB = [];
Z = [];
alphaBand = [];
colour = string(info.ColorType);
bits = perSampleBits(info);
% LAYOUT DECIDES, THE PHOTOMETRIC LABEL ONLY LABELS - measured, not
% assumed: a GDAL-written 3-sample uint16 GTiff reports ColorType
% 'grayscale' (Photometric = MinIsBlack), and classifying on that
% label sent a COLOUR file down the one-band path on CI run
% 32689625666, where the two-subscript index then read the pages
% silently instead of refusing. Samples per pixel is the fact; where
% a format's header does not state it, the ColorType maps to it and
% nothing further is read from the label.
if isfield(info, 'SamplesPerPixel') && ~isempty(info.SamplesPerPixel)
    samples = info.SamplesPerPixel;
elseif colour == "truecolor"
    samples = 3;
else
    samples = 1;
end
if colour ~= "indexed"
    if samples >= 3
        colour = "truecolor";
    else
        colour = "grayscale";
    end
end
switch colour
    case "indexed"
        [A, cmap] = imread(char(name));
        A = A(iLat, iLon);
        % An index plus its palette IS the colour, exactly: expansion
        % looks values up, computes nothing, loses nothing. The palette
        % arrives as double in 0..1 and GEO.IMAGEGRID's documented
        % conversion applies from there.
        idx = double(A) + double(~isfloat(A));   % uint8 0-based, double 1-based
        RGB = reshape(cmap(idx, :), [size(A, 1), size(A, 2), 3]);
        kind = "image";
    case "grayscale"
        A = imread(char(name));
        if ~ismatrix(A)
            error('geo:readGrid:LossyImage', ...
                ['"%s" decodes to %d planes although its header calls ' ...
                 'it single-band. Neither reading one plane nor ' ...
                 'averaging them is the file, so nothing is read.'], ...
                name, size(A, 3));
        end
        Z = double(A(iLat, iLon));
        kind = "data";
    case "truecolor"
        if bits > 8
            error('geo:readGrid:LossyImage', ...
                ['"%s" is %d-bit-per-sample colour. Converting it to ' ...
                 'the 8-bit RGB a GEO.IMAGEGRID holds would discard ' ...
                 'the low bits, and D-032 forbids a lossy read. If ' ...
                 'one band is the data, extract it externally and ' ...
                 'read it as a single-band raster, which loads ' ...
                 'losslessly as a GEO.GRID.'], name, bits);
        end
        [A, ~, tr] = imread(char(name));
        if size(A, 3) == 4                       % TIFF-style packed RGBA
            tr = A(:, :, 4);
            A = A(:, :, 1:3);
        elseif size(A, 3) ~= 3
            error('geo:readGrid:LossyImage', ...
                ['"%s" holds %d samples per pixel, which is neither ' ...
                 'RGB nor RGBA. Reading it as a picture would drop ' ...
                 'bands.'], name, size(A, 3));
        end
        RGB = A(iLat, iLon, :);
        if ~isempty(tr)
            alphaBand = double(tr(iLat, iLon)) / 255;
        end
        kind = "image";
    otherwise
        error('geo:readGrid:LossyImage', ...
            ['"%s" reports ColorType "%s", which does not map onto ' ...
             'RGB(A) or a single data band without a colour-space ' ...
             'conversion, and a conversion is a loss.'], name, colour);
end
end

function b = perSampleBits(info)
%PERSAMPLEBITS  Bits per sample, whichever field the format filled.
if isfield(info, 'BitsPerSample') && ~isempty(info.BitsPerSample)
    b = max(info.BitsPerSample);
elseif string(info.ColorType) == "truecolor"
    b = info.BitDepth / 3;
else
    b = info.BitDepth;
end
end

function R = imageRegistration(name, ext)
%IMAGEREGISTRATION  Where the raster sits, from the file (D-031).
%   A .tif asks its own tags first and the world file second; .png and
%   .jpg have no tags to ask. Neither answering is refused with every
%   name that was tried, so the caller fixes the right file.
R = [];
if ext == ".tif" || ext == ".tiff"
    R = tiffRegistration(name);
end
if isempty(R)
    R = worldFileRegistration(name, ext);
end
if isempty(R)
    error('geo:readGrid:NoRegistration', ...
        ['"%s" carries no registration: no ModelPixelScale/' ...
         'ModelTiepoint GeoTIFF tags, and no world file beside it ' ...
         '(tried %s). geoMap does not guess where a raster sits ' ...
         '(D-031).'], name, strjoin(worldFileNames(name, ext), ', '));
end
end

function R = tiffRegistration(name)
%TIFFREGISTRATION  ModelPixelScale + ModelTiepoint, or [] when absent.
%   The tiepoint maps raster (i,j) to model (X,Y). GTRasterType decides
%   what that means: PixelIsArea (1, and the default) anchors the pixel
%   CORNER, so the first centre is half a step inside; PixelIsPoint (2)
%   anchors the centre itself and the axes are postings.
t = Tiff(char(name), 'r');
closer = onCleanup(@() close(t));
scale = tryTag(t, 'ModelPixelScaleTag');
tie = tryTag(t, 'ModelTiepointTag');
if isempty(scale) || isempty(tie)
    R = [];
    return
end
% FROM THE BYTES, because both class routes are measured dead:
% getTag('GeoKeyDirectoryTag') on CI run 32689625666 and getTag(34735)
% on run 32690474348 each returned nothing for files whose bytes carry
% the tag - verified independently, GTModelType and GTRasterType both
% present - while ModelPixelScaleTag and ModelTiepointTag resolved by
% name in the very same calls. One tag, one thirty-line reader, and no
% third guess at a tag table nothing here can inspect.
dirv = geoKeyDirectoryBytes(char(name));
[modelType, rasterType] = geoKeys(dirv);
if modelType == 1
    error('geo:readGrid:ProjectedCRS', ...
        ['"%s" declares a projected coordinate model (GTModelType = ' ...
         '1), so its axes are eastings and northings, not degrees. ' ...
         'geoMap consumes geographic axes; reproject the raster ' ...
         'first - reprojection is processing (D-025) and does not ' ...
         'belong in a reader.'], name);
end
if isnan(modelType)
    % An omission must stay distinguishable from a choice (R5): the
    % file said nothing about its model, and this read proceeds only
    % by assuming degrees. Once per call, with the documented id.
    warning('geo:readGrid:AssumedGeographic', ...
        ['"%s" carries ModelPixelScale and ModelTiepoint but no ' ...
         'GeoKeyDirectory, so nothing in the file says its axes are ' ...
         'geographic. They are taken as degrees.'], name);
end
i = double(tie(1)); j = double(tie(2));
X = double(tie(4)); Y = double(tie(5));
sx = double(scale(1)); sy = double(scale(2));
if rasterType == 2                               % PixelIsPoint
    R = struct('x0c', X - i * sx, 'y0c', Y + j * sy, ...
        'dx', sx, 'dy', -sy, 'reg', "posting");
else                                             % PixelIsArea
    R = struct('x0c', (X - i * sx) + sx / 2, ...
        'y0c', (Y + j * sy) - sy / 2, ...
        'dx', sx, 'dy', -sy, 'reg', "cell");
end
end

function [modelType, rasterType] = geoKeys(dirv)
%GEOKEYS  The two GeoKeys that change a read: 1024 model, 1025 raster.
%   The directory is uint16 quadruples after a 4-value header; a value
%   stored inline has TagLocation 0. Keys held in companion tags are
%   irrelevant here because both wanted keys are SHORTs by definition.
modelType = NaN;
rasterType = 1;
if isempty(dirv)
    return
end
d = double(dirv(:)).';
for k = 5:4:numel(d) - 3
    if d(k + 1) ~= 0
        continue
    end
    if d(k) == 1024, modelType = d(k + 3); end
    if d(k) == 1025, rasterType = d(k + 3); end
end
end

function v = tryTag(t, tagName)
%TRYTAG  A tag's value, or [] when the file does not carry it.
try
    v = getTag(t, tagName);
catch
    v = [];
end
end

function dirv = geoKeyDirectoryBytes(name)
%GEOKEYDIRECTORYBYTES  Tag 34735, read from the file's own bytes.
%   Classic TIFF only: header, first IFD, one entry walk, SHORT
%   values - the same walk the mirror's byte checker used to prove the
%   tag is there. A BigTIFF (magic 43) or anything unparseable returns
%   [] and takes the documented AssumedGeographic path, which is the
%   honest outcome for a file this reader cannot interrogate.
dirv = [];
fs = fopen(name, 'r');
if fs < 0
    return
end
magic = fread(fs, 2, 'uint8=>char').';
fclose(fs);
if magic == "II"
    order = 'ieee-le';
elseif magic == "MM"
    order = 'ieee-be';
else
    return
end
fid = fopen(name, 'r', order);
closer = onCleanup(@() fclose(fid));
fseek(fid, 2, 'bof');
if fread(fid, 1, 'uint16') ~= 42          % 43 is BigTIFF: 8-byte offsets
    return
end
fseek(fid, fread(fid, 1, 'uint32'), 'bof');
n = fread(fid, 1, 'uint16');
for k = 1:n
    tid = fread(fid, 1, 'uint16');
    typ = fread(fid, 1, 'uint16');
    cnt = fread(fid, 1, 'uint32');
    if tid == 34735 && typ == 3           % SHORT
        if cnt <= 2
            dirv = fread(fid, cnt, 'uint16').';
        else
            fseek(fid, fread(fid, 1, 'uint32'), 'bof');
            dirv = fread(fid, cnt, 'uint16').';
        end
        return
    end
    fseek(fid, 4, 'cof');                 % skip the value/offset field
end
end

function R = worldFileRegistration(name, ext)
%WORLDFILEREGISTRATION  The six-line affine, or [] when no file matches.
%   Order is fixed by the format: dx, rotD, rotB, dy, xCentre, yCentre -
%   and x/y reference the CENTRE of the top-left pixel, so the numbers
%   map to Registration = "cell" with no arithmetic at all (D-031).
R = [];
for cand = worldFileNames(name, ext)
    if ~isfile(cand)
        continue
    end
    v = sscanf(fileread(cand), '%f');
    if numel(v) < 6
        continue
    end
    if v(2) ~= 0 || v(3) ~= 0
        error('geo:readGrid:RotatedRegistration', ...
            ['The world file "%s" carries rotation terms (%.6g, ' ...
             '%.6g). A geoMap axes pair is axis-aligned longitude ' ...
             'and latitude; resampling a rotated raster onto one is ' ...
             'processing (D-025) and is refused rather than done ' ...
             'badly here.'], cand, v(2), v(3));
    end
    R = struct('x0c', v(5), 'y0c', v(6), 'dx', v(1), 'dy', v(4), ...
        'reg', "cell");
    return
end
end

function names = worldFileNames(name, ext)
%WORLDFILENAMES  The candidates, in the order they are tried.
[p, b] = fileparts(name);
stem = fullfile(string(p), string(b));
switch ext
    case {".jpg", ".jpeg"}
        names = stem + [".jgw", ".jpgw", ".wld"];
    case ".png"
        names = stem + [".pgw", ".pngw", ".wld"];
    otherwise
        names = stem + [".tfw", ".tifw", ".wld"];
end
end

function data = dataArguments_readGrid(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Region = []
end
end
