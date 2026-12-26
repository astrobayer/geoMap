function cLim = resolveCLim(options, Z)
%GEO.INTERNAL.RESOLVECLIM  The colour limits of a field, by geoMap's one rule.
%
%   SYNTAX
%     CLIM = GEO.INTERNAL.RESOLVECLIM(OPTIONS, Z)
%
%   DESCRIPTION
%     Explicit, symmetric, percentile or plain range - in that order -
%     then a range-less result widened by half a unit. This
%     is the rule that decides what colour a value gets, so it is the one
%     number a reader of a mass map most needs to trust, and it has ONE
%     home. Until PV-245 it was a local function of GEO.BASEMAP; D-072's
%     GMT compiler must state the same limits to GMT, and a copy there
%     would have been a second authority (R1). Both renderers now read it.
%
%     SYMMETRIC EVEN WHEN THE DATA IS ONE-SIDED. An all-positive field
%     with Divergent = true still gets limits about zero, because the
%     colormap's midpoint means zero and moving it would put the neutral
%     colour on a value that is not neutral.
%
%   INPUTS
%     options  (1,1) struct  The fields GEO.BASEMAP validates, read here:
%                            CLim (1,2) double, data units, NaN when not
%                            given; Divergent (1,1) logical; CLimMode
%                            (1,1) string, "auto" | "percentile";
%                            CLimPercentile (1,2) double, percent.
%     Z        double        The field, any size; NaN is a gap.
%
%   OUTPUTS
%     cLim  (1,2) double  Data units, finite and increasing ALWAYS. A
%                         constant or all-NaN field, which has no range,
%                         gets mid +/- 0.5 (mid 0 when nothing is finite):
%                         widening keeps the colour mapping defined, and
%                         refusing to draw would be worse.
%
%   OPTIONS
%     (none)
%
%   ACCURACY
%     Exact: no arithmetic beyond GEO.QUANTILE and GEO.SYMMETRICLIMITS,
%     whose own ACCURACY blocks hold; CLimPercentile = [2 98] of 0:100 is
%     [2 98], asserted. Until 6.0.0 the percentages were divided by 100 on
%     the way, and [2 98] drew the limits of [0.02 0.98]. MOVED WHOLE, AND THAT IS THE POINT: the
%     GMT prototype's hand copy of this rule stopped at the first END and
%     so never had the widening - its "bitwise" agreement held on five
%     cases none of which was constant or all-NaN (R-080).
%
%   ERRORS
%     (none; validation is GEO.BASEMAP's)
%
%   EXAMPLE
%     o = struct(CLim = [NaN NaN], Divergent = true, CLimMode = "auto", ...
%         CLimPercentile = [2 98]);
%     cLim = geo.internal.resolveCLim(o, peaks(50))
%
%   LIMITATIONS
%     Reads the four fields named above and nothing else; a caller that
%     wants a different rule is asking for a different decision, not an
%     option of this one.
%
%   See also GEO.BASEMAP, GEO.GMTSCRIPT, GEO.QUANTILE, GEO.SYMMETRICLIMITS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Nov-2026 | Claude Opus 5.5 (Anthropic)
%   Reviewed by a human before release. Updates append below this line.

arguments
    options (1,1) struct
    Z double
end

if ~any(isnan(options.CLim))
    cLim = options.CLim;
elseif options.Divergent
    if options.CLimMode == "percentile"
        cLim = geo.symmetricLimits(Z, max(options.CLimPercentile));
    else
        cLim = geo.symmetricLimits(Z);
    end
elseif options.CLimMode == "percentile"
    % GEO.QUANTILE takes PER CENT. A division by 100 here gave the 0.02th
    % and the 0.98th percentile, so nearly every cell saturated (PV-273).
    cLim = geo.quantile(Z, options.CLimPercentile);
else
    cLim = [min(Z(:), [], 'omitnan'), max(Z(:), [], 'omitnan')];
end
if ~all(isfinite(cLim)) || diff(cLim) <= 0
    % A constant or all-NaN field has no range. Widening by half a unit
    % keeps the colour mapping defined; refusing to draw would be worse.
    mid = cLim(1);
    if ~isfinite(mid), mid = 0; end
    cLim = mid + [-0.5 0.5];
end
end
