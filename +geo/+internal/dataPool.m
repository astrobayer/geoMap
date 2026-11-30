function [pool, from] = dataPool()
%GEO.INTERNAL.DATAPOOL  The data pool's root folder, or "" when none is set.
%
%   SYNTAX
%     [POOL, FROM] = GEO.INTERNAL.DATAPOOL()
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
%     THE OLD geoMap/DataFolder PREFERENCE IS NOT READ. It named one
%     flat folder, not a root with product folders; 2.5 read it for one
%     release, and 3.0.0 removed it with GEO.DATAFOLDER
%     (docs/DATA_POOL.md section 1).
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     pool    (1,1) string  the pool's root, or "" when none is set
%     from    (1,1) string  "DATAPOOL", "astrobayer/dataPool" or ""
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
%   geoMap v2.0 | 30-Nov-2026 | Claude Opus 5.5 (Anthropic)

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
end
