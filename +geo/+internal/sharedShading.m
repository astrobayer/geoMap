function shading = sharedShading(spec, isMap, requested)
%GEO.INTERNAL.SHAREDSHADING  One normalisation scale across a panel's maps.
%
%   SYNTAX
%     shading = GEO.INTERNAL.SHAREDSHADING(spec, isMap, requested)
%
%   DESCRIPTION
%     Pools every map tile's directional derivative and derives ONE
%     offset and sigma for all of them (PV-190b). The mirror measured
%     what per-tile statistics do: two tiles of one field with the
%     escarpment in the east one, sigmas differing 2.07x, and a 0.102
%     tone step across the seam at amplitude 0.6 - the same gradient
%     value at different tones either side of a line the data does not
%     have. Pooling reproduces the whole-field normalisation exactly,
%     which is what a reader assumes a panel is.
%
%     IT LOOKS BEFORE IT ACTS. Nothing is derived unless some tile asked
%     for normalisation, so a panel of plain Lambertian tiles pays
%     nothing and receives nothing. The derivative pooled is the one
%     each tile will compute, obtained by asking GEO.HILLSHADE with the
%     tile's own Basemap options, so ZFactor "auto" resolves per tile
%     exactly as it will when drawing.
%
%     WHY IT IS NOT IN GEO.PANEL. It was, and the front crossed its
%     200-line budget (F8: fronts grow thick). The same happened at
%     PV-171 and produced GEO.INTERNAL.OUTERTILELABELS; this is the same
%     remedy for the same reason.
%
%   INPUTS
%     spec       (1,:) struct   The panel's tile specs.
%     isMap      (1,:) logical  Which tiles are maps.
%     requested  double         The panel's SharedShading option: EMPTY
%                               means on when more than one map, false
%                               means off.
%
%   OUTPUTS
%     shading  struct  NormalizeOffset and NormalizeSigma, named as the
%                      GEO.HILLSHADE options they are so the struct
%                      injects as it stands - or EMPTY when nothing is
%                      shared, which a caller must test for.
%
%   ACCURACY
%     Exact: the statistics come from GEO.INTERNAL.NORMALIZESTATISTICS,
%     the same authority GEO.HILLSHADE uses for its own defaults.
%
%   ERRORS
%     Tiles:
%       geo:panel:MixedNormalization - tiles ask for different kinds. A
%                                      Laplace and a Cauchy tile have no
%                                      single sigma to share, and that is
%                                      refused rather than resolved by
%                                      picking one.
%
%   EXAMPLE
%     s = geo.internal.sharedShading(spec, isMap, []);
%
%   See also GEO.PANEL, GEO.HILLSHADE, GEO.INTERNAL.NORMALIZESTATISTICS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 03-Sep-2026 | Claude Opus 5 (Anthropic)

arguments
    spec (1,:) struct
    isMap (1,:) logical
    requested double
end

shading = [];
if isequal(requested, false) || nnz(isMap) < 2
    return
end

n = numel(spec);
kinds = strings(1, n);
pool = cell(1, n);
for k = 1:n
    if ~isMap(k), continue, end
    [nvB, base] = basemapOptionsOf(spec(k));
    kind = "none";
    if isfield(base, 'Normalize'), kind = string(base.Normalize); end
    if kind == "none", continue, end
    kinds(k) = kind;
    d = spec(k).Data;
    src = [];
    if isfield(d, 'Topo') && ~isempty(d.Topo)
        src = d.Topo;
    elseif isfield(d, 'Z')
        src = d.Z;
    end
    if isempty(src), continue, end
    [~, aux] = geo.hillshade(d.Lon, d.Lat, src, nvB{:});
    pool{k} = aux.Derivative(:);
end
kinds = unique(kinds(strlength(kinds) > 0));
if isempty(kinds)
    return
end
if numel(kinds) > 1
    error('geo:panel:MixedNormalization', ...
        ['Tiles ask for different normalisations (%s). A Laplace and a ' ...
         'Cauchy tile have no single sigma to share; make them the ' ...
         'same, or set SharedShading = false.'], strjoin(kinds, ', '));
end
[o, s] = geo.internal.normalizeStatistics(vertcat(pool{:}), kinds);
% Field names ARE the option names, so the struct injects as it is.
shading = struct('NormalizeOffset', o, 'NormalizeSigma', s);
end

% ======================================================================
function [nv, base] = basemapOptionsOf(s)
%BASEMAPOPTIONSOF  A tile's Basemap struct, and its hillshade fields as
%   name-values GEO.HILLSHADE accepts - Azimuth, ZFactor, Normalize - so
%   the pooling pass computes the derivative the draw will.
base = struct();
opts = {};
if isfield(s, 'Options') && ~isempty(s.Options)
    opts = s.Options;
    if ~iscell(opts), opts = {opts}; end
end
for i = 1:2:numel(opts) - 1
    if string(opts{i}) == "Basemap" && isstruct(opts{i + 1})
        base = opts{i + 1};
    end
end
fields = ["Azimuth" "ZFactor" "Normalize"];
present = fields(isfield(base, fields));
nv = cell(1, 2 * numel(present));
for i = 1:numel(present)
    nv{2 * i - 1} = char(present(i));
    nv{2 * i} = base.(present(i));
end
end
