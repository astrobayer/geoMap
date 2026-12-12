function [shade, aux] = hillshade(lon, lat, topo, options)
%GEO.HILLSHADE  Analytic Horn hillshade with the spherical metric.
%
%   SYNTAX
%     SHADE = GEO.HILLSHADE(LON, LAT, TOPO)
%     SHADE = GEO.HILLSHADE(LON, LAT, TOPO, Name, Value)
%
%   DESCRIPTION
%     Replaces v1's OpenGL lighting (decision D-009, defect F9). v1 lit
%     its surface with LIGHT plus SHADING INTERP plus FaceAlpha, which
%     made the rendered image depend on the renderer, the display and the
%     export path; the same figure exported two ways did not match.
%     Computing the shade analytically makes it data, so it is
%     deterministic, testable against an outside authority, and identical
%     on screen and in a PDF.
%
%     THE METRIC IS THE CORRECTNESS POINT. East-west spacing on a sphere
%     is R*cos(lat)*dlon and therefore varies PER ROW; north-south spacing
%     R*dlat does not. A gradient that ignores that under-shades high
%     latitudes, smoothly enough to look plausible. The test that catches
%     it is the ratio of the measured slope of the SAME east-west ramp at
%     latitude 0 and latitude 60, which must be exactly 1/cos(60) = 2.
%     Measured in the mirror at 1.9999878; no oracle supplies this, so it
%     is checked analytically (mirror limit L10).
%
%     CERTIFIED AGAINST ORACLE O8. The mirror's implementation of this
%     same kernel reproduces `gdaldem hillshade`'s uint8 output EXACTLY -
%     0 DN over 18 094 interior pixels - with slope agreeing to 4.2e-5
%     degrees and aspect to 8.2e-4 degrees, on two independent GDAL
%     routes and two GDAL versions. What O8 cannot certify is the
%     cos(lat) metric above, because GDAL has no per-row spacing.
%
%     NORMALISATION IS OPT-IN, AND IT IS GMT'S PIPELINE, NOT A HYBRID
%     (PV-189, D-063). The raw Lambertian has a known cost: gradient
%     magnitude has a heavy tail, so on a subdued field with one steep
%     feature nearly the whole field sits at one tone while the feature
%     carries all the contrast. Measured in the mirror on such a field:
%     99.9% of cells in a single tone bin, 0.006 of 4 bits of tone
%     entropy. GMT's remedy is to normalise the DIRECTIONAL DERIVATIVE
%     through a cumulative distribution before it becomes an intensity -
%     Laplace with the L1 norm (-Ne) or Cauchy with the L2 norm (-Nt) -
%     and under Normalize that is exactly what happens: no Lambertian,
%     the normalised derivative IS the intensity, as in GMT. The same
%     field then uses 3.86 bits. It stays OFF by default because GMT's
%     own default is off; -Ne0.6 is GMT's advice, and the advice here is
%     the same: try Normalize = "laplace", NormalizeAmplitude = 0.6.
%
%     What O8 cannot certify is the normalisation either, because
%     gdaldem has none, and there is no GMT on any machine this toolbox
%     runs on. The oracle is the published formula (mirror limit L13),
%     whose invariants and closed forms the mirror froze first.
%
%   INPUTS
%     lon   (1,:) double  Degrees East, ascending, uniform.
%     lat   (:,1) double  Degrees North, ascending or descending, uniform.
%     topo  (M,N) double  Elevation in metres. M = numel(lat).
%
%   OPTIONS
%     Azimuth    (1,1) double  [315]     Light direction, deg cw from N.
%     Elevation  (1,1) double  [45]      Light height above the horizon.
%     Ambient    (1,1) double  [0.35]    Floor, so shadows are not black.
%     Range       "lambert"  "lambert" | "signed". The shipped shade is
%                            one-sided, in [Ambient, 1], so it can only
%                            darken - and it darkens LEVEL ground to
%                            0.8096 at the default elevation, putting
%                            every colour 19 per cent down before any
%                            relief is drawn. "signed" is GMT's
%                            intensity in [-1, 1], zero on flat ground,
%                            so a slope toward the light LIGHTENS
%                            (PV-188). Pair it with GEO.COLORMAPS'
%                            ShadeMode = "hsv"; opt-in, and the default
%                            is unchanged (D-065).
%     ZFactor    (1,1)         ["auto"]  Vertical exaggeration, or "auto".
%     Multi      (1,1) logical [false]   Blend four USGS azimuths.
%     Radius     (1,1) double  [6371.0072] km.
%     Normalize  (1,1) string  ["none"]   "none" | "laplace" | "cauchy".
%                                         GMT's -Ne and -Nt: the
%                                         directional derivative along
%                                         the light, normalised through
%                                         a cumulative Laplace or Cauchy
%                                         distribution, IS the intensity.
%                                         Off by default (D-063); a good
%                                         first try, GMT's own advice, is
%                                         "laplace" with amplitude 0.6.
%     NormalizeAmplitude  (1,1) double [1] The bound the normalised
%                                         intensity saturates at.
%     NormalizeOffset    []               EMPTY derives it: the mean of
%                                         the directional derivative.
%     NormalizeSigma     []               EMPTY derives it: the L1 norm
%                                         for "laplace", the L2 norm for
%                                         "cauchy". A panel that wants
%                                         one tone scale across every
%                                         tile hands the same two numbers
%                                         to each (PV-190b).
%
%   OUTPUTS
%     shade  (M,N) double  In [Ambient, 1]. NaN topography gives 1, i.e.
%                          fully lit, so a gap does not draw as a shadow.
%     aux    (1,1) struct  Fields:
%                            Derivative  (M,N) double  the directional
%                                        derivative along Azimuth after
%                                        ZFactor - what a panel pools to
%                                        derive one offset and sigma for
%                                        every tile (PV-190b).
%                            ZFactor     (1,1) double  the factor used,
%                                        resolved if it was "auto".
%                            Kind        (1,1) string  Normalize as
%                                        applied.
%
%   ACCURACY
%     Flat terrain gives exactly Ambient + (1-Ambient)*sin(Elevation);
%     measured 1.1e-16 in the mirror, analytic. The metric ratio above is
%     asserted at 1e-5 relative.
%
%     ZFACTOR="AUTO" CARRIES ITS SPAN (§2.11). It scales the relief so the
%     median non-zero slope is about 30 degrees, computed from THIS grid's
%     own gradient distribution. The rule is therefore data-derived: a
%     grid of a different resolution or a different region gets a
%     different factor, by design, and two grids shaded side by side will
%     not share one unless ZFactor is given explicitly.
%
%   ERRORS
%     Input geometry:
%       geo:hillshade:SizeMismatch - size(topo) is not [numel(lat) numel(lon)]
%
%   EXAMPLE
%     s = geo.hillshade(G.Lon, G.Lat, G.Topo, Multi = true);
%
%   LIMITATIONS
%     Horn's 3x3 operator, so it sees only immediate neighbours: a feature
%     one cell wide is smoothed away, and the shade of a coarse grid is
%     not the shade of a fine one downsampled. Edges use replicate
%     padding, which flattens the outermost row and column slightly.
%
%   See also GEO.COLORMAPS, GEO.BASEMAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    lon (1,:) double {mustBeReal}
    lat (:,1) double {mustBeReal}
    topo double {mustBeReal}
    options.Azimuth (1,1) double {mustBeReal} = 315
    options.Elevation (1,1) double {mustBeReal} = 45
    options.Ambient (1,1) double {mustBeInRange(options.Ambient, 0, 1)} = 0.35
    % PV-188. OPT-IN, and the default is unchanged (D-065, with D-063 as
    % precedent). "lambert" is the shipped one-sided shade in [Ambient,1];
    % "signed" is GMT's intensity in [-1,1], zero on ground lit exactly as
    % flat ground is, so a slope toward the light LIGHTENS and one away
    % darkens. The one-sided form cannot leave flat ground alone at any
    % elevation: measured 0.8096 at 45 degrees, so every colour is 19 per
    % cent down before any relief is drawn.
    options.Range (1,1) string {mustBeMember(options.Range, ...
        ["lambert" "signed"])} = "lambert"
    options.ZFactor = "auto"
    options.Multi (1,1) logical = false
    options.Radius (1,1) double {mustBePositive} = 6371.0072
    % PV-189 / D-063. OFF by default - GMT's own default is none, and
    % -Ne0.6 is its advice to a user who does not know what to pick, not
    % what grdgradient does unasked. Offset and Sigma are EMPTY per R5 so
    % that "derive it from this field" is distinguishable from a caller
    % who handed the same number in - which is what PV-190b does across a
    % panel's tiles.
    options.Normalize (1,1) string {mustBeMember(options.Normalize, ...
        ["none" "laplace" "cauchy"])} = "none"
    options.NormalizeAmplitude (1,1) double {mustBePositive} = 1
    options.NormalizeOffset {mustBeScalarOrEmpty, mustBeReal, mustBeFinite} = []
    options.NormalizeSigma {mustBeScalarOrEmpty, mustBeReal, mustBePositive} = []
end

if ~isequal(size(topo), [numel(lat) numel(lon)])
    error('geo:hillshade:SizeMismatch', ...
        'topo is %dx%d but the axes give %dx%d.', ...
        size(topo, 1), size(topo, 2), numel(lat), numel(lon));
end

d2r = pi / 180;
rm = options.Radius * 1000;
dlon = median(diff(lon)) * d2r;
dlat = median(diff(lat)) * d2r;

% Per-row east-west spacing: the whole point. abs() because a descending
% latitude axis is legitimate and its sign belongs to the axis, not to
% the distance between two cells.
dx = abs(rm * cos(lat * d2r) * dlon);
dy = abs(rm * dlat);

z = topo;
gapMask = isnan(z);
if any(gapMask(:))
    % Fill gaps for the gradient so a hole does not cast a false ridge on
    % its rim, then restore them at the end.
    z(gapMask) = mean(z(~gapMask), 'omitnan');
end

zf = options.ZFactor;
if (isstring(zf) || ischar(zf)) && string(zf) == "auto"
    zf = autoZFactor(z, dx, dy);
end

[gx, gy] = hornGradients(z * zf, dx, dy);

% PV-189. ONE INTENSITY MODEL PER CALL, chosen by Normalize. "none" is
% the Lambertian cosine on an ambient floor, unchanged to the bit.
% Otherwise it is GMT's pipeline exactly: grdgradient -A yields the
% DIRECTIONAL DERIVATIVE along the light, -N normalises it into
% [-amp, amp] through a cumulative distribution, and that IS the
% intensity grdimage -I uses - GMT has no Lambertian at all. Compressing
% the magnitude inside the Lambertian instead was considered and
% refused: nothing published defines it, so nothing could certify it.
% The mirror froze this pipeline's numbers first (tools/mirror/geomap_mirror/
% hillshade.py, check_normalisation) and the points below cite them.
if options.Normalize == "none"
    shadeFor = @(azDeg) lambert(gx, gy, azDeg, options.Elevation, ...
    options.Ambient, options.Range);
else
    shadeFor = @(azDeg) normalisedShade(gx, gy, azDeg, options);
end

% AUX carries the directional derivative along Azimuth after ZFactor,
% which is what a panel pools to derive ONE offset and sigma for every
% tile (PV-190b). Reported whatever Normalize is, so the pooling pass can
% ask before deciding; under Multi it is the primary azimuth's.
aA = options.Azimuth * pi / 180;
aux = struct('Derivative', -(gx * sin(aA) + gy * cos(aA)), ...
    'ZFactor', zf, 'Kind', options.Normalize);

if options.Multi
    % USGS four-azimuth blend with sin-squared weights. Guards the blend,
    % not the kernel: each component is the same model below.
    az = [225 270 315 360];
    w = sind(az - options.Azimuth + 90).^2;
    w = w / sum(w);
    shade = zeros(size(z));
    for i = 1:4
        shade = shade + w(i) * shadeFor(az(i));
    end
else
    shade = shadeFor(options.Azimuth);
end

% A gap is not a shadow: unlit data would read as a dark feature.
shade(gapMask) = 1;
end

% ======================================================================
function [gx, gy] = hornGradients(z, dx, dy)
%HORNGRADIENTS  The 3x3 operator, via conv2 on a replicate-padded array.
p = [z(1, :); z; z(end, :)];
p = [p(:, 1), p, p(:, end)];
kx = [-1 0 1; -2 0 2; -1 0 1] / 8;
ky = [-1 -2 -1; 0 0 0; 1 2 1] / 8;
gx = conv2(p, rot90(kx, 2), 'valid') ./ dx;   % dx broadcasts per row
gy = conv2(p, rot90(ky, 2), 'valid') / dy;
end

function s = lambert(gx, gy, azDeg, elevDeg, ambient, range)
%LAMBERT  cos(incidence), clamped at zero, on an ambient floor.
slope = atan(hypot(gx, gy));
aspect = mod(atan2(-gx, -gy), 2*pi);
zen = (90 - elevDeg) * pi / 180;
cang = cos(zen) * cos(slope) + ...
       sin(zen) * sin(slope) .* cos(azDeg * pi / 180 - aspect);
if range == "signed"
    % PV-188: recentred on the flat-ground cosine, so level ground reads
    % 0 EXACTLY and each side uses its whole half. Vectorised - cang is
    % the whole grid, and an if on it would test only its first element.
    flat = cos(zen);
    s = zeros(size(cang));
    up = cang >= flat;
    s(up) = (cang(up) - flat) / (1 - flat);
    s(~up) = (cang(~up) - flat) / flat;
    s = min(max(s, -1), 1);
else
    s = ambient + (1 - ambient) * max(cang, 0);
end
end

function s = normalisedShade(gx, gy, azDeg, options)
%NORMALISEDSHADE  GMT's -A then -N, then intensity to shade.
%   The directional derivative is positive where the surface rises
%   TOWARDS the light, so a lit face reads bright. The normalised value
%   in [-amp, amp] is mapped to [Ambient, 1] with the mid-tone at zero:
%   the ambient floor is kept so that switching Normalize on does not
%   also change the darkest tone available - the two paths share one
%   contract. Elevation plays no part, exactly as it plays none in -A.
a = azDeg * pi / 180;
g = -(gx * sin(a) + gy * cos(a));
gn = normaliseGradient(g, options.Normalize, options.NormalizeAmplitude, ...
    options.NormalizeOffset, options.NormalizeSigma);
amp = options.NormalizeAmplitude;
s = options.Ambient + (1 - options.Ambient) * (0.5 + 0.5 * gn / amp);
end

function gn = normaliseGradient(g, kind, amp, offset, sigma)
%NORMALISEGRADIENT  grdgradient -Ne and -Nt, as their manual defines them.
%   -Ne, Laplace:  gn = amp * sign(d) * (1 - exp(-sqrt(2) |d| / sigma)),
%                  sigma defaulting to the L1 norm of d = g - offset.
%   -Nt, Cauchy:   gn = (2 amp / pi) * atan(d / sigma),
%                  sigma defaulting to the L2 norm of d.
%   Both are odd about the offset and bounded by +/-amp, which is what
%   cures a heavy tail: a handful of steep cells can no longer carry the
%   whole contrast, because the map saturates. The offset defaults to
%   the mean, GMT's own default. The mirror pins the L1/L2 choice by
%   inverting the formula over a fixed field (swapped norms miss by 3.83
%   against 1e-9 there), and TestB2's precision points cite its closed
%   forms at one sigma.
% One authority for the defaults (R1): the same function GEO.PANEL uses
% to pool every tile's derivative, so the two cannot drift apart.
[o, s] = geo.internal.normalizeStatistics(g, kind);
if isempty(offset), offset = o; end
if isempty(sigma),  sigma = s;  end
d = g - offset;
if kind == "laplace"
    gn = amp * sign(d) .* (1 - exp(-sqrt(2) * abs(d) / sigma));
else
    gn = (2 * amp / pi) * atan(d / sigma);
end
end

function zf = autoZFactor(z, dx, dy)
%AUTOZFACTOR  Scale the relief so the median non-zero slope is about 30 deg.
%   Data-derived, so it carries the span of the grid it was measured on
%   (§2.11). See the ACCURACY block.
[gx, gy] = hornGradients(z, dx, dy);
g = hypot(gx, gy);
g = g(isfinite(g) & g > 0);
if isempty(g)
    zf = 1;                     % flat: nothing to exaggerate
    return
end
target = tan(30 * pi / 180);
zf = target / median(g);
end
