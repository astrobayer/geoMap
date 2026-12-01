function kind = archiveKind(name)
%GEO.INTERNAL.ARCHIVEKIND  Which archive a file name says it is, or "".
%
%   SYNTAX
%     KIND = GEO.INTERNAL.ARCHIVEKIND(NAME)
%
%   DESCRIPTION
%     The one place that decides, from the name alone, whether a file is
%     an archive geoMap opens itself (docs/DATA_POOL.md section 2: files
%     stay as downloaded, and the readers open the archives). Asked by
%     GEO.READCOASTLINE, to route a .zip to the archive path rather than
%     to the extension sniff, and by GEO.INTERNAL.ARCHIVEMEMBERS, to pick
%     UNZIP or UNTAR and to find archives nested inside an archive.
%
%     BY NAME, NOT BY CONTENT. Reading the magic bytes would accept a
%     renamed file, and section 2 forbids renaming; a file that is not
%     what its name says fails in UNZIP/UNTAR, which is reported as
%     geo:archiveMembers:Unreadable with the archive's name.
%
%     A plain .gz (one compressed file, not an archive) is NOT an archive
%     here: geoMap reads no .gz product, and calling it one would promise
%     a member listing GUNZIP does not give.
%
%   INPUTS
%     name  (1,:) string  file names or paths; compared case-insensitively
%
%   OUTPUTS
%     kind  string, the size of NAME  "zip" (.zip), "tar" (.tgz, .tar.gz,
%           .tar) or "" for anything else
%
%   ACCURACY
%     Not applicable: no numerical claim.
%
%   ERRORS
%     (none raised)
%
%   EXAMPLE
%     geo.internal.archiveKind(["a.zip" "b.tar.gz" "gshhs_i.b"])
%     % "zip"  "tar"  ""
%
%   LIMITATIONS
%     .7z, .rar and .tar.bz2 are not recognised: base MATLAB cannot open
%     them, and no product geoMap reads is served in them.
%
%   See also GEO.INTERNAL.ARCHIVEMEMBERS, GEO.READCOASTLINE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 01-Dec-2026 | Claude (Anthropic)

arguments
    name string
end

low = lower(name);
kind = strings(size(name));
kind(endsWith(low, ".zip")) = "zip";
kind(endsWith(low, [".tgz" ".tar.gz" ".tar"])) = "tar";
end
