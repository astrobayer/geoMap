function R = crash_vector_markers(outDir, caseName)
%CRASH_VECTOR_MARKERS  Which vector export of circle markers kills MATLAB?
%
%   SYNTAX
%     R = CRASH_VECTOR_MARKERS()
%     R = CRASH_VECTOR_MARKERS(OUTDIR)
%     CRASH_VECTOR_MARKERS(OUTDIR, CASENAME)     % one case, in a child
%
%   DESCRIPTION
%     Matthias's desktop MATLAB (R2026a Update 4) died on 27-Oct-2026 with
%     an access violation inside the VECTOR exporter while it painted a
%     CIRCLE marker: print -> generateGraphicsOutput -> VectorDriver ->
%     PainterRenderer::drawMarker -> drawCircle -> QPainter::drawArc ->
%     memmove, with registers at the edges of 32-bit integer range. That
%     is the route GEO.EXPORT takes for .pdf/.eps/.svg (print -vector), and
%     the only circle markers geoMap draws are GEO.OVERLAYPOINTS'.
%
%     A crash ends the process, so a probe that ran every case in one
%     MATLAB would lose every case after the first crash and could not
%     tell "crashed" from "never ran". Each case therefore runs in its OWN
%     child MATLAB (matlab -batch). The child writes a status file -
%     START before the export, then OK with the file's size or ERROR with
%     the identifier - and the parent reads it: a status still at START
%     is a crash, whatever the exit code says.
%
%     The cases separate a MATLAB defect from a geoMap one. RAW cases use
%     no geoMap at all - scatter3 circle markers at finite, Inf, NaN and
%     far-out-of-axes positions, exported to vector PDF. GEO cases draw a
%     map with Points and export it through GEO.EXPORT: equirectangular,
%     Mercator with points near the pole, semi-transparent markers, SVG,
%     and PNG as the raster control.
%
%   INPUTS
%     outDir    (1,1) string  [tempname]  Where the exported files go.
%     caseName  (1,1) string  [""]        Empty runs every case, each in
%                                         a child; a name runs that one
%                                         case in THIS process.
%
%   OUTPUTS
%     R  (1,:) struct  Case, Status, Verdict ("ok" | "error" | "crash"),
%                      Output - one element per case. Empty in a child.
%
%   OPTIONS
%     None.
%
%   ACCURACY
%     Not a numerical function. A verdict of "crash" means the child
%     wrote START and never wrote OK or ERROR; its exit status and output
%     are kept beside the verdict so the reader can check that reading.
%
%   ERRORS
%     None of its own: a case's error is a result, printed as ERROR.
%
%   EXAMPLE
%     R = crash_vector_markers("C:\temp\crash");
%
%   LIMITATIONS
%     It reproduces what the crash dump points at; it does not know the
%     exact call that crashed on the desktop. A case that does not crash
%     here proves nothing about a call it does not make.
%
%   See also GEO.EXPORT, GEO.OVERLAYPOINTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 27-Oct-2026 | Claude (Anthropic)

arguments
    outDir (1,1) string = string(tempname)
    caseName (1,1) string = ""
end
if ~isfolder(outDir)
    mkdir(outDir);
end
cases = ["raw_finite" "raw_inf" "raw_nan" "raw_far_outside" "raw_line_inf" ...
         "geo_equirect_pdf" "geo_mercator_pole_pdf" "geo_alpha_pdf" ...
         "geo_equirect_svg" "geo_equirect_png"];

if caseName ~= ""
    R = struct([]);
    runCase(caseName, outDir);
    return
end

fprintf('crash_vector_markers | MATLAB %s | %s\n', version, computer);
root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
probeDir = fileparts(mfilename('fullpath'));
exe = fullfile(matlabroot, 'bin', 'matlab');
if ispc
    exe = exe + ".exe";
end
R = repmat(struct('Case', "", 'Status', NaN, 'Verdict', "", ...
    'Output', ""), 1, numel(cases));
for k = 1:numel(cases)
    stmt = sprintf(['cd(''%s''); addpath(pwd); ' ...
        'geoMapSetup(Save = false, Fetch = ''none''); addpath(''%s''); ' ...
        'crash_vector_markers(''%s'', ''%s'')'], root, probeDir, outDir, cases(k));
    cmd = sprintf('"%s" -wait -batch "%s"', exe, stmt);
    t0 = tic;
    [status, out] = system(cmd);
    out = string(out);
    % THE VERDICT IS READ FROM THE CHILD'S STATUS FILE, not its stdout:
    % whether a -batch child's output reaches SYSTEM on Windows is not
    % something to assume, and a missing line would read as a crash.
    sf = fullfile(outDir, cases(k) + ".status");
    if isfile(sf)
        st = string(strtrim(fileread(sf)));
    else
        st = "";
    end
    if startsWith(st, "OK")
        verdict = "ok";
    elseif startsWith(st, "ERROR")
        verdict = "error";
    elseif st == "START"
        verdict = "crash";
    else
        verdict = "did not start";
    end
    out = out + newline + "status file: " + st;
    R(k) = struct('Case', cases(k), 'Status', status, 'Verdict', verdict, ...
        'Output', out);
    fprintf('\n== %-24s %-6s exit %d  (%.0f s)\n', cases(k), verdict, ...
        status, toc(t0));
    fprintf('%s\n', strtrim(out));
end
fprintf('\nSUMMARY\n');
for k = 1:numel(R)
    fprintf('  %-24s %s\n', R(k).Case, R(k).Verdict);
end
end

% ======================================================================
function runCase(name, outDir)
%RUNCASE  One case, in this process. Records START, then OK or ERROR.
sf = fullfile(outDir, name + ".status");
writeStatus(sf, "START");
fprintf('CASE %s START\n', name);
try
    file = fullfile(outDir, name);
    switch name
        case "raw_finite"
            fig = rawScatter([0.2 0.5 0.8], [0.3 0.6 0.4]);
            file = file + ".pdf";
            print(fig, file, '-dpdf', '-vector');
        case "raw_inf"
            fig = rawScatter([0.2 0.5 0.8], [0.3 Inf 0.4]);
            file = file + ".pdf";
            print(fig, file, '-dpdf', '-vector');
        case "raw_nan"
            fig = rawScatter([0.2 0.5 0.8], [0.3 NaN 0.4]);
            file = file + ".pdf";
            print(fig, file, '-dpdf', '-vector');
        case "raw_far_outside"
            % Finite, but 1e10 axes widths beyond the limits: in device
            % units that is far past what a 32-bit integer can hold.
            fig = rawScatter([0.2 1e10 0.8], [0.3 0.6 -1e10]);
            file = file + ".pdf";
            print(fig, file, '-dpdf', '-vector');
        case "raw_line_inf"
            fig = figure('Visible', 'off');
            ax = axes(fig, 'XLim', [0 1], 'YLim', [0 1]);
            line(ax, [0.2 0.5 0.8], [0.3 Inf 0.4], 'LineStyle', 'none', ...
                'Marker', 'o', 'MarkerFaceColor', 'r');
            file = file + ".pdf";
            print(fig, file, '-dpdf', '-vector');
        case "geo_equirect_pdf"
            fig = geoFigure("equirectangular", [-150 -60 0 60 150], ...
                [-50 -20 0 30 55], 1);
            file = file + ".pdf";
            geo.export(fig, file, Width = 12);
        case "geo_mercator_pole_pdf"
            % Points up to the map's edge and one beyond it, where a
            % Mercator y grows without bound.
            fig = geoFigure("mercator", [-120 0 60 120 170], ...
                [-40 0 79.9 80 89.99], 1);
            file = file + ".pdf";
            geo.export(fig, file, Width = 12);
        case "geo_alpha_pdf"
            fig = geoFigure("equirectangular", [-150 -60 0 60 150], ...
                [-50 -20 0 30 55], 0.5);
            file = file + ".pdf";
            geo.export(fig, file, Width = 12);
        case "geo_equirect_svg"
            fig = geoFigure("equirectangular", [-150 -60 0 60 150], ...
                [-50 -20 0 30 55], 1);
            file = file + ".svg";
            geo.export(fig, file, Width = 12);
        case "geo_equirect_png"
            fig = geoFigure("equirectangular", [-150 -60 0 60 150], ...
                [-50 -20 0 30 55], 1);
            file = file + ".png";
            geo.export(fig, file, Width = 12);
        otherwise
            error('crash:UnknownCase', 'No case "%s".', name);
    end
    d = dir(file);
    fprintf('CASE %s OK bytes=%d\n', name, d.bytes);
    writeStatus(sf, sprintf("OK bytes=%d", d.bytes));
catch err
    fprintf('CASE %s ERROR %s: %s\n', name, err.identifier, err.message);
    writeStatus(sf, "ERROR " + err.identifier + ": " + err.message);
end
end

function writeStatus(file, text)
%WRITESTATUS  Overwrite the case's status file, flushed by closing it.
fid = fopen(file, 'w');
fprintf(fid, '%s', text);
fclose(fid);
end

function fig = rawScatter(x, y)
%RAWSCATTER  Filled circle markers on fixed limits, no geoMap involved.
fig = figure('Visible', 'off');
ax = axes(fig, 'XLim', [0 1], 'YLim', [0 1]);
hold(ax, 'on');
scatter3(ax, x, y, 5 * ones(size(x)), 64, 'r', 'filled', 'Marker', 'o');
end

function fig = geoFigure(crsName, lon, lat, alpha)
%GEOFIGURE  A small map with Points, as GEO.MAP draws it.
lonG = -175:10:175;
latG = (-75:10:75).';
G = geo.grid(lonG, latG, cosd(latG) .* sind(lonG), Units = "m");
H = geo.map(G, crsName, Coastline = false, ...
    Points = struct('P', geo.points(lon, lat), 'FaceAlpha', alpha));
fig = ancestor(H.Axes, 'figure');
set(fig, 'Visible', 'off');
end
