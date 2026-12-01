function report = make_excerpts(source, options)
%MAKE_EXCERPTS  Cut the committed test excerpts from the real products.
%
%   SYNTAX
%     REPORT = MAKE_EXCERPTS(SOURCE)
%     REPORT = MAKE_EXCERPTS(SOURCE, Out = FOLDER)
%
%   DESCRIPTION
%     Writes the excerpts the fast tier reads, below dev/tests/data/oracle/
%     in the pool's own layout (ETOPO/2022/, NaturalEarth/), from the full
%     products in SOURCE, and returns what it did: per file, the source,
%     the source's SHA-256, the cut and the excerpt's SHA-256 and size.
%     Those values are what dev/tests/data/oracle/README.md records, and
%     TestC1_io holds the committed files to the digests recorded there.
%
%     NOTHING IS CONSTRUCTED. Every value in an excerpt is a value of the
%     published file, copied without arithmetic:
%       ETOPO 2022 (surface and bed): the cells of one box, read with
%         NCREAD and written with NCCREATE/NCWRITE, keeping the variable
%         names, types, dimension order (lon, lat), every variable and
%         global attribute, and the file's netCDF-4 classic format. Only
%         the container is new; the grid is the same cells.
%       Natural Earth 10 m coastline: the RECORDS whose bounding box meets
%         one box, each copied byte for byte (no clipping, so no vertex is
%         moved or invented), with the four headers rewritten for the new
%         record count, file length and extent. The .dbf keeps the same
%         records; the .prj is copied.
%     GSHHG is not cut here: its excerpts are exact prefixes of the
%     published files, made by dev/tools/makeOracleFixtures.py from the
%     archive.
%
%     THE BOXES. ETOPO: [-101 -99 -81 -79], two degrees round the West
%     Antarctic box where ice surface and bed sit either side of sea level
%     (TestC1_io/bedrockAndIceSurfaceDifferByTheIceSheet). Natural Earth:
%     [-11 2 49 61], the British Isles, many separate records of very
%     different length.
%
%   INPUTS
%     source  (1,1) string  the pool: the full products in their product
%                           folders, as downloaded (docs/DATA_POOL.md
%                           section 2). Natural Earth is read from
%                           NaturalEarth/ne_10m_coastline.zip, extracted
%                           to <source>/cache/geoMap/ by
%                           GEO.INTERNAL.ARCHIVEMEMBERS; an unpacked copy
%                           and the flat layout of geoMap 2.x are not read.
%
%   OPTIONS
%     Out  (1,1) string  [dev/tests/data/oracle]  where the excerpts go
%
%   OUTPUTS
%     report  (1,:) struct  File, Source, SourceSha256, Cut, Sha256, Bytes
%
%   ACCURACY
%     Exact: values are copied, not computed. NCREAD returns ETOPO's
%     float32 z as single and NCWRITE stores it as float, so a cell is the
%     same 32 bits; shapefile records are copied as bytes.
%
%   ERRORS
%     geo:excerpts:SourceMissing - a product is not in its folder in SOURCE
%     geo:excerpts:TooLarge      - an excerpt exceeds 1 MB (plan D4)
%
%   EXAMPLE
%     r = make_excerpts("E:\DATAPOOL");
%     struct2table(r)
%
%   LIMITATIONS
%     Reads the whole .shp into memory (6.8 MB): fine for this product,
%     not a general shapefile tool.
%
%   See also GEO.INTERNAL.DATAPRODUCTS, GEO.READGRID, GEO.READCOASTLINE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Nov-2026 | Claude Opus 5.5 (Anthropic)

arguments
    source (1,1) string
    options.Out (1,1) string = string(fullfile(fileparts(mfilename('fullpath')), 'oracle'))
end

etopoBox = [-101 -99 -81 -79];
coastBox = [-11 2 49 61];
report = struct('File', {}, 'Source', {}, 'SourceSha256', {}, 'Cut', {}, ...
    'Sha256', {}, 'Bytes', {});

for variant = ["surface" "bed"]
    name = "ETOPO_2022_v1_60s_N90W180_" + variant + ".nc";
    src = locate(source, "ETOPO/2022", name);
    dst = fullfile(options.Out, "ETOPO", "2022", name);
    cut = cutEtopo(src, dst, etopoBox);
    report(end + 1) = entry(dst, src, cut);                         %#ok<AGROW>
end

stem = "ne_10m_coastline";
archive = locate(source, "NaturalEarth", stem + ".zip");
src = geo.internal.archiveMembers(archive, stem + ".shp", source);
if numel(src) ~= 1
    error("geo:excerpts:SourceMissing", "%s holds %d files named %s.", ...
        archive, numel(src), stem + ".shp");
end
dstDir = fullfile(options.Out, "NaturalEarth");
cut = cutShapefile(src, dstDir, coastBox);
for ext = [".shp" ".shx" ".dbf" ".prj"]
    report(end + 1) = entry(fullfile(dstDir, stem + ext), ...
        replace(src, ".shp", ext), cut);                            %#ok<AGROW>
end

for k = 1:numel(report)
    if report(k).Bytes > 2^20
        error("geo:excerpts:TooLarge", "%s is %d bytes, above the 1 MB limit.", ...
            report(k).File, report(k).Bytes);
    end
end
end

% ======================================================================
function p = locate(source, folder, name)
%LOCATE  The product in its pool folder, as downloaded (no flat fallback).
p = string(fullfile(source, replace(folder, "/", filesep), name));
if ~isfile(p)
    error("geo:excerpts:SourceMissing", "%s is not in its folder %s of %s.", ...
        name, folder, source);
end
end

% ======================================================================
function cut = cutEtopo(src, dst, box)
%CUTETOPO  The cells whose centres lie inside BOX, every attribute kept.
lon = ncread(src, 'lon');
lat = ncread(src, 'lat');
i = find(lon > box(1) & lon < box(2));
j = find(lat > box(3) & lat < box(4));
info = ncinfo(src);
if ~isfolder(fileparts(dst))
    mkdir(fileparts(dst));
end
if isfile(dst)
    delete(dst);
end
for v = info.Variables
    dims = {};
    start = [];
    count = [];
    if ~isempty(v.Dimensions)
        for d = string({v.Dimensions.Name})
            if d == "lon"
                dims = [dims {'lon', numel(i)}];                    %#ok<AGROW>
                start(end + 1) = i(1);                              %#ok<AGROW>
                count(end + 1) = numel(i);                          %#ok<AGROW>
            else
                dims = [dims {'lat', numel(j)}];                    %#ok<AGROW>
                start(end + 1) = j(1);                              %#ok<AGROW>
                count(end + 1) = numel(j);                          %#ok<AGROW>
            end
        end
    end
    args = {'Datatype', v.Datatype, 'Format', info.Format};
    if ~isempty(dims)
        args = [args {'Dimensions', dims, 'DeflateLevel', 5}];      %#ok<AGROW>
    end
    if ~isempty(v.FillValue) && ~ischar(v.FillValue)
        args = [args {'FillValue', v.FillValue}];                  %#ok<AGROW>
    end
    nccreate(dst, v.Name, args{:});
    if isempty(dims)
        ncwrite(dst, v.Name, ncread(src, v.Name));
    else
        ncwrite(dst, v.Name, ncread(src, v.Name, start, count));
    end
    for a = v.Attributes
        if a.Name ~= "_FillValue"
            ncwriteatt(dst, v.Name, a.Name, a.Value);
        end
    end
end
for a = info.Attributes
    ncwriteatt(dst, '/', a.Name, a.Value);
end
cut = sprintf("lon index %d-%d, lat index %d-%d (%d x %d cells, centres %.6f..%.6f E, %.6f..%.6f N)", ...
    i(1), i(end), j(1), j(end), numel(i), numel(j), lon(i(1)), lon(i(end)), ...
    lat(j(1)), lat(j(end)));
end

% ======================================================================
function cut = cutShapefile(src, dstDir, box)
%CUTSHAPEFILE  Whole records whose bounding box meets BOX, copied as bytes.
shp = readBytes(src);
n = numel(shp);
off = 101;                                  % first record header, 1-based
keep = {};
boxes = zeros(0, 4);
numbers = zeros(0, 1);
while off <= n
    len = 2 * double(be32(shp(off + 4:off + 7)));           % content bytes
    content = shp(off + 8:off + 7 + len);
    rec = be32(shp(off:off + 3));
    if typecast(content(1:4), 'int32') ~= 0
        b = typecast(content(5:36), 'double')';             % xmin ymin xmax ymax
        if b(1) <= box(2) && b(3) >= box(1) && b(2) <= box(4) && b(4) >= box(3)
            keep{end + 1} = content;                                %#ok<AGROW>
            boxes(end + 1, :) = b;                                  %#ok<AGROW>
            numbers(end + 1) = rec;                                 %#ok<AGROW>
        end
    end
    off = off + 8 + len;
end
if ~isfolder(dstDir)
    mkdir(dstDir);
end
[~, stem] = fileparts(src);
ext = [min(boxes(:, 1)) min(boxes(:, 2)) max(boxes(:, 3)) max(boxes(:, 4))];

% .shp and .shx: same 100-byte header, own lengths; extent rewritten.
body = cell(1, numel(keep));
index = zeros(numel(keep), 2);
pos = 50;                                    % in 16-bit words
for k = 1:numel(keep)
    words = numel(keep{k}) / 2;
    body{k} = [tobe32(k) tobe32(words) keep{k}];
    index(k, :) = [pos words];
    pos = pos + 4 + words;
end
body = [body{:}];
head = shp(1:100);
head(37:68) = typecast(ext, 'uint8');
writeBytes(fullfile(dstDir, stem + ".shp"), [setLength(head, 50 + numel(body) / 2) body]);
shx = reshape([tobe32v(index(:, 1)) tobe32v(index(:, 2))]', 1, []);
writeBytes(fullfile(dstDir, stem + ".shx"), [setLength(head, 50 + 4 * numel(keep)) shx]);

% .dbf: the same records, in the same order; count rewritten.
dbf = readBytes(replace(src, ".shp", ".dbf"));
hlen = double(typecast(dbf(9:10), 'uint16'));
rlen = double(typecast(dbf(11:12), 'uint16'));
rows = arrayfun(@(r) dbf(hlen + (r - 1) * rlen + (1:rlen)), numbers, ...
    UniformOutput = false);
dh = dbf(1:hlen);
dh(5:8) = typecast(uint32(numel(keep)), 'uint8');
writeBytes(fullfile(dstDir, stem + ".dbf"), [dh rows{:} uint8(26)]);
copyfile(replace(src, ".shp", ".prj"), fullfile(dstDir, stem + ".prj"));
cut = sprintf("%d of the records whose bounding box meets [%g %g %g %g] (record numbers %d..%d), copied whole", ...
    numel(keep), box, numbers(1), numbers(end));
end

% ======================================================================
function e = entry(file, src, cut)
%ENTRY  One report row.
d = dir(file);
e = struct('File', string(file), 'Source', string(src), ...
    'SourceSha256', sha256(src), 'Cut', string(cut), ...
    'Sha256', sha256(file), 'Bytes', d.bytes);
end

function h = sha256(file)
%SHA256  Hex digest of a file, through Java (base MATLAB has no hash).
md = java.security.MessageDigest.getInstance('SHA-256');
fid = fopen(file, 'r');
closer = onCleanup(@() fclose(fid));
while true
    chunk = fread(fid, 2^24, '*uint8');
    if isempty(chunk)
        break
    end
    md.update(typecast(chunk, 'int8'));
end
h = string(lower(reshape(dec2hex(typecast(md.digest(), 'uint8'), 2)', 1, [])));
end

function b = readBytes(file)
fid = fopen(file, 'r');
closer = onCleanup(@() fclose(fid));
b = fread(fid, Inf, '*uint8')';
end

function writeBytes(file, b)
fid = fopen(file, 'w');
closer = onCleanup(@() fclose(fid));
fwrite(fid, b, 'uint8');
end

function v = be32(b)
v = swapbytes(typecast(uint8(b), 'int32'));
end

function b = tobe32(v)
b = typecast(swapbytes(int32(v)), 'uint8');
end

function b = tobe32v(v)
b = reshape(typecast(swapbytes(int32(v(:)')), 'uint8'), 4, [])';
end

function h = setLength(h, words)
h(25:28) = tobe32(words);
end
