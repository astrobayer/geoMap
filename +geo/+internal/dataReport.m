function [report, state] = dataReport(pool)
%GEO.INTERNAL.DATAREPORT  What the pool holds of geoMap's data, and how to add the rest.
%
%   SYNTAX
%     [REPORT, STATE] = GEO.INTERNAL.DATAREPORT()
%     [REPORT, STATE] = GEO.INTERNAL.DATAREPORT(POOL)
%
%   DESCRIPTION
%     Builds the "Data" block setup_geoMap prints: one line per product of
%     GEO.INTERNAL.DATAPRODUCTS, [ok] when every file is in its product
%     folder below the pool, as downloaded, and [missing] otherwise, and
%     for a missing one where to download it, which files, the folder they
%     go to as they are, and for an archive which files geoMap reads from
%     it (docs/DATA_POOL.md section 2: nothing is unpacked by hand).
%     With no pool every product is listed that way under [product],
%     with <data folder> where the folder would be, and the head says how
%     to name one. NOTHING IS LOOKED UP: the pool is the argument or there
%     is none (docs/DATA_POOL.md section 1, D-078).
%
%     RETURNED, NOT PRINTED. Library code does not print; the setup does,
%     and the test reads the text without capturing a console.
%
%     MISSING DATA NEVER FAIL ANYTHING (docs/DATA_POOL.md section 5). The
%     drawing functions need none of these files; they are what a user
%     points geo.readGrid and geo.readCoastline at.
%
%     NO OLD FOLDER. Until 2.5.0 the files lay flat in the folder named
%     by the geoMap/DataFolder preference; 2.5 reported them [old] for one
%     release, and 3.0.0 no longer reads that preference. A product that
%     is not in its product folder is [missing], with the folder it goes to.
%     Nor an UNPACKED copy: since 3.1.0 Natural Earth and GSHHG are their
%     .zip downloads, and loose .shp or gshhs_*.b files in the product
%     folder read [missing] (new layout only, the owner's ruling of
%     01-Dec-2026).
%
%   INPUTS
%     pool    (1,1) string  [""]  the data folder's absolute path, ""
%                           for none
%
%   OUTPUTS
%     report (1,1) string  the block, lines joined by newline
%     state  (1,:) string  per product, aligned with dataProducts():
%                          "ok" or "missing"; "listed" with no pool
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
%     and fails in the reader, which names the file (for an archive,
%     geo:archiveMembers:Unreadable). The archive is not opened here.
%
%   See also GEO.INTERNAL.DATAPRODUCTS, GEO.INTERNAL.DATAPOOL, SETUP_GEOMAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 30-Nov-2026 | Claude Opus 5.5 (Anthropic)
%   geoMap v2.0 | 11-Dec-2026 | Claude Fable 5.2 (Anthropic): no lookup,
%   [product] without a pool (4.0.0, D-078)

arguments
    pool (1,1) string = ""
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
    root = "<data folder>";
    head = "Data (no folder named: setup_geoMap(DataPool = <absolute folder>) " + ...
        "says what is there)";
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
    else
        state(k) = "missing";
        mark = "[missing]";
        if ~hasPool
            state(k) = "listed";
            mark = "[product]";
        end
        files = strjoin(P(k).Files, ", ") + " (as downloaded";
        if ~isempty(P(k).Members)
            files = files + "; geoMap reads " + strjoin(P(k).Members, ", ") + ...
                " from it";
        end
        files = files + ")";
        blocks{k} = [sprintf("  %s %s, %d MB", mark, P(k).Name, P(k).MB)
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
