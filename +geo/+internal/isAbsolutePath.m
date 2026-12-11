function tf = isAbsolutePath(p)
%GEO.INTERNAL.ISABSOLUTEPATH  Whether a path names its place without the current folder.
%
%   SYNTAX
%     TF = GEO.INTERNAL.ISABSOLUTEPATH(P)
%
%   DESCRIPTION
%     True for a path that starts at a drive ("E:\data\x.nc", "e:/x"), at
%     a UNC share ("\\server\share\x") or at the root ("/data/x.nc").
%     Everything else is relative: "x.nc", "data/x.nc", "..\x.nc", and a
%     drive letter without a separator ("E:x.nc"), which Windows resolves
%     against that drive's current folder.
%
%     THE ONE AUTHORITY FOR docs/DATA_POOL.md SECTION 1 (D-078): every
%     function that reads a data file refuses a relative path instead of
%     resolving it against the current folder or the MATLAB path, so that
%     which file was read never depends on where MATLAB happened to be.
%     GEO.READGRID, GEO.READCOASTLINE, GEO.INTERNAL.ARCHIVEMEMBERS and
%     GEO.INTERNAL.DATAPOOL ask here and raise their own identifiers.
%
%     BY FORM, NOT BY LOOKING. Nothing is read from the file system: a
%     path is absolute or not whether or not anything is there.
%
%   INPUTS
%     p   string array  paths, any size; "" is relative
%
%   OUTPUTS
%     tf  logical array  the size of P
%
%   ACCURACY
%     Not applicable: no numerical claim. Both separators count on every
%     platform, so a Windows path is judged the same on Linux.
%
%   ERRORS
%     (none raised)
%
%   EXAMPLE
%     geo.internal.isAbsolutePath(["E:\DATAPOOL" "data/x.nc" "/tmp/x"])
%
%   LIMITATIONS
%     "~/x" is relative here: MATLAB does not expand "~" on Windows.
%
%   See also GEO.READGRID, GEO.READCOASTLINE, GEO.INTERNAL.DATAPOOL.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 11-Dec-2026 | Claude Fable 5.2 (Anthropic)

arguments
    p string
end
tf = ~cellfun(@isempty, regexp(cellstr(p), '^([A-Za-z]:[\\/]|[\\/])', 'once'));
tf = reshape(tf, size(p));
end
