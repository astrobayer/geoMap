function [f, ok] = resolveFilePath(p)
%GEO.INTERNAL.RESOLVEFILEPATH  The file a reader is given: absolute as written, or a bare name on the MATLAB path.
%
%   SYNTAX
%     [F, OK] = GEO.INTERNAL.RESOLVEFILEPATH(P)
%
%   DESCRIPTION
%     The rule for FILES a reader is given (docs/DATA_POOL.md section 1,
%     amended 11-Dec-2026 by the owner: "A filename on the Matlab path
%     shall be fine"). Each element of P is
%       - an absolute path (GEO.INTERNAL.ISABSOLUTEPATH): returned as
%         written, OK true;
%       - a BARE file name, with no folder part, that WHICH finds as a file
%         on the MATLAB path, the current folder included (MATLAB searches
%         it first): returned as the full path WHICH names, OK true;
%       - anything else - a name with a folder part ("data/x.nc",
%         ".\x.nc"), a drive-relative name ("E:x.nc"), "~/x", "" and a
%         bare name WHICH does not find: returned as written, OK false.
%     The caller raises its own PathNotAbsolute when OK is false.
%     FOLDERS (DataPool) and files a function WRITES stay absolute only;
%     they ask GEO.INTERNAL.ISABSOLUTEPATH directly.
%
%   INPUTS
%     p   string array  file names, any size
%
%   OUTPUTS
%     f   string array  the size of P: the absolute path where OK
%     ok  logical array the size of P
%
%   ACCURACY
%     Not applicable: no numerical claim. WHICH returns the first file of
%     that name in MATLAB's search order, so a bare name that two folders
%     on the path hold names the one MATLAB itself would call.
%
%   ERRORS
%     (none raised)
%
%   EXAMPLE
%     [f, ok] = geo.internal.resolveFilePath(["topo.mat" "data/x.nc"])
%
%   LIMITATIONS
%     A bare name is resolved when it is asked about: a later change of
%     the current folder or the path does not move a path already returned.
%
%   See also GEO.INTERNAL.ISABSOLUTEPATH, GEO.READGRID, GEO.READCOASTLINE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 11-Dec-2026 | Claude Opus 5.5 (Anthropic)

arguments
    p string
end
f = p;
ok = geo.internal.isAbsolutePath(p);
for k = find(~ok(:)).'
    name = p(k);
    if ismissing(name) || strlength(name) == 0 || any(name == [".", ".."]) ...
            || ~isempty(regexp(char(name), '[/\\:~*?]', 'once'))
        continue
    end
    found = string(which(char(name)));
    if strlength(found) > 0 && isfile(found)
        f(k) = found;
        ok(k) = true;
    end
end
end
