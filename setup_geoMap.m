function out = setup_geoMap(options)
%SETUP_GEOMAP  Install, check or uninstall geoMap, from one list.
%
%   SYNTAX
%     SETUP_GEOMAP()
%     folders = SETUP_GEOMAP()
%     folders = SETUP_GEOMAP(Save = false)
%     SETUP_GEOMAP(DataPool = folder)
%     SETUP_GEOMAP(Check = true)
%     report  = SETUP_GEOMAP(Check = true)
%     removed = SETUP_GEOMAP(Uninstall = true)
%     removed = SETUP_GEOMAP(Uninstall = true, Save = false)
%
%   DESCRIPTION
%     Adds the toolbox root and the four developer folders under dev/
%     - the suite, the tools, the records and the documentation
%     builder - to the MATLAB path, SAVES the path, and returns the list.
%
%     THE ONLY SETUP OF THIS REPOSITORY, named after it as in every
%     astrobayer toolbox (docs/DATA_POOL.md section 5, D-078; it was
%     geoMapSetup through 3.1.4). It downloads nothing, creates no data
%     folder and stores no data location.
%
%     WHAT AN INSTALL DOES, IN ORDER. (1) It checks the MATLAB release
%     against the one info.xml names and the toolboxes geoMap needs -
%     none, base MATLAB only. A toolbox that is missing or too old is
%     never fetched or set up from here: the setup stops, names the
%     repository to clone and the setup to run first, and has changed
%     nothing. (2) It adds the folders and saves the path. (3) It prints
%     the data block.
%
%     WHY THIS EXISTS. The same path list was written out in SIX places:
%     once in .github/workflows/ci.yml, twice in tools/gates.sh and
%     three times in buildfile.m. Adding docbuild/ at Stage F meant the
%     new tests passed locally and would have failed on CI, because the
%     copies had no way of learning about each other - F6, in the one
%     part of the project the audit's duplicate-local check cannot see,
%     since two of the copies are not MATLAB.
%
%     A LIST IN SIX PLACES IS A LIST THAT WILL DIFFER. This is the one
%     place. Callers do `addpath(pwd); setup_geoMap;` - pwd is the
%     repository root in every context that needs this - and the folders
%     are then resolved from THIS FILE's location, so the result does
%     not depend on the working directory afterwards.
%
%     CHECK AND UNINSTALL LIVE HERE FOR THE SAME REASON (PV-222). Both
%     have to know exactly what an install put where, and a second
%     function that knew it would be a second authority on the same
%     fact - which is the defect this file was created to remove. An
%     uninstaller written from memory of what the installer does is the
%     one that leaves something behind.
%
%     THE DATA BLOCK. The install and CHECK both end with the data block
%     of docs/DATA_POOL.md section 5: for every third-party product geoMap
%     reads (ETOPO 2022, Natural Earth, GSHHG), where to download it,
%     which files, and the folder below a data folder of your choice
%     where they are expected, as they are downloaded (the .zip files
%     stay .zip: geo.readCoastline opens them). Given DataPool it also
%     says [ok] or [missing] per product. NOTHING LOOKS A DATA FOLDER UP:
%     no environment variable and no preference is read here, and the
%     folder you name is inspected only - not created, not stored.
%     Missing data never make the setup fail.
%
%     WHAT CHECK IS FOR. A path is easy to get subtly wrong and hard to
%     see: a second clone shadowing the first, a saved path naming
%     folders that a reorganisation moved, a html that was never
%     built so `doc geoMap` opens nothing. CHECK MEASURES rather than
%     assumes - it reports where geo.version actually resolved from, not
%     where it should have - and it changes nothing, so it is safe to
%     run when something is already wrong.
%
%   OPTIONS
%     Save       true    Write the path with SAVEPATH so the result
%                        survives a MATLAB restart - for an install and
%                        for an uninstall alike. ON by default since
%                        4.0.0, as in every astrobayer setup (D-078): a
%                        setup is run to have the toolbox in every later
%                        session. Save = false changes this session only
%                        and writes nothing; CI, the test entry point
%                        and every test pass it.
%     DataPool   ""      The ABSOLUTE path of an existing data folder.
%                        The data block of an install or a check then
%                        says [ok] or [missing] per product below it.
%                        Without it the block lists the products only.
%     Check      false   Report the installation and change NOTHING: no
%                        folder is added, none removed, the saved path
%                        is not written. Prints the report when nothing
%                        is asked for; returns it when something is.
%     Uninstall  false   Remove this tree from the MATLAB path. Only
%                        entries at or under THIS FILE'S root are
%                        touched, so a second geoMap elsewhere on the
%                        path is left alone - and CHECK will tell you it
%                        is there.
%     FileID     -1      File identifier from fopen the printed report also
%                        goes to (-1: none), through geo.internal.logbook
%                        (ci-admin R8).
%     ShowOnScreen true  Print the report on screen.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     out  For the default call: (1,:) string, the folders added, in the
%          order added.
%          For Uninstall: (1,:) string, the folders removed. Empty means
%          there was nothing of this tree on the path, which is a result
%          and not an error.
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
%                                       A reorganisation leaves these
%                                       behind and every later MATLAB
%                                       start warns about them.
%            DataPresent (1,1) logical  data/ is there; the coastline,
%                                       colour tables and sample
%                                       topography are read from it.
%            DocsBuilt   (1,1) logical  html has pages, so
%                                       `doc geoMap` resolves.
%
%          ONE OUTPUT WITH TWO TYPES IS NOT IDEAL, and it is the price of
%          keeping one entry point. The alternative was a second public
%          function, which would be a second thing to remember and a
%          second place that knows where the toolbox lives.
%
%   ACCURACY
%     Exact: a folder is on the path or it is not. Every field of the
%     CHECK report is read from the session or from the file system at
%     the moment it is asked; none is inferred from another.
%
%   ERRORS
%     Argument validation:
%       geo:setup:ConflictingActions  - Check and Uninstall in one call.
%                                       They are opposite intentions and
%                                       neither wins by precedence.
%       geo:setup:CheckChangesNothing - Check with Save = true. Check
%                                       writes nothing, so a request to
%                                       save what it wrote is a
%                                       misunderstanding worth naming.
%       geo:setup:PathNotAbsolute     - DataPool is a relative path. It
%                                       is refused, not resolved against
%                                       the current folder.
%       geo:setup:PoolNotAFolder      - DataPool is not an existing
%                                       folder. The setup creates none.
%     Install:
%       geo:setup:MatlabTooOld        - this MATLAB is older than the
%                                       release info.xml names
%       geo:setup:MissingDependency   - a toolbox geoMap needs is not on
%                                       the path or below its minimum
%                                       version (geoMap needs none; the
%                                       check is every astrobayer
%                                       setup's)
%       geo:setup:MissingFolder       - a folder the project needs is
%                                       absent, which means this is not
%                                       a geoMap tree
%     Save:
%       geo:setup:PathNotSaved        - Save was asked for and SAVEPATH
%                                       refused, usually because
%                                       pathdef.m is not writable by
%                                       this user
%
%   EXAMPLE
%     setup_geoMap(Save = false);
%     setup_geoMap(Check = true);
%
%   LIMITATIONS
%     UNINSTALL REMOVES THIS TREE FROM THE PATH AND DELETES NOTHING. It
%     does not remove the clone or anything MATLAB's Add-On manager
%     installed - those are different owners, and a function that
%     reached into them would be the surprise this file exists to avoid.
%     Delete the clone yourself. The preferences astrobayer/dataPool and
%     geoMap/DataFolder are read by nothing since 4.0.0; remove them with
%     rmpref if you set one.
%
%     THE REAL SAVEPATH IS NOT EXERCISED BY THE SUITE, deliberately. A
%     test that ran it would rewrite the path of the machine measuring
%     it, which `VALIDATION_GUIDE` Part 10 forbids. The suite puts a stub
%     SAVEPATH first on the path and asserts on that: the default calls
%     it once, Save = false and Check never, and its refusal is
%     translated rather than returned as a status.
%
%     THE DEPENDENCY CHECK'S ERROR PATH IS NOT EXERCISED HERE: geoMap's
%     table is empty. odeSuite's tests/tSetup.m tests the same function
%     on stub rows.
%
%   See also RUNTEST_GEOMAP, GEOMAPAUDIT, BUILD_HELP, GEOMAPDEVROOT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 08-Sep-2026 | Claude Opus 5 (Anthropic)
%   geoMap v2.0 | 11-Dec-2026 | Claude Fable 5.2 (Anthropic): renamed,
%   Save on by default, DataPool, release and dependency check (4.0.0,
%   D-078)

arguments
    % EMPTY MEANS "NOT SAID" (R5), and not said is TRUE since 4.0.0: the
    % owner's ruling for every astrobayer setup (D-078, 11-Dec-2026) is
    % that a setup saves the path unless told not to. The empty default
    % is what keeps Check able to refuse an EXPLICIT Save = true while a
    % bare Check, which saves nothing, stays legal. Check and Uninstall
    % default false: doing nothing else to the machine is the answer
    % that cannot surprise anybody.
    options.Save logical {mustBeScalarOrEmpty} = logical.empty
    options.DataPool (1,1) string = ""
    options.Check (1,1) logical = false
    options.Uninstall (1,1) logical = false
    options.FileID (1,1) double {mustBeInteger} = -1   % R8: where the report goes
    options.ShowOnScreen (1,1) logical = true
end
saveAsked = ~isempty(options.Save) && options.Save;
doSave = isempty(options.Save) || options.Save;

% TWO STATEMENTS OF ONE FACT ARE REFUSED, NOT RESOLVED. Picking a winner
% by precedence would mean one of the two things the caller asked for
% silently did not happen, and they would have no way to tell which.
if options.Check && options.Uninstall
    error('geo:setup:ConflictingActions', ...
        ['Check and Uninstall are opposite intentions: one reports and ' ...
         'changes nothing, the other changes the path. Ask for one.']);
end
if options.Check && saveAsked
    error('geo:setup:CheckChangesNothing', ...
        ['Check writes nothing to the path, so there is nothing for ' ...
         'Save to write out. Run setup_geoMap(Check = true) to see the ' ...
         'state, then setup_geoMap() if you want it kept.']);
end
pool = setup_geoMap_pool(options.DataPool);

root = string(fileparts(mfilename('fullpath')));
names = setup_geoMap_developerFolders();

if options.Check
    out = setup_geoMap_check(root, names);
    if nargout == 0
        setup_geoMap_report(out, pool, options);
        clear out
    end
    return
end

if options.Uninstall
    out = setup_geoMap_uninstall(root);
    if doSave
        setup_geoMap_save();
    end
    return
end

% BEFORE ANYTHING CHANGES: a refused setup has added and saved nothing.
setup_geoMap_release(root);
setup_geoMap_dependencies(setup_geoMap_needs());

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

if doSave
    setup_geoMap_save();
end
% THE DATA BLOCK (docs/DATA_POOL.md section 5, item 4): the products geoMap
% reads, where to get each and where it goes; with DataPool, whether it is
% there. Printed only when nobody takes the output, so a caller that wants
% the folder list gets it quietly. Missing data never fail here.
if nargout == 0
    setup_geoMap_say(options, '%s\n', geo.internal.dataReport(pool));
    setup_geoMap_say(options, 'Tests: runTest_geoMap (tier "fast"), runTest_geoMap("deep").\n');
else
    out = folders;
end
end

% ======================================================================
function setup_geoMap_save()
%SETUP_GEOMAP_SAVE  SAVEPATH, with its return code translated.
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
         'or pass Save = false and call setup_geoMap from startup.m.'], ...
        which('pathdef'));
end
end

% ======================================================================
function removed = setup_geoMap_uninstall(root)
%SETUP_GEOMAP_UNINSTALL  Take this tree off the path, and only this tree.
%   IT REMOVES BY LOCATION, NOT BY LIST. Removing exactly what
%   SETUP_GEOMAP adds would leave behind anything a test harness added -
%   examples/gallery, for one, which TestG6 puts on the path itself - and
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
mine = arrayfun(@(e) setup_geoMap_isUnder(e, root), entries);
removed = entries(mine);
if ~isempty(removed)
    rmpath(removed{:});
end
end

% ======================================================================
function tf = setup_geoMap_isUnder(entry, root)
%SETUP_GEOMAP_ISUNDER  Is ENTRY the folder ROOT, or inside it?
e = string(strip(entry, "right", filesep));
r = string(strip(root, "right", filesep));
if ispc
    e = lower(e); r = lower(r);
end
tf = e == r || startsWith(e, r + filesep);
end

% ======================================================================
function R = setup_geoMap_check(root, names)
%SETUP_GEOMAP_CHECK  Report the installation. Reads; never writes.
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
    ~setup_geoMap_isUnder(R.VersionFile, root);

wanted = root;
for n = names
    wanted(end + 1) = fullfile(root, replace(n, "/", filesep)); %#ok<AGROW>
end
R.Folders = wanted;
R.Missing = wanted(~arrayfun(@isfolder, wanted));

entries = string(strsplit(path, pathsep));
R.OnPath = arrayfun(@(w) any(arrayfun(@(e) ...
    setup_geoMap_sameFolder(e, w), entries)), wanted);
R.Installed = R.OnPath(1);
R.Developer = all(R.OnPath);

% THE SAVED PATH IS A DIFFERENT FACT FROM THE SESSION PATH, and it is
% the one that outlives the session. PV-221 moved four folders and every
% later MATLAB start warned about them; nothing in the toolbox could
% say so, because nothing had ever looked.
saved = string(strsplit(pathdef(), pathsep));
saved = saved(strlength(saved) > 0);
underRoot = arrayfun(@(e) setup_geoMap_isUnder(e, root), saved);
R.SavedStale = saved(underRoot & ~arrayfun(@isfolder, saved));

R.DataPresent = isfolder(fullfile(root, "data"));
R.DocsBuilt = ~isempty(dir(fullfile(root, "html", "geo_*.html")));
end

% ======================================================================
function tf = setup_geoMap_sameFolder(a, b)
%SETUP_GEOMAP_SAMEFOLDER  Two path entries naming one folder.
a = string(strip(a, "right", filesep));
b = string(strip(b, "right", filesep));
if ispc
    a = lower(a); b = lower(b);
end
tf = a == b;
end

% ======================================================================
function setup_geoMap_report(R, pool, options)
%SETUP_GEOMAP_REPORT  Print the check, when nothing was asked for.
%   PRINTING IS THE POINT OF A CHECK RUN AT THE PROMPT, and it happens
%   only when NARGOUT is zero, so a caller that wants the struct gets the
%   struct and no output. The no-printing rule is about +geo, which this
%   file is not in - a user typing setup_geoMap(Check = true) is asking to
%   be told something.
setup_geoMap_say(options, '\ngeoMap installation check\n');
setup_geoMap_say(options, '  root         %s\n', R.Root);
if R.Version == ""
    setup_geoMap_say(options, '  version      NOT REACHABLE - +geo is not on the path\n');
else
    setup_geoMap_say(options, '  version      %s\n', R.Version);
end
setup_geoMap_say(options, '  toolbox      %s\n', setup_geoMap_tick(R.Installed, ...
    'on the path', 'NOT on the path - run setup_geoMap'));
setup_geoMap_say(options, '  developer    %s\n', setup_geoMap_tick(R.Developer, ...
    'all four folders on the path', 'incomplete'));
for k = 1:numel(R.Folders)
    setup_geoMap_say(options, '     %-5s %s\n', ...
        string(setup_geoMap_tick(R.OnPath(k), 'yes', 'NO')), R.Folders(k));
end
setup_geoMap_say(options, '  data/        %s\n', setup_geoMap_tick(R.DataPresent, ...
    'present', 'MISSING - coastlines and colour tables live there'));
setup_geoMap_say(options, '  html    %s\n', setup_geoMap_tick(R.DocsBuilt, ...
    'built - `doc geoMap` resolves', ...
    'NOT built - run build_help in tools/docbuild'));
if ~isempty(R.Missing)
    setup_geoMap_say(options, '  MISSING FOLDERS\n');
    setup_geoMap_say(options, '     %s\n', R.Missing);
end
if R.Shadowed
    setup_geoMap_say(options, ['  SHADOWED     another geoMap answers first:\n' ...
             '     %s\n' ...
             '     Two clones on one path is the defect that looks ' ...
             'like a wrong result.\n'], R.VersionFile);
end
if ~isempty(R.SavedStale)
    setup_geoMap_say(options, ['  SAVED PATH   %d entr(y/ies) no longer exist and MATLAB ' ...
             'warns at every start:\n'], numel(R.SavedStale));
    setup_geoMap_say(options, '     %s\n', R.SavedStale);
    setup_geoMap_say(options, ['     Clear them with:  setup_geoMap(Uninstall = true)\n' ...
             '                       then:  setup_geoMap()\n']);
end
% Check adds nothing to the path, so the data block is asked for only when
% the toolbox is reachable; otherwise the report says why it is absent.
if strlength(R.Version) > 0
    setup_geoMap_say(options, '\n%s\n\n', geo.internal.dataReport(pool));
else
    setup_geoMap_say(options, '\n  data         not listed: +geo is not on the path\n\n');
end
end

% ======================================================================
function pool = setup_geoMap_pool(given)
%SETUP_GEOMAP_POOL  DataPool as given, "" when not; refused when unusable.
%   INSPECTED ONLY. A relative path is refused rather than resolved
%   against the current folder, and a folder that is not there is refused
%   rather than created (docs/DATA_POOL.md sections 1 and 5).
pool = given;
if strlength(pool) == 0
    return
end
if isempty(regexp(pool, '^([A-Za-z]:[\\/]|[\\/])', 'once'))
    error('geo:setup:PathNotAbsolute', ...
        ['DataPool must be an absolute path; "%s" is relative and is ' ...
         'not resolved against the current folder.'], pool);
end
if ~isfolder(pool)
    error('geo:setup:PoolNotAFolder', ...
        ['DataPool "%s" is not an existing folder. The setup creates ' ...
         'none: make it, or name the folder your data are in.'], pool);
end
end

% ======================================================================
function setup_geoMap_release(root)
%SETUP_GEOMAP_RELEASE  Refuse a MATLAB older than the one info.xml names.
%   THE RELEASE IS READ, NOT RESTATED: info.xml is where the toolbox
%   declares it, and a second literal here would be a second authority.
%   An info.xml without the element is not a reason to refuse anybody.
tok = regexp(fileread(fullfile(root, "info.xml")), ...
    '<matlabrelease>\s*(R\d{4}[ab])\s*</matlabrelease>', 'tokens', 'once');
if isempty(tok)
    return
end
if isMATLABReleaseOlderThan(tok{1})
    error('geo:setup:MatlabTooOld', ...
        'geoMap needs MATLAB %s or later; this is R%s.', ...
        tok{1}, version('-release'));
end
end

% ======================================================================
function rows = setup_geoMap_needs()
%SETUP_GEOMAP_NEEDS  The toolboxes geoMap needs: none (base MATLAB only).
%   One row per toolbox, the pattern of every astrobayer setup: its name,
%   a probe (a function whose presence on the path proves the toolbox is
%   set up and which returns its version as "X.Y.Z"), the lowest version
%   that works, the repository and its setup.
rows = struct('name', {}, 'probe', {}, 'minVersion', {}, ...
    'repository', {}, 'setup', {});
end

% ======================================================================
function setup_geoMap_dependencies(rows)
%SETUP_GEOMAP_DEPENDENCIES  One error naming every toolbox that fails.
%   Nothing is cloned, added to the path or set up from here (D-078).
lines = strings(1, 0);
for k = 1:numel(rows)
    if isempty(which(rows(k).probe))
        problem = sprintf("%s is not on the path", rows(k).name);
    else
        have = sscanf(char(string(feval(rows(k).probe))), '%d.%d.%d')';
        need = sscanf(char(rows(k).minVersion), '%d.%d.%d')';
        have(end + 1:3) = 0;
        need(end + 1:3) = 0;
        d = find(have ~= need, 1);
        if isempty(d) || have(d) > need(d)
            continue
        end
        problem = sprintf("%s is %d.%d.%d, %s or later is needed", ...
            rows(k).name, have, rows(k).minVersion);
    end
    lines = [lines, problem, sprintf("    clone %s and run %s there", ...
        rows(k).repository, rows(k).setup)];                %#ok<AGROW>
end
if ~isempty(lines)
    error('geo:setup:MissingDependency', ...
        ['geoMap needs toolboxes that are not set up. This setup ' ...
         'fetches and sets up nothing; do it yourself, then run ' ...
         'setup_geoMap again:\n  %s'], strjoin(lines, "\n  "));
end
end

% ======================================================================
function s = setup_geoMap_tick(tf, yes, no)
if tf, s = yes; else, s = no; end
end

% ======================================================================
function names = setup_geoMap_developerFolders()
%SETUP_GEOMAP_DEVELOPERFOLDERS  The folders a DEVELOPER needs, and only.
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
%   SINCE 4.1.1 THE TREE IS THE COMMON LAYOUT OF EVERY ASTROBAYER TOOLBOX
%   (ci-admin docs/REPO_LAYOUT.md): +geo, data, html, Contents.m, info.xml
%   and setup_geoMap are what a user needs; tests/, tools/ and docs/dev/
%   are what a developer needs. PV-221's dev/ folder is dissolved into
%   them. The rule did not change.
%
%   THE PATHS ARE RELATIVE TO THE ROOT, NOT BARE NAMES. This function
%   cannot ask GEOMAPDEVROOT, because it is what puts GEOMAPDEVROOT on
%   the path.
names = ["tests" "tools" "tools/docbuild" "docs/dev/records"];
end

% ======================================================================
function setup_geoMap_say(options, varargin)
%SETUP_GEOMAP_SAY  One piece of the report through geo.internal.logbook (R8).
%   From this file's folder, so that the package answers also when +geo is
%   not on the path (the check reports that case) or another geoMap
%   shadows it: the current folder comes first.
here = cd(fileparts(mfilename('fullpath')));
back = onCleanup(@() cd(here));
geo.internal.logbook(sprintf(varargin{:}), options.FileID, options.ShowOnScreen);
end
