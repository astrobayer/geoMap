function cmap = crameriColormap(name, n)
%CRAMERICOLORMAP  One Scientific Colour Map from the vendored tables.
%
%   SYNTAX
%     CMAP = GEO.INTERNAL.CRAMERICOLORMAP(NAME, N)
%
%   DESCRIPTION
%     Loads vik, roma or broc from data/crameri_colormaps.txt and
%     resamples the 256-row table to N rows by linear interpolation -
%     the same contract GEO.INTERNAL.CVDCOLORMAP gives the CVD trio,
%     deliberately as a SIBLING rather than a generalisation of that
%     loader: two small parsers over two self-describing files beat
%     one parser whose name list spans two provenances (G.5, D-045).
%     The tables are (c) Fabio Crameri, MIT; the file header carries
%     the provenance and the citation.
%
%   INPUTS
%     name  (1,1) string   "vik" | "roma" | "broc".
%     n     (1,1) double   Rows wanted; 256 returns the table as
%                          shipped, bitwise.
%
%   OUTPUTS
%     cmap  (N,3) double   RGB in [0, 1].
%
%   ACCURACY
%     At N = 256 the table is returned as parsed, bitwise. Resampling
%     is linear between neighbouring rows, clamped to [0, 1] - the
%     display quantises to 8 bits later, so interpolation error is
%     invisible below 1/512.
%
%   ERRORS
%     Identity:
%       geo:colormaps:UnknownCrameriName - name is not one of the
%                                          three shipped tables
%     Data:
%       geo:colormaps:DataFileMissing    - the vendored file is absent
%
%   EXAMPLE
%     cmap = geo.internal.crameriColormap("vik", 64);
%     % the same map through the public front:
%     % cmap = geo.colormaps("get", "vik", 64);
%
%   LIMITATIONS
%     Ships exactly three of Crameri's maps - the divergent trio the
%     toolbox's own use cases need. Adding one is a data-file edit
%     plus one name in the regex, both in the same commit.
%
%   See also GEO.COLORMAPS, GEO.INTERNAL.CVDCOLORMAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

arguments
    name (1, 1) string
    n (1, 1) double {mustBePositive, mustBeInteger} = 256
end

persistent T  % the parsed file cannot change during a session
if isempty(T)
    T = loadTables();
end
key = char(lower(name));
if ~isfield(T, key)
    error('geo:colormaps:UnknownCrameriName', ...
        ['"%s" is not a shipped Scientific Colour Map. This build ' ...
         'carries vik, roma and broc.'], name);
end
src = T.(key);
if n == size(src, 1)
    cmap = src;
    return
end
t = linspace(0, 1, size(src, 1)).';
cmap = min(max(interp1(t, src, linspace(0, 1, n).', 'linear'), 0), 1);
end

% ======================================================================
function T = loadTables()
%LOADTABLES  Parse the plain-text data file once per session.
here = fileparts(mfilename('fullpath'));
root = fileparts(fileparts(here));
f = fullfile(root, 'data', 'crameri_colormaps.txt');
if exist(f, 'file') ~= 2
    error('geo:colormaps:DataFileMissing', ...
        ['The Scientific Colour Map tables are not at %s. The file ' ...
         'header records its own provenance for regeneration.'], f);
end
T = struct();
lines = string(splitlines(string(fileread(f))));
current = '';
buf = [];
row = 0;
for i = 1:numel(lines)
    s = strtrim(lines(i));
    if startsWith(s, "#")
        tok = regexp(s, '^#\s+(vik|roma|broc)\s+(\d+)$', ...
            'tokens', 'once');
        if ~isempty(tok)
            if ~isempty(current)
                T.(current) = buf;
            end
            current = char(tok{1});
            buf = zeros(str2double(tok{2}), 3);
            row = 0;
        end
        continue
    end
    if s == "" || isempty(current)
        continue
    end
    row = row + 1;
    buf(row, :) = sscanf(s, '%f %f %f').';
end
if ~isempty(current)
    T.(current) = buf;
end
end
