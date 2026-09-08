function folder = dataFolder(options)
%GEO.DATAFOLDER  The one place this toolbox looks for data.
%
%   SYNTAX
%     FOLDER = GEO.DATAFOLDER()
%     FOLDER = GEO.DATAFOLDER(Set = PATH)
%     FOLDER = GEO.DATAFOLDER(Reset = true)
%
%   DESCRIPTION
%     Reports, sets or clears the folder holding the data files geoMap
%     reads: topography, coastlines, borders, imagery. **The repository
%     carries none of it and geoMap fetches none of it** (D-028); the
%     user provides the files and tells the toolbox where they are, once.
%
%     WHY THIS IS ONE FUNCTION AND WHY THAT MATTERS MORE THAN IT LOOKS.
%     `CODING_GUIDE` Part 9 is a worked example of this exact function
%     going wrong in a sibling project. The location lived in two private
%     helpers, each composing `<root>/data` from its own file path.
%     Neither could be moved, setting one surprised the other, and a user
%     who put their data on an external drive got seven tests reporting
%     as unexpected filters. The first repair deleted the two helpers
%     that WROTE the location and missed seven that READ it - including
%     an installer branch that would have fetched 700 MB back into the
%     toolbox tree for a user who had just moved their data away.
%
%     Two conclusions are taken from that here rather than rediscovered:
%     a sweep enumerates consumers by DATA FLOW and not by literal text,
%     and **nothing composes a data path from its own MFILENAME**.
%
%     THERE IS NO DEFAULT, AND THAT IS DELIBERATE. A default pointing
%     inside the toolbox tree is what turned that sibling's defect from a
%     surprise into a 700 MB one. An unconfigured toolbox therefore
%     REFUSES with a named identifier that says how to configure it,
%     rather than guessing a location and reading the wrong files or
%     writing into its own installation (R4: refuse, report, or proceed
%     having assumed nothing).
%
%     WHY THE QUERY RAISES INSTEAD OF RETURNING A FLAG. `CODING_GUIDE` R4
%     forbids a returned status: it is useful only if the caller checks
%     it, and in practice nobody does. A caller that genuinely wants to
%     know without failing writes the try/catch, which is visible at the
%     call site.
%
%   INPUTS
%     (none)
%
%   OPTIONS
%     Set    (1,1) string   Configure the folder. It must exist: a path
%                           accepted now and missing later is the failure
%                           this validation exists to prevent.
%     Reset  (1,1) logical  Clear the setting. Returns "".
%
%   OUTPUTS
%     folder  (1,1) string  The configured folder. After Reset, "".
%
%   ACCURACY
%     Not applicable: no numerical claim. The behavioural claim - that
%     what is set is what comes back, on a later call and a later session
%     - is asserted in TestC1_io under `metamorphic`.
%
%   ERRORS
%     Configuration:
%       geo:dataFolder:NotConfigured - queried before a folder was set.
%                                      The message names the call that
%                                      fixes it.
%       geo:dataFolder:NotAFolder    - Set was given a path that is not
%                                      an existing folder.
%       geo:dataFolder:BothGiven     - Set and Reset in one call, which
%                                      is two intentions and no way to
%                                      order them.
%
%   EXAMPLE
%     geo.dataFolder(Set = "E:\DATAPOOL");
%     geo.dataFolder()
%
%   LIMITATIONS
%     The setting is per user and per MATLAB installation, stored with
%     SETPREF. It does not travel with a script, so a figure that depends
%     on it is reproducible only on a machine where it has been set - the
%     price of not carrying data in the repository.
%
%     It checks that the folder EXISTS, never what is in it. A folder
%     that is right today and empty tomorrow is a reader's problem to
%     report, with the name of the file it wanted.
%
%     WHAT THIS IS NOT, AND THE SWEEP THAT HAD TO NOTICE IT. There are
%     TWO data locations in this toolbox and they must not be merged.
%     GEO.INTERNAL.DATAFILE finds the SHIPPED samples - the coastline
%     subset, the colormap tables - relative to the code's own file, and
%     that is the fix for PV-115: a reader that composed its path from
%     GEOMAPROOT worked in every test and failed in an installed
%     toolbox, because the harness has dev/tests/ on the path and a user's
%     session does not. Routing those through a user setting would
%     reintroduce exactly that defect and make a shipped file's location
%     depend on a preference.
%
%     The rule that separates them: **shipped data is found from the
%     code, user data is found from this setting.** A file the repository
%     carries is never looked for here.
%
%   See also GEO.READGRID, GEO.READCOASTLINE, GEO.CACHE,
%   GEO.INTERNAL.DATAFILE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 23-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    options.Set (1,1) string = ""
    options.Reset (1,1) logical = false
end

group = "geoMap";
key = "DataFolder";

if strlength(options.Set) > 0 && options.Reset
    error("geo:dataFolder:BothGiven", ...
        "Set and Reset were both given. That is two intentions in one " + ...
        "call and no way to order them; make two calls.");
end

if options.Reset
    if ispref(group, key)
        rmpref(group, key);
    end
    folder = "";
    return
end

if strlength(options.Set) > 0
    if ~isfolder(options.Set)
        error("geo:dataFolder:NotAFolder", ...
            "'%s' is not an existing folder. The folder is checked now " + ...
            "rather than at the first read, because a path accepted " + ...
            "here and missing later reports as a puzzling reader error " + ...
            "instead of as a configuration mistake.", options.Set);
    end
    setpref(group, key, char(options.Set));
    folder = string(getpref(group, key));
    return
end

if ~ispref(group, key)
    error("geo:dataFolder:NotConfigured", ...
        "geoMap has no data folder set, and it does not guess one: a " + ...
        "default inside the toolbox tree is how a sibling project came " + ...
        "to re-download 700 MB over a user's own data. Set it once " + ...
        "with\n\n    geo.dataFolder(Set = ""<path to your data>"");\n");
end
folder = string(getpref(group, key));
end
