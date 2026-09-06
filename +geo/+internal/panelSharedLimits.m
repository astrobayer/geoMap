function cLim = panelSharedLimits(spec, isMap, options)
%GEO.INTERNAL.PANELSHAREDLIMITS  One colour scale across every map tile.
%
%   SYNTAX
%     CLIM = GEO.INTERNAL.PANELSHAREDLIMITS(SPEC, ISMAP, OPTIONS)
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
%     scale and says so with NaN.
%
%   See also GEO.PANEL, GEO.QUANTILE, GEO.INTERNAL.PANELSHAREDBAR.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Sep-2026 | Claude Fable 5.1 (Anthropic)

arguments
    spec (1,:) struct
    isMap (1,:) logical
    options (1,1) struct
end

cLim = [NaN NaN];
if isequal(options.SharedCLim, false) || nnz(isMap) < 2
    if numel(options.SharedCLim) == 2
        cLim = options.SharedCLim(:).';
    end
    return
end
if numel(options.SharedCLim) == 2
    cLim = options.SharedCLim(:).';
    return
end
% Collected and joined once (F13).
parts = cell(1, numel(spec));
for k = 1:numel(spec)
    if ~isMap(k), continue, end
    parts{k} = valuesOf(spec(k));
end
v = vertcat(parts{:});
v = v(isfinite(v));
if isempty(v)
    return
end
cLim = geo.quantile(v, [2 98]);
if cLim(1) == cLim(2)
    cLim = cLim + [-1 1];
end
end

% ======================================================================
function v = valuesOf(s)
%VALUESOF  The field a map tile will colour by, as a column.
d = s.Data;
if isstruct(d) && isfield(d, 'Z')
    v = double(d.Z(:));
elseif isstruct(d) && isfield(d, 'Obs')
    v = double(d.Obs(:));
else
    v = [];
end
end
