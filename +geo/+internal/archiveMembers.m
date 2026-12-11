function files = archiveMembers(archive, pattern, pool)
%GEO.INTERNAL.ARCHIVEMEMBERS  The files inside a downloaded archive, extracted to the cache.
%
%   SYNTAX
%     FILES = GEO.INTERNAL.ARCHIVEMEMBERS(ARCHIVE)
%     FILES = GEO.INTERNAL.ARCHIVEMEMBERS(ARCHIVE, PATTERN)
%     FILES = GEO.INTERNAL.ARCHIVEMEMBERS(ARCHIVE, PATTERN, POOL)
%
%   DESCRIPTION
%     Opens a .zip, .tgz, .tar.gz or .tar exactly as it was downloaded
%     (docs/DATA_POOL.md section 2: nothing in the pool is unpacked by
%     hand) and returns the absolute paths of its member files whose
%     names match PATTERN.
%
%     WHERE THE MEMBERS GO. An archive below the pool is extracted to
%     <pool>/cache/geoMap/<path of the archive below the pool>/, e.g.
%     <pool>/cache/geoMap/NaturalEarth/ne_10m_coastline.zip/. Where that
%     folder cannot be created or written (a read-only pool, a FILE
%     named cache), the same path below
%     fullfile(tempdir, "astrobayer-cache", "geoMap") is used instead. An
%     archive OUTSIDE the pool goes below that tempdir root, in a folder
%     keyed by the first 16 hex digits of the SHA-256 of its folder's
%     path, then its name - not a copy of the whole absolute path, which
%     on Windows would run into the 260-character limit. NOTHING IS EVER
%     WRITTEN INTO A PRODUCT FOLDER.
%
%     REUSED WHILE THE ARCHIVE IS UNCHANGED. The extraction ends by
%     writing a marker file holding the archive's size in bytes and its
%     DATENUM; a later call that finds the same two values reads the
%     cache, and any difference (or no marker: an extraction that died
%     half way) empties the folder and extracts again. The marker is
%     written LAST for that reason.
%
%     NESTED ARCHIVES ARE OPENED TOO, each into the folder it lies in,
%     up to eight levels deep (a .zip of .tgz files, as some servers ship, is
%     two; deeper nesting is refused rather than half-opened).
%
%     MEMBERS ARE FOUND BY NAME, RECURSIVELY (dir(fullfile(c, "**",
%     PATTERN))), never by an assumed internal folder: whether an archive
%     holds gshhs_i.b at its top or in a sub-folder is the server's
%     choice and may change between releases.
%
%     Base MATLAB only: UNZIP and UNTAR (which also reads gzip-compressed
%     tar files), and the JVM's SHA-256 through
%     GEO.INTERNAL.SHA256OFTEXT.
%
%   INPUTS
%     archive  (1,1) string  the archive's ABSOLUTE path; a relative
%                            name is refused (4.0.0, D-078)
%     pattern  (1,1) string  ["*"]  a DIR pattern for the member names,
%                            e.g. "gshhs_i.b" or "*.shp"
%     pool     (1,1) string  [""]  the pool root, "" for none: the
%                            cache is then below tempdir. Nothing looks
%                            the pool up (4.0.0, D-078).
%
%   OUTPUTS
%     files  (:,1) string  absolute paths of the matching member files,
%                          sorted; empty when none match (the CALLER
%                          decides whether that is an error). The marker
%                          file is never returned.
%
%   ACCURACY
%     Not applicable: no numerical claim. The members are the archive's
%     bytes; UNZIP and UNTAR check the archives' own CRCs.
%
%   ERRORS
%     The archive:
%       geo:archiveMembers:NotAnArchive - the name is not .zip, .tgz,
%                                         .tar.gz or .tar
%       geo:archiveMembers:PathNotAbsolute - the archive is named by a
%                                         relative path
%       geo:archiveMembers:Missing      - no such file
%       geo:archiveMembers:Unreadable   - UNZIP/UNTAR could not open it
%                                         (or a nested archive, or the
%                                         nesting is deeper than eight);
%                                         the message names the archive
%                                         and nothing is left in the
%                                         cache
%     The cache:
%       geo:archiveMembers:NoCache      - neither the pool's cache nor
%                                         the tempdir one can be written
%
%   EXAMPLE
%     pool = "E:\DATAPOOL";
%     z = fullfile(pool, "GSHHG", "2.3.7", "gshhg-bin-2.3.7.zip");
%     f = geo.internal.archiveMembers(z, "gshhs_i.b", pool)
%
%   LIMITATIONS
%     The whole archive is extracted on first use, not only the members
%     asked for: base MATLAB's UNZIP and UNTAR have no member selection.
%     Two MATLAB sessions extracting the same changed archive at the same
%     moment are not serialised; the one that finishes second rewrites the
%     same files.
%
%   See also GEO.INTERNAL.ARCHIVEKIND, GEO.READCOASTLINE,
%            GEO.INTERNAL.DATAPOOL, GEO.INTERNAL.DATAPRODUCTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 01-Dec-2026 | Claude (Anthropic)
%   geoMap v2.0 | 11-Dec-2026 | Claude Fable 5.2 (Anthropic): absolute
%   archive path, no pool lookup (4.0.0, D-078)

arguments
    archive (1,1) string
    pattern (1,1) string = "*"
    pool (1,1) string = ""
end

kind = geo.internal.archiveKind(archive);
if kind == ""
    error('geo:archiveMembers:NotAnArchive', ...
        ['"%s" is not an archive geoMap opens: the name must end in ' ...
         '.zip, .tgz, .tar.gz or .tar.'], archive);
end
a = resolveArchive(archive);
d = dir(a);
stamp = sprintf("%d %.10f", d.bytes, d.datenum);

c = cacheFolder(a, pool);
if ~isCurrent(c, stamp)
    extractFresh(a, kind, c, stamp);
end

hits = dir(fullfile(c, "**", pattern));
hits = hits(~[hits.isdir] & ~strcmp({hits.name}, markerName()));
if isempty(hits)
    files = strings(0, 1);
    return
end
files = sort(string(fullfile({hits.folder}, {hits.name}))');
end

% ======================================================================
function m = markerName()
%MARKERNAME  The file that records which archive bytes the cache holds.
m = ".geomap-archive-stamp";
end

% ======================================================================
function a = resolveArchive(archive)
%RESOLVEARCHIVE  The archive as DIR spells it; absolute, and there.
%   NO SEARCH (D-078). Until 4.0.0 a relative name was looked for in the
%   current folder and then on the MATLAB path; which archive was read
%   then depended on where MATLAB was.
if ~geo.internal.isAbsolutePath(archive)
    error('geo:archiveMembers:PathNotAbsolute', ...
        ['The archive "%s" is named by a relative path. Give its ' ...
         'absolute path; it is not searched for in the current folder ' ...
         'or on the MATLAB path.'], archive);
end
if isfile(archive)
    d = dir(archive);
    a = string(fullfile(d(1).folder, d(1).name));
    return
end
error('geo:archiveMembers:Missing', ...
    ['The archive "%s" does not exist. docs/DATA_POOL.md section 6 ' ...
     'says where to download it; keep it as downloaded.'], archive);
end

% ======================================================================
function c = cacheFolder(a, pool)
%CACHEFOLDER  The first writable of the pool's cache and tempdir's.
root = fullfile(string(tempdir), "astrobayer-cache", "geoMap");
rel = belowPool(a, pool);
if strlength(rel) > 0
    candidates = [fullfile(pool, "cache", "geoMap", rel), fullfile(root, rel)];
else
    [folder, name, ext] = fileparts(a);
    h = char(geo.internal.sha256OfText(char(folder)));
    h = h(isstrprop(h, 'alphanum'));          % "weak:<n>" without the colon
    candidates = fullfile(root, "outside-pool", string(h(1:min(16, end))), name + ext);
end
for k = 1:numel(candidates)
    if canWrite(candidates(k))
        c = candidates(k);
        return
    end
end
error('geo:archiveMembers:NoCache', ...
    ['No folder to extract "%s" into can be written: tried %s. Make ' ...
     'the pool''s cache/ folder or TEMPDIR writable.'], ...
    a, strjoin(candidates, " and "));
end

% ======================================================================
function rel = belowPool(a, pool)
%BELOWPOOL  The archive's path below the pool, or "" when it is not below.
%   Compared case-blind on Windows, whose file system is; with "/" and
%   "\" equal there too, since a pool set by hand may use either. The
%   pool is spelled the way DIR spells it, because the archive's path came
%   from DIR: a TEMPDIR holding an 8.3 short name (RUNNER~1) would
%   otherwise not be recognised as the same folder.
rel = "";
if strlength(pool) == 0 || ~isfolder(pool)
    return
end
d = dir(pool);
p = strip(string(d(1).folder), "right", filesep);
x = a;
if ispc
    p = replace(p, "/", filesep);
    x = replace(x, "/", filesep);
    hit = startsWith(lower(x), lower(p) + filesep);
else
    hit = startsWith(x, p + filesep);
end
if hit
    rel = extractAfter(x, strlength(p) + 1);
end
end

% ======================================================================
function tf = canWrite(c)
%CANWRITE  The folder exists or can be made, and a file can be written in it.
%   MKDIR succeeding on an existing folder says nothing about write
%   permission, so a probe file is written and removed.
[ok, ~] = mkdir(c);
tf = false;
if ~ok
    return
end
probe = fullfile(c, ".geomap-write-probe");
fid = fopen(probe, 'w');
if fid < 0
    return
end
fclose(fid);
delete(probe);
tf = true;
end

% ======================================================================
function tf = isCurrent(c, stamp)
%ISCURRENT  The cache holds this archive's bytes: same size, same DATENUM.
m = fullfile(c, markerName());
tf = isfile(m) && string(strtrim(fileread(m))) == stamp;
end

% ======================================================================
function extractFresh(a, kind, c, stamp)
%EXTRACTFRESH  Empty the cache folder, extract, open nested archives, mark.
if isfolder(c)
    rmdir(c, 's');
end
mkdir(c);
try
    unpack(a, kind, c);
    openNested(c);
catch cause
    if isfolder(c)
        rmdir(c, 's');
    end
    error('geo:archiveMembers:Unreadable', ...
        ['The archive "%s" could not be opened: %s Download it again; ' ...
         'nothing was left in the cache.'], a, cause.message);
end
fid = fopen(fullfile(c, markerName()), 'w');
fwrite(fid, char(stamp + newline));
fclose(fid);
end

% ======================================================================
function openNested(c)
%OPENNESTED  Archives inside the archive, each into the folder it lies in.
done = strings(0, 1);
for level = 1:8
    d = dir(fullfile(c, "**", "*"));
    d = d(~[d.isdir]);
    if isempty(d)
        return
    end
    names = string(fullfile({d.folder}, {d.name}))';
    names = names(geo.internal.archiveKind(names) ~= "");
    todo = setdiff(names, done);
    if isempty(todo)
        return
    end
    for k = 1:numel(todo)
        unpack(todo(k), geo.internal.archiveKind(todo(k)), fileparts(todo(k)));
    end
    done = union(done, todo);
end
error('geo:archiveMembers:Unreadable', ...
    'Archives are nested more than eight deep in "%s"; refused.', c);
end

% ======================================================================
function unpack(a, kind, into)
%UNPACK  UNZIP or UNTAR; UNTAR reads .tgz and .tar.gz itself.
if kind == "zip"
    unzip(a, into);
else
    untar(a, into);
end
end
