function out = geoMapSetup(options)
%GEOMAPSETUP  Install, check or uninstall geoMap, from one list.
%
%   SYNTAX
%     GEOMAPSETUP()
%     folders = GEOMAPSETUP()
%     folders = GEOMAPSETUP(Save = true)
%     GEOMAPSETUP(Check = true)
%     report  = GEOMAPSETUP(Check = true)
%     removed = GEOMAPSETUP(Uninstall = true)
%     removed = GEOMAPSETUP(Uninstall = true, Save = true)
%
%   DESCRIPTION
%     Adds the toolbox root and the four developer folders under dev/
%     - the suite, the tools, the records and the documentation
%     builder - to the MATLAB path, and returns the list.
%
%     WHY THIS EXISTS. The same path list was written out in SIX places:
%     once in .github/workflows/ci.yml, twice in dev/tools/gates.sh and
%     three times in buildfile.m. Adding docbuild/ at Stage F meant the
%     new tests passed locally and would have failed on CI, because the
%     copies had no way of learning about each other - F6, in the one
%     part of the project the audit's duplicate-local check cannot see,
%     since two of the copies are not MATLAB.
%
%     A LIST IN SIX PLACES IS A LIST THAT WILL DIFFER. This is the one
%     place. Callers do `addpath(pwd); geoMapSetup;` - pwd is the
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
%     THE DATA POOL. The install and CHECK both end with the data block
%     of docs/DATA_POOL.md section 5: for every third-party product geoMap
%     reads (ETOPO 2022, Natural Earth, GSHHG), [ok] or [missing], and for
%     a missing one where to download it, which files, and the folder
%     below the pool they go to, as they are downloaded (the .zip files
%     stay .zip: geo.readCoastline opens them). geoMap downloads nothing,
%     and missing data never make the setup fail.
%
%     WHAT CHECK IS FOR. A path is easy to get subtly wrong and hard to
%     see: a second clone shadowing the first, a saved path naming
%     folders that a reorganisation moved, a docs/html that was never
%     built so `doc geoMap` opens nothing. CHECK MEASURES rather than
%     assumes - it reports where geo.version actually resolved from, not
%     where it should have - and it changes nothing, so it is safe to
%     run when something is already wrong.
%
%   OPTIONS
%     Save       false   Write the path with SAVEPATH so the result
%                        survives a MATLAB restart - for an install and
%                        for an uninstall alike. OFF by default: saving
%                        is a change to the MACHINE, not to the session,
%                        and a function that reconfigures a machine
%                        without being asked is the surprise this option
%                        exists to remove, not to create.
%     Check      false   Report the installation and change NOTHING: no
%                        folder is added, none removed, the saved path
%                        is not written. Prints the report when nothing
%                        is asked for; returns it when something is.
%     Uninstall  false   Remove this tree from the MATLAB path. Only
%                        entries at or under THIS FILE'S root are
%                        touched, so a second geoMap elsewhere on the
%                        path is left alone - and CHECK will tell you it
%                        is there.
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
%            DocsBuilt   (1,1) logical  docs/html has pages, so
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
%       geo:setup:CheckChangesNothing - Check with Save. Check writes
%                                       nothing, so a request to save
%                                       what it wrote is a
%                                       misunderstanding worth naming.
%     Install:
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
%     addpath(pwd);
%     geoMapSetup;
%     geoMapSetup(Check = true);
%
%   LIMITATIONS
%     UNINSTALL REMOVES THIS TREE FROM THE PATH AND DELETES NOTHING. It
%     does not remove the clone, the pool preference astrobayer/dataPool
%     (shared by every astrobayer toolbox), or anything MATLAB's Add-On
%     manager installed - those are three different owners, and a
%     function that reached into all of them would be the surprise this
%     file exists to avoid. Delete the clone yourself. geoMap 2.x's
%     preference geoMap/DataFolder is not read since 3.0.0; remove it
%     with rmpref("geoMap", "DataFolder") if you set one.
%
%     THE SAVING BRANCH IS NOT EXERCISED BY THE SUITE, deliberately. A
%     test that ran it would rewrite the path of the machine measuring
%     it, which `VALIDATION_GUIDE` Part 10 forbids, and a test that
%     saved and restored would still leave the machine reconfigured if
%     it died in between. What IS covered is that the default does not
%     save, that Check does not either, and that the refusal is
%     translated rather than returned as a status.
%
%   See also RUNGEOMAPTESTS, GEOMAPAUDIT, BUILD_HELP, GEOMAPDEVROOT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 08-Sep-2026 | Claude Opus 5 (Anthropic)

arguments
    % LOGICAL, and false. R5's idiom does not apply here: there is no
    % value this function could have assumed, because saving and not
    % saving are both complete answers and only the caller knows which
    % they meant. What R5 does demand is that the quiet one is the one
    % that changes nothing outside the session. The same argument makes
    % Check and Uninstall default false: doing nothing to the machine is
    % the answer that cannot surprise anybody.
    options.Save (1,1) logical = false
    options.Check (1,1) logical = false
    options.Uninstall (1,1) logical = false
end

% TWO STATEMENTS OF ONE FACT ARE REFUSED, NOT RESOLVED. Picking a winner
% by precedence would mean one of the two things the caller asked for
% silently did not happen, and they would have no way to tell which.
if options.Check && options.Uninstall
    error('geo:setup:ConflictingActions', ...
        ['Check and Uninstall are opposite intentions: one reports and ' ...
         'changes nothing, the other changes the path. Ask for one.']);
end
if options.Check && options.Save
    error('geo:setup:CheckChangesNothing', ...
        ['Check writes nothing to the path, so there is nothing for ' ...
         'Save to write out. Run geoMapSetup(Check = true) to see the ' ...
         'state, then geoMapSetup(Save = true) if you want it kept.']);
end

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
    if options.Save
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

if options.Save
    geoMapSetup_save();
end
% THE DATA BLOCK (docs/DATA_POOL.md section 5, item 3): what the pool holds
% of the products geoMap reads, and for each missing one where to get it
% and where it goes. Printed only when nobody takes the output, so a caller
% that wants the folder list gets it quietly. Missing data never fail here.
if nargout == 0
    fprintf('%s\n', geo.internal.dataReport());
else
    out = folders;
end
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
% Check adds nothing to the path, so the data block is asked for only when
% the toolbox is reachable; otherwise the report says why it is absent.
if strlength(R.Version) > 0
    fprintf('\n%s\n\n', geo.internal.dataReport());
else
    fprintf('\n  data pool    not checked: +geo is not on the path\n\n');
end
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
