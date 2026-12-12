"""geomap_mirror.stage_a — pre-validation for Stage A (L0 + longitude topology).

Handover §7.3 names the numbers Stage A will assert. Debt V1's standing rule
says none of them may be asserted until the mirror has reproduced it, so
this module reproduces them and reports the disagreements BEFORE any MATLAB
is written.

Four groups:

  1. THE DECLARED DOMAINS. `crs.Domain` is meant to be "the single
     authority for every projection limit in the toolbox", replacing v1's
     scattered `cosc <` literals (F12). But the four numbers the handover
     declares — stereographic 154, gnomonic 84, azimuthalequidistant 178,
     orthographic 90 — are v1's literals ROUNDED, not limits derived from
     anything. Replacing a magic number with the same magic number in a
     nicer struct is not what F12 asked for. This measures what each
     literal actually corresponds to and what the mathematics actually
     requires, so the declared value can be a decision with a reason
     rather than an inheritance.

  2. THE DEGENERATE CONIC. `|n| < 1e-12 -> geo:crs:DegenerateConic`. The
     handover's robustness test says "LCC with p1 = -p2 gives n exactly 0
     (not roughly zero)". Exactness is a claim about floating-point
     arithmetic and is checked here rather than assumed.

  3. THE WRAP. `wrapLongitude(180,0) == -180` and `wrapLongitude(-180,0)
     == -180` EXACTLY, bitwise. The chosen formula must be checked for
     that, because a formula that is right to 1e-12 fails the stated
     criterion and every downstream seam test inherits the error.

  4. THE GREAT CIRCLE. Already measured at Stage 0 (5837.2 km spherical,
     -0.268% against the WGS84 geodesic); re-checked here so Stage A's
     assertion cites a number this module reproduced.

geoMap v2.0 mirror | 15-Aug-2026 | Claude Opus 5 (Anthropic)
"""

from __future__ import annotations

import numpy as np

from . import kernels as K
from . import oracle as O

D2R = K.D2R


# ---------------------------------------------------------------------------
# 1. What v1's magic literals actually mean
# ---------------------------------------------------------------------------
def _area_scale(lon, lat, crs, d=1e-6):
    """The Jacobian's area scale at ONE named point, so a number that says
    'at 80N' is at 80N - the first version took the sample's maximum
    latitude, ~89.9, and called it 80N (R3)."""
    lon = np.array([lon], float)
    lat = np.array([lat], float)
    x1, y1 = K.project(lon + d, lat, crs)
    x0, y0 = K.project(lon - d, lat, crs)
    x3, y3 = K.project(lon, lat + d, crs)
    x2, y2 = K.project(lon, lat - d, crs)
    jac = np.abs(((x1 - x0) / (2 * d)) * ((y3 - y2) / (2 * d))
                 - ((x3 - x2) / (2 * d)) * ((y1 - y0) / (2 * d)))
    return float((jac * (180.0 / np.pi) ** 2 / np.cos(np.radians(lat)))[0])


def check_equal_earth():
    """PV-184: Equal Earth against O4, and the equal-area claim itself.

    Certified rather than asserted: PROJ has eqearth, so the forward is
    compared to it directly over a random sample, the Newton inverse is
    round-tripped, and the AREA SCALE - the property Robinson cannot
    satisfy, and the whole reason this projection is being added - is
    measured from the Jacobian rather than taken from the paper.
    """
    crs = K.Crs("equalearth", lon0=0.0)
    rng = np.random.default_rng(11)
    lon = rng.uniform(-180.0, 180.0, 4000)
    lat = rng.uniform(-89.9, 89.9, 4000)
    x, y = K.project(lon, lat, crs)
    px, py = O.project(lon, lat, crs)
    back_lon, back_lat = K.unproject(x, y, crs)

    d = 1e-6
    x1, y1 = K.project(lon + d, lat, crs)
    x0, y0 = K.project(lon - d, lat, crs)
    x3, y3 = K.project(lon, lat + d, crs)
    x2, y2 = K.project(lon, lat - d, crs)
    jac = np.abs(((x1 - x0) / (2 * d)) * ((y3 - y2) / (2 * d))
                 - ((x3 - x2) / (2 * d)) * ((y1 - y0) / (2 * d)))
    area = jac * (180.0 / np.pi) ** 2 / np.cos(np.radians(lat))

    # The same sample through robinson, for the contrast the row is about.
    rob = K.Crs("robinson", lon0=0.0)
    rx1, ry1 = K.project(lon + d, lat, rob)
    rx0, ry0 = K.project(lon - d, lat, rob)
    rx3, ry3 = K.project(lon, lat + d, rob)
    rx2, ry2 = K.project(lon, lat - d, rob)
    rjac = np.abs(((rx1 - rx0) / (2 * d)) * ((ry3 - ry2) / (2 * d))
                  - ((rx3 - rx2) / (2 * d)) * ((ry1 - ry0) / (2 * d)))
    rarea = rjac * (180.0 / np.pi) ** 2 / np.cos(np.radians(lat))

    return {
        "vs_O4_max_abs_x": float(np.nanmax(np.abs(x - px))),
        "vs_O4_max_abs_y": float(np.nanmax(np.abs(y - py))),
        "round_trip_max_deg": float(max(np.nanmax(np.abs(back_lon - lon)),
                                        np.nanmax(np.abs(back_lat - lat)))),
        "area_scale_max_abs_error": float(np.nanmax(np.abs(area - 1.0))),
        "robinson_area_scale_max_over_sample": float(np.nanmax(rarea)),
        "robinson_area_scale_at_80N": _area_scale(60.0, 80.0, rob),
        "robinson_area_scale_at_0N": _area_scale(60.0, 0.0, rob),
        "n_points": int(lon.size),
    }


def check_cylindrical_equal_area():
    """PV-184: the cylindrical equal-area family against O4, and the two
    identities that make it worth having.

    ONE FORMULA, AND THE STANDARD PARALLEL NAMES THE MEMBER - 0 Lambert's,
    30 Behrmann's, 45 Gall-Peters' - so all three are certified here
    rather than one being certified and the others assumed.

    THE EQUAL-AREA PROPERTY IS EXACT IN THE ALGEBRA, which is why it is
    measured rather than quoted: dx/dlam = cos(phi_ts) and
    dy/dphi = cos(phi)/cos(phi_ts), so the Jacobian is cos(phi) and the
    area scale is 1 at every latitude and every standard parallel. What
    the number below reports is therefore the finite difference's own
    roundoff, not the projection's error - the same character as the
    conformality residual, and registered in DRIFT.md the same way.

    AND THE STANDARD PARALLEL IS WHERE THE PARALLEL SCALE IS TRUE, not
    where both scales are: k = cos(phi_ts)/cos(phi) is 1 at phi_ts while
    h = cos(phi)/(cos(phi_ts)*cos(phi)) is 1/cos(phi_ts) there. A test
    that asserted h = 1 at the standard parallel would be asserting the
    wrong half of the pair, so the pair is spelled out.
    """
    rng = np.random.default_rng(184)
    lon = rng.uniform(-180.0, 180.0, 4000)
    lat = rng.uniform(-89.9, 89.9, 4000)
    d = 1e-6
    dx_o4 = dy_o4 = trip = area = kts = 0.0
    for ts in (0.0, 30.0, 45.0):
        crs = K.Crs("cylindricalequalarea", lon0=0.0, sp1=ts)
        x, y = K.project(lon, lat, crs)
        px, py = O.project(lon, lat, crs)
        back_lon, back_lat = K.unproject(x, y, crs)
        dx_o4 = max(dx_o4, float(np.nanmax(np.abs(x - px))))
        dy_o4 = max(dy_o4, float(np.nanmax(np.abs(y - py))))
        trip = max(trip, float(max(np.nanmax(np.abs(back_lon - lon)),
                                   np.nanmax(np.abs(back_lat - lat)))))

        x1, y1 = K.project(lon + d, lat, crs)
        x0, y0 = K.project(lon - d, lat, crs)
        x3, y3 = K.project(lon, lat + d, crs)
        x2, y2 = K.project(lon, lat - d, crs)
        jac = np.abs(((x1 - x0) / (2 * d)) * ((y3 - y2) / (2 * d))
                     - ((x3 - x2) / (2 * d)) * ((y1 - y0) / (2 * d)))
        scale = jac * (180.0 / np.pi) ** 2 / np.cos(np.radians(lat))
        area = max(area, float(np.nanmax(np.abs(scale - 1.0))))

        # k, the PARALLEL scale, at the standard parallel itself.
        xa, _ = K.project(np.array([ts * 0.0 - d]), np.array([ts]), crs)
        xb, _ = K.project(np.array([ts * 0.0 + d]), np.array([ts]), crs)
        k = float((np.abs(xb - xa) / (2 * np.radians(d))
                   / np.cos(np.radians(ts))).item())
        kts = max(kts, abs(k - 1.0))

    return {
        "vs_O4_max_abs_x": dx_o4,
        "vs_O4_max_abs_y": dy_o4,
        "round_trip_max_deg": trip,
        "area_scale_max_abs_error": area,
        "parallel_scale_at_standard_parallel_max_abs_error": kts,
        "standard_parallels_deg": [0.0, 30.0, 45.0],
        "n_points": int(lon.size),
    }


def check_oblique_mercator():
    """PV-183: the three definition forms against PROJ's omerc, and against
    each other.

    THE FORMS AGREEING IS A CLAIM NO ORACLE IS NEEDED FOR, and it is the
    one most likely to be wrong: a second point built ON the equator that
    centre-plus-azimuth defines must, fed to the two-point form, return
    the same pole. The convention error that cost two attempts here
    showed up as 207 degrees on exactly that comparison.

    PROJ certifies the SHAPE. Its omerc offsets u so its centre is the
    origin, so v is compared absolutely and u as a constant offset - the
    spread of (mine - PROJ) over the sample, which is zero when the two
    differ only by where the origin sits.

    PV-244, AND WHY THE COMPARISON IS AGAINST -v. PROJ's no_rot output is
    its raw skew (u, v) system, and that system is LEFT-HANDED: the
    image of east turns clockwise to the image of north. PROJ's default,
    rectified output is right-handed, like every other projection. Until
    06-Nov-2026 this kernel matched no_rot's v sign to 1.2e-15 and so drew
    a mirror image of the Earth; a signed comparison against a mirrored
    reference cannot see a mirror. no_rot is kept - it is the only PROJ
    output whose u runs along the oblique equator, so u stays comparable
    as an offset - and v is compared against PROJ's -v. The orientation
    measurements below are what catch this class of error: the deficit of
    sin(east->north) from 1 for this kernel AND for PROJ's rectified
    output (the reference direction is certified, not assumed), and the
    margin by which no_rot is left-handed (the explanation is measured,
    not asserted).
    """
    import pyproj

    cases = [(10.0, 45.0, 30.0), (-60.0, -20.0, 75.0), (140.0, 10.0, -40.0),
             (0.0, 60.0, 120.0), (-170.0, 35.0, 15.0)]
    rng = np.random.default_rng(3)
    worst_v = 0.0
    worst_u_spread = 0.0
    for lonc, latc, alpha in cases:
        lonp, latp = K.oblique_pole(dict(form="centre_azimuth", lonc=lonc,
                                         latc=latc, alpha=alpha))
        pj = pyproj.Proj(proj="omerc", R=1.0, lonc=lonc, lat_0=latc,
                         alpha=alpha, gamma=alpha, no_rot=True, no_off=True)
        lon = lonc + rng.uniform(-40.0, 40.0, 400)
        lat = np.clip(latc + rng.uniform(-25.0, 25.0, 400), -85.0, 85.0)
        u, v = K.oblique_forward(lon, lat, lonp, latp)
        px, py = pj(lon, lat)
        worst_v = max(worst_v, float(np.nanmax(np.abs(v + py))))
        d = u - px
        worst_u_spread = max(worst_u_spread,
                             float(np.nanmax(d) - np.nanmin(d)))

    # The two-point form, against PROJ's own two-point parameterisation.
    # The third pair is the SECOND REVERSED, whose cross product points
    # south. Without it the northern canonicalisation in oblique_pole is
    # untested: fault-injected by removing that flip, the first two pairs
    # passed unchanged, because both happen to give a northern pole.
    two = [(-10.0, 20.0, 40.0, 55.0), (120.0, -30.0, 160.0, 5.0),
           (160.0, 5.0, 120.0, -30.0)]
    worst_v2 = 0.0
    on_equator = 0.0
    for lon1, lat1, lon2, lat2 in two:
        lonp, latp = K.oblique_pole(dict(form="two_points", lon1=lon1,
                                         lat1=lat1, lon2=lon2, lat2=lat2))
        pj = pyproj.Proj(proj="omerc", R=1.0, lon_1=lon1, lat_1=lat1,
                         lon_2=lon2, lat_2=lat2, no_rot=True, no_off=True)
        lon = np.linspace(lon1 - 5.0, lon2 + 5.0, 60)
        lat = np.linspace(lat1 - 5.0, lat2 + 5.0, 60)
        u, v = K.oblique_forward(lon, lat, lonp, latp)
        px, py = pj(lon, lat)
        worst_v2 = max(worst_v2, float(np.nanmax(np.abs(v + py))))
        _, ve = K.oblique_forward(np.array([lon1, lon2]),
                                  np.array([lat1, lat2]), lonp, latp)
        on_equator = max(on_equator, float(np.nanmax(np.abs(ve))))

    # THE METAMORPHIC CLAIM: the forms are one fact said three ways.
    worst_agree = 0.0
    for lonc, latc, alpha in cases:
        lonp, latp = K.oblique_pole(dict(form="centre_azimuth", lonc=lonc,
                                         latc=latc, alpha=alpha))
        uc, _ = K.oblique_forward(np.array([lonc]), np.array([latc]),
                                  lonp, latp)
        z = np.array([np.cos(latp) * np.cos(lonp),
                      np.cos(latp) * np.sin(lonp), np.sin(latp)])
        ax = np.cross(np.array([0.0, 0.0, 1.0]), z)
        ax = ax / np.linalg.norm(ax)
        ay = np.cross(z, ax)
        w = np.cos(uc[0] + 0.3) * ax + np.sin(uc[0] + 0.3) * ay
        lon2 = np.arctan2(w[1], w[0]) / D2R
        lat2 = np.arcsin(w[2]) / D2R
        lp2, la2 = K.oblique_pole(dict(form="two_points", lon1=lonc,
                                       lat1=latc, lon2=lon2, lat2=lat2))
        # ANGULAR SEPARATION, not a difference of coordinates: the first
        # version read 360.0000000000001 because one form returned the
        # pole's longitude wrapped and the other did not - a convention,
        # not a disagreement. A separation between two directions has no
        # convention to get wrong.
        def unit(lo, la):
            return np.array([np.cos(la) * np.cos(lo),
                             np.cos(la) * np.sin(lo), np.sin(la)])
        # BETWEEN THE AXES, not the poles. A great circle has TWO poles,
        # and the forms need not pick the same one: two_points takes the
        # northern by construction, centre_azimuth returns a southern pole
        # for a negative azimuth. Antipodal poles are the SAME oblique
        # equator, which is the fact being claimed, so the angle is taken
        # modulo the flip. The first version read 179.99999914, which is
        # that flip and not a disagreement.
        # SIN, NOT ARCCOS. The angle wanted is near zero, and arccos is
        # ill-conditioned there: a dot product one ULP below 1 comes out
        # as sqrt(2*eps) ~ 1.4e-8 rad, so the measurement read 8.5e-07
        # degrees on one host and 1.2e-06 on another - both of them
        # rounding, neither of them the arithmetic. The cross product's
        # norm is the sine of the same angle and is well conditioned
        # exactly where arccos is not, which makes the instrument eight
        # orders sharper rather than merely more stable.
        a = unit(lonp, latp)
        b = unit(lp2, la2)
        s_ang = float(np.linalg.norm(np.cross(a, b)))
        if float(np.dot(a, b)) < 0.0:
            b = -b                      # the same equator, the far pole
            s_ang = float(np.linalg.norm(np.cross(a, b)))
        worst_agree = max(worst_agree, float(np.arcsin(min(s_ang, 1.0)) / D2R))

    # Conformality: an oblique Mercator is Mercator rotated, so h = k.
    lonp, latp = K.oblique_pole(dict(form="centre_azimuth", lonc=10.0,
                                     latc=45.0, alpha=30.0))
    d = 1e-6
    lon = np.linspace(-20.0, 40.0, 25)
    lat = np.linspace(25.0, 65.0, 25)
    LO, LA = np.meshgrid(lon, lat)
    u1, v1 = K.oblique_forward(LO + d, LA, lonp, latp)
    u0, v0 = K.oblique_forward(LO - d, LA, lonp, latp)
    u3, v3 = K.oblique_forward(LO, LA + d, lonp, latp)
    u2, v2 = K.oblique_forward(LO, LA - d, lonp, latp)
    kk = np.hypot((u1 - u0) / (2 * d), (v1 - v0) / (2 * d)) / (D2R * np.cos(LA * D2R))
    hh = np.hypot((u3 - u2) / (2 * d), (v3 - v2) / (2 * d)) / D2R
    # PV-244: ORIENTATION, the property every point above is blind to.
    # sin(east->north) = det(J) / (|J e| |J n|): 1 for a conformal map,
    # -1 for its mirror image. Central differences on the same grid.
    def orientation_sin(fwd):
        x1, y1 = fwd(LO + d, LA)
        x0, y0 = fwd(LO - d, LA)
        x3, y3 = fwd(LO, LA + d)
        x2, y2 = fwd(LO, LA - d)
        ex, ey = x1 - x0, y1 - y0
        nx, ny = x3 - x2, y3 - y2
        return (ex * ny - ey * nx) / (np.hypot(ex, ey) * np.hypot(nx, ny))
    s_mine = orientation_sin(lambda lo, la: K.oblique_forward(lo, la, lonp, latp))
    rect = pyproj.Proj(proj="omerc", R=1.0, lonc=10.0, lat_0=45.0, alpha=30.0,
                       no_off=True)
    s_rect = orientation_sin(lambda lo, la: rect(lo, la))
    raw = pyproj.Proj(proj="omerc", R=1.0, lonc=10.0, lat_0=45.0, alpha=30.0,
                      gamma=30.0, no_rot=True, no_off=True)
    s_raw = orientation_sin(lambda lo, la: raw(lo, la))
    return {
        "orientation_deficit_max": float(np.nanmax(1.0 - s_mine)),
        "O4_rectified_orientation_deficit_max": float(np.nanmax(1.0 - s_rect)),
        "O4_no_rot_left_handed_margin": float(np.nanmax(1.0 + s_raw)),
        "centre_azimuth_vs_O4_max_abs_v": worst_v,
        "centre_azimuth_vs_O4_u_offset_spread": worst_u_spread,
        "two_points_vs_O4_max_abs_v": worst_v2,
        "defining_points_off_equator_max": on_equator,
        "forms_agree_on_equator_max_deg": worst_agree,
        "conformality_h_over_k_max_abs_error": float(np.nanmax(np.abs(hh / kk - 1.0))),
        "n_configurations": len(cases),
    }


def check_declared_domains():
    """Map each v1 `cosc <` literal to the angle it really is.

    v1 clipped on cos(c), where c is angular distance from the projection
    centre. The handover then declared a domain in DEGREES. The two are
    only the same statement if the degree figure is acos of the literal,
    and it is not: every one of them is rounded, and the rounding is
    always inward.
    """
    lits = {
        "stereographic": -0.9,
        "gnomonic": 0.1,
        "azimuthalequidistant": -0.9994,
        "orthographic": 0.0,
    }
    out = {}
    for name, lit in lits.items():
        exact = float(np.degrees(np.arccos(lit)))
        declared = K.MAX_ANGULAR_DISTANCE_DEG[name]
        out[name] = {
            "v1_literal_cosc": lit,
            "exact_acos_deg": exact,
            "handover_declared_deg": declared,
            "declared_minus_exact_deg": float(declared - exact),
            "declared_is_inside_exact": bool(declared <= exact + 1e-12),
        }

    # What the MATHEMATICS requires, as against what v1 chose for looks.
    # Only two of the four have a real singularity.
    out["_mathematical_limits"] = {
        "orthographic": {
            "hard_limit_deg": 90.0,
            "why": ("the far hemisphere is not visible at all; beyond 90 "
                    "deg the point is behind the globe. A true limit."),
        },
        "gnomonic": {
            "hard_limit_deg": 90.0,
            "why": ("tan(c) diverges at exactly 90 deg. The declared 84 "
                    "deg is a COSMETIC clip well inside the singularity, "
                    "chosen because the projection is unusable long "
                    "before it."),
        },
        "stereographic": {
            "hard_limit_deg": 180.0,
            "why": ("only the antipode itself is singular. The declared "
                    "154 deg is cosmetic."),
        },
        "azimuthalequidistant": {
            "hard_limit_deg": 180.0,
            "why": ("the antipode is a whole circle, so the inverse is "
                    "ill-posed there, but the forward is finite. The "
                    "declared 178 deg is a conditioning guard."),
        },
    }
    return out


# ---------------------------------------------------------------------------
# 2. Degenerate conic
# ---------------------------------------------------------------------------
def check_degenerate_conic():
    """Is n EXACTLY zero when p1 = -p2, or merely close?"""
    out = {}
    for p in (10.0, 30.0, 33.0, 45.0, 60.0):
        n_lcc = _lcc_raw(p, -p)
        n_alb = 0.5 * (np.sin(p * D2R) + np.sin(-p * D2R))
        out[f"p1={p}, p2={-p}"] = {
            "lcc_n": float(n_lcc),
            "lcc_exactly_zero": bool(n_lcc == 0.0),
            "albers_n": float(n_alb),
            "albers_exactly_zero": bool(n_alb == 0.0),
        }
    # The tangent case must NOT be degenerate: p1 == p2 gives n = sin(p1).
    out["tangent_case_p1_equals_p2"] = {
        "n_at_45": float(K.cone_constant("lambertconformal", 45.0, 45.0)),
        "expected_sin45": float(np.sin(45.0 * D2R)),
    }
    # Where does |n| < 1e-12 actually bite? A near-symmetric pair.
    eps_deg = []
    for d in (1e-6, 1e-8, 1e-10, 1e-12):
        n = _lcc_raw(45.0, -45.0 + d)
        eps_deg.append({"asymmetry_deg": d, "n": float(n),
                        "would_be_rejected": bool(abs(n) < 1e-12)})
    out["near_degenerate_ladder"] = eps_deg
    return out


def _lcc_raw(sp1, sp2):
    """Cone constant WITHOUT the degeneracy guard, so zero is visible."""
    p1, p2 = sp1 * D2R, sp2 * D2R
    if abs(p1 - p2) < 1e-9:
        return np.sin(p1)
    return (np.log(np.cos(p1) / np.cos(p2))
            / np.log(np.tan(0.25 * np.pi + 0.5 * p2)
                     / np.tan(0.25 * np.pi + 0.5 * p1)))


# ---------------------------------------------------------------------------
# 3. The wrap, and whether the stated exactness is achievable
# ---------------------------------------------------------------------------
def check_wrap_exactness():
    """The handover demands bitwise results at the seam. Check the formula.

    Two candidate formulations, because they are NOT equivalent in floating
    point and the difference lands exactly on the values the handover names:

        A:  mod(lon - lon0 + 180, 360) - 180 + lon0
        B:  mod(lon - (lon0 - 180), 360) + (lon0 - 180)

    Both are exact for lon0 = 0. They part company for a shifted window,
    where A adds and subtracts lon0 around a mod and B folds it into one
    offset.
    """
    def wrap_a(lon, lon0):
        return np.mod(lon - lon0 + 180.0, 360.0) - 180.0 + lon0

    def wrap_b(lon, lon0):
        return np.mod(lon - (lon0 - 180.0), 360.0) + (lon0 - 180.0)

    out = {}
    named = [(180.0, 0.0, -180.0), (-180.0, 0.0, -180.0),
             (539.5, 0.0, 179.5), (0.0, 0.0, 0.0), (-0.0, 0.0, 0.0)]
    for lon, lon0, want in named:
        a = float(wrap_a(lon, lon0))
        b = float(wrap_b(lon, lon0))
        out[f"lon={lon}, lon0={lon0}"] = {
            "expected": want,
            "formula_A": a, "A_bitwise": bool(a == want),
            "formula_B": b, "B_bitwise": bool(b == want),
        }

    # Shifted window, where the two formulations diverge. The window
    # [lon0-180, lon0+180) must be half-open at BOTH ends: lon0+180 wraps
    # to lon0-180, and lon0-180 stays put.
    shifted = {}
    for lon0 in (40.0, -96.0, 180.0, 0.1):
        rows = {}
        for lon in (lon0 + 180.0, lon0 - 180.0, lon0):
            a = float(wrap_a(lon, lon0))
            b = float(wrap_b(lon, lon0))
            want = lon0 - 180.0 if lon != lon0 else lon0
            rows[f"lon={lon}"] = {
                "expected": want,
                "A": a, "A_bitwise": bool(a == want),
                "B": b, "B_bitwise": bool(b == want),
            }
        shifted[f"lon0={lon0}"] = rows
    out["_shifted_windows"] = shifted

    # Idempotence, which is a metamorphic property Stage A asserts.
    rng = np.random.default_rng(42)
    lon = rng.uniform(-1e4, 1e4, 100000)
    for tag, fn in (("A", wrap_a), ("B", wrap_b)):
        for lon0 in (0.0, 40.0, -96.0):
            once = fn(lon, lon0)
            twice = fn(once, lon0)
            out[f"idempotent_{tag}_lon0={lon0}"] = {
                "max_abs_diff": float(np.max(np.abs(twice - once))),
                "bitwise": bool(np.array_equal(twice, once)),
            }
    # In-window check: every result must satisfy lon0-180 <= x < lon0+180.
    for tag, fn in (("A", wrap_a), ("B", wrap_b)):
        for lon0 in (0.0, 40.0, -96.0):
            w = fn(lon, lon0)
            out[f"inwindow_{tag}_lon0={lon0}"] = {
                "min": float(np.min(w)), "max": float(np.max(w)),
                "all_in_half_open": bool(np.all(w >= lon0 - 180.0)
                                         and np.all(w < lon0 + 180.0)),
            }
    return out


# ---------------------------------------------------------------------------
# 4. splitAntimeridian's interpolated crossing
# ---------------------------------------------------------------------------
def check_crossing_interpolation():
    """The inserted crossing point must be at exactly +/-180, lat to 1e-12.

    Linear interpolation of a two-point segment has no truncation error, so
    anything looser than machine precision would be hiding a defect. What
    IS worth measuring is the parameter t: computed from wrapped or
    unwrapped longitudes, it differs, and only one of them is right.
    """
    # A segment crossing the antimeridian eastward: 179 -> -179, i.e. a
    # 2-degree step, NOT a 358-degree one.
    lon1, lat1 = 179.0, 10.0
    lon2, lat2 = -179.0, 20.0
    d_wrapped = float(K.wrap_longitude(lon2 - lon1, 0.0))     # -> +2
    d_naive = lon2 - lon1                                     # -> -358
    t_wrapped = (180.0 - lon1) / d_wrapped
    t_naive = (180.0 - lon1) / d_naive
    return {
        "delta_wrapped": d_wrapped,
        "delta_naive": d_naive,
        "t_wrapped": float(t_wrapped),
        "t_naive": float(t_naive),
        "lat_at_crossing_wrapped": float(lat1 + t_wrapped * (lat2 - lat1)),
        "lat_at_crossing_naive": float(lat1 + t_naive * (lat2 - lat1)),
        "note": ("the wrapped delta gives lat 15.0 at the crossing, which "
                 "is the midpoint of a 2-degree step and obviously right. "
                 "The naive delta gives a latitude barely moved from the "
                 "start, and would look plausible on a plot"),
    }


# ---------------------------------------------------------------------------
# 5. Great circle, re-measured so Stage A cites this module
# ---------------------------------------------------------------------------
def check_great_circle():
    lon1, lat1 = 2.3522, 48.8566          # Paris
    lon2, lat2 = -74.0060, 40.7128        # New York
    sph = float(O.spherical_distance_km(lon1, lat1, lon2, lat2,
                                        K.AUTHALIC_RADIUS_KM))
    geo = float(O.geodesic_distance_km(lon1, lat1, lon2, lat2))
    # Initial bearing, spherical.
    p1, p2 = np.radians([lat1, lat2])
    dl = np.radians(lon2 - lon1)
    brg = float(np.degrees(np.arctan2(
        np.sin(dl) * np.cos(p2),
        np.cos(p1) * np.sin(p2) - np.sin(p1) * np.cos(p2) * np.cos(dl))) % 360)
    az12, _, _ = O.pyproj.Geod(ellps="WGS84").inv(lon1, lat1, lon2, lat2)
    return {
        "spherical_km": sph,
        "geodesic_wgs84_km": geo,
        "difference_pct": float(100 * (sph - geo) / geo),
        "initial_bearing_spherical_deg": brg,
        "initial_bearing_geodesic_deg": float(az12 % 360),
        "bearing_difference_deg": float((brg - az12 % 360)),
    }


def measure():
    return {
        "stage_a_declared_domains": check_declared_domains(),
        "projection_equal_earth_pv184": check_equal_earth(),
        "projection_cylindrical_equal_area_pv184":
            check_cylindrical_equal_area(),
        "projection_oblique_mercator_pv183": check_oblique_mercator(),
        "stage_a_degenerate_conic": check_degenerate_conic(),
        "stage_a_wrap_exactness": check_wrap_exactness(),
        "stage_a_crossing_interpolation": check_crossing_interpolation(),
        "stage_a_great_circle": check_great_circle(),
    }


if __name__ == "__main__":
    import json

    print(json.dumps(measure(), indent=2))
