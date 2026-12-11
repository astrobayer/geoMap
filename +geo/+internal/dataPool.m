function [pool, from] = dataPool(options)
%GEO.INTERNAL.DATAPOOL  The data folder the caller named, else DATAPOOL's, or "".
%
%   SYNTAX
%     [POOL, FROM] = GEO.INTERNAL.DATAPOOL()
%     [POOL, FROM] = GEO.INTERNAL.DATAPOOL(DataPool = FOLDER)
%
%   DESCRIPTION
%     The one place in geoMap that reads the environment variable
%     DATAPOOL (docs/DATA_POOL.md section 1, D-078): the DataPool
%     argument when given, otherwise the variable. ONLY THE TEST ENTRY
%     POINT AND THE REALDATA TESTS ASK THIS. No function that reads data
%     does: geo.readGrid and geo.readCoastline take the absolute path of
%     their file, and the setup takes its DataPool as an argument.
%
%     IT RETURNS "" RATHER THAN RAISING when neither is set, because its
%     callers treat an absent pool as an answer: the runner's header says
%     so, and a realdata test skips with the product's source.
%
%     NO PREFERENCE IS READ. astrobayer/dataPool, which setups wrote
%     through 10-Dec-2026, and geoMap/DataFolder (removed in 3.0.0) are
%     not looked at.
%
%   INPUTS
%     (none)
%
%   OPTIONS
%     DataPool  (1,1) string  [""]  the absolute path of the data folder;
%                                   "" asks the variable
%
%   OUTPUTS
%     pool    (1,1) string  the folder, or "" when none is named
%     from    (1,1) string  "DataPool", "DATAPOOL" or ""
%
%   ACCURACY
%     Not applicable: no numerical claim. Whether the folder exists is
%     not checked here; the report says so when it does not.
%
%   ERRORS
%     The folder:
%       geo:dataPool:PathNotAbsolute - the argument, or the variable's
%                                      value, is a relative path
%
%   EXAMPLE
%     pool = geo.internal.dataPool(DataPool = "E:\DATAPOOL")
%
%   LIMITATIONS
%     A DATAPOOL set with setx reaches only processes started after it.
%
%   See also GEO.INTERNAL.DATAPRODUCTS, GEO.INTERNAL.DATAREPORT,
%            GEO.INTERNAL.ISABSOLUTEPATH.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 30-Nov-2026 | Claude Opus 5.5 (Anthropic)
%   geoMap v2.0 | 11-Dec-2026 | Claude Fable 5.2 (Anthropic): the DataPool
%   argument, no preference (4.0.0, D-078)

arguments
    options.DataPool (1,1) string = ""
end
pool = options.DataPool;
from = "DataPool";
if strlength(pool) == 0
    pool = string(getenv("DATAPOOL"));
    from = "DATAPOOL";
end
if strlength(pool) == 0
    pool = "";
    from = "";
    return
end
if ~geo.internal.isAbsolutePath(pool)
    error('geo:dataPool:PathNotAbsolute', ...
        ['The data folder "%s" (from %s) is a relative path. Name it ' ...
         'by its absolute path; it is not resolved against the current ' ...
         'folder.'], pool, from);
end
end
