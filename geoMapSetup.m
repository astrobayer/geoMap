function out = geoMapSetup(options)
%GEOMAPSETUP  Install, check or uninstall geoMap, and put its data in place.
%
%   SYNTAX
%     GEOMAPSETUP()
%     folders = GEOMAPSETUP()
%     folders = GEOMAPSETUP(DataPool = PATH)
%     folders = GEOMAPSETUP(Save = false, Fetch = "none")
%     folders = GEOMAPSETUP(MovePool = true)
%     GEOMAPSETUP(Check = true)
%     report  = GEOMAPSETUP(Check = true)
%     removed = GEOMAPSETUP(Uninstall = true)
%
%   DESCRIPTION
%     With no arguments it does the whole installation, as every
%     astrobayer setup does (docs/DATA_POOL.md section 5, D-073): adds the
%     toolbox root and the four developer folders under dev/ to the
%     MATLAB path, SAVES the path, and fetches the products geoMap owns -
%     ETOPO 2022, the Natural Earth coastline, GSHHG 2.3.7, about 1.1 GB,
%     which are also the suite's test data - into their folders in the
%     data pool, after printing what it will fetch and how big it is. A
%     product already there with its recorded SHA-256 is not fetched
%     again. With no pool set it warns and skips the fetch; the path is
%     still installed and saved.
%
%     WHY EVERYTHING IS ON BY DEFAULT NOW (D-073 supersedes D-057's
%     default). D-057 made saving opt-in because a function that
%     reconfigures a machine unasked is a surprise. The owner's
%     convention of 28-Nov-2026 decided the other way for every toolbox
%     at once: the separate installer is gone, and a setup that does half
%     an installation by default leaves every user to discover the other
%     half. Each step has its switch, and a downloading step states its
%     size before it starts.
%
%     WHY THIS EXISTS. The same path list was written out in SIX places
%     (ci.yml, gates.sh twice, buildfile.m three times) until PV-126; this
%     is the one place. Callers do `addpath(pwd); geoMapSetup;` and the
%     folders are resolved from THIS FILE's location.
%
%     CHECK AND UNINSTALL LIVE HERE FOR THE SAME REASON (PV-222): both
%     must know exactly what an install put where, and a second function
%     knowing it would be a second authority on the same fact.
%
%     WHAT CHECK IS FOR. A path is easy to get subtly wrong and hard to
%     see: a second clone shadowing the first, a saved path naming
%     folders a reorganisation moved, a docs/html never built. CHECK
%     MEASURES - it reports where geo.version actually resolved from -
%     and changes nothing, so it is safe when something is already wrong.
%
%   OPTIONS
%     Save       (1,1) logical  Write the path with SAVEPATH so it survives
%                               a restart, for an install and for an
%                               uninstall alike. Default true. Given with
%                               Check it is refused.
%     Fetch      (1,1) string   "all" (default) fetches every product
%                               geoMap owns into the pool; "none" fetches
%                               nothing. geoMap's test data ARE those
%                               products, so this one switch covers both.
%     DataPool   (1,1) string   The pool root. Stored in the shared
%                               preference astrobayer/dataPool (through
%                               geo.dataFolder(Set = ...)), so every
%                               astrobayer toolbox finds it. It must be an
%                               existing folder.
%     MovePool   (1,1) logical  Move geoMap's files from the places read
%                               for one release - <pool>/geoMap and the
%                               folder of the old preference geoMap/
%                               DataFolder - into their product folders.
%                               Default false: files never move unasked.
%     Downloader function_handle  @(url, file), passed to geo.fetchData.
%                               Default WEBSAVE. For tests.
%     Check      (1,1) logical  Report the installation and change
%                               NOTHING. Prints the report when nothing is
%                               asked for; returns it when something is.
%     Uninstall  (1,1) logical  Remove this tree from the MATLAB path
%                               (and, by default, from the saved path).
%                               Only entries at or under THIS FILE'S root
%                               are touched.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     out  For an install: (1,:) string, the folders added, in order.
%          For Uninstall: (1,:) string, the folders removed. Empty means
%          there was nothing of this tree on the path - a result, not an
%          error.
%          For Check: (1,1) struct with fields
%            Root        (1,1) string   the tree this file is in
%            Version     (1,1) string   what geo.version reports, or ""
%                                       if +geo is not reachable
%            VersionFile (1,1) string   THE FILE THAT ANSWER CAME FROM.
%                                       If it is not under Root, another
%                                       copy of geoMap is shadowing this
%                                       one - measured, not assumed.
%            Shadowed    (1,1) logical  true when it is.
%            Folders     (1,:) string   every folder an install adds.
%            OnPath      (1,:) logical  aligned with Folders.
%            Installed   (1,1) logical  the root is on the path, which
%                                       is all a USER needs.
%            Developer   (1,1) logical  every developer folder is too.
%            Missing     (1,:) string   folders this tree does not have.
%            SavedStale  (1,:) string   entries in the SAVED path under
%                                       this root that no longer exist.
%            DataPresent (1,1) logical  data/ is there; the coastline,
%                                       colour tables and sample
%                                       topography are read from it.
%            DocsBuilt   (1,1) logical  docs/html has pages, so
%                                       `doc geoMap` resolves.
%
%          ONE OUTPUT WITH TWO TYPES IS NOT IDEAL, and it is the price of
%          keeping one entry point.
%
%     It PRINTS the data step - the plan with sizes, then what was fetched,
%     found or skipped - unless Fetch is "none" and MovePool is false. The
%     no-printing rule is about +geo, which this file is not in.
%
%   ACCURACY
%     Exact: a folder is on the path or it is not, a file has the
%     recorded SHA-256 or it has not. Every field of the CHECK report is
%     read at the moment it is asked; none is inferred from another.
%
%   ERRORS
%     Argument validation:
%       geo:setup:ConflictingActions  - Check and Uninstall in one call,
%                                       or Uninstall with Fetch, DataPool
%                                       or MovePool. Opposite intentions;
%                                       neither wins by precedence.
%       geo:setup:CheckChangesNothing - Check with Save, Fetch, DataPool
%                                       or MovePool. Check writes nothing,
%                                       so a request to write is a
%                                       misunderstanding worth naming.
%     Install:
%       geo:setup:MissingFolder       - a folder the project needs is
%                                       absent: this is not a geoMap tree
%     Save:
%       geo:setup:PathNotSaved        - SAVEPATH refused, usually because
%                                       pathdef.m is not writable by this
%                                       user
%     Data (propagated from geo.dataFolder and geo.fetchData):
%       geo:dataFolder:NotAFolder     - DataPool is not a folder
%       geo:fetchData:DownloadFailed  - a download failed
%       geo:fetchData:FileMissing     - a download lacked a listed file
%       geo:fetchData:DigestMismatch  - a file is not the recorded one
%
%   WARNINGS
%     geo:setup:NoDataPool  - no pool is set (or only the old geoMap
%                             preference, which is read and never written
%                             into): the fetch, or the move, is skipped.
%
%   EXAMPLE
%     addpath(pwd);
%     geoMapSetup(DataPool = "E:\DATAPOOL");
%     geoMapSetup(Check = true);
%
%   LIMITATIONS
%     UNINSTALL REMOVES THIS TREE FROM THE PATH AND DELETES NOTHING: not
%     the clone, not the pool, not the preference astrobayer/dataPool,
%     which every astrobayer toolbox shares. Delete the clone yourself.
%
%     THE SAVING AND DOWNLOADING BRANCHES ARE NOT EXERCISED FOR REAL BY
%     THE SUITE, deliberately. A test that saved would rewrite the path of
%     the machine measuring it (`VALIDATION_GUIDE` Part 10), and a test
%     that downloaded would measure a server. Every suite call passes
%     Save = false, which TestStage0_instruments checks in the suite's own
%     source, and the fetch runs against an injected Downloader into a
%     scratch pool.
%
%     Developer harnesses (CI, buildfile, gates.sh) call
%     geoMapSetup(Save = false, Fetch = "none"): they need the path and
%     nothing else, and a CI job that saved a runner's path or pulled
%     1.1 GB on every run would be a defect.
%
%   See also GEO.DATAFOLDER, GEO.FETCHDATA, RUNGEOMAPTESTS, GEOMAPAUDIT,
%   BUILD_HELP, GEOMAPDEVROOT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 28-Nov-2026 | Claude Opus 5.5 (Anthropic)

arguments
    % SAVE IS EMPTY BY DEFAULT (R5), so an omission is distinguishable
    % from a choice: an install or uninstall that omits it saves, and a
    % Check that omits it is fine - while a Check that ASKS to save is
    % refused rather than silently ignored.
    options.Save logical {mustBeScalarOrEmpty} = logical.empty
    options.Fetch (1,1) string {mustBeMember(options.Fetch, ...
        ["" "all" "none"])} = ""
    options.DataPool (1,1) string = ""
    options.MovePool (1,1) logical = false
    options.Downloader function_handle = function_handle.empty
    options.Check (1,1) logical = false
    options.Uninstall (1,1) logical = false
end

% TWO STATEMENTS OF ONE FACT ARE REFUSED, NOT RESOLVED. Picking a winner
% by precedence would mean one of the two things the caller asked for
% silently did not happen, and they would have no way to tell which.
dataAsked = options.Fetch ~= "" || strlength(options.DataPool) > 0 ...
    || options.MovePool;
if options.Check && options.Uninstall
    error('geo:setup:ConflictingActions', ...
        ['Check and Uninstall are opposite intentions: one reports and ' ...
         'changes nothing, the other changes the path. Ask for one.']);
end
if options.Check && (~isempty(options.Save) || dataAsked)
    error('geo:setup:CheckChangesNothing', ...
        ['Check writes nothing - not the path, not the pool - so there ' ...
         'is nothing for Save, Fetch, DataPool or MovePool to do. Run ' ...
         'geoMapSetup(Check = true) to see the state, then geoMapSetup ' ...
         'to install.']);
end
if options.Uninstall && dataAsked
    error('geo:setup:ConflictingActions', ...
        ['Uninstall takes the toolbox off the path; Fetch, DataPool and ' ...
         'MovePool put data in place. Ask for one.']);
end
save = isempty(options.Save) || options.Save;

root = string(fileparts(mfilename('fullpath')));
names = geoMapSetup_developerFolders();

if options.Check
    out = geoMapSetup_check(root, names);
    if nargout == 0
        geoMapSetup_report(out);
        clear out
    end
    return
end

if options.Uninstall
    out = geoMapSetup_uninstall(root);
    if save
        geoMapSetup_save();
    end
    return
end

folders = root;
for n = names
    % SEPARATORS NORMALISED ONCE. The list above is written with "/"
    % so it reads as a path rather than as two facts; MATLAB accepts a
    % mixed separator on Windows, but a path printed in an error message
    % should not look like an accident.
    p = fullfile(root, replace(n, "/", filesep));
    if ~isfolder(p)
        error('geo:setup:MissingFolder', ...
            ['"%s" is missing from %s. This does not look like a geoMap ' ...
             'tree; check the working directory.'], n, root);
    end
    folders(end + 1) = p;                                   %#ok<AGROW>
end
addpath(folders{:});

if save
    geoMapSetup_save();
end

% THE DATA STEP COMES AFTER THE PATH, so a failed download leaves an
% installed toolbox and an error that names the source - not a toolbox
% that is not even on the path because a server was slow.
if strlength(options.DataPool) > 0
    geo.dataFolder(Set = options.DataPool);
end
fetch = options.Fetch;
if fetch == ""
    fetch = "all";
end
if options.MovePool || fetch == "all"
    pool = geoMapSetup_pool(options.DataPool);
    if pool ~= ""
        if options.MovePool
            geoMapSetup_move(pool);
        end
        if fetch == "all"
            geoMapSetup_fetch(pool, options.Downloader);
        end
    end
end
out = folders;
end

% ======================================================================
function pool = geoMapSetup_pool(given)
%GEOMAPSETUP_POOL  The pool to write into, or "" with a warning.
%   THE OLD PREFERENCE IS READ, NEVER WRITTEN INTO. geoMap/DataFolder
%   named a flat folder of files, not a pool, and creating ETOPO/2022
%   inside it would make a second pool nobody asked for.
try
    [pool, source] = geo.dataFolder(DataPool = given);
catch err
    if err.identifier ~= "geo:dataFolder:NotConfigured"
        rethrow(err);
    end
    pool = "";
    source = "";
end
if pool == "" || source == "geoMap/DataFolder"
    warning('geo:setup:NoDataPool', ...
        ['No data pool is set, so geoMap''s data (about 1.1 GB) was not ' ...
         'fetched and nothing was moved. Set the pool once - the ' ...
         'environment variable DATAPOOL, or geoMapSetup(DataPool = ' ...
         '"<folder>") - and run geoMapSetup again.']);
    pool = "";
end
end

% ======================================================================
function geoMapSetup_fetch(pool, downloader)
%GEOMAPSETUP_FETCH  Sizes first, then the download, then what happened.
args = {"DataPool", pool};
if ~isempty(downloader)
    args = [args {"Downloader", downloader}];
end
plan = geo.fetchData(args{:}, DryRun = true);
wanted = plan.Status == "wanted";
fprintf('\ngeoMap data, pool %s\n', pool);
for k = 1:height(plan)
    fprintf('  %-24s %5d MB  %s\n', plan.Id(k), plan.MB(k), ...
        geoMapSetup_tick(wanted(k), 'to fetch', 'present (SHA-256 checked)'));
end
if ~any(wanted)
    fprintf('  nothing to fetch\n\n');
    return
end
fprintf('  fetching %d MB into %s ...\n', sum(plan.MB(wanted)), pool);
done = geo.fetchData(args{:}, Ids = plan.Id(wanted)');
for k = 1:height(done)
    fprintf('  %-24s %s -> %s\n', done.Id(k), done.Status(k), done.Folder(k));
end
fprintf('\n');
end

% ======================================================================
function geoMapSetup_move(pool)
%GEOMAPSETUP_MOVE  MovePool: legacy places into product folders.
%   A FILE IS MOVED ONLY TO WHERE GEO.DATAFOLDER WOULD LOOK FOR IT. The
%   destination of each name comes from geo.dataFolder(File = ...,
%   Legacy = false), so this and the reader cannot disagree on it. A name
%   no product claims (Blue Marble, a .mat) is left where it is, and a
%   file the product folder already has is never overwritten.
places = fullfile(pool, "geoMap");
if ispref("geoMap", "DataFolder")
    places(end + 1) = string(getpref("geoMap", "DataFolder"));
end
moved = 0;
kept = 0;
for place = places
    if ~isfolder(place)
        continue
    end
    d = dir(place);
    d = d(~[d.isdir]);
    for j = 1:numel(d)
        name = string(d(j).name);
        try
            dest = geo.dataFolder(File = name, DataPool = pool, Legacy = false);
        catch err
            if err.identifier == "geo:dataFolder:UnknownFile"
                continue
            end
            rethrow(err);
        end
        if isfile(dest)
            kept = kept + 1;
            continue
        end
        if ~isfolder(fileparts(dest))
            mkdir(fileparts(dest));
        end
        movefile(fullfile(place, name), dest);
        moved = moved + 1;
    end
end
fprintf(['\ngeoMap MovePool: %d file(s) moved into the product folders ' ...
    'of %s; %d left in place because their product folder has them\n'], ...
    moved, pool, kept);
end

% ======================================================================
function geoMapSetup_save()
%GEOMAPSETUP_SAVE  SAVEPATH, with its return code translated.
%   D-057. SAVEPATH REPORTS THROUGH A RETURN CODE, which R4 forbids this
%   project from passing on: a status is useful only if the caller checks
%   it, and in practice nobody does. It is translated here, once, at the
%   boundary - the same discharge MISRA D.4.7 asks for - so a failure to
%   save is an error with nothing returned rather than a zero somebody
%   ignored and a path that quietly did not survive the restart.
%
%   ONE COPY, USED BY BOTH INSTALL AND UNINSTALL. An uninstall that could
%   not write the saved path must fail exactly as loudly as an install
%   that could not, and for the same reason: the session says one thing
%   and the next session will say another.
if savepath ~= 0
    error('geo:setup:PathNotSaved', ...
        ['The path was changed for this session, but SAVEPATH could ' ...
         'not write it: %s is not writable by this user. Run MATLAB ' ...
         'as an administrator, or set USERPATH to a folder you own, ' ...
         'or drop Save and call geoMapSetup from startup.m instead.'], ...
        which('pathdef'));
end
end

% ======================================================================
function removed = geoMapSetup_uninstall(root)
%GEOMAPSETUP_UNINSTALL  Take this tree off the path, and only this tree.
%   IT REMOVES BY LOCATION, NOT BY LIST. Removing exactly what
%   GEOMAPSETUP adds would leave behind anything a test harness added -
%   dev/gallery, for one, which TestG6 puts on the path itself - and
%   leaving one folder of a toolbox on the path is worse than leaving
%   all of it, because what remains resolves and the rest does not.
%
%   AND ONLY AT OR UNDER THIS ROOT. A second geoMap clone elsewhere is
%   somebody's working copy; this function has no business deciding it
%   should go. CHECK reports that it is there.
entries = string(strsplit(path, pathsep));
entries = entries(strlength(entries) > 0);
% Compared as folders, not as text: a trailing separator or a different
% case on Windows would otherwise make an entry look unrelated.
mine = arrayfun(@(e) geoMapSetup_isUnder(e, root), entries);
removed = entries(mine);
if ~isempty(removed)
    rmpath(removed{:});
end
end

% ======================================================================
function tf = geoMapSetup_isUnder(entry, root)
%GEOMAPSETUP_ISUNDER  Is ENTRY the folder ROOT, or inside it?
e = string(strip(entry, "right", filesep));
r = string(strip(root, "right", filesep));
if ispc
    e = lower(e); r = lower(r);
end
tf = e == r || startsWith(e, r + filesep);
end

% ======================================================================
function R = geoMapSetup_check(root, names)
%GEOMAPSETUP_CHECK  Report the installation. Reads; never writes.
R = struct();
R.Root = root;

% THE VERSION IS ASKED FOR, AND SO IS WHERE THE ANSWER CAME FROM. A
% second clone on the path answers this call and looks completely
% normal; the file behind the answer is the only thing that gives it
% away, so it is reported beside the number rather than checked and
% discarded (R3).
R.Version = "";
R.VersionFile = "";
try
    v = geo.version();
    R.Version = v.String;
    R.VersionFile = string(v.File);
catch
    % +geo is not reachable. Not an error: it is the answer to
    % "is this installed", and the caller asked.
end
R.Shadowed = R.VersionFile ~= "" && ...
    ~geoMapSetup_isUnder(R.VersionFile, root);

wanted = root;
for n = names
    wanted(end + 1) = fullfile(root, replace(n, "/", filesep)); %#ok<AGROW>
end
R.Folders = wanted;
R.Missing = wanted(~arrayfun(@isfolder, wanted));

entries = string(strsplit(path, pathsep));
R.OnPath = arrayfun(@(w) any(arrayfun(@(e) ...
    geoMapSetup_sameFolder(e, w), entries)), wanted);
R.Installed = R.OnPath(1);
R.Developer = all(R.OnPath);

% THE SAVED PATH IS A DIFFERENT FACT FROM THE SESSION PATH, and it is
% the one that outlives the session. PV-221 moved four folders and every
% later MATLAB start warned about them; nothing in the toolbox could
% say so, because nothing had ever looked.
saved = string(strsplit(pathdef(), pathsep));
saved = saved(strlength(saved) > 0);
underRoot = arrayfun(@(e) geoMapSetup_isUnder(e, root), saved);
R.SavedStale = saved(underRoot & ~arrayfun(@isfolder, saved));

R.DataPresent = isfolder(fullfile(root, "data"));
R.DocsBuilt = ~isempty(dir(fullfile(root, "docs", "html", "geo_*.html")));
end

% ======================================================================
function tf = geoMapSetup_sameFolder(a, b)
%GEOMAPSETUP_SAMEFOLDER  Two path entries naming one folder.
a = string(strip(a, "right", filesep));
b = string(strip(b, "right", filesep));
if ispc
    a = lower(a); b = lower(b);
end
tf = a == b;
end

% ======================================================================
function geoMapSetup_report(R)
%GEOMAPSETUP_REPORT  Print the check, when nothing was asked for.
%   PRINTING IS THE POINT OF A CHECK RUN AT THE PROMPT, and it happens
%   only when NARGOUT is zero, so a caller that wants the struct gets the
%   struct and no output. The no-printing rule is about +geo, which this
%   file is not in - a user typing geoMapSetup(Check = true) is asking to
%   be told something.
fprintf('\ngeoMap installation check\n');
fprintf('  root         %s\n', R.Root);
if R.Version == ""
    fprintf('  version      NOT REACHABLE - +geo is not on the path\n');
else
    fprintf('  version      %s\n', R.Version);
end
fprintf('  toolbox      %s\n', geoMapSetup_tick(R.Installed, ...
    'on the path', 'NOT on the path - run geoMapSetup'));
fprintf('  developer    %s\n', geoMapSetup_tick(R.Developer, ...
    'all four folders on the path', 'incomplete'));
for k = 1:numel(R.Folders)
    fprintf('     %-5s %s\n', ...
        string(geoMapSetup_tick(R.OnPath(k), 'yes', 'NO')), R.Folders(k));
end
fprintf('  data/        %s\n', geoMapSetup_tick(R.DataPresent, ...
    'present', 'MISSING - coastlines and colour tables live there'));
fprintf('  docs/html    %s\n', geoMapSetup_tick(R.DocsBuilt, ...
    'built - `doc geoMap` resolves', ...
    'NOT built - run build_help in dev/docbuild'));
if ~isempty(R.Missing)
    fprintf('  MISSING FOLDERS\n');
    fprintf('     %s\n', R.Missing);
end
if R.Shadowed
    fprintf(['  SHADOWED     another geoMap answers first:\n' ...
             '     %s\n' ...
             '     Two clones on one path is the defect that looks ' ...
             'like a wrong result.\n'], R.VersionFile);
end
if ~isempty(R.SavedStale)
    fprintf(['  SAVED PATH   %d entr(y/ies) no longer exist and MATLAB ' ...
             'warns at every start:\n'], numel(R.SavedStale));
    fprintf('     %s\n', R.SavedStale);
    fprintf(['     Clear them with:  geoMapSetup(Uninstall = true, ' ...
             'Save = true)\n                       then:  ' ...
             'geoMapSetup(Save = true)\n']);
end
fprintf('\n');
end

% ======================================================================
function s = geoMapSetup_tick(tf, yes, no)
if tf, s = yes; else, s = no; end
end

% ======================================================================
function names = geoMapSetup_developerFolders()
%GEOMAPSETUP_DEVELOPERFOLDERS  The folders a DEVELOPER needs, and only.
%   THE ONE LIST. PV-126 made this file the single path authority after
%   six copies had grown across ci.yml, gates.sh and buildfile.m; the
%   audit then grew a seventh of its own to decide what a user does NOT
%   receive. It reads this instead.
%
%   The distinction the list encodes is the whole of the closure rule: a
%   USER clones the repository and puts the ROOT on the path, which
%   resolves +geo and nothing else. Everything named here is on the path
%   only because a developer ran this function. So +geo may not call
%   into any of it - not because a package archive omits the file, but
%   because the user's path does (PV-127, re-derived for git
%   distribution at F.6).
%
%   SINCE PV-221 THE DISTINCTION IS ALSO VISIBLE IN THE TREE. Everything
%   on this list lives under dev/, and everything a user needs lives at
%   the root, so "what does a user receive" is answerable by looking
%   rather than by reading this function. The rule did not change; the
%   layout stopped contradicting it.
%
%   THE PATHS ARE RELATIVE TO THE ROOT, NOT BARE NAMES. PV-221 moved
%   the development tree under dev/, and this is the ONE place in
%   MATLAB code that writes that folder's name: GEOMAPDEVROOT reads it
%   back off its own location instead of restating it, and every other
%   caller asks GEOMAPDEVROOT. This function cannot do the same,
%   because it is what puts GEOMAPDEVROOT on the path.
names = ["dev/tests" "dev/tools" "dev/records" "dev/docbuild"];
end
