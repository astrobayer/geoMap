function [report, state] = dataReport(pool, legacy)
%GEO.INTERNAL.DATAREPORT  What the pool holds of geoMap's data, and how to add the rest.
%
%   SYNTAX
%     [REPORT, STATE] = GEO.INTERNAL.DATAREPORT()
%     [REPORT, STATE] = GEO.INTERNAL.DATAREPORT(POOL, LEGACY)
%
%   DESCRIPTION
%     Builds the "Data" block geoMapSetup prints: one line per product of
%     GEO.INTERNAL.DATAPRODUCTS, [ok] when every file is in its product
%     folder below the pool and [missing] otherwise, and for a missing one
%     where to download it, which files, how to unpack them and the folder
%     they go to. With no pool it prints how to set DATAPOOL and writes
%     <pool> where the folder would be.
%
%     RETURNED, NOT PRINTED. Library code does not print; the setup does,
%     and the test reads the text without capturing a console.
%
%     MISSING DATA NEVER FAIL ANYTHING (docs/DATA_POOL.md section 5). The
%     drawing functions need none of these files; they are what a user
%     points geo.readGrid and geo.readCoastline at.
%
%     THE OLD FOLDER, FOR ONE RELEASE. Until 2.5.0 the files lay flat in
%     the folder named by the geoMap/DataFolder preference. A product
%     found there and not in its product folder is reported [old], with
%     the folder to move it to. Nothing is moved: the files are the user's.
%
%   INPUTS
%     pool    (1,1) string  [geo.internal.dataPool()] the pool's root, ""
%                           for none
%     legacy  (1,1) string  [the third output of geo.internal.dataPool]
%                           the old flat folder, "" for none
%
%   OUTPUTS
%     report (1,1) string  the block, lines joined by newline
%     state  (1,:) string  per product, aligned with dataProducts():
%                          "ok", "missing" or "old"
%
%   ACCURACY
%     Not applicable: no numerical claim. A file is present or it is not;
%     its contents are not checked.
%
%   ERRORS
%     (none raised)
%
%   EXAMPLE
%     disp(geo.internal.dataReport())
%
%   LIMITATIONS
%     Presence is by file name. A truncated download reads as [ok] here
%     and fails in the reader, which names the file.
%
%   See also GEO.INTERNAL.DATAPRODUCTS, GEO.INTERNAL.DATAPOOL, GEOMAPSETUP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Nov-2026 | Claude Opus 5.5 (Anthropic)

arguments
    pool (1,1) string = geo.internal.dataPool()
    legacy (1,1) string = legacyOf()
end

P = geo.internal.dataProducts();
hasPool = strlength(pool) > 0;
if hasPool
    root = pool;
    head = sprintf("Data (pool %s)", pool);
    if ~isfolder(pool)
        head = head + " - THIS FOLDER DOES NOT EXIST";
    end
else
    root = "<pool>";
    head = "Data (no pool set: setx DATAPOOL <folder>, then restart MATLAB)";
end

% One block of lines per product, joined once (no growth in the loop).
blocks = cell(1, numel(P));
state = strings(1, numel(P));
pad = "            ";
for k = 1:numel(P)
    target = string(fullfile(root, replace(P(k).Folder, "/", filesep)));
    if hasPool && allThere(target, P(k).Files)
        state(k) = "ok";
        blocks{k} = sprintf("  [ok]      %s   %s", P(k).Name, target);
    elseif strlength(legacy) > 0 && allThere(legacy, P(k).Files)
        state(k) = "old";
        blocks{k} = [sprintf("  [old]     %s", P(k).Name)
                     pad + "in    " + legacy + " (read for one release)"
                     pad + "move  to " + target + filesep];
    else
        state(k) = "missing";
        files = strjoin(P(k).Files, ", ");
        if strlength(P(k).Unpack) > 0
            files = files + " (" + P(k).Unpack + ")";
        end
        blocks{k} = [sprintf("  [missing] %s, %d MB", P(k).Name, P(k).MB)
                     pad + "from  " + P(k).From
                     pad + "file  " + files
                     pad + "to    " + target + filesep];
    end
end
report = strjoin([head; vertcat(blocks{:})], newline);
end

% ======================================================================
function tf = allThere(folder, files)
%ALLTHERE  Every named file is in the folder.
tf = all(arrayfun(@(f) isfile(fullfile(folder, f)), files));
end

% ======================================================================
function f = legacyOf()
%LEGACYOF  The old flat folder, as GEO.INTERNAL.DATAPOOL reports it.
[~, ~, f] = geo.internal.dataPool();
end
