"""Registration fixtures for geo.readGrid's image branch (G.1c, O15-twin).

GDAL WRITES, MATLAB READS.  Every fixture here is authored by GDAL - the
second toolkit - from a geotransform this module states as constants, and
committed under out/fixtures/.  geo.readGrid's `reference` points then
recover origin, step and registration kind from those bytes and compare
against the numbers this module derives from the SAME constants by pure
arithmetic.  Two independent implementations meet on one file, which is
what makes these points `reference` rather than round trips.

WHAT THIS CERTIFIES, AND NO MORE.  The synthetic fixtures certify the
PARSERS - GeoTIFF tags, GeoKeys, world files - against GDAL's writer.
They do not certify the read of a real published product; that is O14/O15
proper, whose realdata points resolve the full products below the data pool
(docs/DATA_POOL.md section 6) and filter loudly where the pool lacks them.

DETERMINISM.  measure() derives every recorded number from the constants
below, never from re-running GDAL, so the committed reference_values.json
regenerates byte-identically on any host.  GDAL's read-back of the
committed fixtures is asserted separately (verify_roundtrip), and a
disagreement there is a FINDING about the fixture, not a new value.

JPEG PIXELS ARE NOT REFERENCE VALUES.  JPEG coding is lossy, so only the
world-file axes of the .jpg fixture are recorded; its pixel content is
asserted by nothing sharper than its dimensions.
"""

from pathlib import Path

import numpy as np

# ONE ROUTE: rasterio's bundled libgdal - the no-root route and the one
# CI's mirror job installs (requirements.txt names it as load-bearing for
# exactly this reason).  measure() needs nothing beyond numpy.
try:
    import rasterio
    from rasterio.crs import CRS
    from rasterio.transform import Affine

    HAVE_RASTERIO = True
except ImportError:  # pragma: no cover - measure() stays derivable
    HAVE_RASTERIO = False

OUT = Path(__file__).resolve().parent / "out"
FIX = OUT / "fixtures"

# ---------------------------------------------------------------------------
# The specifications.  One row per fixture: geotransform as GDAL states it
# (upper-left CORNER x, dx, 0, upper-left CORNER y, 0, dy<0), size, and what
# geo.readGrid must conclude.  Every expected number below derives from
# these six values and nothing else.
# ---------------------------------------------------------------------------
SPEC = {
    # 8-bit RGB, geographic keys, PixelIsArea: the Blue-Marble shape.
    "fix_area_rgb.tif": dict(
        gt=(10.0, 0.5, 0.0, 60.0, 0.0, -0.25), size=(6, 4),  # (W, H)
        kind="image", registration="cell", area_or_point="Area",
    ),
    # float32 single band, PixelIsPoint: a DEM of postings.  BOTH of
    # this module's first two drafts were wrong here, in opposite
    # directions, and the BYTES settled it: GDAL keeps the transform
    # corner-anchored (rasterio reads gt back verbatim) AND writes the
    # ModelTiepoint half a pixel INSIDE for a Point raster - measured
    # (-29.5, 44.75) against a (-30, 45) corner.  A spec-compliant
    # reader, for which a PixelIsPoint tiepoint IS the first sample,
    # therefore lands on the same locations as the Area case's centres;
    # what differs is only their MEANING, which the registration label
    # carries.  expected() below uses centres() for both on exactly
    # that evidence.
    "fix_point_dem.tif": dict(
        gt=(-30.0, 1.0, 0.0, 45.0, 0.0, -0.5), size=(5, 3),
        kind="data", registration="posting", area_or_point="Point",
    ),
    # 8-bit RGB JPEG registered by its world file (D-031 route).
    "fix_world.jpg": dict(
        gt=(100.25, 0.5, 0.0, -9.875, 0.0, -0.25), size=(6, 4),
        kind="image", registration="cell", area_or_point="Area",
    ),
    # uint16 RGB: the D-032 refusal.  Committed so the LossyImage point
    # refuses a file a real writer produced, not one the test invented.
    "fix_deep_rgb.tif": dict(
        gt=(0.0, 1.0, 0.0, 10.0, 0.0, -1.0), size=(4, 3),
        kind="refuse-lossy", registration=None, area_or_point="Area",
    ),
    # UTM 32N: the ProjectedCRS refusal, straight from GDAL's own SRS.
    "fix_proj.tif": dict(
        gt=(500000.0, 30.0, 0.0, 5_500_000.0, 0.0, -30.0), size=(4, 3),
        kind="refuse-projected", registration=None, area_or_point="Area",
        epsg=32632,
    ),
}


def centres(gt, size):
    """Pixel-CENTRE axes from a corner-anchored geotransform, file order."""
    x0, dx, _, y0, _, dy = gt
    w, h = size
    lon = x0 + dx / 2 + dx * np.arange(w)
    lat = y0 + dy / 2 + dy * np.arange(h)
    return lon, lat


def expected(name):
    s = SPEC[name]
    if s["registration"] is None:
        return {}
    # centres() for BOTH kinds - see the measured note in SPEC.  The
    # registration label, not the arithmetic, carries the distinction.
    lon, lat = centres(s["gt"], s["size"])
    key = name.replace(".", "_")
    return {
        f"image_{key}_lon_first": float(lon[0]),
        f"image_{key}_lon_step": float(s["gt"][1]),
        f"image_{key}_lon_n": int(s["size"][0]),
        f"image_{key}_lat_first": float(lat[0]),
        f"image_{key}_lat_step": float(s["gt"][5]),
        f"image_{key}_lat_n": int(s["size"][1]),
    }


def measure():
    """Everything this module contributes to reference_values.json.

    Pure arithmetic on SPEC - see DETERMINISM above."""
    values = {}
    for name in SPEC:
        values.update(expected(name))
    return values


# ---------------------------------------------------------------------------
# Fixture authoring and GDAL's own read-back.  Run explicitly, never from
# measure(): the bytes are committed and frozen.
# ---------------------------------------------------------------------------
def _ramp(w, h, bands, dtype):
    """Every pixel a function of its own indices, so a flip or an
    off-by-one is visible in VALUES, not only in size (imgFixture's rule)."""
    j, i = np.meshgrid(np.arange(w), np.arange(h))
    base = i * w + j
    if bands == 1:
        return base.astype(dtype)[None, :, :]
    scale = 65535 // (w * h) if np.dtype(dtype).itemsize > 1 else 1
    return np.stack(
        [((base * (b + 1) * scale) % np.iinfo(dtype).max).astype(dtype)
         for b in range(bands)]
    )


def write_fixtures():
    """Author the committed bytes.  Run once per SPEC change, by hand."""
    if not HAVE_RASTERIO:  # pragma: no cover
        raise RuntimeError("fixture authoring needs rasterio")
    FIX.mkdir(parents=True, exist_ok=True)
    for name, s in SPEC.items():
        w, h = s["size"]
        path = FIX / name
        gt = s["gt"]
        transform = Affine(gt[1], gt[2], gt[0], gt[4], gt[5], gt[3])
        if name.endswith(".jpg"):
            data = _ramp(w, h, 3, np.uint8)
            with rasterio.open(
                path, "w", driver="JPEG", width=w, height=h, count=3,
                dtype="uint8",
            ) as dst:
                dst.write(data)
            # THE WORLD FILE IS THE FIXTURE for this one (D-031): six
            # numbers, x/y on the CENTRE of the top-left pixel.  Written
            # here from the same constants expected() derives from, in
            # the .wld spelling so readGrid's third candidate - the
            # fallback - is what the suite exercises.
            path.with_suffix(".wld").write_text(
                "\n".join(f"{v:.10g}" for v in (
                    gt[1], 0.0, 0.0, gt[5],
                    gt[0] + gt[1] / 2, gt[3] + gt[5] / 2)) + "\n")
            aux = Path(str(path) + ".aux.xml")
            if aux.exists():
                aux.unlink()
            continue
        bands, dtype = {
            "fix_area_rgb.tif": (3, "uint8"),
            "fix_point_dem.tif": (1, "float32"),
            "fix_deep_rgb.tif": (3, "uint16"),
            "fix_proj.tif": (1, "uint8"),
        }[name]
        crs = CRS.from_epsg(s.get("epsg", 4326))
        with rasterio.open(
            path, "w", driver="GTiff", width=w, height=h, count=bands,
            dtype=dtype, transform=transform, crs=crs,
        ) as dst:
            if s["area_or_point"] == "Point":
                dst.update_tags(AREA_OR_POINT="Point")
            if dtype == "float32":
                dst.write(_ramp(w, h, 1, np.int32).astype("float32") / 4.0)
            else:
                dst.write(_ramp(w, h, bands, np.dtype(dtype).type))
    return sorted(p.name for p in FIX.iterdir())


def verify_roundtrip():
    """The second toolkit reads the COMMITTED bytes back to the stated
    constants - rasterio's bundled libgdal, the route CI's mirror job has.

    A failure here is a corrupted or drifted fixture - a finding, never a
    new value."""
    if not HAVE_RASTERIO:  # pragma: no cover
        return ["skipped: rasterio absent"]
    report = []
    for name, s in SPEC.items():
        path = FIX / name
        if not path.exists():
            report.append(f"MISSING {name}")
            continue
        with rasterio.open(path) as ds:
            tr = ds.transform
            gt = (tr.c, tr.a, tr.b, tr.f, tr.d, tr.e)
            ok_size = (ds.width, ds.height) == s["size"]
            if s["area_or_point"] == "Point":
                ok_gt = (np.allclose(gt, s["gt"], atol=1e-9)
                         and ds.tags().get("AREA_OR_POINT") == "Point")
            else:
                # For the world-file JPEG libgdal folds the .wld into the
                # transform it reports, converting centre to corner - the
                # same corner-anchored numbers every GTiff states.
                ok_gt = np.allclose(gt, s["gt"], atol=1e-9)
        report.append(
            f"{'ok ' if ok_size and ok_gt else 'FAIL'} {name}: "
            f"size {ds.width}x{ds.height}, "
            f"gt {tuple(round(g, 6) for g in gt)}")
    return report


if __name__ == "__main__":  # pragma: no cover
    names = write_fixtures()
    print("fixtures written:", *names, sep="\n  ")
    print("\nGDAL read-back of the committed bytes:")
    for line in verify_roundtrip():
        print(" ", line)
    print("\nvalues contributed:", len(measure()))
