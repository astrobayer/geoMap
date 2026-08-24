"""geo.sample's oracle numbers (G.3, O17): grdtrack on a known surface.

THE SURFACE IS ANALYTIC, so three parties can meet on it: the closed
form  Z(lon, lat) = cos(lat) * sin(lon)  (degrees), a bilinear read of
the gridded version of it, and GMT grdtrack's independent bilinear read
of the same grid.  measure() derives the recorded expectations by pure
arithmetic - the closed form at the nodes, plain bilinear between them -
so reference_values.json regenerates byte-identically anywhere.
verify_grdtrack() then runs the second toolkit where GMT is installed
(the sandbox and any machine with gmt on PATH) and reports agreement; a
disagreement there is a FINDING about this module's bilinear, never a
new value.

WHAT THIS CERTIFIES.  The bilinear weights and the node identity, on a
REGIONAL grid (no seam).  The seam and wrap behaviour is certified by
geoMap's own metamorphic points against the shared kernel; grdtrack's
boundary conventions differ at a global seam and comparing them there
would measure the difference between two conventions, not a defect.
"""

import subprocess
import tempfile
from pathlib import Path

import numpy as np

# The grid: regional, 1-degree, deliberately NOT global so no seam pad.
LON = np.arange(-30.0, 30.5, 1.0)          # 61 nodes
LAT = np.arange(-20.0, 20.5, 1.0)          # 41 nodes

# Track points: node hits, cell centres, and general positions.
TRACK_LON = np.array([-30.0, -12.5, 0.25, 7.0, 21.75, 29.0])
TRACK_LAT = np.array([-20.0, -7.5, 0.75, 3.0, 14.25, 19.0])


def surface(lon, lat):
    lon, lat = np.asarray(lon, float), np.asarray(lat, float)
    return np.cos(np.radians(lat)) * np.sin(np.radians(lon))


def grid_values():
    return surface(LON[None, :], LAT[:, None])


def bilinear(lon_q, lat_q):
    """Plain bilinear on the gridded surface - the SECOND implementation
    geoMap's reference points compare against (the first is the closed
    form at the nodes; the third is grdtrack)."""
    Z = grid_values()
    out = np.empty_like(np.asarray(lon_q, float))
    for k, (x, y) in enumerate(zip(np.ravel(lon_q), np.ravel(lat_q))):
        i = np.clip(np.searchsorted(LON, x) - 1, 0, LON.size - 2)
        j = np.clip(np.searchsorted(LAT, y) - 1, 0, LAT.size - 2)
        tx = (x - LON[i]) / (LON[i + 1] - LON[i])
        ty = (y - LAT[j]) / (LAT[j + 1] - LAT[j])
        out.flat[k] = (Z[j, i] * (1 - tx) * (1 - ty)
                       + Z[j, i + 1] * tx * (1 - ty)
                       + Z[j + 1, i] * (1 - tx) * ty
                       + Z[j + 1, i + 1] * tx * ty)
    return out


def measure():
    v = bilinear(TRACK_LON, TRACK_LAT)
    values = {"sample_track_n": int(TRACK_LON.size)}
    for k in range(TRACK_LON.size):
        values[f"sample_track_lon_{k}"] = float(TRACK_LON[k])
        values[f"sample_track_lat_{k}"] = float(TRACK_LAT[k])
        values[f"sample_track_v_{k}"] = float(v[k])
    return values


def verify_grdtrack():
    """The second toolkit reads the same grid at the same points."""
    try:
        subprocess.run(["gmt", "--version"], capture_output=True, check=True)
    except (OSError, subprocess.CalledProcessError):
        return ["skipped: gmt absent"]
    report = []
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        grd = d / "surf.grd"
        # grdmath builds the surface ITSELF from the closed form - the
        # grid handed to grdtrack is GMT's own, not this module's.
        subprocess.run(
            ["gmt", "grdmath",
             f"-R{LON[0]}/{LON[-1]}/{LAT[0]}/{LAT[-1]}", "-I1",
             "Y", "COSD", "X", "SIND", "MUL", "=", str(grd)],
            check=True, capture_output=True)
        pts = d / "pts.txt"
        pts.write_text("\n".join(
            f"{x} {y}" for x, y in zip(TRACK_LON, TRACK_LAT)) + "\n")
        # -nl FORCES BILINEAR. grdtrack's default is BICUBIC, and the
        # first run of this module proved it the interesting way: the
        # "disagreement" with plain bilinear was 2.050e-05 while plain
        # bilinear sat 2.043e-05 from the closed form - grdtrack was
        # CLOSER to the truth than the expectation it was checked
        # against. Configure the oracle deliberately and record how
        # (VALIDATION_GUIDE Part 2), or the residual measures the
        # difference between two conventions, not a defect.
        out = subprocess.run(
            ["gmt", "grdtrack", str(pts), f"-G{grd}", "-nl"],
            check=True, capture_output=True, text=True).stdout
        got = np.array([float(l.split()[2]) for l in out.strip().splitlines()])
    mine = bilinear(TRACK_LON, TRACK_LAT)
    exact = surface(TRACK_LON, TRACK_LAT)
    worst = float(np.max(np.abs(got - mine)))
    report.append(f"grdtrack vs this module's bilinear: worst {worst:.3e} "
                  f"({'ok' if worst < 1e-6 else 'FAIL'})")
    report.append(f"bilinear vs closed form: worst "
                  f"{float(np.max(np.abs(mine - exact))):.3e} "
                  "(second-order in the 1-degree step; informational)")
    return report


if __name__ == "__main__":  # pragma: no cover
    for line in verify_grdtrack():
        print(" ", line)
    print("values contributed:", len(measure()))
