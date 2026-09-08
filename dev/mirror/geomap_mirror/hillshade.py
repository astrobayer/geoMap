"""geomap_mirror.hillshade — Horn hillshade, and oracle O8.

Mirrors what `geo.hillshade` will compute in Stage B (handover §7.4 B.2.5),
and measures it against oracle O8 (`gdaldem hillshade` / `slope` /
`aspect`, Horn), which `gdal_oracle.py` makes reachable.

THE ONE CORRECTNESS POINT, and the reason this is not a plain image
filter: on a longitude/latitude grid the east-west spacing is
`R*cos(lat)*dlon` and therefore varies PER ROW, while the north-south
spacing `R*dlat` does not.  A gradient that ignores that metric under-
shades high latitudes, and does so smoothly enough to look plausible.
The test that catches it is the ratio of the measured slope of the SAME
east-west ramp at latitude 0 and latitude 60, which must be exactly
1/cos(60) = 2.

WHAT O8 CAN AND CANNOT CERTIFY, measured rather than assumed:

  * GDAL has no per-row metric.  It is therefore an oracle for the Horn
    KERNEL on a constant-spacing tile, and says nothing about the cos(lat)
    correction.  That correction is checked analytically instead (limit
    L10).
  * `gdaldem hillshade` emits uint8 (1..255), so it cannot certify a shade
    beyond ~1/254 = 3.9e-3.  `gdaldem slope` and `aspect` emit Float32 and
    certify the gradient itself to ~1e-6 (limit L9).  The gradient is the
    part worth certifying; the Lambertian step after it is three lines of
    closed-form trigonometry with its own exact flat-terrain check.

geoMap v2.0 mirror | 15-Aug-2026 | Claude Opus 5 (Anthropic)
"""

from __future__ import annotations

import numpy as np

from . import gdal_oracle as G
from . import kernels as K

D2R = np.pi / 180.0


# ---------------------------------------------------------------------------
# The kernel
# ---------------------------------------------------------------------------
def horn_gradients(z, dx, dy):
    """Horn 3x3 gradients.

    INPUTS
      z   (M,N) float   Elevation.  Row 0 is the SOUTHERNMOST row, matching
                        geoMap's grid convention (ascending latitude), NOT
                        a GeoTIFF's north-up convention.
      dx  (M,1) or float  East-west spacing, in z units.  A COLUMN vector
                        broadcasts per row, which is the spherical case.
      dy  float         North-south spacing, in z units.

    OUTPUTS
      gx  (M,N) float   dz/d(east).
      gy  (M,N) float   dz/d(north).

    Edges use replicate padding, so the outermost row and column carry a
    one-sided difference.  Stated because it is a choice: reflecting would
    force zero gradient at the edge, which is a claim about the terrain.
    """
    z = np.asarray(z, dtype=float)
    p = np.pad(z, 1, mode="edge")
    # a b c   <- north (higher row index in geoMap convention)
    # d e f
    # g h i   <- south
    nw, n_, ne = p[2:, :-2], p[2:, 1:-1], p[2:, 2:]
    w_, e_ = p[1:-1, :-2], p[1:-1, 2:]
    sw, s_, se = p[:-2, :-2], p[:-2, 1:-1], p[:-2, 2:]
    gx = ((ne + 2 * e_ + se) - (nw + 2 * w_ + sw)) / (8.0 * np.asarray(dx))
    gy = ((nw + 2 * n_ + ne) - (sw + 2 * s_ + se)) / (8.0 * dy)
    return gx, gy


def slope_aspect(gx, gy):
    """Slope (deg from horizontal) and aspect (deg cw from north, the
    direction the surface FACES, i.e. steepest descent).

    The aspect convention is GDAL's, and it was established by measuring
    a constant-gradient plane rather than by recalling it: the first
    expectation written here was 180 degrees wrong (see
    `gdal_oracle.self_test`).
    """
    slope = np.degrees(np.arctan(np.hypot(gx, gy)))
    aspect = np.degrees(np.arctan2(-gx, -gy)) % 360.0
    return slope, aspect


def lambert_shade(slope_deg, aspect_deg, azimuth=315.0, elevation=45.0,
                  ambient=0.35):
    """Lambertian shade in [0,1], with an ambient floor.

    shade = Ambient + (1 - Ambient) * max(cos(incidence), 0)

    The ambient term is what stops a shadowed slope going fully black, and
    it is why `geo.colormaps("truecolor", Shade=...)` can multiply straight
    into RGB without crushing the data it is meant to reveal.
    """
    zen = (90.0 - elevation) * D2R
    slp = slope_deg * D2R
    cang = (np.cos(zen) * np.cos(slp)
            + np.sin(zen) * np.sin(slp)
            * np.cos((azimuth - aspect_deg) * D2R))
    return ambient + (1.0 - ambient) * np.maximum(cang, 0.0)


def hillshade(lon, lat, topo, azimuth=315.0, elevation=45.0, ambient=0.35,
              zfactor=1.0, radius_km=K.AUTHALIC_RADIUS_KM):
    """Spherical-metric Horn hillshade.  Returns shade in [0,1].

    `lat` ascends.  Spacing is derived from the coordinate vectors, never
    from a step passed in beside them: a step and a vector that disagree is
    a silent wrong answer, and the vector is the thing that was measured.
    """
    lon = np.asarray(lon, dtype=float)
    lat = np.asarray(lat, dtype=float)
    r_m = radius_km * 1000.0
    dlon = np.median(np.diff(lon)) * D2R
    dlat = np.median(np.diff(lat)) * D2R
    dx = (r_m * np.cos(lat * D2R) * dlon)[:, None]     # per row
    dy = r_m * dlat
    gx, gy = horn_gradients(np.asarray(topo, float) * zfactor, dx, dy)
    slope, aspect = slope_aspect(gx, gy)
    return lambert_shade(slope, aspect, azimuth, elevation, ambient)


# ---------------------------------------------------------------------------
# PV-189: GMT's gradient normalisations, pre-validated here first
# ---------------------------------------------------------------------------
def directional_derivative(gx, gy, azimuth):
    """GMT's `grdgradient -A`: the slope along the illumination azimuth.

    Positive where the surface rises TOWARDS the light, so a lit face reads
    bright. GMT has no Lambertian at all: this quantity, normalised, IS the
    intensity `grdimage -I` uses. That is the pipeline PV-189 adopts, and
    the reason (b) - compressing the magnitude inside the Lambertian - was
    not built: nothing published defines it, so nothing could certify it.
    """
    a = azimuth * D2R
    return -(gx * np.sin(a) + gy * np.cos(a))


def normalize_gradient(g, kind="laplace", amp=1.0, offset=None, sigma=None):
    """`-Ne` (Laplace, sigma from the L1 norm) and `-Nt` (Cauchy, sigma from
    the L2 norm), exactly as GMT's grdgradient documents them.

    Both are odd about the offset and bounded by +/-amp, which is what makes
    them a cure for a heavy tail: a handful of steep cells can no longer
    carry the whole contrast, because the map saturates. The offset defaults
    to the mean of g, the scale to the corresponding norm of (g - offset),
    which are GMT's own defaults - a caller who fixes them across tiles is
    PV-190b's business, and the arguments are here so it can.
    """
    g = np.asarray(g, dtype=float)
    o = float(np.mean(g)) if offset is None else float(offset)
    d = g - o
    if kind == "laplace":
        s = float(np.mean(np.abs(d))) if sigma is None else float(sigma)
        return amp * np.sign(d) * (1.0 - np.exp(-np.sqrt(2.0) * np.abs(d) / s))
    if kind == "cauchy":
        s = float(np.sqrt(np.mean(d ** 2))) if sigma is None else float(sigma)
        return (2.0 * amp / np.pi) * np.arctan(d / s)
    raise ValueError(f"unknown normalisation {kind!r}")


def normalized_shade(gn, amp=1.0, ambient=0.35):
    """Intensity in [-amp, amp] to shade in [ambient, 1], mid-tone at zero.

    The ambient floor is kept so the two paths share a contract: a caller
    switching Normalize on does not also change the darkest tone available.
    """
    return ambient + (1.0 - ambient) * (0.5 + 0.5 * gn / amp)


def _tone_use(shade, ambient=0.35, bins=16):
    """How much of the tonal range a shade field actually occupies."""
    h, _ = np.histogram(shade, bins=bins, range=(ambient, 1.0))
    p = h / h.sum()
    entropy = float(-(p[p > 0] * np.log2(p[p > 0])).sum())
    return {"largest_bin_fraction": float(p.max()),
            "tone_entropy_bits": entropy,
            "tone_entropy_max_bits": float(np.log2(bins))}


def check_normalisation(amp=0.6, ambient=0.35):
    """The formulas' invariants, and the measurement PV-189 is about.

    INVARIANTS (analytic, machine precision): both normalisations are zero
    at the offset, odd about it, bounded by +/-amp, and monotone. These are
    what a wrong sign or a swapped norm cannot pass.

    THE MEASUREMENT: a subdued field with one steep feature - the shape of a
    topography backdrop under a regional GRACE field. The claim in the row
    is that the raw Lambertian puts nearly all of such a field in ONE tone,
    and the numbers are recorded so the MATLAB implementation can be held
    to them rather than to a description.
    """
    # Invariants on a symmetric synthetic sample.
    g = np.linspace(-5.0, 5.0, 1001)
    inv = {}
    for kind in ("laplace", "cauchy"):
        gn = normalize_gradient(g, kind, amp, offset=0.0, sigma=1.0)
        inv[kind] = {
            "zero_at_offset": float(abs(normalize_gradient(np.array([0.0]), kind, amp, 0.0, 1.0)[0])),
            "odd_max_abs": float(np.max(np.abs(gn + gn[::-1]))),
            "bounded_by_amp": bool(np.all(np.abs(gn) < amp)),
            "monotone": bool(np.all(np.diff(gn) > 0)),
            "value_at_one_sigma": float(normalize_gradient(np.array([1.0]), kind, amp, 0.0, 1.0)[0]),
        }
    # Closed forms at one sigma, for the MATLAB precision points to cite.
    inv["laplace"]["value_at_one_sigma_expected"] = float(amp * (1 - np.exp(-np.sqrt(2))))
    inv["cauchy"]["value_at_one_sigma_expected"] = float(2 * amp / np.pi * np.arctan(1.0))

    # The heavy-tailed field.
    rng = np.random.default_rng(7)
    lat = np.linspace(40.0, 60.0, 121)
    lon = np.linspace(-10.0, 20.0, 181)
    LON, LAT = np.meshgrid(lon, lat)
    z = 120.0 * np.sin(LON / 3.0) * np.cos(LAT / 4.0)
    z += 2500.0 * np.exp(-((LON - 5.0) ** 2 / 0.4 + (LAT - 50.0) ** 2 / 0.4))
    z += rng.normal(0.0, 3.0, z.shape)
    r_m = K.AUTHALIC_RADIUS_KM * 1000.0
    dlon = np.median(np.diff(lon)) * D2R
    dlat = np.median(np.diff(lat)) * D2R
    dx = (r_m * np.cos(lat * D2R) * dlon)[:, None]
    dy = r_m * dlat
    gx, gy = horn_gradients(z, dx, dy)
    az, el = 315.0, 45.0
    slope, aspect = slope_aspect(gx, gy)
    lamb = lambert_shade(slope, aspect, az, el, ambient)
    gd = directional_derivative(gx, gy, az)
    tone = {
        "lambertian": _tone_use(lamb, ambient),
        "laplace": _tone_use(normalized_shade(normalize_gradient(gd, "laplace", amp), amp, ambient), ambient),
        "cauchy": _tone_use(normalized_shade(normalize_gradient(gd, "cauchy", amp), amp, ambient), ambient),
    }
    # THE NORM CHOICE, PINNED. Every invariant above survives a swapped norm
    # - odd, bounded, monotone and the one-sigma value are all evaluated at
    # sigma = 1 - and the first fault injection was caught only by a tone
    # bound with a 5% margin. So the sigma the code ACTUALLY used on this
    # field is read back by inverting the formula at every interior cell,
    # and compared with the norm it should have used. On this field L2 is
    # 4.8x L1, so a swap cannot pass a 1e-9 relative tolerance.
    d = gd - gd.mean()
    l1 = float(np.mean(np.abs(d)))
    l2 = float(np.sqrt(np.mean(d ** 2)))
    tone["sigma_default_laplace_L1"] = l1
    tone["sigma_default_cauchy_L2"] = l2
    tone["sigma_L2_over_L1"] = l2 / l1
    gn_e = normalize_gradient(gd, "laplace", amp)
    gn_t = normalize_gradient(gd, "cauchy", amp)
    ok_e = (np.abs(gn_e) > 0.05 * amp) & (np.abs(gn_e) < 0.95 * amp)
    ok_t = (np.abs(gn_t) > 0.05 * amp) & (np.abs(gn_t) < 0.95 * amp)
    s_e = -np.sqrt(2.0) * np.abs(d[ok_e]) / np.log(1.0 - np.abs(gn_e[ok_e]) / amp)
    s_t = d[ok_t] / np.tan(gn_t[ok_t] * np.pi / (2.0 * amp))
    tone["laplace_uses_its_own_norm_residual"] = float(abs(np.median(s_e) - l1) / l1)
    tone["cauchy_uses_its_own_norm_residual"] = float(abs(np.median(s_t) - l2) / l2)
    # The claim itself, as a boolean the acceptance file can freeze: the
    # normalised field uses MORE of the tonal range than the raw one.
    tone["laplace_more_tones_than_lambertian"] = bool(
        tone["laplace"]["tone_entropy_bits"] > tone["lambertian"]["tone_entropy_bits"])
    return {"amp": amp, "ambient": ambient, "invariants": inv,
            "tone_use_heavy_tailed_field": tone,
            "note": "no GMT in the sandbox or on CI: the published formula is the "
                    "oracle (analytic), O8 is gdaldem and has no -N"}


def check_shared_normalisation(amp=0.6):
    """PV-190b, pre-validated: the seam a panel gets when every tile
    normalises with its OWN offset and sigma, against none when the
    statistics are computed once for the whole panel.

    The heavy-tailed field is split into two tiles with the escarpment
    entirely in the east one. Per-tile normalisation then sees a subdued
    west tile and a steep east tile and stretches each to its own [-amp,
    amp], so the same gradient value lands at different tones either side
    of the seam. Shared statistics are, by construction, the whole-field
    normalisation restricted to each tile - which is the design PV-190b
    asks for and the reason NormalizeOffset and NormalizeSigma exist on
    the MATLAB side.
    """
    rng = np.random.default_rng(7)
    lat = np.linspace(40.0, 60.0, 121)
    lon = np.linspace(-10.0, 20.0, 181)
    LON, LAT = np.meshgrid(lon, lat)
    z = 120.0 * np.sin(LON / 3.0) * np.cos(LAT / 4.0)
    z += 2500.0 * np.exp(-((LON - 12.0) ** 2 / 0.4 + (LAT - 50.0) ** 2 / 0.4))
    z += rng.normal(0.0, 3.0, z.shape)
    r_m = K.AUTHALIC_RADIUS_KM * 1000.0
    dx = (r_m * np.cos(lat * D2R) * (np.median(np.diff(lon)) * D2R))[:, None]
    dy = r_m * np.median(np.diff(lat)) * D2R
    gx, gy = horn_gradients(z, dx, dy)
    gd = directional_derivative(gx, gy, 315.0)
    seam = 90                                   # west = [:, :seam], east = [:, seam:]
    west, east = gd[:, :seam], gd[:, seam:]

    # Per tile: each derives its own offset and sigma.
    own_w = normalize_gradient(west, "laplace", amp)
    own_e = normalize_gradient(east, "laplace", amp)
    # Shared: offset and sigma from the WHOLE field, handed to both tiles.
    o = float(gd.mean())
    sg = float(np.mean(np.abs(gd - o)))
    sh_w = normalize_gradient(west, "laplace", amp, o, sg)
    sh_e = normalize_gradient(east, "laplace", amp, o, sg)
    whole = normalize_gradient(gd, "laplace", amp)

    out = {
        # the artefact: the same cells, normalised per tile vs shared,
        # summarised by the tone step across the seam
        "per_tile_seam_step": float(abs(np.median(own_w[:, -1] - sh_w[:, -1])
                                        - np.median(own_e[:, 0] - sh_e[:, 0]))),
        # shared statistics ARE the whole-field normalisation, restricted
        "shared_equals_whole_field_max_abs": float(max(
            np.max(np.abs(sh_w - whole[:, :seam])), np.max(np.abs(sh_e - whole[:, seam:])))),
        # and the per-tile sigmas differ by the relief the tiles hold
        "sigma_east_over_west": float(np.mean(np.abs(east - east.mean()))
                                      / np.mean(np.abs(west - west.mean()))),
    }
    out["per_tile_seam_is_visible"] = bool(out["per_tile_seam_step"] > 0.05 * amp)
    return out


# ---------------------------------------------------------------------------
# Measurements
# ---------------------------------------------------------------------------
def check_flat_terrain(elevation=45.0, ambient=0.35):
    """Flat terrain has slope 0, so shade = Ambient + (1-Ambient)*sin(elev).

    Analytically exact, so the tolerance is machine precision.  This is the
    check that a metric error CANNOT pass and a Lambertian error cannot
    survive.
    """
    lat = np.linspace(-60.0, 60.0, 61)
    lon = np.linspace(-30.0, 30.0, 61)
    z = np.zeros((lat.size, lon.size))
    s = hillshade(lon, lat, z, elevation=elevation, ambient=ambient)
    want = ambient + (1.0 - ambient) * np.sin(elevation * D2R)
    return {"expected": float(want),
            "max_abs_error": float(np.max(np.abs(s - want)))}


def check_metric_ratio():
    """The test that catches a missing cos(lat).

    The SAME east-west elevation ramp, in metres per degree of longitude,
    is physically steeper near the pole because a degree of longitude is
    shorter there.  Measured slope at latitude 60 must therefore exceed
    that at latitude 0 by exactly 1/cos(60) = 2.
    """
    lon = np.linspace(-10.0, 10.0, 201)
    out = {}
    for lat_c in (0.0, 60.0):
        lat = lat_c + np.linspace(-0.5, 0.5, 21)
        z = np.tile(100.0 * lon, (lat.size, 1))        # 100 m per degree lon
        r_m = K.AUTHALIC_RADIUS_KM * 1000.0
        dx = (r_m * np.cos(lat * D2R) * (np.median(np.diff(lon)) * D2R))[:, None]
        dy = r_m * np.median(np.diff(lat)) * D2R
        gx, _ = horn_gradients(z, dx, dy)
        out[lat_c] = float(np.median(np.abs(gx[2:-2, 2:-2])))
    ratio = out[60.0] / out[0.0]
    return {"slope_lat0": out[0.0], "slope_lat60": out[60.0],
            "ratio": float(ratio), "expected": 1.0 / np.cos(60.0 * D2R),
            "rel_error": float(abs(ratio - 2.0) / 2.0)}


def check_against_gdal(seed=42):
    """Oracle O8, on a constant-spacing tile where GDAL is a valid authority.

    A random but smooth surface, so the comparison exercises every branch
    of the aspect quadrant logic rather than one favourable direction.
    """
    if not G.available():
        return {"skipped": "GDAL not reachable", **G.provenance()}
    rng = np.random.default_rng(seed)
    ny, nx, d = 120, 160, 30.0                       # 30 m pixels, planar
    coarse = rng.normal(0.0, 120.0, (ny // 8 + 2, nx // 8 + 2))
    yi = np.linspace(0, coarse.shape[0] - 1, ny)
    xi = np.linspace(0, coarse.shape[1] - 1, nx)
    from scipy.interpolate import RectBivariateSpline
    z = RectBivariateSpline(np.arange(coarse.shape[0]),
                            np.arange(coarse.shape[1]), coarse)(yi, xi)

    # GeoTIFF row 0 is north; the mirror's row 0 is south.  Flipping here
    # rather than "adjusting a sign later" keeps the convention in one
    # place, which is the only way a sign error stays findable.
    z_north_up = np.flipud(z)

    gdal_slope = np.flipud(G.dem(z_north_up, d, d, "slope",
                                 extra=["-s", "1", "-alg", "Horn"]))
    gdal_aspect = np.flipud(G.dem(z_north_up, d, d, "aspect",
                                  extra=["-alg", "Horn"]))
    gdal_shade = np.flipud(G.dem(z_north_up, d, d, "hillshade",
                                 extra=["-s", "1", "-alg", "Horn",
                                        "-az", "315", "-alt", "45",
                                        "-z", "1"]))

    gx, gy = horn_gradients(z, d, d)
    slope, aspect = slope_aspect(gx, gy)

    # Compare the interior only: GDAL's -compute_edges and the mirror's
    # replicate padding are different edge POLICIES, and comparing them
    # would measure the policy rather than the kernel.
    sl = slice(2, -2)
    ds = np.abs(slope[sl, sl] - gdal_slope[sl, sl])
    # Aspect is undefined on a flat pixel and wraps at 360; compare only
    # where there is a real gradient, and compare the circular difference.
    live = slope[sl, sl] > 0.5
    da = np.abs((aspect[sl, sl] - gdal_aspect[sl, sl] + 180.0) % 360.0 - 180.0)

    # GDAL's hillshade byte: 1 + 254*cang, clamped to 1 where cang <= 0.
    cang = (lambert_shade(slope, aspect, 315.0, 45.0, 0.0))
    want_byte = np.where(cang <= 0, 1.0, 1.0 + 254.0 * cang)
    dh = np.abs(np.round(want_byte[sl, sl]) - gdal_shade[sl, sl])

    return {
        **G.provenance(),
        "slope_max_abs_error_deg": float(np.max(ds)),
        "aspect_max_abs_error_deg": float(np.max(da[live])),
        "aspect_pixels_compared": int(live.sum()),
        "hillshade_max_abs_error_dn": float(np.max(dh)),
        "hillshade_quantisation_dn": 1.0,
        "note": ("slope/aspect are Float32 and certify the Horn kernel; "
                 "hillshade is uint8 and certifies only to 1 DN = 1/254"),
    }


# ----------------------------------------------------------------------
# PV-187 / PV-188: GMT's illumination, and what the present path costs.
#
# GMT's COLOR_HSV_MIN_S / MIN_V and MAX_S / MAX_V.  A negative intensity
# moves the colour toward (1, 0.3) - fully saturated and dark - and a
# positive one toward (0.1, 1) - washed out and bright.  Hue is never
# touched.  The pair are options here and in the toolbox, defaulting to
# these, because they are GMT's defaults and not laws.
HSV_MIN_SV = (1.0, 0.3)
HSV_MAX_SV = (0.1, 1.0)


def rgb_to_hsv(rgb):
    """Plain HSV, so the mirror does not depend on a colour library."""
    rgb = np.asarray(rgb, dtype=float)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    live = d > 0
    i = (mx == r) & live
    h[i] = ((g - b)[i] / d[i]) % 6.0
    i = (mx == g) & live
    h[i] = ((b - r)[i] / d[i]) + 2.0
    i = (mx == b) & live
    h[i] = ((r - g)[i] / d[i]) + 4.0
    s = np.where(mx > 0, d / np.where(mx > 0, mx, 1.0), 0.0)
    return np.stack([h * 60.0, s, mx], -1)


def hsv_to_rgb(hsv):
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    c = v * s
    hp = (h / 60.0) % 6.0
    x = c * (1.0 - np.abs(hp % 2.0 - 1.0))
    m = v - c
    z = np.zeros_like(c)
    seg = np.floor(hp).astype(int) % 6
    pick = [seg == k for k in range(6)]
    r = np.select(pick, [c, x, z, z, x, c])
    g = np.select(pick, [x, c, c, x, z, z])
    b = np.select(pick, [z, z, x, c, c, x])
    return np.stack([r + m, g + m, b + m], -1)


def illuminate(rgb, intensity, min_sv=HSV_MIN_SV, max_sv=HSV_MAX_SV):
    """GMT's rule: move (s, v) toward a limit pair by |intensity|."""
    hsv = rgb_to_hsv(rgb)
    i = np.clip(np.asarray(intensity, dtype=float), -1.0, 1.0)
    tgt_s = np.where(i >= 0, max_sv[0], min_sv[0])
    tgt_v = np.where(i >= 0, max_sv[1], min_sv[1])
    f = np.abs(i)
    out = hsv.copy()
    out[..., 1] = hsv[..., 1] + f * (tgt_s - hsv[..., 1])
    out[..., 2] = hsv[..., 2] + f * (tgt_v - hsv[..., 2])
    return hsv_to_rgb(out)


def signed_intensity(slope_deg, aspect_deg, azimuth=315.0, elevation=45.0):
    """PV-188: relief carried SYMMETRICALLY about the unshaded colour.

    The Lambertian cosine, recentred so a surface lit exactly as flat
    ground would be reads ZERO.  A slope toward the light is positive and
    lightens; one away is negative and darkens.  Flat ground is left
    alone, which the one-sided path cannot do at any elevation.
    """
    s = np.asarray(slope_deg, dtype=float) * D2R
    a = np.asarray(aspect_deg, dtype=float) * D2R
    az = azimuth * D2R
    el = elevation * D2R
    cang = np.sin(el) * np.cos(s) + np.cos(el) * np.sin(s) * np.cos(az - a)
    flat = np.sin(el)                       # the cosine on level ground
    hi = 1.0 - flat
    lo = flat
    out = np.where(cang >= flat, (cang - flat) / hi, (cang - flat) / lo)
    return np.clip(out, -1.0, 1.0)


def check_illumination(elevation=45.0, ambient=0.35):
    """PV-187 and PV-188 measured together, including the row's own premise.

    THE ROW'S STATED REASON FOR PV-187 IS WRONG AND THIS RECORDS IT: a
    scalar multiply preserves hue AND saturation exactly - it scales V
    alone - so "GMT never touches hue" is not what separates the two
    paths.  What does: the present path has no positive half, so FLAT
    GROUND IS DARKENED before any relief is drawn, by 19% at the default
    elevation and 32.5% at 30 degrees.  GMT's signed intensity is zero
    there and leaves the colour alone.
    """
    rng = np.random.default_rng(7)
    rgb = rng.random((4000, 3))
    k = rng.uniform(ambient, 1.0, 4000)[:, None]
    h0 = rgb_to_hsv(rgb)
    hs = rgb_to_hsv(rgb * k)
    inten = rng.uniform(-1.0, 1.0, 4000)
    lit = rgb_to_hsv(illuminate(rgb, inten))

    pedestal = {}
    for el in (30.0, 45.0, 60.0):
        flat = float(lambert_shade(np.array([0.0]), np.array([0.0]),
                                   315.0, el, ambient)[0])
        pedestal[f"el{int(el)}"] = flat

    zero = np.abs(illuminate(rgb, np.zeros(4000)) - rgb).max()
    flat_signed = float(np.abs(signed_intensity(np.array([0.0]),
                                                np.array([0.0]),
                                                315.0, elevation)[0]))
    # Invertibility: the transform is recoverable given the intensity,
    # which is the virtue the present path was written for and which the
    # HSV path keeps. Solve back for (s, v) and compare.
    i = inten[np.abs(inten) < 0.99]
    c = rgb[:i.size]
    fwd = rgb_to_hsv(illuminate(c, i))
    tgt_s = np.where(i >= 0, HSV_MAX_SV[0], HSV_MIN_SV[0])
    tgt_v = np.where(i >= 0, HSV_MAX_SV[1], HSV_MIN_SV[1])
    f = np.abs(i)
    back = np.stack([fwd[..., 0],
                     (fwd[..., 1] - f * tgt_s) / (1.0 - f),
                     (fwd[..., 2] - f * tgt_v) / (1.0 - f)], -1)
    inv = float(np.abs(hsv_to_rgb(back) - c).max())

    return {
        "multiply_max_hue_shift_deg": float(
            np.abs((hs[..., 0] - h0[..., 0] + 180.0) % 360.0 - 180.0).max()),
        "multiply_max_saturation_shift": float(
            np.abs(hs[..., 1] - h0[..., 1]).max()),
        "hsv_max_hue_shift_deg": float(
            np.abs((lit[..., 0] - h0[..., 0] + 180.0) % 360.0 - 180.0).max()),
        "one_sided_flat_shade": pedestal,
        "signed_flat_intensity": flat_signed,
        "hsv_zero_intensity_max_abs_change": float(zero),
        "hsv_invertible_max_abs_error": inv,
    }


def measure():
    """Everything this module contributes to reference_values.json."""
    return {
        "hillshade_flat_terrain": check_flat_terrain(),
        "hillshade_metric_ratio_lat60_over_lat0": check_metric_ratio(),
        "hillshade_vs_O8_gdal": check_against_gdal(),
        "hillshade_normalisation_pv189": check_normalisation(),
        "hillshade_shared_normalisation_pv190b": check_shared_normalisation(),
        "hillshade_illumination_pv187_pv188": check_illumination(),
    }


if __name__ == "__main__":
    import json

    print(json.dumps(measure(), indent=2))
