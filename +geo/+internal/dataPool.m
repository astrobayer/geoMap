function [pool, from, legacy] = dataPool()
%GEO.INTERNAL.DATAPOOL  The data pool's root folder, or "" when none is set.
%
%   SYNTAX
%     [POOL, FROM, LEGACY] = GEO.INTERNAL.DATAPOOL()
%
%   DESCRIPTION
%     Resolves the pool the way every astrobayer toolbox does
%     (docs/DATA_POOL.md section 1): the environment variable DATAPOOL,
%     then the MATLAB preference astrobayer/dataPool. geoMap's setup and
%     its realdata tests ask this, and nothing else.
%
%     IT RETURNS "" RATHER THAN RAISING, because its callers both treat
%     an absent pool as an answer: the setup prints how to set one, and a
%     realdata test skips. A caller that needs a pool says so itself.
%
%     THE OLD geoMap/DataFolder PREFERENCE IS NOT A POOL. It names one
%     flat folder holding the files, not a root with product folders, so
%     it is returned SEPARATELY, as LEGACY, for the places that look files
%     up (GEO.INTERNAL.DATAREPORT and the realdata tests) to read for one
%     release. It never stands in for the pool.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     pool    (1,1) string  the pool's root, or "" when none is set
%     from    (1,1) string  "DATAPOOL", "astrobayer/dataPool" or ""
%     legacy  (1,1) string  the geoMap/DataFolder preference (the pre-2.5
%                           flat folder), or ""
%
%   ACCURACY
%     Not applicable: no numerical claim. Whether the folder exists is
%     not checked here; the report says so when it does not.
%
%   ERRORS
%     (none raised)
%
%   EXAMPLE
%     pool = geo.internal.dataPool()
%
%   LIMITATIONS
%     A DATAPOOL set with setx reaches only processes started after it.
%
%   See also GEO.INTERNAL.DATAPRODUCTS, GEO.INTERNAL.DATAREPORT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Nov-2026 | Claude Opus 5.5 (Anthropic)

pool = string(getenv("DATAPOOL"));
from = "DATAPOOL";
if strlength(pool) == 0 && ispref("astrobayer", "dataPool")
    pool = string(getpref("astrobayer", "dataPool"));
    from = "astrobayer/dataPool";
end
if strlength(pool) == 0
    pool = "";
    from = "";
end
legacy = "";
if ispref("geoMap", "DataFolder")
    legacy = string(getpref("geoMap", "DataFolder"));
end
end
