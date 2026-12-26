function out = colormaps(cmd, varargin)
%GEO.COLORMAPS  Presets, discretisation, and truecolor mapping in one place.
%
%   SYNTAX
%     NAMES = GEO.COLORMAPS("names")
%     CMAP  = GEO.COLORMAPS("get", NAME)
%     CMAP  = GEO.COLORMAPS("get", NAME, N)
%     CMAP  = GEO.COLORMAPS("discretize", CMAP, NLEVELS)
%     RGB   = GEO.COLORMAPS("truecolor", Z, CMAP, Name, Value)
%
%   DESCRIPTION
%     Merges v1's geoColormapPreset, geoDiscretizeColormap and
%     geoMapToTruecolor. They were three functions with one subject, and
%     the truecolor one could not see the discretisation the caller had
%     applied, so under/over colours landed on the wrong side of a level
%     boundary.
%
%     WHICH PRESETS EXIST. All six of v1's survive. parula, jet, turbo
%     and gray are DELEGATED to base MATLAB, so this toolbox neither
%     copies nor maintains them. viridis, magma and cividis are included
%     as tables in data/cvd_colormaps.txt. The Scientific Colour Maps
%     vik, roma and broc (Crameri, MIT, doi:10.5281/zenodo.1243862)
%     ship the same way in data/crameri_colormaps.txt (G.5). Two more
%     verbs speak GMT: colormaps("read", path) parses a .cpt into its
%     slice table plus a drawable colormap, and colormaps("write", S,
%     path) re-emits the slices unchanged - values, not comments. The
%     colormap has equal steps in z whatever the widths of the slices:
%     draw it with CLim = S.ZLim and each value has the file's colour, to
%     one row in 256.
%
%     THE THREE TABLES ARE CC0 AND ARE HERE ON PURPOSE. B.3 first dropped
%     them, reasoning that reproducing third-party tables is copying.
%     That was half right: copying WITHOUT PERMISSION would be, but all
%     three are CC0 1.0 public-domain dedications and carry no legal
%     restriction whatever. Attribution is in LICENSE because their
%     authors ask for credit, not because anything compels it.
%
%     The stronger reason to include them is that a generated substitute
%     would be a lie. These ramps encode a MEASURED perceptual property -
%     monotone perceived lightness, and readability under the common
%     forms of colour vision deficiency, with cividis optimised for it
%     against a simulation model in a peer-reviewed paper. This project
%     has no instrument that measures perception, so a ramp built here by
%     construction could not honestly be called CVD-safe. Asserting a
%     perceptual claim with no oracle behind it is precisely what every
%     other part of this toolbox refuses to do.
%
%     FOR COLOUR-VISION-DEFICIENCY-SAFE WORK: use "cividis" for
%     sequential data - it is the one designed for it - or "viridis",
%     which is also CVD-safe and greyscale-safe. Of the diverging
%     choices, "divergent" is blue-to-red, which stays legible under
%     red-green deficiency; a red-to-green diverging ramp would not, and
%     none is offered. "jet" and "turbo" are NEITHER perceptually uniform
%     nor CVD-safe and are kept only so v1 figures reproduce.
%
%     THE DIVERGING RAMP IS ORIGINAL, generated here, not a reproduction
%     of anybody's table. It runs blue-white-red through a
%     lightness-monotone path on each half, so the two limbs read as
%     equally strong and zero sits at the lightest point - which is the
%     property a signed anomaly field needs and which a hue-only ramp
%     does not have.
%
%   INPUTS
%     cmd  (1,1) string  "names" | "get" | "discretize" | "truecolor".
%     a                  "get": the preset name. "discretize": an Nx3
%                        colormap. "truecolor": the data array Z.
%     b                  "get": N, the number of rows [256].
%                        "discretize": the number of levels.
%                        "truecolor": an Nx3 colormap or a preset name.
%
%   OPTIONS  (truecolor only)
%     CLim        (1,2) double   [auto]  Data limits mapped to the ends.
%     UnderColor  (1,3) double   []      Colour below CLim(1).
%     OverColor   (1,3) double   []      Colour above CLim(2).
%     Mask        logical        []      True where MaskColor applies.
%     MaskColor   (1,3) double   [0.7 0.7 0.7]
%     NaNColor    (1,3) double   [1 1 1]
%     Shade       double         []      Multiplicative shade in [0,1],
%                                        same size as Z. From GEO.HILLSHADE.
%     ShadeMode   "multiply" "multiply" | "hsv". The shipped path is
%                            rgb .* Shade, which preserves hue and
%                            saturation exactly and scales V. "hsv" is
%                            GMT's illumination: a SIGNED shade in
%                            [-1, 1] moves (s, v) toward a limit pair
%                            and never touches hue, so a lit slope is
%                            lightened rather than merely less darkened
%                            (PV-187). Both are recoverable given the
%                            shade. Opt-in; the default is unchanged.
%     ShadeMinSV  [1 0.3]    (s, v) approached at shade = -1. GMT's
%                            COLOR_HSV_MIN_S and MIN_V.
%     ShadeMaxSV  [0.1 1]    (s, v) approached at shade = +1.
%
%   OUTPUTS
%     "names"       (1,:) string
%     "get"         (N,3) double in [0,1]
%     "discretize"  (N,3) double, N unchanged, values quantised
%     "truecolor"   (M,N,3) double
%
%   ACCURACY
%     SHADE COMPOSITION IS EXACTLY rgb .* Shade, broadcast over the third
%     dimension, and it is asserted exactly rather than to a tolerance:
%     with Shade = 0.5 every channel is exactly halved. There is no
%     gamma, no blend curve and no clamping in the composition, because
%     any of those would make the shade unrecoverable from the output.
%     What stops shadows going black is the Ambient floor INSIDE
%     GEO.HILLSHADE, which is where that decision belongs.
%
%   ERRORS
%     Specification:
%       geo:colormaps:UnknownPreset  - no such preset name
%       geo:colormaps:NotAColormap   - a colormap argument is not Nx3 in
%                                      [0, 1]
%       geo:colormaps:ShadeMismatch  - Shade is not the same size as Z
%
%   EXAMPLE
%     cmap = geo.colormaps("get", "divergent", 256);
%     rgb  = geo.colormaps("truecolor", Z, cmap, ...
%                          CLim = geo.symmetricLimits(Z), Shade = s);
%
%   LIMITATIONS
%     The diverging ramp is designed by construction, not by a measured
%     perceptual model: it is lightness-monotone on each limb, which is
%     the property that matters here, but it has not been checked against
%     a CIE appearance model and is not claimed to be perceptually
%     uniform.
%
%   See also GEO.HILLSHADE, GEO.SYMMETRICLIMITS, GEO.QUANTILE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)
%     Palette files (G.5):
%       geo:colormaps:FileNotFound     - read: no .cpt at the path
%       geo:colormaps:MalformedCpt     - read: a line is not an 8-field
%                                        RGB slice row (named by line)
%       geo:colormaps:NotACptStruct    - write: the struct lacks the
%                                        8-wide Slices field read makes
%       geo:colormaps:FileNotWritable  - write: destination refused

arguments
    cmd (1,1) string {mustBeMember(cmd, ...
        ["names" "get" "discretize" "truecolor" "read" "write"])}
    % PV-187. OPT-IN, default unchanged (D-065). "multiply" is the
    % shipped rgb .* Shade; "hsv" is GMT's illumination, which takes a
    % SIGNED intensity in [-1,1] and moves (s,v) toward a limit pair
    % without touching hue. Both are recoverable given the shade, which
    % is the property the multiply was chosen for and which the HSV
    % move keeps - measured at 1.1e-14 through the inverse.
end
arguments (Repeating)
    varargin
end
[options, dataPairs, leading] = geo.internal.optionsEntry("colormaps", "Mask", varargin, 2);
[a, b] = leadingArguments_colormaps(leading{:});
data = dataArguments_colormaps(dataPairs{:});
for dataName = string(fieldnames(data))'
    options.(dataName) = data.(dataName);
end
switch cmd
    case "names"
        out = presetNames();

    case "read"
        % G.5 / D-045: a GMT .cpt, parsed. a = path. Returns the slice
        % table VERBATIM as numbers plus a drawable colormap, so the
        % write verb can re-emit what was read (O20's claim).
        out = readCpt(a);

    case "write"
        % a = the struct read returns (or one shaped like it),
        % b = destination path.
        writeCpt(a, b);
        out = string(b);

    case "get"
        n = 256;
        if ~isempty(b), n = b; end
        out = preset(string(a), n);

    case "discretize"
        mustBeColormap(a);
        out = discretize(a, b);

    otherwise
        out = truecolor(a, b, options);
end
end

% ======================================================================
function names = presetNames()
%PRESETNAMES  One authority on what exists.
names = ["divergent" "sequential" "viridis" "magma" "cividis" ...
         "vik" "roma" "broc" "parula" "jet" "turbo" "gray"];
end

function cmap = preset(name, n)
switch lower(name)
    case "divergent"
        cmap = divergingRamp(n);
    case "sequential"
        cmap = sequentialRamp(n);
    case {"viridis", "magma", "cividis"}
        cmap = geo.internal.cvdColormap(lower(name), n);
    case {"vik", "roma", "broc"}
        % The Scientific Colour Maps (Crameri, MIT), vendored with
        % their provenance in data/crameri_colormaps.txt (G.5).
        cmap = geo.internal.crameriColormap(lower(name), n);
    case "parula"
        cmap = parula(n);
    case "jet"
        cmap = jet(n);
    case "turbo"
        cmap = turbo(n);
    case "gray"
        cmap = gray(n);
    otherwise
        error('geo:colormaps:UnknownPreset', ...
            ['"%s" is not a preset. The presets are: %s. An Nx3 array is ' ...
             'accepted anywhere a name is, so an unlisted colormap needs ' ...
             'no change here.'], name, strjoin(presetNames(), ', '));
end
end

function cmap = divergingRamp(n)
%DIVERGINGRAMP  Original blue-white-red, lightness-monotone on each limb.
%   Generated, not a reproduction of anybody's table. Zero sits at the
%   lightest point, so a signed field reads symmetrically about it, and
%   each limb rises monotonically in saturation as it falls in lightness.
t = linspace(-1, 1, n).';
s = abs(t);                       % 0 at the centre, 1 at the ends
% Lightness falls from 1 at the centre to 0.35 at the ends, smoothly, so
% neither limb dominates the other by brightness alone.
L = 1 - 0.65 * s.^0.9;
cold = t < 0;
r = L;  g = L;  bl = L;
% Cold limb: hold blue, withdraw red and green together.
r(cold)  = L(cold)  .* (1 - 0.95 * s(cold));
g(cold)  = L(cold)  .* (1 - 0.55 * s(cold));
% Warm limb: hold red, withdraw green and blue together.
g(~cold) = L(~cold) .* (1 - 0.62 * s(~cold));
bl(~cold) = L(~cold) .* (1 - 0.95 * s(~cold));
cmap = min(max([r g bl], 0), 1);
end

function cmap = sequentialRamp(n)
%SEQUENTIALRAMP  Original light-to-dark blue, monotone in lightness.
t = linspace(0, 1, n).';
L = 1 - 0.85 * t;
cmap = min(max([L .* (1 - 0.75 * t), L .* (1 - 0.35 * t), L], 0), 1);
end

function cmapOut = discretize(cmapIn, nLevels)
%DISCRETIZE  Quantise into nLevels evenly sized bands, keeping the rows.
%   The row count is unchanged so a caller can swap a continuous map for
%   a discrete one without touching CLim or the colourbar.
if isempty(nLevels) || nLevels < 1
    cmapOut = cmapIn;
    return
end
n = size(cmapIn, 1);
idx = min(floor((0:n-1).' / n * nLevels), nLevels - 1);
% Sample each band at its CENTRE, not its edge: an edge sample makes the
% first and last bands half a band darker or lighter than the rest.
pick = round((idx + 0.5) / nLevels * (n - 1)) + 1;
cmapOut = cmapIn(pick, :);
end

function rgb = truecolor(Z, cmap, options)
%TRUECOLOR  Map a scalar field to RGB, with gaps, masks and shade.
if isstring(cmap) || ischar(cmap)
    cmap = preset(string(cmap), 256);
elseif isempty(cmap)
    cmap = preset("divergent", 256);
end
mustBeColormap(cmap);
Z = double(Z);

lim = options.CLim;
if any(isnan(lim))
    lim = [min(Z(:), [], 'omitnan'), max(Z(:), [], 'omitnan')];
    if ~all(isfinite(lim)) || lim(2) <= lim(1)
        lim = [0 1];
    end
end

n = size(cmap, 1);
t = (Z - lim(1)) / (lim(2) - lim(1));
idx = min(max(round(t * (n - 1)) + 1, 1), n);
idx(~isfinite(Z)) = 1;                    % placeholder; overwritten below

rgb = reshape(cmap(idx(:), :), [size(Z) 3]);

% Under and over BEFORE the gap and mask colours, because a value can be
% out of range and missing, and missing wins.
if ~isempty(options.UnderColor)
    rgb = paint(rgb, Z < lim(1), options.UnderColor);
end
if ~isempty(options.OverColor)
    rgb = paint(rgb, Z > lim(2), options.OverColor);
end
if ~isempty(options.Mask)
    rgb = paint(rgb, logical(options.Mask), options.MaskColor);
end
rgb = paint(rgb, ~isfinite(Z), options.NaNColor);

if ~isempty(options.Shade)
    if ~isequal(size(options.Shade), size(Z))
        error('geo:colormaps:ShadeMismatch', ...
            'Shade is %s but Z is %s.', ...
            mat2str(size(options.Shade)), mat2str(size(Z)));
    end
    if options.ShadeMode == "hsv"
        % GMT's path. rgb here is N-by-3 per plane, so the shade is
        % flattened to match; a signed intensity is what this mode
        % expects, and geo.hillshade(Range = "signed") produces one.
        sz = size(rgb);
        flat = reshape(rgb, [], 3);
        lit = geo.internal.illuminate(flat, options.Shade(:), ...
            MinSV = options.ShadeMinSV, MaxSV = options.ShadeMaxSV);
        rgb = reshape(lit, sz);
    else
        % Exactly rgb .* Shade, broadcast. No gamma, no blend curve, no
        % clamp: any of those would make the shade unrecoverable.
        rgb = rgb .* options.Shade;
    end
end
end

function rgb = paint(rgb, mask, colour)
%PAINT  Set every masked pixel to one colour, across all three channels.
if ~any(mask(:))
    return
end
for c = 1:3
    ch = rgb(:, :, c);
    ch(mask) = colour(c);
    rgb(:, :, c) = ch;
end
end

function mustBeColormap(c)
if ~isnumeric(c) || ~isreal(c) || ndims(c) ~= 2 || size(c, 2) ~= 3 || ...
        isempty(c) || any(c(:) < 0) || any(c(:) > 1)
    error('geo:colormaps:NotAColormap', ...
        'A colormap must be a non-empty Nx3 real array with values in [0, 1].');
end
end

% ======================================================================
function S = readCpt(path)
%READCPT  A GMT colour palette table, as numbers plus a colormap.
%   The slice rows (z1 r g b z2 r g b) are kept VERBATIM as read, so
%   WRITECPT can re-emit them unchanged - that is O20's claim, and it
%   is about the VALUES: comment lines are not data and do not
%   round-trip. Colours are 0-255 in the file and [0, 1] in Colormap.
arguments
    path (1, 1) string
end
if exist(path, 'file') ~= 2
    error('geo:colormaps:FileNotFound', ...
        'No .cpt file at %s.', path);
end
lines = string(splitlines(string(fileread(path))));
% Accumulate into a cell and vertcat once - the F13 rule the static
% gate enforces; growing a matrix in the loop is O(N^2).
acc = cell(numel(lines), 1);
m = 0;
for i = 1:numel(lines)
    s = strtrim(lines(i));
    if s == "" || startsWith(s, "#") || startsWith(s, "B") ...
            || startsWith(s, "F") || startsWith(s, "N")
        continue
    end
    v = sscanf(s, '%f').';
    if numel(v) ~= 8
        error('geo:colormaps:MalformedCpt', ...
            ['Line %d of %s has %d numeric fields where a slice ' ...
             'row has 8 (z1 r g b z2 r g b). Only plain RGB slice ' ...
             'tables are supported.'], i, path, numel(v));
    end
    m = m + 1;
    acc{m} = v;
end
rows = vertcat(acc{1:m});
if m == 0, rows = zeros(0, 8); end
if isempty(rows)
    error('geo:colormaps:MalformedCpt', ...
        '%s contains no slice rows.', path);
end
S = struct('Identity', "geo.cpt", 'Slices', rows, ...
    'Colormap', min(max(cptColormap(rows) / 255, 0), 1), ...
    'ZLim', [rows(1, 1) rows(end, 5)]);
end

function rgb = cptColormap(rows)
%CPTCOLORMAP  The slices as a colormap, whose rows have ONE width in z.
%   PV-274. One row per slice is that only where the slices are equally
%   wide and many: a table with breaks at 0, 10 and 1000 gave its first
%   ten units a third of the colours, and a two-slice ramp became three
%   flat colours. Such a table is sampled at the centres of 256 rows.
nRows = 256;
width = rows(:, 5) - rows(:, 1);
% 1e-6 relative: a published table carries about 6 significant digits.
isEven = max(abs(width - width(1))) <= 1e-6 * abs(width(1));
if isEven && size(rows, 1) >= nRows
    rgb = [rows(:, 2:4); rows(end, 6:8)];
    return
end
z = rows(1, 1) + (rows(end, 5) - rows(1, 1)) * ((1:nRows).' - 0.5) / nRows;
k = max(sum(z >= rows(:, 1).', 2), 1);
t = min(max((z - rows(k, 1)) ./ (rows(k, 5) - rows(k, 1)), 0), 1);
rgb = rows(k, 2:4) + t .* (rows(k, 6:8) - rows(k, 2:4));
end

% ======================================================================
function writeCpt(S, path)
%WRITECPT  Re-emit a slice table the way READCPT keeps it.
%   %.10g preserves every value sscanf produced from the file - the
%   integers a published table carries survive bitwise, which is what
%   the O20 round-trip asserts.
arguments
    S (1, 1) struct
    path (1, 1) string
end
if ~isfield(S, 'Slices') || size(S.Slices, 2) ~= 8
    error('geo:colormaps:NotACptStruct', ...
        ['write expects the struct read returns: a Slices field of ' ...
         'width 8 (z1 r g b z2 r g b).']);
end
% writelines, not fprintf: the barePrinting gate is right that +geo
% owns no print statements, and emitting a string array needs none.
body = compose("%.10g %.10g %.10g %.10g %.10g %.10g %.10g %.10g", ...
    S.Slices);
out = ['# Written by geo.colormaps("write"), geoMap v2.'; ...
    "# COLOR_MODEL = RGB"; body];
try
    writelines(out, path);
catch
    error('geo:colormaps:FileNotWritable', 'Cannot write %s.', path);
end
end

function [a, b] = leadingArguments_colormaps(a, b)
% The optional positional arguments, as the arguments block declared them.
arguments
    a = []
    b = []
end
end

function data = dataArguments_colormaps(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Mask = []
end
end
