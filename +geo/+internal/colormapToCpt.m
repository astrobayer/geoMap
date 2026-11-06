function lines = colormapToCpt(cmap, cLim, options)
%GEO.INTERNAL.COLORMAPTOCPT  An RGB colormap and its limits as a GMT colour table.
%
%   SYNTAX
%     LINES = GEO.INTERNAL.COLORMAPTOCPT(CMAP, CLIM)
%     LINES = GEO.INTERNAL.COLORMAPTOCPT(..., NaNColor = c)
%
%   DESCRIPTION
%     Writes the colours geoMap already resolved, rather than asking GMT
%     for a palette of the same name. Two reasons. GMT's "viridis" and
%     MATLAB's are separate samplings of one published map and need not
%     agree to the last bit; and geoMap's colour authority is
%     GEO.COLORMAPS, so a GMT figure that looked a palette up by name
%     would have two authorities for one colour (R1). PV-247, D-072.
%
%     MATLAB'S RULE, KEPT. CLIM spread over size(CMAP,1) equal bins, each
%     bin one flat colour - which is what IMAGE with CDataMapping =
%     "scaled" draws. Each CPT slice is therefore a constant-colour
%     interval z_k z_k+1 with the same RGB at both ends. B and F are the
%     end colours, which is how a MATLAB axes clamps out-of-range values;
%     N is the NaN colour.
%
%   INPUTS
%     cmap  (:,3) double  RGB in [0,1], one row per bin.
%     cLim  (1,2) double  Data limits; finite, increasing.
%
%   OUTPUTS
%     lines  (:,1) string  The CPT, one line per element; write with
%                          WRITELINES.
%
%   OPTIONS
%     NaNColor  (1,3) double  [1 1 1]  RGB for N.
%
%   ACCURACY
%     Colours: rounded to integers 0..255, GMT's own resolution; the
%     largest rounding is 0.5/255 per channel. Slice boundaries: printed
%     with %.15g, exact for every double they hold.
%
%   ERRORS
%     Input:
%       geo:colormapToCpt:BadLimits  - not finite or not increasing
%
%   EXAMPLE
%     c = geo.internal.colormapToCpt(geo.colormaps("get", "viridis", 8), [-1 1]);
%     writelines(c, fullfile(tempdir, "viridis.cpt"))
%
%   LIMITATIONS
%     Linear spacing only, as MATLAB's CLim is.
%
%   See also GEO.COLORMAPS, GEO.GMTSCRIPT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Nov-2026 | Claude Opus 5.5 (Anthropic)
%   Reviewed by a human before release. Updates append below this line.

arguments
    cmap (:,3) double {mustBeInRange(cmap, 0, 1)}
    cLim (1,2) double
    options.NaNColor (1,3) double {mustBeInRange(options.NaNColor, 0, 1)} = [1 1 1]
end

if ~all(isfinite(cLim)) || cLim(2) <= cLim(1)
    error('geo:colormapToCpt:BadLimits', ...
        'CLim must be finite and increasing; got [%g %g].', cLim(1), cLim(2));
end

n = size(cmap, 1);
edges = cLim(1) + (cLim(2) - cLim(1)) * (0:n) / n;
edges(end) = cLim(2);                       % exact top edge, no roundoff
rgb = round(255 * cmap);
lines = strings(n + 4, 1);
lines(1) = "# geoMap colormap, " + n + " bins, CLim [" ...
    + sprintf('%.15g', cLim(1)) + " " + sprintf('%.15g', cLim(2)) + "]";
for k = 1:n
    c = sprintf('%d/%d/%d', rgb(k, :));
    lines(k + 1) = sprintf('%.15g\t%s\t%.15g\t%s', edges(k), c, edges(k + 1), c);
end
lines(n + 2) = "B" + sprintf('\t%d/%d/%d', rgb(1, :));
lines(n + 3) = "F" + sprintf('\t%d/%d/%d', rgb(end, :));
lines(n + 4) = "N" + sprintf('\t%d/%d/%d', round(255 * options.NaNColor));
end
