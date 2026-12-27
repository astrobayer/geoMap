function [cLim, spec] = panelSharedLimits(spec, isMap, options)
%GEO.INTERNAL.PANELSHAREDLIMITS  One colour scale across every map tile.
%
%   SYNTAX
%     [CLIM, SPEC] = GEO.INTERNAL.PANELSHAREDLIMITS(SPEC, ISMAP, OPTIONS)
%
%   DESCRIPTION
%     Extracted VERBATIM from GEO.PANEL's sharedLimits and valuesOf
%     locals, the same move that produced GEO.INTERNAL.PANELSHAREDBAR:
%     the front is an L4 orchestrator with a 200 executable line budget
%     and stood at 199 when batch E - the page (PV-195), the strip under
%     the shared bar (PV-204) and the per-tile seat (PV-205) - needed
%     room in it. Which tiles share a scale, and what that scale is, is
%     arithmetic over the data and not orchestration, so it moves out.
%     The rules below are the original round's, unchanged.
%
%     DEFAULT ON FOR MORE THAN ONE MAP. A reader assumes panels are
%     comparable unless told they are not, and four maps with four
%     silent colour limits invite exactly the wrong conclusion. The
%     limits come from every map's data together, at the 2nd and 98th
%     percentiles, the same clip GEO.BASEMAP applies to one field.
%
%     AN ANOMALY MAKES THE SCALE SYMMETRIC (D-083). One bar stands for
%     all maps, so they share the colour map as well: where any map tile
%     is an "anomaly" grid and the shared limits are symmetric about
%     zero, every map tile that states neither limits nor colours of its
%     own gets the one name, also a tile whose grid says nothing.
%
%   INPUTS
%     spec     (1,:) struct   GEO.PANEL's tile spec; Data is read.
%     isMap    (1,:) logical  True where the tile is a map.
%     options  (1,1) struct   GEO.PANEL's resolved options; SharedCLim
%                             is read: EMPTY derives, a 2-vector fixes,
%                             FALSE leaves every tile to its own scale.
%
%   OUTPUTS
%     cLim  (1,2) double  The shared limits, or [NaN NaN] when the tiles
%                         are not to share one.
%     spec  (1,:) struct  The spec, with that name in the Basemap options
%                         of the map tiles where the rule above says so.
%
%   ACCURACY
%     The percentiles are GEO.QUANTILE's and carry its claim; nothing is
%     computed here beyond gathering the finite values. A degenerate
%     field, all one value, gets limits one unit either side so a
%     colour scale of zero width is never handed to a tile.
%
%   ERRORS
%     (none raised) SharedCLim arrives validated by GEO.PANEL's
%     arguments block.
%
%   EXAMPLE
%     cLim = geo.internal.panelSharedLimits(spec, isMap, options);
%
%   LIMITATIONS
%     Reads Z from a grid and Obs from a track or point set; any other
%     Data contributes nothing, so a panel of only such tiles shares no
%     scale and says so with NaN. WHICH numbers those are is
%     GEO.INTERNAL.TILESPEC's answer, not this function's: PV-234's film
%     pools the same tiles under a different rule, and the reading had
%     to stop being a local here before it was copied (F6).
%
%   See also GEO.PANEL, GEO.QUANTILE, GEO.INTERNAL.PANELSHAREDBAR,
%   GEO.INTERNAL.TILESPEC.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Sep-2026 | Claude Fable 5.1 (Anthropic)

arguments
    spec (1,:) struct
    isMap (1,:) logical
    options (1,1) struct
end

cLim = [NaN NaN];
anomaly = any(arrayfun(@isAnomalyMap, spec));
if numel(options.SharedCLim) == 2
    cLim = options.SharedCLim(:).';
    spec = withOneColormap(spec, anomaly, cLim);
    return
end
if isequal(options.SharedCLim, false) || nnz(isMap) < 2
    return
end
% Collected and joined once (F13).
parts = cell(1, numel(spec));
for k = 1:numel(spec)
    if ~isMap(k), continue, end
    parts{k} = geo.internal.tileSpec("values", spec(k));
end
v = vertcat(parts{:});
v = v(isfinite(v));
if isempty(v)
    return
end
if anomaly
    cLim = geo.symmetricLimits(v);
else
    cLim = geo.quantile(v, [2 98]);
end
if cLim(1) == cLim(2)
    cLim = cLim + [-1 1];
end
spec = withOneColormap(spec, anomaly, cLim);
end

% ======================================================================
function tf = isAnomalyMap(s)
%ISANOMALYMAP  A tile of type "map" whose grid says it is an anomaly.
tf = geo.internal.tileSpec("type", s) == "map" && isfield(s, 'Data') && ...
    geo.internal.fieldColours("isAnomaly", s.Data);
end

function spec = withOneColormap(spec, anomaly, cLim)
%WITHONECOLORMAP  The name every map under the shared bar is drawn in.
name = geo.internal.fieldColours("name", anomaly, cLim);
if name ~= "vik"
    return                      % what each tile would take by itself
end
if ~isfield(spec, 'Options')
    [spec.Options] = deal({});
end
for k = 1:numel(spec)
    if geo.internal.tileSpec("type", spec(k)) ~= "map"
        continue
    end
    nv = geo.internal.tileSpec("options", spec(k));
    at = find(string(nv(1:2:end)) == "Basemap", 1);
    if ~isempty(at) && isstruct(nv{2 * at}) && isfield(nv{2 * at}, 'CLim')
        continue                % limits of its own: it decides by them
    end
    spec(k).Options = geo.internal.withData(nv, "Basemap", ...
        struct('ColormapName', name));
end
end
