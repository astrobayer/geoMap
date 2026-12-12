function [offset, sigma] = normalizeStatistics(d, kind)
%GEO.INTERNAL.NORMALIZESTATISTICS  The offset and scale GMT's -N derives.
%
%   SYNTAX
%     [offset, sigma] = GEO.INTERNAL.NORMALIZESTATISTICS(d, kind)
%
%   DESCRIPTION
%     The two numbers a gradient normalisation is centred and scaled by,
%     computed the way grdgradient's manual defines them: the offset is
%     the mean of the directional derivative, the scale is the L1 norm
%     of the residual for the Laplace form (-Ne) and the L2 norm for the
%     Cauchy form (-Nt).
%
%     ONE AUTHORITY, TWO CALLERS (R1). GEO.HILLSHADE derives them when a
%     caller gives none; GEO.PANEL derives them ONCE from every tile's
%     derivative pooled together and hands the same pair to each tile
%     (PV-190b). If the rule lived in both places they would drift, and
%     a drift here is exactly the seam the panel exists to remove: the
%     mirror measured per-tile statistics leaving a 0.102 step across
%     the seam at amplitude 0.6, against zero when shared.
%
%   INPUTS
%     d     double        The directional derivative, any shape. NaN is
%                         ignored, as a gap in the topography must be.
%     kind  (1,1) string  "laplace" or "cauchy".
%
%   OUTPUTS
%     offset  (1,1) double  mean(d), omitting NaN.
%     sigma   (1,1) double  mean(|d - offset|) for "laplace",
%                           sqrt(mean((d - offset)^2)) for "cauchy".
%
%   ACCURACY
%     Exact to the arithmetic: two reductions. The mirror pins which
%     norm belongs to which kind by inverting the formula over a fixed
%     field (tools/mirror/geomap_mirror/hillshade.py, check_normalisation),
%     where a swapped pair misses by 3.83 against 1e-9.
%
%   ERRORS
%     Codes:
%       MATLAB:validators:mustBeMember - kind is neither form
%
%   EXAMPLE
%     [o, s] = geo.internal.normalizeStatistics(randn(50), "laplace");
%
%   See also GEO.HILLSHADE, GEO.PANEL.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 03-Sep-2026 | Claude Opus 5 (Anthropic)

arguments
    d double
    kind (1,1) string {mustBeMember(kind, ["laplace" "cauchy"])}
end

offset = mean(d(:), 'omitnan');
r = d(:) - offset;
if kind == "laplace"
    sigma = mean(abs(r), 'omitnan');
else
    sigma = sqrt(mean(r.^2, 'omitnan'));
end
end
