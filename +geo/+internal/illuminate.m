function rgb = illuminate(rgb, intensity, options)
%GEO.INTERNAL.ILLUMINATE  GMT's illumination: move (s,v), never the hue.
%
%   SYNTAX
%     rgb = GEO.INTERNAL.ILLUMINATE(rgb, intensity)
%     rgb = GEO.INTERNAL.ILLUMINATE(rgb, intensity, MinSV = [1 0.3])
%
%   DESCRIPTION
%     A SIGNED intensity in [-1, 1] moves the colour toward one of two
%     limit pairs in HSV: toward (0.1, 1) - washed out and bright - for
%     a positive intensity, toward (1, 0.3) - saturated and dark - for a
%     negative one, by |intensity|. Hue is never touched. The pairs are
%     GMT's COLOR_HSV_MAX_S/V and COLOR_HSV_MIN_S/V, options here
%     because they are GMT's defaults and not laws.
%
%     WHAT THIS IS FOR, AND WHAT IT IS NOT. PV-187 said the present
%     path - a scalar multiply in sRGB - shifts hue where GMT does not.
%     It does not: the mirror measured hue preserved to 1.5e-12 degrees
%     and saturation to 1.4e-16, because scaling all three channels
%     equally scales V alone. The row was amended. What the multiply
%     cannot do is LIGHTEN, and that is PV-188: a one-sided shade
%     darkens flat ground to 0.8096 at the default light elevation, so
%     every colour in the map is 19 per cent down before any relief is
%     drawn, and the colour a colormap promised is never the colour on
%     screen. A signed intensity is zero on flat ground and leaves it
%     alone.
%
%     RECOVERABILITY SURVIVES, which is the property the multiply was
%     chosen for: given the intensity, the move inverts - measured at
%     1.1e-14 through the inverse in the mirror.
%
%   INPUTS
%     rgb        (N,3) double  Colours in [0,1], gamma-encoded sRGB.
%     intensity  (N,1) double  Signed, in [-1,1]. Clipped if outside.
%
%   OPTIONS
%     MinSV   [1 0.3]   (s,v) approached as intensity goes to -1.
%     MaxSV   [0.1 1]   (s,v) approached as intensity goes to +1.
%
%   OUTPUTS
%     rgb  (N,3) double  The illuminated colours, in [0,1].
%
%   ACCURACY
%     Exact to the HSV round trip. Zero intensity is the identity to
%     1.0e-15 and hue is preserved to 1.4e-13, both measured in the
%     mirror (hillshade_illumination_pv187_pv188).
%
%   ERRORS
%     Size:
%       geo:illuminate:SizeMismatch - intensity does not match rgb
%
%   EXAMPLE
%     c = geo.internal.illuminate([0.2 0.4 0.8], -0.5);
%
%   See also GEO.HILLSHADE, GEO.COLORMAPS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 05-Sep-2026 | Claude Opus 5 (Anthropic)

arguments
    rgb (:,3) double {mustBeInRange(rgb, 0, 1)}
    intensity double
    options.MinSV (1,2) double {mustBeInRange(options.MinSV, 0, 1)} = [1 0.3]
    options.MaxSV (1,2) double {mustBeInRange(options.MaxSV, 0, 1)} = [0.1 1]
end

intensity = intensity(:);
if ~isscalar(intensity) && numel(intensity) ~= size(rgb, 1)
    error('geo:illuminate:SizeMismatch', ...
        'intensity has %d elements and rgb has %d rows.', ...
        numel(intensity), size(rgb, 1));
end
i = min(max(intensity, -1), 1);
hsv = rgb2hsv(rgb);
positive = i >= 0;
targetS = options.MinSV(1) * ones(size(i));
targetV = options.MinSV(2) * ones(size(i));
targetS(positive) = options.MaxSV(1);
targetV(positive) = options.MaxSV(2);
f = abs(i);
hsv(:, 2) = hsv(:, 2) + f .* (targetS - hsv(:, 2));
hsv(:, 3) = hsv(:, 3) + f .* (targetV - hsv(:, 3));
rgb = hsv2rgb(hsv);
end
