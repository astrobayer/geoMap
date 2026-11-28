function [folder, source] = dataFolder(options)
%GEO.DATAFOLDER  The one place this toolbox looks for data: the data pool.
%
%   SYNTAX
%     FOLDER = GEO.DATAFOLDER()
%     [FOLDER, SOURCE] = GEO.DATAFOLDER()
%     FOLDER = GEO.DATAFOLDER(Product = NAME)
%     FILE   = GEO.DATAFOLDER(File = NAME)
%     FILE   = GEO.DATAFOLDER(File = NAME, Legacy = false)
%     FOLDER = GEO.DATAFOLDER(..., DataPool = PATH)
%     FOLDER = GEO.DATAFOLDER(Set = PATH)
%     FOLDER = GEO.DATAFOLDER(Reset = true)
%
%   DESCRIPTION
%     Reports where the third-party data geoMap reads live: the root of
%     the astrobayer DATA POOL, the folder of one product below it, or
%     the place one file of a product actually is. The repository carries
%     none of it (D-028); GEO.FETCHDATA fetches the products geoMap owns.
%
%     THE POOL IS RESOLVED BY THE CONVENTION EVERY ASTROBAYER TOOLBOX
%     FOLLOWS (docs/DATA_POOL.md section 1, D-073), in this order:
%       1. the DataPool option, if given;
%       2. the environment variable DATAPOOL;
%       3. the MATLAB preference astrobayer/dataPool, which Set writes and
%          every toolbox's setup writes when given DataPool;
%       4. FOR ONE RELEASE, geoMap's own old preference geoMap/DataFolder,
%          with a warning naming the replacement;
%       5. otherwise geo:dataFolder:NotConfigured, saying how to set it.
%
%     ONE FOLDER PER PRODUCT, NAMED AFTER THE PRODUCT (section 2). geoMap
%     owns ETOPO/2022, NaturalEarth and GSHHG/2.3.7; the catalogue that
%     says so is GEO.INTERNAL.DATAPRODUCTS and nothing else states it.
%     File = NAME finds the product from the name's pattern (ETOPO_2022_*,
%     ne_*, gshhs_* and wdb_*) and looks, in order, in
%       a. <pool>/<product folder>/NAME     the convention;
%       b. <pool>/geoMap/NAME               the old installer's layout;
%       c. <pool>/NAME                      a flat folder given as pool;
%       d. <geoMap/DataFolder>/NAME         the old preference;
%     and returns the first that exists. b, c and d are read FOR ONE
%     RELEASE and warn once per folder per session, naming
%     geoMapSetup(MovePool = true), which moves the files. When none
%     exists it returns a - where the file belongs - so the reader that
%     opens it reports the missing file with that path in its message.
%
%     WHY THIS IS STILL ONE FUNCTION. `CODING_GUIDE` Part 9 is a worked
%     example of a data location kept in two helpers in a sibling
%     project: a move surprised whichever copy nobody edited, and seven
%     tests filtered on a machine whose data had moved. Nothing composes
%     a data path from its own MFILENAME, and the pool, the product
%     folders and the legacy places are all decided here.
%
%     THERE IS STILL NO DEFAULT. A default pointing inside the toolbox
%     tree is how that sibling came to re-download 700 MB over a user's
%     own data. An unconfigured machine REFUSES, with a message that
%     names the cure (R4).
%
%   INPUTS
%     (none)
%
%   OPTIONS
%     DataPool  (1,1) string   The pool root for this call, ahead of
%                              DATAPOOL and the preference. It must be
%                              an existing folder. Nothing is stored.
%     Product   (1,1) string   "ETOPO", "NaturalEarth" or "GSHHG": return
%                              that product's folder below the pool.
%     File      (1,1) string   A bare file name of a product: return
%                              where it is (see a-d above).
%     Legacy    (1,1) logical  With File: false returns where the file
%                              BELONGS (a) without looking in b-d, for
%                              geoMapSetup(MovePool = true). Default true.
%     Set       (1,1) string   Store the pool root in the shared
%                              preference astrobayer/dataPool. It must be
%                              an existing folder: a path accepted now
%                              and missing later reports as a puzzling
%                              reader error instead of a configuration
%                              mistake. Warns geo:dataFolder:SetShadowed
%                              when DATAPOOL is set and so still wins.
%     Reset     (1,1) logical  Clear astrobayer/dataPool AND the old
%                              geoMap/DataFolder. Returns "". The shared
%                              preference is every astrobayer toolbox's,
%                              so this unsets the pool for all of them.
%
%   OUTPUTS
%     folder  (1,1) string  The pool root, the product folder, or the
%                           file, as asked. After Reset, "".
%     source  (1,1) string  Where the pool root came from: "DataPool",
%                           "DATAPOOL", "astrobayer/dataPool" or
%                           "geoMap/DataFolder". After Set, the
%                           preference; after Reset, "".
%
%   ACCURACY
%     Not applicable: no numerical claim. The behavioural claims - the
%     order of the four sources, what is set is what comes back, each
%     legacy place found and warned about - are asserted in TestC1_io.
%
%   ERRORS
%     Configuration:
%       geo:dataFolder:NotConfigured  - no pool from any of the four
%                                       sources. The message names the
%                                       calls that fix it.
%       geo:dataFolder:NotAFolder     - Set or DataPool was given a path
%                                       that is not an existing folder.
%     Arguments:
%       geo:dataFolder:BothGiven      - two intentions in one call: Set
%                                       with Reset, Product with File,
%                                       or Set/Reset with a query option.
%       geo:dataFolder:UnknownProduct - Product names no product geoMap
%                                       owns.
%       geo:dataFolder:UnknownFile    - File matches no product's
%                                       pattern, or is not a bare name.
%
%   WARNINGS
%     geo:dataFolder:Legacy           - the pool or a file was found only
%                                       in a place read for one release.
%     geo:dataFolder:SetShadowed      - Set while DATAPOOL is set.
%
%   EXAMPLE
%     geo.dataFolder(Set = "E:\DATAPOOL");
%     geo.dataFolder(Product = "ETOPO")
%     geo.dataFolder(File = "ETOPO_2022_v1_60s_N90W180_surface.nc")
%
%   LIMITATIONS
%     Existence is checked, content is not: a file in the right place
%     with the wrong bytes is GEO.FETCHDATA's to find (it checks the
%     SHA-256) and a reader's to report.
%
%     The preference is per user and per MATLAB installation (SETPREF),
%     so a figure that depends on the pool is reproducible only where the
%     pool is set - the price of not carrying data in the repository.
%
%     TWO DATA LOCATIONS, NOT TO BE MERGED. GEO.INTERNAL.DATAFILE finds
%     the SHIPPED samples - the coastline subset, the colour tables -
%     relative to the code's own file (PV-115). Shipped data is found
%     from the code, user data from the pool; a file the repository
%     carries is never looked for here.
%
%   See also GEO.FETCHDATA, GEOMAPSETUP, GEO.READGRID, GEO.READCOASTLINE,
%   GEO.INTERNAL.DATAPRODUCTS, GEO.INTERNAL.DATAFILE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 28-Nov-2026 | Claude Opus 5.5 (Anthropic)

arguments
    options.DataPool (1,1) string = ""
    options.Product (1,1) string = ""
    options.File (1,1) string = ""
    options.Legacy (1,1) logical = true
    options.Set (1,1) string = ""
    options.Reset (1,1) logical = false
end

query = strlength(options.DataPool) > 0 || strlength(options.Product) > 0 ...
    || strlength(options.File) > 0;
if strlength(options.Set) > 0 && options.Reset
    error("geo:dataFolder:BothGiven", ...
        "Set and Reset were both given. That is two intentions in one " + ...
        "call and no way to order them; make two calls.");
end
if (strlength(options.Set) > 0 || options.Reset) && query
    error("geo:dataFolder:BothGiven", ...
        "Set or Reset was given with DataPool, Product or File. A " + ...
        "call either changes the setting or asks a question; make two.");
end
if strlength(options.Product) > 0 && strlength(options.File) > 0
    error("geo:dataFolder:BothGiven", ...
        "Product and File were both given. A file already names its " + ...
        "product; ask for one or the other.");
end

if options.Reset
    removePref("astrobayer", "dataPool");
    removePref("geoMap", "DataFolder");
    folder = "";
    source = "";
    return
end

if strlength(options.Set) > 0
    mustBeExistingFolder(options.Set, "Set");
    setpref("astrobayer", "dataPool", char(options.Set));
    folder = string(getpref("astrobayer", "dataPool"));
    source = "astrobayer/dataPool";
    env = string(getenv("DATAPOOL"));
    if strlength(env) > 0 && env ~= folder
        warning("geo:dataFolder:SetShadowed", ...
            "The preference now holds %s, but the environment variable " + ...
            "DATAPOOL is set to %s and comes first, so the pool is " + ...
            "still the latter. Change or clear DATAPOOL.", folder, env);
    end
    return
end

[root, source] = poolRoot(options.DataPool);

if strlength(options.Product) > 0
    S = geo.internal.dataProducts();
    k = find([S.Product] == options.Product, 1);
    if isempty(k)
        error("geo:dataFolder:UnknownProduct", ...
            "'%s' is not a product geoMap owns. It owns: %s.", ...
            options.Product, strjoin(unique([S.Product], "stable"), ", "));
    end
    folder = productFolder(root, S(k));
    return
end

if strlength(options.File) > 0
    folder = locate(root, source, options.File, options.Legacy);
    return
end
folder = root;
end

% ======================================================================
function [root, source] = poolRoot(given)
%POOLROOT  The four sources of section 1, in order, and the legacy one.
if strlength(given) > 0
    mustBeExistingFolder(given, "DataPool");
    root = given;
    source = "DataPool";
    return
end
env = string(getenv("DATAPOOL"));
if strlength(env) > 0
    root = env;
    source = "DATAPOOL";
    return
end
if ispref("astrobayer", "dataPool")
    root = string(getpref("astrobayer", "dataPool"));
    source = "astrobayer/dataPool";
    return
end
if ispref("geoMap", "DataFolder")
    root = string(getpref("geoMap", "DataFolder"));
    source = "geoMap/DataFolder";
    geo.internal.warnOnce("geo:dataFolder:Legacy", root, ...
        "geoMap's data folder came from its old preference " + ...
        "geoMap/DataFolder (" + root + "), which is read for one " + ...
        "release only. Set the shared pool instead: the environment " + ...
        "variable DATAPOOL, or geo.dataFolder(Set = ""<pool>""), then " + ...
        "geoMapSetup(MovePool = true) to move the files into their " + ...
        "product folders.");
    return
end
% The message is an ARGUMENT, not the format, so the backslash of a
% Windows path in it is printed as written.
error("geo:dataFolder:NotConfigured", "%s", ...
    "No data pool is set, and geoMap does not guess one: a default " + ...
    "inside the toolbox tree is how a sibling project came to " + ...
    "re-download 700 MB over a user's own data. Set it once, for every " + ...
    "astrobayer toolbox, with the environment variable DATAPOOL " + ...
    "(Windows: setx DATAPOOL E:\DATAPOOL) or with" + newline + newline + ...
    "    geo.dataFolder(Set = ""<path to the pool>"");" + newline);
end

% ======================================================================
function f = locate(root, source, name, legacyToo)
%LOCATE  Where one product file is: the convention first, then legacy.
if contains(name, ["/" "\"])
    error("geo:dataFolder:UnknownFile", ...
        "'%s' is a path; File takes the bare name of a product file.", name);
end
S = geo.internal.dataProducts();
hit = arrayfun(@(s) matchesGlob(name, s.Patterns), S);
k = find(hit, 1);
if isempty(k)
    error("geo:dataFolder:UnknownFile", ...
        "'%s' belongs to no product geoMap owns, so there is no folder " + ...
        "to look in. Product file names: %s.", name, ...
        strjoin(unique([S.Patterns], "stable"), ", "));
end
f = fullfile(productFolder(root, S(k)), name);
if isfile(f) || ~legacyToo
    return
end
% The legacy places, each read for one release. A flat root is the old
% preference's own layout (source d), so it is not looked at twice.
legacy = [fullfile(root, "geoMap"), root];
if source ~= "geoMap/DataFolder" && ispref("geoMap", "DataFolder")
    legacy(end + 1) = string(getpref("geoMap", "DataFolder"));
end
for place = legacy
    candidate = fullfile(place, name);
    if isfile(candidate)
        geo.internal.warnOnce("geo:dataFolder:Legacy", place, ...
            "geoMap read " + name + " from " + place + ", a place that " + ...
            "is read for one release only; its folder under the data " + ...
            "pool is " + fileparts(f) + ". Move the files there with " + ...
            "geoMapSetup(MovePool = true).");
        f = candidate;
        return
    end
end
end

% ======================================================================
function p = productFolder(root, s)
%PRODUCTFOLDER  <pool>/<folder>, with the folder's "/" made native.
p = fullfile(root, replace(s.Folder, "/", filesep));
end

% ======================================================================
function tf = matchesGlob(name, globs)
%MATCHESGLOB  NAME against "ne_*"-style patterns: the whole name, any one.
tf = false;
for g = globs
    expr = "^" + regexptranslate("wildcard", g) + "$";
    tf = tf || ~isempty(regexp(name, expr, "once"));
end
end

% ======================================================================
function mustBeExistingFolder(p, name)
if ~isfolder(p)
    error("geo:dataFolder:NotAFolder", ...
        "%s = '%s' is not an existing folder. The folder is checked " + ...
        "now rather than at the first read, because a path accepted " + ...
        "here and missing later reports as a puzzling reader error " + ...
        "instead of as a configuration mistake.", name, p);
end
end

% ======================================================================
function removePref(group, key)
if ispref(group, key)
    rmpref(group, key);
end
end
