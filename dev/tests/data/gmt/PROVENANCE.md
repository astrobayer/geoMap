# GMT oracle fixture — provenance

`gmt_mapproject.json` is **oracle O24** (`dev/HANDOVER.md` Part 3): the
output of GMT's own `mapproject`, one row per projection, 25 points each.
Nothing in it is computed by geoMap. It is generated, not shipped
third-party data - which is why it lives here and not beside the GSHHG
and Natural Earth subsets in `../oracle/`, whose rule is that nothing in
that folder is constructed.

**Why it is frozen.** CI's Linux job and the Python mirror do not have
GMT, so the values are written once, on a machine that has it, by the
committed generator [`dev/mirror/make_gmt_fixture.py`](../../../mirror/make_gmt_fixture.py),
and `TestE6_gmt/everyFlagProjectsLikeGeoProject` reads them.

**What it certifies, and nothing wider:** that every `-J` flag
`geo.internal.gmtProjectionFlag(crs, "1:1")` emits projects like
`geo.project`. The flag strings are LITERALS in the generator and the test
asserts flag equality before comparing a coordinate, so a change on
either side is caught. Not certified here: GMT's rendering, frame or
annotation.

**Configuration** (recorded in the file): `PROJ_ELLIPSOID=Sphere`,
`PROJ_SCALE_FACTOR=1` (GMT applies k0 = 0.9996 to `-Js` otherwise), `-C
-Fe`, x and y divided by the sphere's radius to give Earth radii.

**Versions.** Frozen from GMT 6.5.0 (Ubuntu package, 06-Nov-2026) and
re-derived live against GMT 6.7.0 on Windows the same day: worst
difference 3.6e-15 Earth radii over 18 projections. Oblique Mercator was
added after PV-244 and agrees with `geo.project` up to a translation, to
2.8e-15.

**To regenerate:** `python3 dev/mirror/make_gmt_fixture.py` on a machine
with GMT 6 on its path. A flag change in `gmtProjectionFlag` must change
the generator's `FLAGS` in the same commit.
