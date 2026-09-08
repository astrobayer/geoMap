function folders = geoMapSetup(options)
%GEOMAPSETUP  Put every geoMap folder on the path, from one list.
%
%   SYNTAX
%     GEOMAPSETUP()
%     folders = GEOMAPSETUP()
%     folders = GEOMAPSETUP(Save = true)
%
%   DESCRIPTION
%     Adds the toolbox root and the four developer folders under dev/
%     - the suite, the tools, the records and the documentation
%     builder - to the MATLAB path, and returns the list.
%
%     WHY THIS EXISTS. The same path list was written out in SIX places:
%     once in .github/workflows/ci.yml, twice in tools/gates.sh and three
%     times in buildfile.m. Adding docbuild/ at Stage F meant the new
%     tests passed locally and would have failed on CI, because the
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
%   OPTIONS
%     Save   false   Write the path with SAVEPATH so it survives a
%                    MATLAB restart. OFF by default: saving is a change
%                    to the MACHINE, not to the session, and a function
%                    that reconfigures a machine without being asked is
%                    the surprise this option exists to remove, not to
%                    create.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     folders  (1,:) string  The folders added, in the order added.
%
%   ACCURACY
%     Exact: a folder is on the path or it is not.
%
%   ERRORS
%     geo:setup:MissingFolder - a folder the project needs is absent,
%                               which means this is not a geoMap tree
%     geo:setup:PathNotSaved  - Save was asked for and SAVEPATH
%                               refused, usually because pathdef.m
%                               is not writable by this user
%
%   EXAMPLE
%     addpath(pwd);
%     geoMapSetup;
%
%   LIMITATIONS
%     It adds folders and does not remove them. It saves the path only
%     when asked (D-057); a session that wants the toolbox permanently
%     without thinking about the path should use MATLAB's own Add-On
%     installation, which manages it and makes an explicit SAVEPATH a
%     second authority.
%
%     THE SAVING BRANCH IS NOT EXERCISED BY THE SUITE, deliberately. A
%     test that ran it would rewrite the path of the machine measuring
%     it, which `VALIDATION_GUIDE` Part 10 forbids, and a test that
%     saved and restored would still leave the machine reconfigured if
%     it died in between. What IS covered is that the default does not
%     save, and that the refusal is translated rather than returned as
%     a status. Covering the branch itself needs a writable-pathdef
%     capability probe and a restore helper, which is more machinery
%     than one option is worth until something depends on it.
%
%   See also RUNGEOMAPTESTS, GEOMAPAUDIT, BUILD_HELP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 20-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    % LOGICAL, and false. R5's idiom does not apply here: there is no
    % value this function could have assumed, because saving and not
    % saving are both complete answers and only the caller knows which
    % they meant. What R5 does demand is that the quiet one is the one
    % that changes nothing outside the session.
    options.Save (1,1) logical = false
end

root = string(fileparts(mfilename('fullpath')));
names = geoMapSetup_developerFolders();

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
    % D-057. SAVEPATH REPORTS THROUGH A RETURN CODE, which R4 forbids
    % this project from passing on: a status is useful only if the
    % caller checks it, and in practice nobody does. It is translated
    % here, once, at the boundary - the same discharge MISRA D.4.7 asks
    % for - so a failure to save is an error with nothing returned
    % rather than a zero somebody ignored and a path that quietly did
    % not survive the restart.
    if savepath ~= 0
        error('geo:setup:PathNotSaved', ...
            ['The folders are on the path for this session, but ' ...
             'SAVEPATH could not write them: %s is not writable by ' ...
             'this user. Run MATLAB as an administrator, or set ' ...
             'USERPATH to a folder you own, or drop Save and call ' ...
             'geoMapSetup from startup.m instead.'], which('pathdef'));
    end
end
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
