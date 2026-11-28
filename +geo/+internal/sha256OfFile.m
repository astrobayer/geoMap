function h = sha256OfFile(file)
%GEO.INTERNAL.SHA256OFFILE  SHA-256 of a file's bytes, as lowercase hex.
%
%   SYNTAX
%     h = GEO.INTERNAL.SHA256OFFILE(FILE)
%
%   DESCRIPTION
%     GEO.FETCHDATA checks every file it fetches, and every file it finds
%     already there, against the digest the catalogue records. The files
%     run to 491 MB, so they are read in 16 MiB blocks and fed to the
%     JVM's MessageDigest, never read whole: FILEREAD of the bed grid
%     would hold half a gigabyte as char, twice.
%
%     WHY NOT GEO.INTERNAL.SHA256OFTEXT. That one falls back to a weak
%     checksum without the JVM and says so in its return value. Here a
%     fallback would never equal a recorded digest, so every file would
%     report as corrupt - a wrong diagnosis. Without the JVM this
%     REFUSES instead (R4).
%
%   INPUTS
%     file  (1,1) string  an existing file
%
%   OUTPUTS
%     h  (1,1) string  64 lowercase hex characters
%
%   ACCURACY
%     Exact. Asserted against the NIST vector for "abc" and against
%     sha256sum on a file larger than one block in TestC1_io.
%
%   ERRORS
%     geo:sha256OfFile:NoJvm      - MATLAB runs without the JVM
%     geo:sha256OfFile:CannotOpen - the file cannot be opened for reading
%
%   EXAMPLE
%     geo.internal.sha256OfFile(which("geo.version"))
%
%   LIMITATIONS
%     About 2 s for the 491 MB bed grid on the bridge (disk-bound).
%
%   See also GEO.FETCHDATA, GEO.INTERNAL.SHA256OFTEXT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 28-Nov-2026 | Claude Opus 5.5 (Anthropic)

arguments
    file (1,1) string
end

if ~usejava('jvm')
    error("geo:sha256OfFile:NoJvm", ...
        "A file digest needs the JVM's MessageDigest, and MATLAB runs " + ...
        "without it. Restart MATLAB without -nojvm.");
end
fid = fopen(file, 'r');
if fid < 0
    error("geo:sha256OfFile:CannotOpen", ...
        "'%s' cannot be opened for reading.", file);
end
closer = onCleanup(@() fclose(fid));
md = java.security.MessageDigest.getInstance('SHA-256');
% 16 MiB: large enough that the per-call cost into Java is invisible,
% small enough that a block is not a memory event.
block = 2^24;
while true
    b = fread(fid, block, '*uint8');
    if isempty(b)
        break
    end
    md.update(b);
end
d = md.digest();
h = string(lower(reshape(dec2hex(typecast(d, 'uint8'), 2)', 1, [])));
end
