function v = version()
%GEO.VERSION  The toolbox version, from its one authority, as FIELDS.
%
%   SYNTAX
%     V = GEO.VERSION()
%
%   DESCRIPTION
%     Reads `Contents.m` - the version authority - and returns its parts
%     separately AND composed, so no caller ever splits a string to
%     recover a number.
%
%     IT HOLDS NO LITERAL, AND THAT IS THE WHOLE POINT (R1). A version
%     kept in two places has no definition. A GEO.VERSION carrying its
%     own "2.0.624" would be exactly the second authority the audit
%     exists to prevent, and it would be the WORST place to put one,
%     because every other file is checked against Contents.m and this
%     one would be checked against nothing. It derives, always.
%
%     CONSUMERS READ FIELDS. Taking a substring of a composed version to
%     recover its patch cost a sibling project an entire test report, and
%     the rule drawn from it is that the components are exposed
%     separately as numbers. The green gate compares PATCH, a double,
%     against the declared point count (D-058); it never parses STRING.
%
%     THE AUTHORITY IS FOUND FROM THIS FILE, and the two obvious
%     alternatives are both wrong here. GEOMAPROOT lives in `dev/tests/`, so
%     library code calling it would call UP into the harness - and PV-115
%     is the same mistake already paid for: a reader composing its path
%     that way worked in every test and failed in an installed toolbox,
%     because the harness has `dev/tests/` on the path and a user's session
%     does not. VER("geoMap") was also rejected: it resolves by FOLDER
%     NAME, and CI checks this repository out as `geomapper`, so it
%     returns empty on precisely the machine that judges every change.
%     `Contents.m` is the parent of `+geo` in the repository and in an
%     installed toolbox alike, so it is located relative to this file.
%
%     NOTHING IS CACHED, DELIBERATELY. A PERSISTENT memo is the obvious
%     optimisation and is refused: the value CAN change inside a session
%     - a version bump is an ordinary edit in the middle of a round - and
%     a cached one would make the gate read a stale number and then blame
%     the suite for the disagreement. The coding guide permits PERSISTENT
%     for a value that cannot change during a run, which this is not. The
%     cost is one small file read, and the only caller in a hot path is a
%     gate that runs once.
%
%   INPUTS
%     none.
%
%   OUTPUTS
%     v  (1,1) struct  The version, as parts and as text. Fields:
%                        Major   (1,1) double  major component.
%                        Minor   (1,1) double  minor component.
%                        Patch   (1,1) double  patch component. By D-058
%                                              this IS the declared test
%                                              point count.
%                        Date    (1,1) string  dd-Mmm-yyyy, as written.
%                        String  (1,1) string  "major.minor.patch".
%                        File    (1,1) string  the authority it was read
%                                              from, so a surprising
%                                              answer names its source
%                                              (R2).
%
%   ACCURACY
%     Not applicable as a numerical claim: this function reports text it
%     did not compute. The three components are converted from digit runs
%     and are exact for any value the file can hold. What it does NOT
%     assert is that the number is TRUE - see LIMITATIONS.
%
%   ERRORS
%     Authority:
%       geo:version:AuthorityMissing    - Contents.m is not beside the
%                                         +geo package.
%       geo:version:AuthorityUnreadable - Contents.m carries no line of
%                                         the form "% Version M.N.P
%                                         dd-Mmm-yyyy".
%
%   EXAMPLE
%     v = geo.version();
%     fprintf("geoMap %s, patch %d, dated %s\n", v.String, v.Patch, v.Date);
%
%   LIMITATIONS
%     It reports what `Contents.m` SAYS. It does not and cannot check
%     that the number is right: that comparison belongs to the green
%     gate, which is the only thing that knows how many points the suite
%     declares (D-058). A version literal and its evidence disagreeing is
%     exactly how 2.0.619 came to stand against 620 unnoticed, and the
%     repair for that is a gate condition, not a stricter reader.
%
%   See also GEO.DATAFOLDER, RUNGEOMAPTESTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
end

% The package folder, then its parent. Not pwd, not a literal, and not
% the harness - see the DESCRIPTION for why each was refused.
root = fileparts(fileparts(mfilename('fullpath')));
authority = string(fullfile(root, 'Contents.m'));

if ~isfile(authority)
    error("geo:version:AuthorityMissing", ...
        "Contents.m is not beside the +geo package (looked in '%s'). " + ...
        "It is the version authority, so there is nothing to report " + ...
        "and this function will not guess.", root);
end

lines = readlines(authority);
tok = regexp(lines, '^%\s*Version\s+(\d+)\.(\d+)\.(\d+)\s+(\S+)\s*$', ...
    'tokens', 'once');
hit = find(~cellfun(@isempty, tok), 1);

if isempty(hit)
    error("geo:version:AuthorityUnreadable", ...
        "'%s' carries no line of the form: %% Version M.N.P " + ...
        "dd-Mmm-yyyy. The authority is unreadable, which is a " + ...
        "different fault from it being absent and says so.", authority);
end

p = tok{hit};
v = struct( ...
    'Major',  str2double(p{1}), ...
    'Minor',  str2double(p{2}), ...
    'Patch',  str2double(p{3}), ...
    'Date',   string(p{4}), ...
    'String', string(p{1}) + "." + string(p{2}) + "." + string(p{3}), ...
    'File',   authority);
end
