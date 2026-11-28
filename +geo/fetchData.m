function report = fetchData(options)
%GEO.FETCHDATA  Fetch the products geoMap owns into their pool folders.
%
%   SYNTAX
%     REPORT = GEO.FETCHDATA()
%     REPORT = GEO.FETCHDATA(Ids = IDS)
%     REPORT = GEO.FETCHDATA(DryRun = true)
%     REPORT = GEO.FETCHDATA(..., DataPool = PATH, Downloader = FCN)
%
%   DESCRIPTION
%     Downloads ETOPO 2022 (surface and bed, 60 arc-second), the Natural
%     Earth 1:10m coastline and GSHHG 2.3.7 into the data pool, each into
%     its product folder (docs/DATA_POOL.md, D-073): ETOPO/2022,
%     NaturalEarth and GSHHG/2.3.7. Every file is checked against the
%     SHA-256 the catalogue records (GEO.INTERNAL.DATAPRODUCTS); an
%     archive is unpacked into the product folder and not kept. These are
%     also the suite's test data (dev/tests/data/SOURCES.json lists the
%     same four sources, and TestC1_io keeps the two equal).
%
%     A SOURCE ALREADY THERE IS NOT FETCHED AGAIN. It is "present" when
%     every file it must yield is found - in its product folder, or in a
%     place GEO.DATAFOLDER reads for one release - with the recorded size
%     and digest. So a machine whose files sit in the old flat folder
%     downloads nothing; geoMapSetup(MovePool = true) moves them.
%
%     NOTHING IS PLACED UNTIL IT IS VERIFIED. A download goes to a staging
%     folder inside the product folder, is unpacked there, and only when
%     every listed file has its recorded size and digest is anything
%     moved into place. A digest that differs is REFUSED (R4) and the
%     staging folder removed: a server that republished a product under
%     the same name has given us a different file, and accepting it would
%     change every figure drawn from it without a word.
%
%     WHY GEOMAP NOW FETCHES (D-073 amends D-028). D-028 says geoMap draws
%     and does not process; it never said geoMap may not put its own
%     inputs in place. The data-pool convention gives every product one
%     owner, and these four have no other.
%
%   INPUTS
%     (none)
%
%   OPTIONS
%     Ids         (1,:) string  The sources to fetch, by catalogue id.
%                               Default: all of them.
%     DataPool    (1,1) string  The pool root, ahead of DATAPOOL and the
%                               preference (GEO.DATAFOLDER).
%     DryRun      (1,1) logical Check what is present and report what
%                               WOULD be fetched, with its size; download
%                               nothing, create no folder.
%     Downloader  function_handle  @(url, file) writing URL to FILE. The
%                               default is WEBSAVE. It is an option so
%                               that tests never touch the network.
%     Sources     (n,1) struct  The catalogue to work from, in the form
%                               GEO.INTERNAL.DATAPRODUCTS returns.
%                               Default: that catalogue. For tests.
%
%   OUTPUTS
%     report  (n,:) table, one row per source asked for:
%               Id      string  the source
%               Folder  string  its product folder, full path
%               MB      double  the download size
%               Status  string  "present", "fetched", or under DryRun
%                               "wanted"
%
%   ACCURACY
%     Exact: a file's SHA-256 equals the recorded one or it does not. The
%     digest is GEO.INTERNAL.SHA256OFFILE, checked against the NIST
%     vector and sha256sum.
%
%   ERRORS
%     Arguments:
%       geo:fetchData:UnknownId       - an id the catalogue does not have
%     Download:
%       geo:fetchData:DownloadFailed  - the downloader raised; its error
%                                       is attached as the cause
%       geo:fetchData:FileMissing     - the download or archive did not
%                                       yield a file the source lists
%       geo:fetchData:DigestMismatch  - a file's size or SHA-256 is not
%                                       the recorded one; nothing placed
%     Propagated from GEO.DATAFOLDER:
%       geo:dataFolder:NotConfigured  - no pool is set
%       geo:dataFolder:NotAFolder     - DataPool is not a folder
%
%   EXAMPLE
%     plan = geo.fetchData(DryRun = true)     % what, and how big
%     geo.fetchData(Ids = "naturalearth-coastline");
%
%   LIMITATIONS
%     About 1.1 GB for all four, nearly all of it ETOPO: the download is
%     as slow as the servers, and NOAA's THREDDS server is the slow one.
%
%     A present file is hashed on every call (about 2 s per 0.5 GB on the
%     bridge), because a size alone cannot tell a truncated-and-padded
%     file from the real one.
%
%     It prints nothing (library code). geoMapSetup prints the plan and
%     the outcome.
%
%   See also GEO.DATAFOLDER, GEOMAPSETUP, GEO.INTERNAL.DATAPRODUCTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 28-Nov-2026 | Claude Opus 5.5 (Anthropic)

arguments
    options.Ids (1,:) string = strings(1, 0)
    options.DataPool (1,1) string = ""
    options.DryRun (1,1) logical = false
    options.Downloader function_handle = function_handle.empty
    options.Sources struct = struct([])
end

S = options.Sources;
if isempty(S)
    S = geo.internal.dataProducts();
end
S = S(:);
if ~isempty(options.Ids)
    unknown = setdiff(options.Ids, [S.Id]);
    if ~isempty(unknown)
        error("geo:fetchData:UnknownId", ...
            "No source is called %s. The catalogue has: %s.", ...
            strjoin(unknown, ", "), strjoin([S.Id], ", "));
    end
    S = S(ismember([S.Id], options.Ids));
end
download = options.Downloader;
if isempty(download)
    download = @websaveTo;
end

root = geo.dataFolder(DataPool = options.DataPool);

n = numel(S);
Id = strings(n, 1);
Folder = strings(n, 1);
MB = zeros(n, 1);
Status = strings(n, 1);
for k = 1:n
    s = S(k);
    Id(k) = s.Id;
    Folder(k) = fullfile(root, replace(s.Folder, "/", filesep));
    MB(k) = s.MB;
    if isPresent(s, root, Folder(k))
        Status(k) = "present";
    elseif options.DryRun
        Status(k) = "wanted";
    else
        fetchOne(s, Folder(k), download);
        Status(k) = "fetched";
    end
end
report = table(Id, Folder, MB, Status);
end

% ======================================================================
function tf = isPresent(s, root, folder)
%ISPRESENT  Every listed file found, with the recorded size and digest.
tf = true;
for j = 1:numel(s.Files)
    f = fullfile(folder, s.Files(j));
    if ~isfile(f)
        % A file of a product geoMap owns may still be in a legacy place;
        % GEO.DATAFOLDER is the one authority on where those are. A name
        % it does not know (a test catalogue's) has only its folder.
        try
            f = geo.dataFolder(File = s.Files(j), DataPool = root);
        catch err
            if err.identifier ~= "geo:dataFolder:UnknownFile"
                rethrow(err);
            end
        end
    end
    if ~isfile(f) || ~matchesRecord(f, s.Bytes(j), s.Sha256(j))
        tf = false;
        return
    end
end
end

% ======================================================================
function tf = matchesRecord(f, bytes, sha)
%MATCHESRECORD  Size first, because it is free; the digest decides.
d = dir(f);
tf = d.bytes == bytes && geo.internal.sha256OfFile(f) == sha;
end

% ======================================================================
function fetchOne(s, folder, download)
%FETCHONE  Download, unpack and verify in staging; then, and only then, place.
if ~isfolder(folder)
    mkdir(folder);
end
[~, stem] = fileparts(tempname());
staging = fullfile(folder, ".fetch-" + string(stem));
mkdir(staging);
cleaner = onCleanup(@() removeFolder(staging));

[~, base, ext] = fileparts(s.Url);
if s.Archive == ""
    % A single file keeps its upstream name, which the catalogue lists.
    target = fullfile(staging, s.Files(1));
else
    target = fullfile(staging, base + ext);
end
try
    download(s.Url, target);
catch cause
    err = MException("geo:fetchData:DownloadFailed", ...
        "Fetching %s from %s failed; nothing was placed in %s.", ...
        s.Id, s.Url, folder);
    throw(addCause(err, cause));
end
if ~isfile(target)
    error("geo:fetchData:FileMissing", ...
        "The download of %s wrote nothing to %s.", s.Id, target);
end
if s.Archive == "zip"
    unzip(target, staging);
    delete(target);
end

for j = 1:numel(s.Files)
    f = fullfile(staging, s.Files(j));
    if ~isfile(f)
        error("geo:fetchData:FileMissing", ...
            "%s from %s did not yield %s; nothing was placed in %s.", ...
            s.Id, s.Url, s.Files(j), folder);
    end
    d = dir(f);
    got = geo.internal.sha256OfFile(f);
    if d.bytes ~= s.Bytes(j) || got ~= s.Sha256(j)
        error("geo:fetchData:DigestMismatch", ...
            "%s from %s is not the recorded file: %d bytes, SHA-256 %s; " + ...
            "recorded %d bytes, %s. Nothing was placed in %s. If the " + ...
            "server has republished the product, the catalogue " + ...
            "(geo.internal.dataProducts and SOURCES.json) needs a new " + ...
            "row; the old one is not overwritten.", s.Files(j), s.Url, ...
            d.bytes, got, s.Bytes(j), s.Sha256(j), folder);
    end
end

% Everything the download yielded is placed, not only the files checked:
% the GSHHG archive's other resolutions and its licence travel with it.
items = dir(staging);
items = items(~ismember({items.name}, {'.', '..'}));
for j = 1:numel(items)
    movefile(fullfile(staging, items(j).name), folder, 'f');
end
end

% ======================================================================
function websaveTo(url, file)
%WEBSAVETO  The default downloader. Two minutes per read: THREDDS is slow.
websave(file, url, weboptions("Timeout", 120));
end

% ======================================================================
function removeFolder(p)
if isfolder(p)
    rmdir(p, 's');
end
end
