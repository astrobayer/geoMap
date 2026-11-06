#!/usr/bin/env python3
"""make_gmt_fixture - freeze oracle O24: GMT mapproject for every -J flag.

PV-247, D-072. Neither CI's Linux job nor this mirror has GMT, so the
values are FROZEN into dev/tests/data/gmt/gmt_mapproject.json by this
script, run once on a machine that has it, and the script is committed so
the fixture is reproducible rather than a number somebody once had.

THE FLAGS ARE LITERALS, and that is deliberate. They are exactly what
geo.internal.gmtProjectionFlag(crs, "1:1") returned for the CRS each row
names, and TestE6_gmt asserts that equality BEFORE comparing a single
coordinate - so the fixture certifies the flag string and the numbers,
and a change to either side is caught by one of the two assertions.

CONFIGURED, NOT DEFAULTED (recorded with every run):
  - PROJ_ELLIPSOID Sphere: geoMap is spherical; GMT's default is WGS-84.
  - PROJ_SCALE_FACTOR 1: GMT applies k0 = 0.9996 to -Js otherwise. Scale
    only - irrelevant to the width form a script uses - but it would put
    0.04 per cent into every stereographic residual here.
  - -C -Fe: metres relative to the projection centre; divided by the
    sphere's radius to give Earth radii, geo.project's unit. A PROJ
    string carries its own +R, and that radius is used for it.
  - the third input column is the point's INDEX, because mapproject drops
    points it cannot project and the rows would otherwise misalign.

Usage: python3 make_gmt_fixture.py [out.json]
geoMap v2.0 | 06-Nov-2026 | Claude Opus 5.5 (Anthropic)
"""
import json, subprocess, sys
from pathlib import Path

LON = [l for l in (-40, -10, 20, 50, 80) for _ in range(5)]
LAT = [-60, -30, 0, 30, 60] * 5
SPHERE = 6371008.7714          # GMT's PROJ_ELLIPSOID Sphere, metres
FLAGS = {
    "equirectangular": "-Jq20/1:1", "mercator": "-Jm20/1:1",
    "transversemercator": "-Jt20/0/1:1", "robinson": "-Jn20/1:1",
    "mollweide": "-Jw20/1:1", "hammer": "-Jh20/1:1",
    "winkeltripel": "-Jr20/1:1", "sinusoidal": "-Ji20/1:1",
    "lambert": "-Ja20/30/179.5/1:1", "stereographic": "-Js20/30/1:1",
    "orthographic": "-Jg20/30/1:1", "azimuthalequidistant": "-Je20/30/178/1:1",
    "gnomonic": "-Jf20/30/84/1:1", "polarstereographic": "-Js20/90/1:1",
    "lambertconformal": "-Jl20/40/30/60/1:1", "albers": "-Jb20/40/30/60/1:1",
    "equalearth": "-J+proj=eqearth+lon_0=20+R=6371007.2+units=m",
    "cylindricalequalarea": "-Jy20/0/1:1",
    "obliquemercator": "-Joc20/30/-150/50/1:1",
}
REGION = {"mercator": "-R-180/180/-85/85", "obliquemercator": "-R-180/180/-85/85"}


def main(out):
    ver = subprocess.run(["gmt", "--version"], capture_output=True,
                         text=True, check=True).stdout.strip()
    inp = "\n".join(f"{a} {b} {i}" for i, (a, b) in enumerate(zip(LON, LAT))) + "\n"
    rows = []
    for name, flag in FLAGS.items():
        radius = 6371007.2 if flag.startswith("-J+proj") else SPHERE
        r = subprocess.run(
            ["gmt", "mapproject", REGION.get(name, "-Rd"), flag, "-C", "-Fe",
             "--PROJ_ELLIPSOID=Sphere", "--PROJ_SCALE_FACTOR=1",
             "--FORMAT_FLOAT_OUT=%.17g"],
            input=inp, capture_output=True, text=True)
        if r.returncode or r.stderr.strip():
            sys.exit(f"{name}: {r.stderr.strip()}")
        x = [None] * len(LON)
        y = [None] * len(LON)
        for line in r.stdout.splitlines():
            a = line.split()
            i = int(float(a[2]))
            x[i] = float("%.16g" % (float(a[0]) / radius))
            y[i] = float("%.16g" % (float(a[1]) / radius))
        rows.append({"name": name, "flag": flag, "x": x, "y": y})
    doc = {"oracle": "O24", "gmt": ver,
           "configuration": "PROJ_ELLIPSOID=Sphere (6371008.7714 m), "
                            "PROJ_SCALE_FACTOR=1, -C -Fe, x and y in Earth "
                            "radii; PROJ strings carry their own +R",
           "generator": "dev/mirror/make_gmt_fixture.py",
           "lon": LON, "lat": LAT, "p": rows}
    Path(out).write_text(json.dumps(doc, separators=(",", ":")) + "\n")
    print(f"{out}: GMT {ver}, {len(rows)} projections x {len(LON)} points")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else
         str(Path(__file__).resolve().parents[1] / "tests" / "data" / "gmt"
             / "gmt_mapproject.json"))
