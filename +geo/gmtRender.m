function file = gmtRender(S, varargin)
%GEO.GMTRENDER  Run a compiled GMT script and return the figure it wrote.
%
%   SYNTAX
%     FILE = GEO.GMTRENDER(S)
%     FILE = GEO.GMTRENDER(S, Folder = f, Keep = true)
%
%   DESCRIPTION
%     Writes the two files S reads (field.nc, field.cpt) and the script
%     itself into a working folder, runs it with the system's GMT and
%     returns the path of the figure GMT END produced. The other half of
%     D-072: GEO.GMTSCRIPT compiles and needs no GMT; this runs, and
%     needs GMT 6 on the system path.
%
%     THROUGH THE SHELL, AS ONE PROCESS, NOT THROUGH GMTMEX. GMT's modern
%     mode keys its session to the parent process, so commands issued by
%     separate SYSTEM calls would each see a different session. gmtmex
%     would avoid the shell but loads GMT's shared libraries into
%     MATLAB's own process, which its maintainers call fragile outside
%     Windows. And the script is the artefact a reader can rerun without
%     MATLAB, so running exactly that text is the honest test of it.
%
%     ON WINDOWS EVERY % IS DOUBLED. cmd.exe expands %...% in a .bat even
%     inside quotes, so GMT's percentage lengths ("+w60%") arrived as
%     "+w60" - a 60 cm colour bar - until this was measured on the
%     machine, 06-Nov-2026. The Linux sandbox that pre-validated the
%     scripts runs sh and could not see it.
%
%     THE GRID IS WRITTEN AS GMT WRITES ONE: COARDS netCDF, lon and lat as
%     cell centres, and the global attribute node_offset = 1 for a
%     cell-registered GEO.GRID - read from GMT 6.5.0's own GRDMATH -r
%     output, not from documentation.
%
%   INPUTS
%     S  (1,1) struct  From GEO.GMTSCRIPT.
%
%   OUTPUTS
%     file  (1,1) string  Absolute path of the figure.
%
%   OPTIONS
%     Folder  (1,1) string   ""     Working folder, created if absent.
%                                   Empty: a fresh temporary folder,
%                                   removed afterwards; the figure is
%                                   copied out beside it first.
%     Keep    (1,1) logical  false  Keep the temporary folder: the grid,
%                                   the colour table and the script.
%
%   ACCURACY
%     Not numerical. The grid is written as double, unchanged.
%
%   ERRORS
%     Input:
%       geo:gmtRender:NotAScript  - S is not from GEO.GMTSCRIPT
%     Environment:
%       geo:gmtRender:NoGMT       - "gmt --version" fails here. A MATLAB
%                                   started before GMT was installed
%                                   keeps the old PATH.
%     Execution:
%       geo:gmtRender:Failed      - the script exited non-zero or wrote
%                                   no figure; GMT's own messages follow
%
%   EXAMPLE
%     lon = -179.5:179.5; lat = (-89.5:89.5)';
%     G = geo.grid(lon, lat, cosd(lat) * sind(2 * lon));
%     S = geo.gmtScript(G, "robinson", Basemap = struct(Hillshade = "off"), ...
%         Output = "robinson.png");
%     file = geo.gmtRender(S)
%
%   LIMITATIONS
%     Needs GMT 6 on the system path. The script runs under cmd.exe on
%     Windows and sh elsewhere.
%
%   See also GEO.GMTSCRIPT, GEO.EXPORT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Nov-2026 | Claude Opus 5.5 (Anthropic)
%   Reviewed by a human before release. Updates append below this line.

arguments
    S (1,1) struct
end
arguments (Repeating)
    varargin
end
options = geo.internal.optionsEntry("gmtRender", string.empty, varargin);
if ~isfield(S, 'Identity') || S.Identity ~= "geo.gmtScript"
    error('geo:gmtRender:NotAScript', 'S must come from geo.gmtScript.');
end
[status, ~] = system('gmt --version');
if status ~= 0
    error('geo:gmtRender:NoGMT', ...
        ['GMT 6 is not on the system path ("gmt --version" failed). A ' ...
         'MATLAB session started before GMT was installed keeps the old ' ...
         'PATH; restart it.']);
end

fresh = options.Folder == "";
folder = options.Folder;
if fresh
    folder = string(tempname);
end
if ~isfolder(folder)
    mkdir(folder);
end
if fresh && ~options.Keep
    cleanup = onCleanup(@() rmdir(folder, 's'));
end

writeGrid(fullfile(folder, "field.nc"), S.Grid);
writelines(S.Cpt, fullfile(folder, "field.cpt"));
if ispc
    script = fullfile(folder, "map.bat");
    writelines(["@echo off"; replace(S.Lines, "%", "%%") + " || exit /b 1"], script);
    cmd = sprintf('cd /d "%s" && call "%s"', folder, script);
else
    script = fullfile(folder, "map.sh");
    writelines(["set -e"; S.Lines], script);
    cmd = sprintf('cd "%s" && sh "%s"', folder, script);
end
[status, out] = system(cmd);
produced = fullfile(folder, S.Output);
if status ~= 0 || ~isfile(produced)
    error('geo:gmtRender:Failed', 'GMT failed (exit %d):\n%s', status, out);
end
file = produced;
if fresh && ~options.Keep
    file = string(tempname) + "_" + S.Output;
    copyfile(produced, file);
end
end

function writeGrid(path, G)
%WRITEGRID  COARDS netCDF as GMT writes it; Z is lat x lon, stored z(lat,lon).
if isfile(path), delete(path); end
nccreate(path, "lon", Dimensions = {"lon", numel(G.Lon)}, Datatype = "double");
nccreate(path, "lat", Dimensions = {"lat", numel(G.Lat)}, Datatype = "double");
nccreate(path, "z", Dimensions = {"lon", numel(G.Lon), "lat", numel(G.Lat)}, ...
    Datatype = "double", FillValue = NaN);
ncwrite(path, "lon", G.Lon(:));
ncwrite(path, "lat", G.Lat(:));
ncwrite(path, "z", G.Z.');
ncwriteatt(path, "lon", "units", "degrees_east");
ncwriteatt(path, "lat", "units", "degrees_north");
ncwriteatt(path, "/", "Conventions", "COARDS");
ncwriteatt(path, "/", "node_offset", int32(G.Registration == "cell"));
end
