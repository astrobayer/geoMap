# Changelog

All notable changes to geoMap. The version authority is
[`Contents.m`](Contents.m); this file is checked against it and never
maintained beside it.

The version is semantic: MAJOR is a breaking interface, MINOR added
functionality, PATCH a fix (the owner's ruling of 2026-09-21). Entries up
to and including 2.1.763 used the patch component as the verified
test-point count, and say so in their own words.

---

## 7.0.0 - 2026-12-27

**MAJOR: an anomaly is drawn in vik about zero (PV-282, R-104, D-083).** Changes the figures of
grids whose `FieldKind` is `"anomaly"`: those that come from shAnalysis with that kind, and those
where you set `G.FieldKind = "anomaly"`. Every other grid is drawn as before.

- **Such a grid gets limits symmetric about zero and `vik`** where neither is stated, in
  `geo.map`, `geo.basemap` and `geo.gmtScript`. The limits are those of `Divergent = true`: the
  98th percentile of the magnitudes, so the largest 2% share the end colours.
- On limits that are not symmetric about zero, such as `CLim = [0 10]`, it stays viridis: the
  neutral colour of `vik` would stand on a value that is not zero.
- `geo.panel`: one such map makes the shared limits symmetric, and all maps under the shared bar
  have the same colours. `geo.animate`, whose limits were symmetric already, draws in `vik`.
- Old figure: `Basemap = struct(Divergent = false)` (limits and `viridis`), or in a film, and to
  keep symmetric limits, `Basemap = struct(ColormapName = "viridis")`.
- `Divergent` is `[]` and `ColormapName` is `""` by default; both mean "by the kind of the grid".

## 6.2.0 - 2026-12-27

**MINOR: an orbit's data against the orbit (PV-278 to PV-280, R-103, D-082).**

- **`geo.orbitDiagram`**: time to the right, argument of latitude upwards, the observation in
  colour; for range-rate and accelerometer residuals. The samples are drawn, not bins.
- **`geo.orbitProfile`**: the observation against latitude or argument of latitude, ascending and
  descending arcs in their own colours.
- **`geo.splitTracks(..., Arcs = "each")`** also breaks where the latitude turns; `"ascending"` and
  `"descending"` keep one kind. The third output is the direction per sample.
- **`geo.series` and `geo.timeseries` draw a `datetime` Time** with dates at round instants on the
  axis. `geo.splitTracks` takes one too, as long as no threshold in units is stated.
- `examples/gallery/g7_reference.m`: the reference gallery, eight figures of your own field and
  orbit, to be looked at before a release (PV-281).

## 6.1.0 - 2026-12-27

**MINOR: the layout is made for the page (PV-275 to PV-277, R-102).** Exported figures and small
ones look different; nothing in the interface is removed.

- **`geo.export` lays the figure out at the size of the page.** The colour bar, the frame, the
  labels, the title and the inset are placed again there, and the figure is then put back as it
  was. A page whose `Height` is left open grows by what the text and the bar need; where the
  height is given, the map gives up the room. `H.AtPageSize` says for which files it was done;
  text keeps its size in points. Not for `Crop = true` and `.gif`, whose size is the window's.
- **Text no longer runs into text when a map gets smaller.** The graticule's labels keep their
  distance from the map and hide where they would collide (`LabelsHidden`); a short colour bar
  shows every second number, or fewer, and always the zero (`NumbersHidden`); a title moves clear
  of labels on the top edge and of a bar above the map.
- Fixed: on an axes wider or taller than its map, the title stood too low, and the scale bar, the
  north arrow, the track's key and offsets in points were off by the ratio of the two boxes. A
  frame width in points was wrong on a map bound by its height.
- After a resize the frame's and the title's handles stay valid, with what was set on them.

## 6.0.0 - 2026-12-26

**MAJOR: a colour means the value the bar gives it (PV-267 to PV-274, R-101, D-081).** Two
defaults change stored figures; the rest are fixes.

Changed defaults, and how to get the old figure back:

- **`Hillshade` is `"auto"`: only a grid that carries `Topo` is shaded.** It was `"single"`,
  which shaded any other field by its own slope and so moved its colours away from the bar's.
  Old figure: `Basemap = struct(Hillshade = "single")`. `geo.readGrid("builtin")` carries `Topo`;
  topography read from another file is shaded with `geo.grid(G.Lon, G.Lat, G.Z, Topo = G.Z)`
  or with `Hillshade = "single"`.
- **A track has its own colours**: limits symmetric about zero from its own `Obs`, in `vik`.
  They were the basemap's. Old figure: `CLim = H.Basemap.CLim, Colormap = H.Basemap.Colormap`.
  A track without `Obs` is drawn in `BaselineColor`.
- **The bar of `geo.trackmap` describes the track** where its colours carry a value. Old
  figure: `Colorbar = struct(Source = "basemap")`.
- **`CLimMode = "percentile"` gives the percentiles named.** `[2 98]` gave the 0.02th and the
  0.98th.

New: `geo.overlayTrack` and `geo.trackmap` take an array of tracks, drawn at one scale with one
key; `geo.colorbar(ax, Source = "track")`, which stands beside the field's bar; `geo.regrid`
carries `Topo`.

Fixed: `geo.trackmap(T, Name = ...)` and `geo.pointmap(P, Name = ...)` without a CRS stopped
with an error, although their help shows that call; a parallel round the whole globe was not drawn; a track in wrapped longitudes drew a
line across the map at +/-180; a run of one position given twice stopped with an index error; a
`.cpt` with unequal intervals was read with its colours at the wrong values; `geo.colormaps("names")`
did not list `vik`, `roma` and `broc`.

## 5.1.0 - 2026-12-21

**MINOR: every message through the carried logbook (PV-266, R-100; ci-admin
`docs/OPTIONS_STANDARD.md` R8).** The owner, 21-Dec-2026: "Adopt for all messaging in all repos
the attached function for messaging. fileID and showOnScreen become Options in every function
that prints messages on the screen". `geo.internal.logbook(msg, fileID, showOnScreen)` and
`tests/tLogbook.m` are carried word for word from ci-admin `options/` (1.0.0, pinned by
`tests/tOptionsConformance.m` 1.3.0). `+geo` prints nothing (it never did); the two files that
print, `setup_geoMap` and `runTest_geoMap`, take `FileID` (-1: no file) and `ShowOnScreen`
(true) and print through the logbook. Defaults unchanged.

## 5.0.2 - 2026-12-19

**PATCH: the reference manual is reproducible, and rebuilt (PV-264, R-098).**
`tools/docbuild/build_manual.py` dates the PDF by the version's date (`SOURCE_DATE_EPOCH`,
which reportlab takes for the dates and the file identifier) and `tools/docbuild/requirements.txt`
pins reportlab 5.0.1, so the same inputs give the same bytes. `docs/geoMap-manual.pdf` was
still the 4.1.0 build; it is rebuilt from 5.0.2. No function changes.

## 5.0.1 - 2026-12-19

**PATCH: the common entry helper `optionsEntry` 1.3.0 (PV-263, R-097; ci-admin #69).** A call
that gives only small name-value pairs, or only a stamped options struct, is answered from a
memo of what the engine returned for the same input (not for a derived default, a former name
or a failed call). `tests/tOptionsConformance.m` re-pinned. No result changes.

## 5.0.0 - 2026-12-18

**MAJOR: every option through the common options engine (PV-262, D-080).** The options
standard of every astrobayer toolbox (ci-admin `docs/OPTIONS_STANDARD.md`, draft PR ci-admin
#67; the owner, 18-Dec-2026: "I want one scheme and no confusion").

- `geo.optionSet` is the single point of access to the options of the 44 functions that take
  name-value options: `geo.optionSet()` lists the targets, `geo.optionSet("map", "-doc")`
  prints a table, `o = geo.optionSet("hillshade", Azimuth = 300)` completes, checks and
  stamps them (SHA-256 in `o.meta.hash`), and `geo.hillshade(lon, lat, z, o)` takes the
  struct as it takes the pairs (pairs win over the struct).
- Breaking for callers: an option error is now `geo:options:<kind>` (`unknownName` with the
  nearest name, `badType`, `badSize`, `badRange`, `notAllowed`, `badValue`), not MATLAB's
  `MATLAB:validators:*` or `MATLAB:validation:*`; a complex or text value where a number is
  declared is `badType`; an exact numeric conversion is accepted (`int8(8)` for 8).
- What is data, not an option, is passed as before and is not in `opts`: graphics handles
  (`Parent`, `Anchor`), per-point and per-cell arrays (`Obs`, `SizeData`, `Time`, `Mask`,
  `Opacity`), CRS structs, region specifications, cells of pairs, function handles, and
  `geo.map`'s and `geo.gmtScript`'s element switches (each `false`, `true` or a struct the
  element itself checks). `tools/optionsTypes.json` holds the decisions by hand where an
  arguments block declared no class.
- New: `geo.optionSet`, `+geo/private/optionsSchemas.m` (the one authority of the options),
  `tests/TestOptionSet.m`; carried word for word from ci-admin: `+geo/private/optionsEngine.m`
  (engine 1.3.2), `+geo/+internal/optionsEntry.m`, `tests/tOptionsEngine.m`,
  `tests/tOptionsConformance.m`. The default tier runs the two carried classes whole; the
  scanners (`mcheck`, `provenance_audit`, `geoMapAudit`) skip the four carried files.

## 4.1.1 - 2026-12-12

**PATCH: the common repository layout (PV-261, D-079).** ci-admin `docs/REPO_LAYOUT.md`;
no function, option or error identifier changes.

- `dev/` is dissolved: `HANDOVER.md` at the root; `tests/`; `tools/` with `mirror/` and
  `docbuild/`; `examples/gallery/`; `docs/dev/` (`RECORDS.md`, `records/`,
  `BEST_PRACTICE_v4.md`); `docs/WORKFLOW.md`; `buildfile.m` at the root.
- `docs/html` is `html` (`info.xml` help location); `GettingStarted.m` is in `examples/`;
  `CONTRIBUTING.md` is in `docs/`.
- The README opens with Install, Tests, Data, Layout, Documentation and Licence.

## 4.1.0 - 2026-12-11

**MINOR: a reader also takes a bare file name on the MATLAB path (PV-260, D-078 as amended).**
The owner amended `docs/DATA_POOL.md` section 1 for every astrobayer toolbox the same day:
"A filename on the Matlab path shall be fine".

- `geo.readGrid` and `geo.readCoastline` read a file named without any folder part when
  `which` finds it on the MATLAB path, the current folder included, from the full path
  `which` names (`geo.readGrid("topo.mat")` works again). A name with a folder part
  (`"./x.nc"`, `"data/x.nc"`) and a bare name found nowhere are refused as before, with
  `geo:<function>:PathNotAbsolute`.
- `DataPool` is a folder and stays absolute; the internal `geo.internal.archiveMembers`
  keeps taking an absolute path (the reader resolves before it calls).
- One authority, `geo.internal.resolveFilePath`.
- `docs/DATA_POOL.md` section 1 is the amended common text; section 6 says what 4.1.0 reads.

## 4.0.0 - 2026-12-11

**MAJOR: one setup and one test entry point, named after the repository; data files are named by
their absolute path (PV-259, D-078).** The pattern of every astrobayer toolbox (ci-admin
`docs/SETUP_TEST_DATA.md`). No drawing function changes.

Breaking:

- `geoMapSetup` is `setup_geoMap`. It **saves the path by default**; `setup_geoMap(Save = false)`
  changes the session only. No alias.
- `geo.readGrid` and `geo.readCoastline` refuse a relative file name
  (`geo:readGrid:PathNotAbsolute`, `geo:readCoastline:PathNotAbsolute`): a file is no longer
  searched for in the current folder or on the MATLAB path. Write
  `geo.readGrid(fullfile(pwd, "grid.nc"))`. `"builtin"` is unchanged.
- Nothing looks a data folder up. The setup reads neither `DATAPOOL` nor the preference
  `astrobayer/dataPool`: `setup_geoMap(DataPool = "E:\DATAPOOL")`. `geo.readCoastline` extracts an
  archive below `tempdir` unless `DataPool = <your data folder>` is given.
- The tests are started with `runTest_geoMap(tier)`, tiers `"fast"` and `"deep"`, from the root. The
  CI tier input is `fast`, `deep` or `mirror` (was `default`, `realdata`, `speed`, `all`, `mirror`).
  `preflight(Extended = true)` is `preflight(Tier = "deep")`.

Added:

- `setup_geoMap` checks the MATLAB release `info.xml` names and the toolboxes geoMap needs (none)
  before it changes anything; `DataPool = <absolute folder>` adds `[ok]`/`[missing]` per product to
  its data block.
- `runTest_geoMap(tier, DataPool = folder, Exit = true)`: calls `setup_geoMap(Save = false)`, hands
  the data folder to the `realdata` points, restores the path and `DATAPOOL`, and with `Exit` ends a
  batch MATLAB with status 0 or 1.
- `docs/DATA_POOL.md` sections 1 to 5 are the common text of 2026-12-11; section 6 says how they
  read in geoMap and lists what changed.

## 3.1.4 - 2026-12-10

**PATCH: every correctness point runs on every pull request again (PV-258, D-077); the fast tier
runs on a pool of workers.** Tests and the runner only; no `+geo` function changes.

- ci-admin CI_GUIDE D-27: a point's tier follows from what it protects, not from its time.
  D-074's `extended` tier held 151 correctness points (1.2 s or more locally) out of every
  pull request with no fast point named for their code. `dev/tests/EXTENDED.md` and the
  `extended` selector are gone; `geoMapTier` selects every correctness point but `realdata`.
- `rungeoMapTests()` and `rungeoMapTests("realdata")` run on a pool of worker processes when
  the Parallel Computing Toolbox is usable (`Parallel`, default `"auto"`; `"off"` is the serial
  run). `geoMapRunOnPool` packs the points into chunks by the last run's durations, the longest
  first, one class per chunk, and merges every worker's warning inventory, figure census and
  recorded measurements, so the gate judges them as one run. Points that write the tree, the
  preferences or the saved path, points that start or probe a pool, and the classes that declare
  `RunInSession` (`geoMapRunsInSession`) run after the pool in the runner's session.
  `TestE4_panel` declares it: on a display-less worker its panel geometry reads differently (two
  points out of bound; every other recorded value of the fast tier was equal, R-092).
  `speed`, `all` and name filters stay serial.
- Two contract points in `TestStage0_instruments`: every correctness point is in the fast tier,
  and the serial rule finds a writer directly and through helpers (and not a plain point).
- The `gates` workflow loses the `extended` choice of its `tier` input.

## 3.1.3 - 2026-12-07

**PATCH: Natural Earth's coastline archive reads as served (PV-256), and the audit's fixture
cleanup can no longer delete a working tree (PV-257).**

- PV-256. The archive downloaded from naciscdn.org also holds `ne_10m_coastline.VERSION.txt`,
  which the `.txt` sniff took for a text coastline: `geo.readCoastline` refused the real download
  with `geo:readCoastline:AmbiguousMember`. 3.1.0 was checked on archives zipped from the
  committed excerpts (tier B), which lack that file; the realdata point
  `shapefileReadsARealNaturalEarthFile` first met the real one on 07-Dec-2026. Without `Member`,
  a download the catalogue lists (`geo.internal.dataProducts`) now offers only the members its
  row names; an archive the catalogue does not list, and GSHHG's five `.b` files, stay ambiguous.
  Two fast `TestC1_io` points.
- PV-257. `geoMapAuditFixtures("clean", d)` deleted any folder under `tempdir`, and
  `TestStage03_audit/refusesToCleanOutsideTemp` hands it the repository's root: a clone kept
  under `%TEMP%` was deleted by its own suite (twice on 07-Dec-2026, a scratch clone; CI's runner
  works outside `%TEMP%`, which is why it never fired there). `clean` now also requires the
  marker file `build` writes; `refusesToCleanAnUnmarkedTempFolder` plants the case.

---

## 3.1.2 - 2026-12-06

**PATCH: the shared data-pool convention amended (`docs/DATA_POOL.md` section 4,
the owner's ruling of 2026-12-05, gracefoReading HANDOVER O-76).** Section 4 names
`gracefoReading.downloadItsg` beside `downloadL1b` / `downloadL1a`: TU Graz's daily
orbit products into `ITSG/operational/<sat>/<product>/<yyyy>/`. Sections 1 to 5 are
the approved text byte for byte (SHA-256 `d7b421ad...79c8`); section 6 and geoMap's
code are unchanged.

---

## 3.1.1 - 2026-12-04

**PATCH: the shared data-pool convention amended (`docs/DATA_POOL.md` sections
3 and 4, the owner's ruling of 2026-12-04).** Section 3 names the GRACE-FO
Level-1B sets `<noLRI|LRI|ACX|ACX2>` and the Level-1A sets `<noLRI|LRI|ACX2>`;
section 4 names four toolboxes with a download function, adding
`gracefoReading.downloadL1b` / `gracefoReading.downloadL1a`. Sections 1 to 5
remain the convention word for word; section 6 and geoMap's code are
unchanged.

---

## 3.1.0 - 2026-12-01

**MINOR: the coastlines are read as downloaded (`docs/DATA_POOL.md` revised
2026-12-01, PV-255).** The pool keeps every file exactly as the server delivers
it: Natural Earth is `NaturalEarth/ne_10m_coastline.zip` and GSHHG is
`GSHHG/2.3.7/gshhg-bin-2.3.7.zip`; nothing is unzipped, renamed or deleted by
hand. `geo.readCoastline` now accepts a `.zip`, `.tgz`, `.tar.gz` or `.tar`
(it refused a `.zip` until now) and the new option `Member` names the file to
read inside it (`Member = "gshhs_i.b"`; an archive with more than one
candidate is refused with `geo:readCoastline:AmbiguousMember`, a missing one is
`geo:readCoastline:MemberNotFound`, `Member` without an archive is
`geo:readCoastline:MemberWithoutArchive`). `meta` gains the field `Archive`.
The new `geo.internal.archiveMembers` extracts with `unzip`/`untar` (base
MATLAB) to `<pool>/cache/geoMap/<path of the archive below the pool>/`, or the
same path below `fullfile(tempdir, "astrobayer-cache", "geoMap")` when the pool
cache cannot be written, reuses it while the archive's size and date are
unchanged, opens nested archives, never writes into a product folder, and
refuses an archive it cannot open (`geo:archiveMembers:Unreadable`, naming it).

**New layout only, no fallback.** `geo.internal.dataProducts` lists the
downloads (`Files`) and the files read from them (`Members`); its `Unpack`
field and the instruction it carried are gone. `geoMapSetup` reports Natural
Earth and GSHHG `[ok]` when the `.zip` is in its folder; loose
`ne_10m_coastline.shp` or `gshhs_*.b` files there now read `[missing]`. A pool
unpacked by the 3.0 instructions needs the two `.zip` files put back.
`docs/DATA_POOL.md` sections 1 to 5 are the revised convention word for word;
section 6's table has the column "Read from the archive" in place of "Unpack".
The `realdata` points read the archives; `make_excerpts.m` reads Natural Earth
from its archive and no longer accepts a flat folder. Nine new fast `TestC1_io`
points build archives from the committed excerpts in a scratch pool. ETOPO is
unchanged.

---

## 3.0.0 - 2026-11-30

**MAJOR: the old data folder is gone (the cleanup after the rollout, PV-254).**
`geo.dataFolder` is removed, and with it the preference `geoMap/DataFolder` it
managed: 2.5 read that flat folder for one release, as `docs/DATA_POOL.md`
section 1 announced. The pool is resolved only from `DATAPOOL` and the
preference `astrobayer/dataPool`. `geoMapSetup` no longer reports `[old]`: a
product that is not in its product folder is `[missing]`, with the folder it
goes to, and the `realdata` points look only below the pool. A user who set
the old preference moves the files into `ETOPO/2022/`, `NaturalEarth/` and
`GSHHG/2.3.7/` below the pool and may remove it with
`rmpref("geoMap", "DataFolder")`; geoMap never touches it.

`docs/DATA_POOL.md` sections 1 to 5 are now the shared convention word for
word (revised 2026-11-30); geoMap's differences (no `DataPool` argument to
`geoMapSetup`, `Save` off by default, nothing compiled) are stated at the top
of section 6. CI uses the ci-actions release 1.6.0, which hands the organisation variable
`DATAPOOL` to MATLAB itself, so `ci.yml` no longer copies `READING_DATA_POOL`;
every tier but `realdata` and `all` still clears it. The six `TestC1_io`
points on `geo.dataFolder` go with the function. Nothing else in `+geo`
changes.

---

## 2.5.1 - 2026-11-29

**PATCH: the PR job back under 5 minutes (plan D6).** 2.5.0's MATLAB job took
5 min 43 s on A8 (PR #162): 224 s of fast-tier suite, and the tree audited
twice - once by `ci.yml` before the suite (47 s), once by the runner after it.
`ci.yml` no longer calls `geoMapAudit()`; the runner's audit is the one
verdict, and the self-test that call added runs as the fast-tier point
`TestStage03_audit/everyCheckFiresOnItsOwnDefect` (moved back from
`extended`). The `extended` threshold drops from 1.5 s to 1.2 s: 151 points
in `dev/tests/EXTENDED.md` (was 118), from the same timed run. Nothing is
deleted and no assertion changes. `+geo` is untouched.

---

## 2.5.0 - 2026-11-29

**MINOR: the user provides the data, the tests are lean, the PR job takes 5
minutes or less (plan of 2026-11-29, D1-D6).** No public function or setup
option is removed.

**`geoMapSetup` says where the data go.** The install (and `Check = true`)
ends with a data block: for ETOPO 2022 surface and bed (`ETOPO/2022/`), the
Natural Earth 10 m coastline (`NaturalEarth/`) and GSHHG 2.3.7
(`GSHHG/2.3.7/`), `[ok]` or `[missing]` per product and, for a missing one,
the download URL, the files, how to unpack them and the folder below the pool.
Without a pool it says how to set `DATAPOOL`; a product still lying in the old
flat `geo.dataFolder` folder is reported `[old]` with the folder to move it to.
geoMap downloads nothing, and missing data never fail the setup. The one
catalogue is `geo.internal.dataProducts`; `docs/DATA_POOL.md` (new) is the same
table, and a test holds the two equal.

**The tests read committed excerpts, never the pool.** New, cut by
`dev/tests/data/make_excerpts.m` from the published files and recorded with
their SHA-256 in `dev/tests/data/oracle/README.md`: one 2 x 2 degree ETOPO tile
(surface and bed) and the 69 Natural Earth records round the British Isles,
456 kB together. The GSHHG excerpts move to `oracle/GSHHG/2.3.7/`.
`tests/data/SOURCES.json` is removed: nothing is provisioned from it any more.
The seven points that assert a property of the WHOLE product are tagged
`realdata` and run only when started; four of them have a fast twin on the
excerpt, and the seam join has one on the synthetic globe.

**Tiers.** The PR job runs the fast tier. `rungeoMapTests("extended")` runs
the 118 correctness points that took 1.5 s or more (listed by name in
`dev/tests/EXTENDED.md`, nothing deleted, no assertion changed);
`"realdata"` and `"speed"` run on demand too, through the `tier` input of the
`gates` workflow. `build_help` after the gate runs only when asked
(`manual = true`); the job's hard stop is 8 minutes.

---

## 2.4.2 - 2026-11-06

**PATCH: a datetime `Time` is refused in geoMap's own words (PV-241).**
`geo.track` documents `Time` as datetime, duration or numeric and
accepts all three. `geo.series`, `geo.timeseries` and `geo.splitTracks`
then converted it with `double()`, so a documented input was accepted at
the gate and refused downstream by `MATLAB:datetime:InvalidNumericConversion`
— an identifier that is not this toolbox's and says nothing about what to
do in its terms.

Those three now refuse it by name, each giving its own reason and the
conversion to make: the series axis stays numeric (a datetime ruler
loses the uncertainty band), the gap rule needs units a datetime does
not have, and a stack names which record is wrong.

**`geo.track` still accepts all three, deliberately.** A map never reads
`Time`, so `geo.overlayTrack` draws a datetime track exactly as it draws
a numeric one — measured, and now asserted. Refusing the type at the
gate would have removed a documented capability that works.

---

## 2.4.1 - 2026-11-06

**PATCH: an explicit `Mask` is drawn where it was planted (PV-240).**
`geo.basemap` permutes a grid's columns when the projection's centre
requires it, and an explicit mask was not permuted with them. It was
checked against the *rolled* field — the same size, different cells — so
it silently masked the wrong part of the map, with every pixel still a
plausible colour.

Measured on a grid stored 0..360 drawn centred on 0: a band planted at
100.5–119.5°E was drawn at −79.5…−60.5°, half a world away. A mask now
rides the same permutation and the same rim-duplicate column drop as the
field, the opacity and the underlay index map.

Threshold and polygon masks were never affected: both are derived from
the rolled field inside the draw.

---

## 2.4.0 - 2026-11-06

**MINOR: GMT draws the oblique Mercator it used to refuse (PV-248).**
`geo.gmtScript` compiled every projection in the GMT table except
`obliquemercator`, which it refused by name. GMT reads a lon/lat `-R` in
the ROTATED system for `-JO`, so the extent named a different map:
measured, it put the centre of a Europe strip 15 cm below a 15.2 cm
page. The extent is now written in GMT's corner form, `-R<ll>/<ur>+r` -
the two geographic corners of the PROJECTED rectangle, which is the
rectangle geoMap itself draws.

Measured against GMT 6.7.0: the page and seven control points agree with
geoMap's own to **1e-10 cm**, the printing precision of both sides, and
five more agree across the antimeridian. The translation that oracle O24
records between geoMap's oblique Mercator and GMT's cancels here,
because the corner form is stated geographically and GMT re-derives its
own projected frame from it.

`equalearth` is still refused, for its own measured reason: GMT has no
native code for it and cannot clip a coastline to a PROJ string.

---

## 2.3.0 - 2026-11-06

**MINOR, and it is batch M: GMT's competence without GMT's command line,
made literal (D-072).** The same call `geo.map` takes, rendered by GMT:

    S = geo.gmtScript(G, crs, Graticule = struct(StepLon = 30), Title = "EWH");
    file = geo.gmtRender(S);

`geo.gmtScript` compiles and needs **no GMT** - its output is the GMT 6
modern-mode script, the grid and the colour table, an artefact a reader
can copy, diff and rerun without MATLAB. `geo.gmtRender` runs it, as one
shell process, and needs GMT 6 on the path. Base MATLAB stays the only
requirement of the toolbox.

**geoMap resolves, GMT is told.** Colour limits, the colormap (explicit
colours, never a GMT palette name), the graticule interval, the arrows
and every placement are decided by geoMap's rules and written into the
script as numbers. Anything the compiler cannot express is refused by
name - contours, polygons, stipple, region, track, points, inset;
oblique Mercator and Equal Earth, which GMT cannot draw from this call;
and a north arrow on a whole-world pseudocylindrical or azimuthal map,
whose anchor GMT would have to orient off the globe.

**Certified by GMT itself (oracle O24):** every `-J` flag projects like
`geo.project` to <= 3.6e-15 Earth radii on GMT 6.5.0 and 6.7.0 alike, 18
of 19 projections; Winkel tripel to 5.1e-5 (GMT's standard parallel, not
PROJ's); oblique Mercator up to a translation, to 2.8e-15. That
comparison is what found PV-244.

**Three things rendering on the real machine found, which the Linux
pre-validation could not:** cmd.exe expands `%` in a .bat (a 60 cm
colour bar), GMT takes a scale bar's scale at its own position unless
told the map centre (a 136 530 px page), and GMT cannot orient a rose
whose position is off the globe.

**Two copies removed on the way (R1).** `geo.basemap`'s colour-limit rule
is now `geo.internal.resolveCLim` (PV-245), and the five embellishments'
Location words are one table, `geo.internal.placementSugar` (PV-246). The
GMT prototype's hand copy of the limit rule had silently lost the
widening of a constant or all-NaN field; the shared function cannot.
Nothing native moves: the element suites pass unchanged.

---

## 2.2.1 - 2026-11-06

**PATCH, and it is a correctness fix: oblique Mercator drew a MIRROR IMAGE
of the Earth (PV-244).** Since 2.0.706 (PV-183) `obliquemercator` put the
oblique pole's side DOWN while keeping east to the right - a reflection,
which no rotation produces: on a strip centred 10E 50N, azimuth 60, 60N
sat below 40N and Scandinavia below Italy. `geo.project`'s y and
`geo.unproject`'s inverse change sign for this projection only; the
other eighteen are untouched, bit for bit.

**Why the certification missed it.** PV-183 compared against PROJ's
`omerc` with `no_rot`, signed, to 1.2e-15. Those raw skew axes are
themselves LEFT-handed (PROJ 9.8.1: sin(east->north) = -1 at every
sample; its default rectified output is +1). A signed comparison against
a mirrored reference cannot see a mirror. The mirror now compares v
against PROJ's -v and MEASURES the handedness of both its own kernel and
PROJ's two outputs, and `TestB1_projection` gains
`everyProjectionPreservesOrientation` - fired on 2.2.0 before the fix,
where it read -0.9999999999999 on oblique Mercator and passed on the
other eighteen. Found by GMT 6.5/6.7 `mapproject -JOc`, which agrees with
the corrected projection up to a constant offset.

**Visible change:** every oblique Mercator figure is the mirror of what
2.2.0 drew - which is to say, now correct. The manual's 4.19 is
regenerated. Nothing else moves.

---

## 2.2.0 - 2026-10-29

**MINOR, and it is batch K: the capabilities JPL's polar-ice film needs
that this toolbox did not have.** Seven rows, each filed against a real
frame of that film rather than against a wish list, and every one of them
measured before it was designed. Nothing here is a breaking change; every
option added defaults to EMPTY, so a call written before this release
draws the same pixels after it (R5).

**A frame can be a whole composition (PV-234).** `geo.animate` drew one
map per frame. `Panel` now takes a `geo.panel` spec and the frame IS that
panel - two caps in two projections at different scales, a time series, a
shared colour bar - with the stack gaining one ROW per tile filled from it
and keeping one COLUMN per frame. One colour scale is pooled over every
frame AND every tile; `Epochs` sets a cursor at each frame's own instant.
Measured: a [2 2] layout of 460.8 x 259.2 pt tiles renders exactly
1920 x 1080 at 150 dpi, two builds of one spec are byte-identical, and
pooling per frame instead of over the stack would move the lower limit by
8.44 of a 16-unit range.

**A figure can say WHEN it is (PV-232).** `geo.timeCursor` marks one
instant with a line and its date and MOVES when called again - 5.6 ms
against 19 ms to redraw the series beneath it; `geo.timeBands` paints
alternating calendar periods behind the data; `geo.series` gained
`GapBridge`, a drawn connector across a gap that interpolates nothing.
`geo.timeseries` declares both. `geo.internal.timeScale` is the one
authority for what a number on a time axis means, because the numbers
cannot say: 736696, 1483228800 and 2017.0 are all 1 January 2017.

**The page and the ink are one statement (PV-233).** `Page` and `Ink` on
`geo.map`, `geo.panel` and `geo.animate`, read by nine elements that each
carried their own black literal before. It works because every grey the
toolbox ships is already a mixture of page and ink - 0.35 is 65 per cent
of the way from a white page to black ink - so no stored figure moved:
measured, a map drawn after declaring the DEFAULT page is pixel-identical
to one drawn with no declaration.

**A field can be drawn over an image, with its opacity following its
value (PV-231).** And `geo.colorbar` no longer dies in MATLAB's validator
on an image basemap (PV-236).

**A south polar map can be animated (PV-235).** `geo.animate`'s `CRS`
takes a projection name OR a `geo.crs` struct, so a hemisphere can reach
a frame; a `CRS` hidden in `GeoArgs` is refused rather than silently
dropped.

**And `geo.animate` no longer reports limits it did not draw (PV-237):**
`H.CLim` is read back off the rendered axes, which differs from the pooled
range whenever the caller's own `Basemap` set the limits.

**Evidence.** 819 test points, green gate on all seven conditions on the
bridge (R2026a Update 4) and on the self-hosted runner; 31 speed-tagged
points; records entries R-070 through R-076. The `geo.animate | speed`
exemption was retired in this release because it became false: a ratio
between a panel frame and a map frame on one page measures what was added
rather than measuring the renderer twice.

---

## 2.1.763 - 2026-09-20

**The version line joins the release line this repository already
published.** The 2.1.0 release went out on 2026-09-06, carrying the
seventy-odd pull requests since 2.0.516, and the MINOR moved there and
nowhere else: Contents.m went on walking its patch counter, so the file has
read 2.0.x ever since while the newest release read 2.1.0. Nothing in the
toolbox changes in this entry - no function, no test, no behaviour.

**The patch component is unchanged at 763, deliberately.** It is the
verified test-point count, and no test point was added or removed here, so
2.0.763 and 2.1.763 describe exactly the same evidence. Moving it would
have been the one thing this entry must not do.

**This is what lets the release automation adopted in the same change
decide anything at all.** astrobayer/ci-actions/matlab-release in file mode
refuses when the version file states a number BELOW the newest tag, because
a version cannot go backwards and a tag is never moved. Measured against
this repository before the bump, it refused: the file's 2.0.763 is below
the newest tag, 2.1.0. That refusal was correct and is the reason this
entry exists.

**The version literals above are written bare on purpose.** geoMapAudit's
versionAgreement check reads DECLARATION forms out of this file - the word
Version followed by a number, and a lowercase v before a dotted triple -
and holds every one of them to Contents.m. An entry whose subject is the
history of the number has to name other numbers, so it names them the way
the rest of this file does, which the check ignores by design.

## 2.0.763 - 2026-09-08

**Seven defects in the drawn map, found by reading the manual (batch J).**
The projection gallery put every projection on one page for the first
time, and Matthias reviewed it. Six of the seven were real; one was
already available and needed documenting.

**PV-228: a polar projection was framed on a needle.** A full turn of
longitude puts the extent's eastern and western edges on -180 and +180,
which a polar azimuthal projection sends to ONE radial line - so the
traced boundary ran out along it, round the inner parallel and back in.
Measured: 68 of the polar stereographic ring's 330 vertices sat exactly
on another vertex of the same ring. Detected by MEASURING whether the two
meridians project together, never by assuming: on mollweide those same
meridians are the two halves of the ellipse and are the whole outline.
After: 132 vertices, none revisited, every step the same length.

**PV-225: a white band segment was a black rectangle with a white core.**
The pen was set on every patch, so it painted the two dividing edges as
well as the two rails - an 8.0 pt band with a 1.26 pt pen on all four
sides. GMT strokes the band once. The rails are now two continuous lines
and are NOT counted as bands.

**PV-226/227: a band shorter than the band is thick is not a band.** On a
pseudocylindrical projection the extent's polar edge is a parallel near
the pole, and its twelve 30-degree intervals are geometrically tiny:
mollweide's shortest was 0.053 against a band 0.074 thick, hammer's
0.0074 - a 228-fold spread that drew a row of dashes where a reader
expects even steps. Consecutive intervals are merged until the run is at
least as long as the band is wide, keeping the colour of the first.

**PV-230: an extent across the projection's branch cut is refused.**
Oblique Mercator wraps in x at +/- pi, so a global extent runs off one
edge of the map and back in at the other: one ring step spanning 98 per
cent of the map, drawn as a black scribble. D-068's reasoning applies
unchanged, so `geo:frame:BoundaryCrossesTheCut` says so instead.

**PV-229: a conic of the whole world is not a map.** Nothing is clipped -
`LatLimit` is [-85 90] and 97.8 per cent of a global grid projects. The
far hemisphere is simply stretched: radius 13.45 at lat -85 against 1.53
at +80, with half the world inside radius 2.08. The gallery now draws
conics at the mid-latitude extent they are for.

**PV-224: the fancy frame could already be switched off**, with
`Type = "plain"` and `EdgeWidth` in points, and the band's width is
`Thickness`. Verified and documented in the manual rather than
reimplemented.

## 2.0.757 - 2026-09-08

**The documentation, the tree and the manual (batch I).**

**PV-220: the HTML was in sync and the prose was not.** Regenerating
docs/html from the current help blocks produces a BYTE-IDENTICAL tree,
so every derived page matches its source exactly. What was wrong is the
half nothing was looking at: the number of projections was stated
wrongly in six places, including the first line of
`geo.internal.projectionNames` itself. Two of those were MEASURED claims
and were re-measured rather than renumbered - the graticule's
densification criterion (met by all 19; worst 0.0049973 on oblique
Mercator against 1/200, clearing it by 0.05 per cent) and the scale
bar's refusal count (11 of 19 at 10x10, all 19 at continental scale,
worst variation 7.8). A third was FALSE about its own reference:
`geo.project` claimed "15 of 16 projections agree to <= 6e-13" while the
committed mirror says 14 of 16 at that bound, with `lambert` at 8.298e-13
unnamed. Restated as measured: 18 of 19 to <= 1e-12. The projection guide
omitted eight of nineteen projections including both equal-area ones and
the default. Two new checks, `projectionCount` and `projectionGuide`,
both fault-injected.

**PV-221: the development tree moves under `dev/`.** The root now holds
only what a user receives - `+geo`, `data`, `docs`, `Contents.m`,
`info.xml`, `geoMapSetup.m`, `GettingStarted.m` - and the suite, tools,
mirror, docbuild, gallery, records, handover and buildfile live under
`dev/`. PV-127's closure rule is now visible in the tree rather than only
enforced by a check. One written "dev" in MATLAB code, in `geoMapSetup`;
`geoMapDevRoot` learns the name from its own location. The full gate
returns the SAME count as before the move.

**PV-222: `geoMapSetup` gains `Check` and `Uninstall`.** Check reports
and changes nothing, including where `geo.version` ACTUALLY resolved from
(a second clone shadowing the first) and which entries of the SAVED path
no longer exist. Uninstall removes by location rather than by list, and
only at or under this tree's root. `Check` with `Uninstall`, and `Check`
with `Save`, are refused rather than resolved by precedence.

**PV-223: a PDF reference manual, generated.**
`docs/geoMap-manual.pdf` - purpose, installation, theory, an example of
every projection, a step-by-step walkthrough onto Equal Earth, and the
complete API, with references. Every function description is the parsed
help block, from the same parser that builds the HTML pages. Every figure
was drawn by the code printed beside it: the build writes each snippet to
a script and RUNS it, so a printed example that no longer works stops the
build. The projection list comes from the register, so a new projection
gets a page without anybody remembering.

**Also corrected:** `CITATION.cff` named the wrong repository and said
"Sixteen map projections"; `README.md` restated a test-point count of 544
against a version of 748 and a static-check count of fourteen against
seventeen, while claiming in the same paragraph that the two could not
drift apart. Both counts are now pointers rather than numbers.

## 2.0.748 — 2026-09-08

**The cylindrical equal-area family (PV-184).**

`geo.crs("cylindricalequalarea", StandardParallel = ...)` — one formula
whose standard parallel names the member: **0 is Lambert's, 30
Behrmann's, 45 Gall–Peters'**. An omitted parallel is Lambert's variant,
the same convention `equirectangular` uses for Plate Carrée.

This closes the hole PV-184 opened the toolbox on: the most attractive
global projection here was `robinson`, which is **not** equal-area — its
area scale runs 0.82 at the equator against 1.92 at 80°N, a 2.35× swing
across one map that a mass field inherits. Equal Earth shipped earlier
for the pseudocylindrical case; this is the cylindrical one.

The equal-area property is exact in the algebra rather than
approximated: `dx/dλ = cos(φ_ts)` and `dy/dφ = cos(φ)/cos(φ_ts)`, so the
meridians shrink by `cos(φ_ts)`, the parallels stretch by its
reciprocal, and their product is 1 at every latitude. The standard
parallel is where the **parallel** scale is true — `k = 1` there, while
`h = 1/cos(φ_ts)` — which is the half of the pair a test is most likely
to assert wrongly, so both are spelled out.

Certified against oracle O4 (PROJ's `cea`) at all three named parallels:
max |Δx| 4.441e-16, max |Δy| 2.220e-16 over 4000 points, round trip
2.899e-12°. PROJ defaults `+lat_ts` to 0 when it is absent, which
silently compares Behrmann against Lambert, so the mirror passes it
explicitly.

**`geo.crs`'s help was stale before this, and is now checked.** It read
*"the sixteen supported projections"* and listed sixteen while
`geo.internal.projectionNames` held eighteen — `stereographic` and
`orthographic` had been missing since they were added, and nothing
compared the prose to the authority. A new point reads the help back
against `projectionNames` in both directions.

---

## 2.0.745 — 2026-09-08

**An animation frame is built on the toolbox's page, not on the host's
figure (PV-212).**

`geo.animate` applied its page after drawing the map, so the map was laid
out on whatever figure the host hands out and then rendered onto a 12 cm
page. Measured on one frame at three host defaults — 703 × 423,
1394 × 840 and 900 × 900 — the plotted box came back as **three different
rectangles, 401.644 pt apart**, and two rendered frames differed in 7793
of 134805 pixels. The page is now applied first and the figure is sized
to it, so the layout is computed at the geometry it will be rendered at.
After: one rectangle at all three hosts, agreeing to 1.7e-13 pt.

Two candidate repairs were measured and refuted first. Moving the page
call before the draw changes the raster by nothing at all — 7793 pixels
either way, identical to the pixel — because `figurePage` sets
`PaperPosition` while the layout is computed against the *on-screen*
rectangle. Stating a page height alone does not do it either.

**New: `Height`,** empty by default. An omitted height still takes the
host's figure aspect, which is exactly what every existing call keeps, so
no animation changes unless you ask. A stated height determines the page
and the render stops depending on the machine.

**Nothing else changed.** `geo.frame` still draws no ticks on a
projection's rim: the graticule crosses an orthographic rim centred on
the equator **zero** times, because the rim *is* the ±90 meridian pair,
and 3 to 12 times elsewhere depending on the centre. Ticks at those
crossings would put no marks on the commonest capped map and an
unpredictable number on the rest (PV-218, closed by refutation).

---

## 2.0.744 — 2026-09-08

**A map clipped by its projection is framed on that projection's own rim
(PV-216, D-069).**

`geo.frame` refused every capped projection since D-068 — a global extent
under orthographic, gnomonic, stereographic, azimuthal-equidistant or the
Lambert azimuthal — because the extent's boundary is not a closed curve
there. The map still has an edge: the projection's rim, which
`geo.basemap` already draws to. `geo.internal.mapBoundary` now returns
that rim as the boundary whenever the cap lies inside the extent, and a
plain or inside frame draws it.

Verified against the raster: on orthographic the projected rim IS the
drawn edge — ink out to 145.56 pt against a rim at 145.31, with no pixel
beyond it, at two different centres. It is the projection's limit and not
the data's, and where they differ the rim is the outer one: on
azimuthal-equidistant, whose domain reaches 178°, a 5° global grid's
furthest cell centre sits 176.4984° from the projection centre, so the
ink stops 9.4 pt inside the rim. Stated rather than clamped.

**The fancy band stays refused there** (`geo:frame:HorizonHasNoIntervals`)
for the reason D-068 gave: the band alternates once per graticule
interval and a rim arc spans none. Ticks likewise —
`geo:frame:TicksNeedAnExtentBoundary` — since a tick marks a graticule
break and the rim carries none.

**Also fixed, and it was silent:** at an off-origin centre a global
extent's own ring can project completely *inside* the map. Measured on
stereographic centred (−45, 30): a closed ring of radius 1.1547–5.8459 —
the antimeridian and the poles — inside a map disc of radius 8.6630. That
was the boundary, and a frame drawn on it ran through the middle of the
map. The rim does not wait for the extent ring to fail.

The rim is drawn from its own projected ring rather than densified in
lon/lat, because on a cap larger than a hemisphere the chord between two
rim points passes outside the cap: every vertex of the drawn line came
back NaN on stereographic, and the frame was an empty line object that
reported itself as drawn.

---

## 2.0.742 — 2026-09-08

**A text rectangle is measured against the box the axes DRAWS in, not
the box it was given (PV-215).**

`geo.internal.textRects` read each extent normalized to the axes and
scaled it by the axes Position rectangle. MATLAB's normalized units are
relative to the letterboxed PLOT BOX, so every text rectangle on a map
came back stretched — 1.178 vertically on a world map, which reported a
label drawn 14 points inside the map as 3 points outside it. Verified
against the raster: the figure printed with the label and without it,
and the differing pixels are the glyphs.

What that was costing: the colour bar reserved room for label overhang
that was never there. The map now keeps up to **42 points** of height it
was giving away — 25.4 pt on a 703 × 420 page, where the bar now fits
with no shrink at all, and 38.0 pt on 480 × 300. Its top edge and width
are unchanged, as D-067 requires. No public interface moves.

`geo.internal.plotBoxPoints` is the new authority for that rectangle,
and `geo.internal.plottedBox` delegates to it. That fixes a second
defect in the same geometry: `plottedBox` letterboxed unconditionally,
so an axes holding no aspect ratio — a colorbar's own axes, 300 by 14
points — came back as 14 by 14. Its own LIMITATIONS promised the
opposite, which is how it survived; every caller passed a map, where the
two agree. Every map-axes answer is unchanged to the bit.

The aspect is read from `DataAspectRatio` and not from
`PlotBoxAspectRatio`, which MATLAB fills in lazily: on a square axes
carrying a 2:1 map it reads `[400 400 200]` — the figure's pixel size —
until the next `drawnow`, while its Mode already says `manual`. A stale
ratio of 1.0 is plausible, and it letterboxes a 2:1 map into a square.

**`geo.graticule`'s help no longer claims two labels stay outside an
inside frame.** They never did; the measurement did. All twenty go in.

---

## 2.0.740 — 2026-09-07

**No frame where the projection's domain cuts the extent, and the call
is refused rather than left empty (PV-180b, D-068).**

`geo.frame` on a global extent under orthographic, gnomonic,
stereographic or azimuthal-equidistant now raises
`geo:frame:DomainLimitedBoundary`, naming how many boundary vertices
projected and how far the projection reaches from its centre. It raised
`geo:frame:NothingToDraw` before, which said nothing a caller could act
on.

The boundary such a frame would follow is not a closed curve. Measured on
a global orthographic: 2 of 16 boundary vertices project, and the
densified ring collapses to 18 points at x = 0 with radius exactly 1 -
the visible sliver of the ±180 meridian, covering 180 degrees of bearing
with a 180-degree gap. A frame drawn on that is a line down the middle of
the map, so GMT's rule is adopted for this case: the fancy ribbon is
dropped, and not even a plain neatline is substituted, because it has the
same nothing to follow. D-055 stands wherever the boundary closes - the
ribbon is unchanged on mollweide, robinson, hammer, sinusoidal and a
regional polar stereographic, and an orthographic extent inside its own
domain still draws its band.

The limitation this replaces described something that cannot happen. It
read *the ribbon drops any segment whose sub-samples do not all project,
which shows as a gap in the band*; `geo.internal.mapBoundary` densifies
each edge with the same sampling and marks the whole boundary incomplete
if any sample fails, so the drop is unreachable. There were never gaps in
a band - there was no band.

**The Units-toggle rectangle read has an instrument (PV-157).**

`geo.internal.axesRectPoints` has been the single authority for an axes
rectangle since 2.0.557, and three copies of the idiom it replaced were
still live in `geo.graticule` and `geo.stipple`. They are routed through
it, and `geoMapAudit` now carries `unitsToggleReads`, which refuses a
`Units` write followed by a `Position` read of the same handle inside
`+geo`. A figure is exempt and earns the exemption by being declared
`matlab.ui.Figure` in an arguments block.

---

## 2.0.739 — 2026-09-07

**The colour bar makes room by shrinking the map, not by growing the
figure (PV-214, D-067).**

Where the bar did not fit below the map, geoMap grew the figure and moved
the map up inside it. An invisible figure grown in the middle of drawing
does not reliably keep the growth: measured six builds of one map, the
figure read 703 by 439.689 pixels after the page was applied and 703 by
420 after the raster in three of them, which is the size before the bar
grew it. Where the growth was lost the map moved 11.5 points underneath a
bar that had been placed for a page that was gone - 181 pixels of a 79 by
50 frame, amplitude up to 191 of 255, in animation frames and in one
exported PNG of eight.

The room now comes out of the map. Its axes gives up height from its
bottom edge, keeps its top edge, its width and its position, and the
figure is never touched. The bar's geometry is recomputed afterwards
rather than patched, because its length is a fraction of the map's width
and its clearance is measured from the map's labels.

After: the figure handed in is the figure given back, the axes does not
move across the raster, two rasters of one map are identical six times of
six, animation comparisons are clean eighty of eighty, and geo.export
writes one distinct file of eight where it wrote two.

The cost is the decision: where the bar does not fit, the map is smaller
rather than the page taller. It never fires where the bar already fits.

Six other repairs were tried first and every one is refuted in R-062,
which is the record of the whole hunt.

Debt V18 is discharged on its own condition: the three animation points
read green on the self-hosted runner over four consecutive executions,
735 + 0 + 4 = 739 with zero failures each time, where six runs in a row
had been red before the repair.

## 2.0.736 — 2026-09-07

**The animation render race: the mechanism, and two refuted repairs
(PV-214, R-062).**

Three TestE5_animate points have been red intermittently on the
self-hosted runner since 2.0.735, registered as debt V18. This round
found what they were reporting, and it is not what the row assumed.

geoMap draws the same scene both times, exactly. Dumped from inside the
frame loop: figure size, axes rectangle, text basis, the twelve
graticule labels with their strings, the three bar numbers with theirs,
the bar's rectangle, clearance, deficit, cap count, colour limits, the
surface's data and the meridian and parallel counts. All identical. What
differs is the raster: 181 pixels of a 79 by 50 frame, the colour bar
and nothing else, amplitude up to 191 of 255. The video codec spreads
that over the 827 pixels CI reports; a GIF palette spreads it over 669.

It reaches geo.export: one written PNG of eight carried the same odd
bar. That is a user-visible defect and is now PV-214.

Two repairs were tried and refuted, both measured. A settle at the end
of geo.internal.figurePage fixed a hand-rolled loop and made
geo.animate's own figure lifecycle worse. A settle before the print
bought nothing. Neither ships. The lever that remains is that the race
needs the colour bar to resize the figure mid-draw, which never happens
at the developer machine's own figure size.

What ships is the forensics: the frame report now carries the amplitude
and its histogram, so one level and 191 levels can no longer read as the
same event, and a premise point asserts with no geoMap drawing in it
that this machine returns the same pixels for the same figure twice.

## 2.0.735 — 2026-09-07

**Batch F — PV-173: one authority for every text size and face (D-066).**

Twelve files carried their own font defaults - "Helvetica" a literal
in eleven and a bare 8 in the wiggle key, sizes hardcoded at 8, 9, 11
and 13 - while geo.graticule derived its size from the axes (PV-164)
and geo.panel handed one derived size to every front on a tile. A tile
could carry 6 pt labels under a 13 pt title, each right by its own
authority and wrong together.

geo.internal.textStyle is the one authority: PV-164's basis unchanged
(2.6 per cent of the axes height, floor 6 pt, cap 9 pt) and a ratio per
role - annotation 1, inline 8/9, emblem 11/9, title 13/9 - chosen so a
full-size figure at the cap is unchanged to the bit. GMT's 4/3 and 2
were read and not adopted: moving the defaults is a second decision.
Every public FontSize and FontName default is now EMPTY; an explicit
value is obeyed. The panel hands down only what its caller said, so
every element on a tile derives from the same axes. Retired:
geo.internal.tileTextScale and graticule's own resolver, which still
toggled Units.

Ten points, fault-injected with the old fixed 13 restored for the
title role: the tile point reads 1.78 against 13/9; the map point and
the cap point stay silent on a host whose default figure sits at the
cap, which is the asymmetry the row was filed on.

CI found the rest: on the self-hosted runner each element reading the
axes rectangle at its own moment put a tile's title 17 per cent over
13/9 of its labels, because the rectangle moves between one element's
draw and the next. The basis is now computed at the first ask on an
axes and kept in the layout registry; every later element on that axes
derives from the stored number. One text scale per axes is only true
if it is computed once.

And a derived size is a whole point. CI then showed identical figures
rendering differently in the colour-bar strip once its numbers were
6.7225 pt, where 9 pt had rendered identically for every run before;
the basis is rounded, then each role, so at the cap 9, 8, 11 and 13
stand unchanged and below it a role is within half a point of its
ratio times the basis.

One thing stays red, on one machine: the three animation render-identity
points are red intermittently on the self-hosted runner and green on
every bridge gate, with identical geometry and the differing pixels in
the colour-bar strip. Registered as debt V18 under D-049; PV-212, the
frame's own page, was attempted, refuted by the Windows window manager
and opened as a row; the forensic trail is R-061.

## 2.0.725 — 2026-09-06

**Batch E — the panel: PV-195, PV-204 (1)(3), PV-205, and PV-211 found
on the way.**

geo.panel sizes its own page (D-052). TileSize is [w h] in points or two
strings with a unit; EMPTY is 420 x 315 pt per tile, MATLAB's factory
figure at 96 dpi, a literal so the page cannot depend on the host. A
panel is now the same figure on the bridge and on a hosted runner, where
it used to be 1045.5 x 630 and 420 x 315 pt for one source. H.Page is
the read-back, because an interactive Windows session drops the first
Position set on a figure already shown (asked 680, read 630; the second
identical set read 680) - PV-207's race at a second site.

A tile can be seated. A spec element's Tile is an index or
[index rowspan colspan], so the pyramid - two over three - is
Layout [2 6] with seats [2 1 2], [4 1 2], [7 1 2], [9 1 2], [11 1 2],
centred to 1e-6 pt. All or none; overlap refused, because nexttile
deletes the earlier axes silently. The outer-label rule now reads the
occupancy grid: a tile with nothing beneath it keeps its longitude
labels, which the top-right tile of five in [2 3] had been losing.

**What the measurement found: the rectangle authority was wrong
(PV-211).** getpixelposition(ax, true) does not walk a TiledChartLayout;
it multiplies the axes' fraction OF THE LAYOUT by the FIGURE, right only
while the layout fills the page. Since PV-203 every shared-bar panel was
read against a box that did not exist: tiles 41.7 pt below where they
were drawn, an overhang of 18.9 pt where the render shows 6.8. The
"getpixelposition is not refreshed" note, the 6.7 pt residual and the
iteration converging at 0.94 were all that defect seen from outside.
axesRectPoints now composes a tiled axes through its layout's outer box,
verified against rendered pixels, silent to a half-pixel on full-page
layouts.

With that read correctly, PV-204's strip was plain: the page grew by the
bar's whole Clearance (55.6 pt) where it lacked its Deficit (25.6 pt),
leaving 30.5 pt of dead page under the bar. The strip is now the
deficit, rounded up to whole pixels, and the growth is verified.
Measured after: gap to the lowest label row 8.0095 pt, bar 1.107 pt
above the margin (0.749 rounding + 0.358 text-extent jitter), deficit 0.

Thirteen points, each fault-injected in the round. geo.panel read 199
of its 200 executable lines before the batch; two extractions later it
reads 154.

CI refuted the first shape of the page: the self-hosted runner's screen
holds 704 px of an 840 px page, and the window manager clamps a SHOWN
figure after the sizing set has read back, so three geometry points
were red there and green on the bridge. A deterministic page is only
MATLAB's while the figure is invisible: geo.panel now builds and
exports invisible and shows last, with a Visible option, and the suite
banner prints the screen.


## 2.0.712 — 2026-09-05

**Batch C — PV-187 and PV-188: one repair, opt-in (D-065).**

GMT's illumination is available. geo.internal.illuminate moves the (s,v)
pair toward COLOR_HSV_MIN_S/V = [1, 0.3] or MAX = [0.1, 1] by the
intensity, never touching hue; geo.hillshade gains Range = signed, the
Lambertian cosine recentred so LEVEL GROUND READS ZERO; geo.colormaps
gains ShadeMode = hsv. Defaults are unchanged: lambert and multiply.

**What the measurement found.** PV-187 said the shipped rgb .* Shade
shifts hue where GMT does not. It does not: a scalar multiply preserves
hue to 1.5e-12 degrees AND saturation to 1.4e-16, scaling V alone, and
the row is amended rather than corrected silently. The real defect is
PV-188's. The shade cannot lighten, so flat ground is darkened to 0.8096
at the default light elevation: every colour sits 19 per cent below what
the colormap promised before any relief is drawn, 32.5 per cent at 30
degrees. End to end over flat ground the shipped mode moves a colour
0.178 from the colormap's own; the hsv mode moves it 5e-16.

Recoverability survives, which PV-187 required: the move inverts given
the intensity at 1.1e-14, and zero intensity is the identity at 1.0e-15.

## 2.0.709 — 2026-09-05

**PV-186b: the corner form, and with it the projections group closes.**
GMT's -R...+r takes the lower-left and upper-right corners of the
PROJECTED rectangle - its own documentation says why: useful where a
projection is oblique and meridians and parallels are poor map
boundaries. The outline is that rectangle's perimeter walked back to
lon/lat densely, because a straight edge in the map is a curve on the
sphere.

Measured: an oblique corner region has every vertex on the projected
rectangle's boundary and spans 31.76-59.88 degrees of latitude where
the naive lon/lat box gives 35-55. Under equirectangular the two
coincide to 1e-12 - the invariant that costs nothing and catches a
wrong perimeter walk with no oracle at all.

The row called this an inverse problem. It is not: Outline already
means the vertices of this region and IsBox already records that this
one is no lon/lat rectangle, both from PV-109. The representation the
file already had is the one the form wanted.

## 2.0.706 — 2026-09-04

**PV-183: oblique Mercator, and the three ways to say where it runs.**
GMT offers a centre plus an AZIMUTH, a centre plus a SECOND POINT on the
oblique equator, or the POLE outright - a swath is known by its heading,
a profile by its endpoints, a rotated frame by its pole - and the choice
among them is the useful part. They are one fact said three ways, so
they resolve to one parameterisation and nothing downstream knows which
was used. Exactly one may be given; obliquemercator without any is
refused, because a projection with no oblique equator maps every point
to NaN and that is worse than refusing to be built.

Certified against PROJ's omerc: 1.2e-15 for centre+azimuth over five
configurations, 3.1e-16 for two points. The forms agree with each other
to 8.5e-07 degrees and conformality h/k to 2.1e-08 - both claims
needing no oracle, and the first is the one most likely to be wrong.

This unblocks the corner form of PV-186: an oblique frame is exactly the
case where meridians and parallels are poor map boundaries.

## 2.0.704 — 2026-09-04

**Batch B — projections: three rows, one PR (D-062).**

**PV-184: Equal Earth.** Savric, Patterson & Jenny (2018), certified
rather than asserted - PROJ has eqearth, so the mirror compared 4000
random points and read max |dx| 1.3e-15, |dy| 6.7e-16, round trip
4.2e-12 degrees. The equal-area property is measured from the Jacobian
on both sides, 1 to 1.3e-6, which is the difference step. Robinson on
the same sample: 1.917 at 80N and 0.815 at the equator, a 2.35x swing
across one map that a mass field inherits. That contrast is the row's
whole argument and is now a number. Cylindrical equal-area remains.

**D-064: the default stays equirectangular.** Making Equal Earth the
default would rebaseline every frozen acceptance image and the PV-143
frozen-figure diagnostics at once; re-freezing evidence is the one
operation the evidence cannot check.

**PV-185a: equirectangular takes its standard parallel**, GMT's -Jq.
A degree of longitude at 70N is drawn 2.9238 times shorter than under
Plate Carree, against 1/cos(70) = 2.9238 - the Greenland stretch, now
removable. Saying nothing is still Plate Carree. This unblocks
PV-184's cylindrical equal-area half.

**PV-186a: a grid is a region.** geo.region(G) takes its limits from
the grid rather than recomputing them, so a cell-registered global grid
centred at +/-177.5 becomes a region reaching +/-180 - the cell
boundaries, which is what hand-written reductions get wrong. Padding is
0 and says 0: a stated extent is not padded.

PV-183, oblique Mercator, is deliberately NOT in this batch: its own
row refuses to be bundled, and the corner form of PV-186 waits for it.

## 2.0.701 — 2026-09-04

**Batch A — the graticule's annotations: four rows, one PR (D-062).**

**PV-170.** geo.niceTicks's graticule set is GMT's sexagesimal ladder -
seconds and minutes 1, 2, 3, 5, 10, 15, 20, 30, then the degree rungs
that divide a circle - so a two-degree window, the regional GRACE case,
steps in 20 minutes where it stepped in 0.5 degrees. LabelFormat and
LabelSign are GMT's FORMAT_GEO_MAP as two choices; auto picks the
coarsest form that writes every tick exactly, so a global map stays in
whole degrees and the regional one reads 0d40'W.

**PV-175.** -B's three intervals are three options: StepLon/StepLat
annotate, GridStepLon/GridStepLat draw the lines,
FrameStepLon/FrameStepLat alternate the band. GMT's canonical
-Ba30f10g10 - a fancy frame finer than its labels - is sayable.

**PV-179.** GridCrossSize, GMT's MAP_GRID_CROSS_SIZE: crosses at the
intersections instead of continuous lines, drawn as ONE NaN-separated
object so the figure census does not grow with the grid.

**PV-174.** The inside frame type: ticks and annotations within the data
extent, for georeferenced output. 20 of 20 label boxes outside the map
on a fancy frame, 2 of 20 inside - and those two are recorded rather
than clamped, with PV-210 filed for the real repair.

Every new option is EMPTY by default and follows what came before, so
nothing moves for a caller who says nothing.

## 2.0.696 — 2026-09-04

**Batch D — placement and collisions: four rows, one PR (D-062).**

**PV-169b.** `geo.scalebar` and `geo.northarrow` publish their footprints
to the one registry and consult it, through `geo.internal.dataRect`, the
one conversion between data units and figure points; the last drawn
slides away from the edge it hugs. Measured: 799 square points of
overlap at a shared corner, then zero. The bar's footprint is the strip
AND its labels. And a defect the register exposed: both were placed
against the axes' data limits, not the plotted map - on a letterboxed
axes the bar sat in the band outside it. Every element reads
`plottedBox` now.

**PV-172.** `LabelCount`, GMT's `-Gn`: a fixed count of labels on every
contour run, so a short closed mascon contour gets its N whatever its
length; and contour labels yield to the registry - one that meets a
published footprint or an earlier label is dropped and the count
reported, never silently drawn over.

**PV-199.** `Key`: a vertical bar of that many observation units at the
ribbon's own `Scale`, capped, its unit beside it - the key a
quantitative display needs, placed by the grammar. Its height in map
units is `Key * Scale` by definition.

**PV-202.** The jittery-normal swing GMT names and leaves as advice is
measured: the RMS turn between consecutive traverse normals, reported as
`NormalScatterDeg`, warned above a threshold derived from measurement.

## 2.0.690 — 2026-09-04

**PV-168 closes: `geo.title` reads the grammar, and every element does.**
A title had no placement at all. It anchors a POINT now - the
authority's zero-sized item, the case its help named on the day it was
written - and turns the justification code it was given into the text's
alignment, so the rule lives once. The default is where it always was;
`Reference = "BL"` with `Outside = false` puts a title inside the
bottom-left, which nothing could say before. `anchorRect` returns the
justification it applied, for exactly this use.

With that, five embellishments and three vocabularies are one grammar:
a reference point, a justification, an offset, a margin, inside or out
- GMT's, with names. PV-169b, PV-172b, PV-199 and PV-205 are unblocked.

## 2.0.689 — 2026-09-04

**PV-168, third element: `geo.inset` places through the grammar.** The
four-corner sugar is kept; `Reference`, `Justify`, `Offset` and `Outside`
reach every code, in or out; the collision push derives from the code.

**The margin is the grammar's.** `geo.internal.anchorRect` gains `Margin`
- inward along each axis the code names, outward when `Outside`, none
along a centred axis - because the scale bar and the inset had begun to
spell the sign rule separately. `geo.scalebar` reads through it,
bit-identically. One caller remains, `geo.title`, which has no placement
at all.

## 2.0.686 — 2026-09-04

**PV-181: a map at a stated scale, or at a stated width.** `geo.export`
gains `Scale` (1:N, GMT's `-Jm1:N`) and `MapWidth` (the map's own width
on the page, `-JM12c`). Each resolves to a page width through the map's
plotted extent in metres and its plotted share of the figure, read at
export - so nothing on screen moves and a later resize cannot undo it.
Two regional maps exported at one `Scale` share one scale, which is the
case the row was filed for. `Width`, `Scale` and `MapWidth` are one at a
time; `H.Width` is per figure like `H.Height`, and `H.Scale` reports the
denominator achieved. D-051's third instance closes the decision.

Measured first: at 1:200 000 000 a global map should be 16.978 cm on the
page and is; the written file agrees to pixel rounding.

## 2.0.683 — 2026-09-04

**PV-207: the 9.3-point non-reproducibility was never in the toolbox.** A
figure created with an explicit PIXEL `Position`, after a previous figure
was closed, alternates on Windows between honouring it as the inner and
the outer size - 700x460 asked, 716x499 delivered on every second build,
the window frame's 16x39 - and every geometry on it moves with it. The
default-sized figure, a `Position` set after creation, and a `Position`
in points are all deterministic, six builds each; set-drawnow-re-set is
not. `geo.map`'s own figure was always immune.

Contained where the toolbox controls it: the test harness sizes figures
after creation and is the one place a test does so; two points that had
created a 330x260 figure the fragile way use it; the gallery scripts set
after creation; `geo.map`'s LIMITATIONS says why and what to do. One
point: five sized builds give one plotted width to the bit.

## 2.0.682 — 2026-09-04

**PV-206: the frame reserves first and draws last.** `geo.frame` gains
`ReserveOnly` - it computes its band by its own arithmetic, sets the
limits, and draws nothing - and `geo.map` calls it BEFORE its first
consumer, so no element converts points to data against a scale the
frame will later change. The full draw lands on identical limits,
asserted, because `setLimits` sets from the pristine base. Neither a
reorder nor a second pass, which trade one order-dependence for another:
one authority for the axes scale, set once before anyone reads it.

Measured on the bridge: the graticule's points-derived gaps were
delivered at **93.33%** of what it computed; now **100.00%**. Two points,
both proved on the reinstated fault: the scale is still to 1e-12 through
graticule and frame when reserved, and moves by more than 3% when not;
and `geo.map`'s graticule labels sit bitwise where a reserve-first
assembly by hand puts them.

## 2.0.680 — 2026-09-04

**PV-208: every vertical colorbar drew an empty strip.** `drawBar` built
the vertical strip's colour grid with a `permute`, on the reasoning that
a vertical bar is a transposed horizontal one. It is not: `meshgrid`
still returns 2 rows by n+1 columns in both orientations, so the faces
are 1-by-n and CData must be 1-by-n-by-3; the permute made it
n-by-1-by-3. MATLAB accepts that as a deferred set and refuses it at the
NEXT `drawnow`, wherever that is - which is why the only symptom was
`MATLAB:gui:array:InvalidArrayShape` surfacing in another figure's
graticule, and why the row's first cause named the wrong function.
Rendered, a west or east bar's strip was white: 1 distinct colour of 40
sampled down its centre, against 40 of 40 horizontally. Ticks and
labels drew; the colours did not.

The fix is one deleted line. Two points, both proved on the reinstated
fault: the colour grid's shape against the face grid in all four
locations with the `drawnow` asserted silent, and the west bar's strip
sampled in the rendered frame - at least 30 distinct colours of 40.

A vertical colorbar had contract, precision and metamorphic coverage,
and none of it looked at the pixels. Same shape as PV-209:
complete-looking instruments blind to the rendering.

## 2.0.678 — 2026-09-03

**PV-168, third caller: `geo.northarrow` places through the grammar.** The
old margin was 0.05 of the diagonal PLUS half the glyph, corner to
centre — which is 0.05 of the diagonal corner to edge, exactly what
`anchorRect` gives an sz-by-sz item with that offset. Same number, one
authority, bit-identical by construction. Unlike the scale bar the glyph
does not resize with its position, so here an `Offset` is an exact
translation of the centre, and that is asserted to 1e-9. Two remain:
`inset`, and `title`, which has no placement at all.

## 2.0.676 — 2026-09-03

**PV-168, second caller: `geo.scalebar` places through the grammar.** Its
two duplicated placement switches are one rect through
`geo.internal.anchorRect` — the map's data box as the container, the bar
as the item; the authority is unit-agnostic, so the arithmetic that
places a colorbar in points places this in data units. `barCentre` and
`draw` read the same rect, so the calibration point and the drawn bar
cannot drift. `Location` stays as the eight-word sugar; `Reference`,
`Justify`, `Offset` and `Outside` reach every corner, in or out.

**The resolver is one function now.** `geo.internal.placementOf` takes the
caller's sugar list and the caller's identifiers as literals, so the
audit still sees every identifier beside the help that documents it.
`geo.colorbar` points at it bit-identically; the local copy is gone. The
fifth copy is how the three vocabularies began, so the second was not
written.

Two callers remain (`northarrow`, `inset`) and `geo.title`, which has no
placement at all.

## 2.0.674 — 2026-09-03

**PV-168: the placement grammar reaches `geo.colorbar`'s surface.** One
placement, spelled two ways. `Location` stays as the four-word sugar and
fixes `Reference`, `Outside` and `Orientation` at once; `Reference` is
GMT's justification code, and with it a bar can sit INSIDE the map — where
a polar or azimuthal frame leaves the corners empty and where GMT
routinely puts it — and be nudged by `Offset`, the remedy a clash used to
have no answer to but a different edge. Every default is EMPTY (R5), so
saying nothing is distinguishable from saying one thing twice, and saying
two things is refused: `geo:colorbar:PlacementOverspecified`.

**The corner-orientation rule is a stated choice.** A corner code implies
no orientation; `Orientation` is explicit, and EMPTY derives it — T*, B*
and MC horizontal, ML and MR vertical, and a corner HORIZONTAL. The last
is Claude's call, made so the surface could ship, and reversible on the
row.

The six sites that keyed off `Location` now read one resolved placement;
the four outside locations produce the rectangles they did before, and
the make-room path still fires only for an outside south bar.

## 2.0.671 — 2026-09-03

**PV-201, the other half: a paper-unit amplitude survives a resize.** The
overlay is its own redraw: when `Scale` carries a paper unit it registers
the same call with the same arguments, which deletes the prior drawing
and derives the scale again from the axes as it now is — the frame's
`ThicknessPt` model. Registered only when there is something to preserve;
`"auto"` and a number depend on nothing a resize changes. Asserted as a
ratio against the ratio the axes actually reports after a 2x widening,
not against the number 2, since a figure's inner width is not its outer.
PV-201 closes; D-051 stands at two of three instances, PV-181 re-scoped.

## 2.0.670 — 2026-09-03

**PV-201: the wiggle's amplitude can be asked for per paper unit.** `Scale`
keeps its two spellings — a number is map units per observation unit,
`"auto"` reaches a fraction of the diagonal — and gains a third: a string
carrying a paper unit, `"500cm"`, is OBSERVATION UNITS PER PAPER UNIT,
GMT's `-Z` with `c`, `i` or `p` appended. 500 nT to the centimetre gives
the ribbon a height a reader can measure with a ruler, the same on two
figures of different size or extent. Through `geo.internal.parseLength`,
D-051's grammar, now in its second instance.

**What it is not yet:** invariant under a later resize. The overlay
registers no redraw with the layout manager where the frame does, so the
physical height is right as drawn and changes if the axes does. Recorded
in LIMITATIONS and on the row rather than implied.

**PV-181 re-scoped.** It was listed here as trivial through `parseLength`;
it is not. A map at a stated scale — 1:10 000 000 — is a SIZING problem
through `geo.internal.figurePage` and the layout, not a unit-parsing one.
The row now says so.

## 2.0.668 — 2026-09-03

**PV-174: `Type` is orthogonal to `Style`.** `Style` is how the frame's
boundary is COMPUTED; `Type` is what is DRAWN on it — GMT's
`MAP_FRAME_TYPE`. `"plain"` is a subtraction: the same boundary as one
neatline with no checkerboard, which is what a twelve-tile panel needs,
where twelve scales are noise. The band's margin is reserved under either
type, so switching does not move the map — asserted. `"inside"` is a
later step, since it moves the graticule's annotations too.

**PV-178: ticks, where the band is not the indicator.** `basemap`'s design
statement — a map has no tick marks — was right while the fancy band
marked the interval; a plain frame has no band. `Ticks` is `"auto"`: off
on a fancy frame, on for plain. A tick at every graticule break along the
boundary's outward normal — the same vertices and normals the band is
built from, so all three agree — with GMT's `MAP_TICK_LENGTH` sign: positive
outside, negative inside. The design statement is amended, not
contradicted.

Sequential in one PR, as the rows prescribed: ticks built before a plain
frame existed would have been a redundant element inviting deletion.

## 2.0.666 — 2026-09-03

**PV-176: the frame's width can be asked for in points.** `Thickness`
takes a number as before — a fraction of the projected diagonal — or a
string that carries its unit: `"0.8pt"` is a width in POINTS, the
quantity the resize machinery already keeps invariant and the one a
journal names. It is solved for at the first draw the same way `redraw`
solves it on every resize, so the first figure is not the only wrong
one, and `H.ThicknessPt` reports EXACTLY the value asked for.

**D-051 is now a function.** `geo.internal.parseLength` is the one grammar
for a length with its unit — a number means the element's legacy unit, a
string means number plus unit, GMT's `5p` and MATLAB's `pt` being one
unit. The scale bar's length (PV-181) and the wiggle's amplitude (PV-201)
read through it next. A string cannot be overspecified, which is why it
is not a second option beside the first.

**PV-177: the band's outline is derived from its width.** A literal 0.5 pt
edge was right at one width and wrong at both ends. `EdgeWidth` is EMPTY
per R5: absent, it is 0.1 x the width in points, GMT's own rule for a
fancy frame's pen; given, it is obeyed. Asserted on every patch, since a
pen set on all but one would read as a gap.

One commit for both: they are one repair to one file, and PV-177 exists
only as 0.1 of what PV-176 makes settable.

## 2.0.663 — 2026-09-03

**PV-190b: a panel's tiles share one normalisation scale.** `geo.panel`
gains `SharedShading`, the same shape as `SharedCLim` and for the same
reason: a reader assumes tiles are comparable. When any tile normalises,
the panel pools every map tile's directional derivative, derives ONE
offset and sigma through `geo.internal.normalizeStatistics`, and hands
the pair to each tile — merged, not set, so a tile whose caller fixed its
own keeps them (R5). Inert unless a tile sets `Basemap.Normalize`.

**Why.** The mirror measured it first (#92): two tiles of one field with
the escarpment in the east one, sigmas differing 2.07x, and a **0.102
tone step across the seam** at amplitude 0.6 — the same gradient value at
different tones either side of a line the data does not have. Shared
statistics reproduce the whole-field normalisation exactly.

**One authority, two callers.** `geo.internal.normalizeStatistics` is the
single place the offset-and-norm rule lives; `geo.hillshade` uses it for
its own defaults and exposes the derivative it computed as a second
output, so the panel pools exactly what each tile will use. Tiles asking
for different kinds are refused with `geo:panel:MixedNormalization`
rather than resolved by picking one.

Written in Tier B; the docs cycle ran on CI.

**PV-209 (same version — no test points): the audit gains `optionsRendered`.**
An OPTIONS row whose name is followed by one space is absorbed into the
row above, and two instruments were blind to it by construction: the
hash proves the page matches the help it was built from, and the
builder's completeness counts rendered against parsed, so an option that
never parsed is missing from both sides. The new check reads the other
end — every `options.Name` in the first `arguments` block must be a row
in the built page — with the absorbed rendering itself as its fixture.
Two instances in two days, by the person who filed the row, were the
argument that a rule would never do; this is the mechanism.


## 2.0.660 — 2026-09-03

**PV-189: gradient normalisation, opt-in, GMT's pipeline.** `geo.hillshade`
gains `Normalize` (`"none"` | `"laplace"` | `"cauchy"`), `NormalizeAmplitude`,
`NormalizeOffset` and `NormalizeSigma`, forwarded whole by `geo.basemap`.
Under `Normalize` there is no Lambertian: the directional derivative along
the light is normalised through a cumulative Laplace (L1 sigma, `-Ne`) or
Cauchy (L2 sigma, `-Nt`) distribution and that IS the intensity, exactly
as `grdgradient -A -N` then `grdimage -I`. Compressing the magnitude inside
the Lambertian was considered and refused: nothing published defines it.

**Off by default (D-063).** GMT's own default is none; `-Ne0.6` is its
advice, and the help gives the same advice rather than applying it.

**Built to frozen numbers.** The mirror half landed first (#91): on a
subdued field with one escarpment the raw Lambertian puts 99.9% of cells
in a single tone bin, 0.006 of 4 bits of tone entropy; Laplace at 0.6 uses
3.86 bits. The MATLAB points cite the mirror's closed forms at one sigma
and reproduce its norm-choice readback - the sigma the code actually used,
recovered by inverting the formula - because every other invariant
survives a swapped L1/L2 norm and the mirror's first criteria caught that
swap only at a 5% margin.

**Written without a bridge.** The docs cycle ran on CI: the manual is
regenerated there as an artefact on every run, downloaded and committed
here, so the generator stays the only authority.

Offset and Sigma are EMPTY per R5 and exist for PV-190b, whose mirror half
(#92) measured the seam per-tile statistics leave: 0.102 of the amplitude.

## 2.0.656 — 2026-08-30

**PV-182: the azimuthal horizon is the caller's when they name one.** It
was a hardcoded table and nothing in the `arguments` block could move
it, so a regional azimuthal map had to be framed by a lon/lat rectangle
— a different shape from the circular horizon the projection actually
has. GMT makes it a projection parameter; `Horizon` now does too,
defaulting EMPTY so the table speaks only when the caller does not.
**Refused, not clamped**, at or past the singularity, with two
identifiers because the faults differ: one where a horizon exists and
the value is impossible, one where the projection has none at all.

**PV-190a: `geo.basemap` forwards `ZFactor`.** `geo.hillshade`'s
LIMITATIONS prescribed a remedy no map path could take — the factor was
always automatic, derived per grid, so adjacent tiles of one panel
shaded the same terrain differently with nothing warning. One addition
opened every public route at once, because `geo.map` and `geo.panel`
forward a `Basemap` name/value set rather than a fixed list. Measured:
the same terrain at two resolutions shades to 0.7213 against 0.7250
automatically, and to exactly equal values when `ZFactor` is given.

Both regressions assert the option REACHES its consumer rather than
merely being accepted — an option validated and then dropped is the
defect PV-185b removed from `geo.crs`.

## 2.0.653 — 2026-08-30

**D-061: MATLAB's own colour bar becomes `geo.nativeColorbar`.**
`geo.colorbar`'s `Style = "native"` is REMOVED — a breaking change.

`Style` was one option name asking two questions: `gmt`, `half` and
`dual` are LAYOUTS of this toolbox's bar, while `native` chose a
different RENDERER. The consequences were not cosmetic. Half of
`geo.colorbar`'s documented return went empty or NaN under it — `Strip`,
`Ticks`, `Reserved`, `Clearance`, `Deficit` — so its output was not one
type and `geo.panel`'s make-room loop could not run against it; the
resize path had to except it by name; and once PV-168's placement
grammar arrived it could honour none of it, so the option would have
been granted only where it happened to coincide with the request. That
is the silently-ignored option PV-185b had just removed from `geo.crs`.

**Split, not deleted.** A MATLAB-rendered bar is worth keeping: it is
the reference a reader compares against and it inherits whatever
MathWorks does to colorbars next. It simply stops constraining a
contract it was never able to meet. `geo.nativeColorbar` has its own
contract with no empty fields and no NaNs, and is deliberately NOT
registered with the layout manager — MATLAB positions and repositions
that bar itself, which is the whole reason to want it.

**This supersedes D-060 the same day it was taken**, and D-060 was right
about what it decided: the custom bar is the one that should win. What
changed is that the question stopped existing — split apart, the two
bars can never disagree, so there is no fallback to specify. Both are
recorded; the superseded one is not deleted.

The old point asserted only that a `ColorBar` came back — a class, true
whatever the function did with it. The new one asserts the contract:
the label, the location, and that `CLim` is read from the AXES rather
than chosen (R2), plus that `Style = "native"` is now refused rather
than ignored.

## 2.0.652 — 2026-08-30

**PV-168, first caller: `geo.colorbar` places through the shared grammar.**
The four-case placement switch is one call to
`geo.internal.anchorRect` with a reference code and an offset. The
offset carries the two terms the grammar cannot know: `alongMid`, the
centre of the STRIP, which is not the centre of the item because labels
and a title sit in the same rectangle; and `over`, the graticule's label
overhang, which is a property of the map rather than of either
rectangle.

**Arithmetically identical, measured on all four locations, clamp
included — max difference exactly 0.**

A local function named `anchorRect` already existed here, returning the
rectangle the bar is placed AGAINST. Two meanings for one word is the
collision R1 and the naming grammar both forbid, so it is now
`targetBox`. PV-153's clamp and its deficit reporting are untouched:
that row has its own round.

**Two findings, recorded and not worked.**

**PV-207: an identical figure does not build to identical geometry
within one session.** The same script run three times returned plotted
widths 406.8750, 406.8750 and **416.1750** — a 9.3 pt jump, 2.3% of the
map, with nothing changed, and between the SECOND and THIRD build rather
than the first. It nearly caused a false diagnosis here: the first A/B
measured the new code cold and the old code warm, showed up to 26.7 pt
of difference, and looked exactly like a regression. Three runs of
unchanged code gave the base rate and it vanished.

**PV-208: `geo.internal.textRects` raises
`MATLAB:gui:array:InvalidArrayShape`** from a Surface it cannot build,
reached through the graticule's collision pass on a 700x460 figure. It
fires nowhere in the current suite, which is why the gate is green — but
the warning inventory would fail on it, so it is a live identifier
waiting for the first test that happens to reach it.

## 2.0.651 — 2026-08-30

**PV-168: one placement grammar, built as an authority before any caller
uses it.** Five embellishments carried THREE vocabularies and no offset:
`geo.colorbar` took four outside-only locations, `geo.scalebar`,
`geo.northarrow` and `geo.inset` the eight compass points inside-only,
`geo.title` none at all — and each re-derived the arithmetic from its own
option name, in nine separate `contains` tests across three files. A bar
could not be placed INSIDE a map, which is where an azimuthal or polar
frame leaves the corners empty and where GMT routinely puts it, and
nothing could be nudged off its anchor at all.

`geo.internal.anchorRect` places one rectangle against another in figure
points, with GMT's grammar: a reference point, a justification saying
which point of the item lands on it, and an offset. **Inside and outside
are one line, not a second vocabulary** — `Outside` changes only the
DEFAULT justification, to the opposite code, and nothing else in the
arithmetic knows which case it is in. The offset is a plain translation,
positive right and up: GMT's own direction depends on the reference code,
which reads well in a command line and badly in a function.

**No caller is converted.** The row prescribed this scope for itself —
the authority and its fault injection first, callers one at a time after
— and PV-166's remainder was handed over first so nothing was
pre-empted.

Seven points, and they discriminate: fault-injected by making `Outside` a
no-op, 8 of the 9 outside placements fail while `MC` does not, because
its opposite is itself, and the metamorphic and robustness points stay
silent.

## 2.0.644 — 2026-08-30

**D-057: `geoMapSetup(Save = true)` writes the path so it survives a
restart.** Raised by `shAnalysis`'s acceptance notes. Session-only was
rejected because the surprise is silent: a user who set the toolbox up
once reasonably expects it to still be there, and discovers otherwise
through an unrelated failure.

**Off by default, and that is the whole design.** Saving changes the
MACHINE, not the session, and a setup function that reconfigures a
machine without being asked would create the surprise this option exists
to remove. The default is asserted against the file `savepath` would
write, not against the absence of an error.

**`savepath` reports through a return code**, which R4 forbids passing
on: a status is useful only if the caller checks it, and nobody does. It
is translated once at the boundary — MISRA D.4.7's discharge — so a
failure to save raises `geo:setup:PathNotSaved` naming the unwritable
`pathdef.m` and what to do about it, rather than returning a zero
somebody ignored and a path that quietly did not survive.

**The saving branch is not exercised by the suite, and the help says so.**
A test that ran it would rewrite the path of the machine measuring it,
which `VALIDATION_GUIDE` Part 10 forbids; one that saved and restored
would still leave the machine reconfigured if it died in between.
Covering it needs a writable-pathdef capability probe and a restore
helper, which is more machinery than one option is worth until something
depends on it.

`geoMapSetup` also joins the coverage register for the first time, with
its four impossible categories exempted and reasons a sceptic can argue
with.

**D-059: one open code pull request at a time.** Recorded after four
distinct stacking failures in a single session — a PR born conflicted
and never given a CI run, one retargeted mid-flight, one refused with
`422 base invalid`, and one **closed automatically** when its base branch
was deleted on merge, which made untouched content look rejected and
nearly landed it through the next PR in the stack.

## 2.0.641 — 2026-08-29

**PV-192: group headings reach the page, and `WARNINGS` is a section.**
The renderer had one bucket for any line that was not an identifier:
append it to the entry above, or drop it when there was none. Fault
injection against the old generator measured the real scope — **52 of 52
group headings across the package failed to reach their page**, so
`DOCUMENTATION_GUIDE` Part 1's *group by cause* was asked for everywhere
and delivered nowhere — and **four corrupted sentences were already
shipped**, not the one the row named: `geo_basemap`, `geo_readCoastline`,
`geo_scalebar` and `geo_splitTracks` each ended a description with the
word WARNINGS.

**The root was that `WARNINGS` was not a section the splitter knew**, so
the whole block was captured as part of ERRORS and its heading swallowed
by the entry above it. It is a section now, rendered through the same
list because the shape is identical.

Three kinds are separated by INDENT, measured from the block itself
rather than assumed: an entry carries an identifier and a dash, anything
at least as deep continues the entry above it, anything shallower is a
heading or free prose. A heading is a shallow run ending in a colon with
an entry under it — both halves are needed, because `geo.wrapLongitude`'s
heading WRAPS onto a second line, and `geo.region` runs a paragraph
straight into `Identity:` with no blank line, so the run is split after
the last line closing with a full stop.

**Two points, and they fail differently.** The round trip reads headings
from the SOURCE and requires each one in the BUILT page — 52 failures on
the old generator. The absorption guard needs no rule shared with the
generator at all: a description may not end in a section name — 4
failures. Nothing could see either before, because `documentationSync`
compares a HASH, which proves the page matches the help it was built
from and says nothing about whether the rendering is right.

## 2.0.639 — 2026-08-29

**PV-200 / D-054: the positive side of a wiggle is fixed to the FRAME,
not to the traverse. This is a breaking change.**

`unitNormals` takes a left-hand normal, so which side a positive anomaly
stood on followed the DIRECTION OF TRAVEL. Sound for a single run, and
wrong for this toolbox's own subject: the ascending and descending arcs
of one orbit run opposite ways, so an identical positive anomaly pointed
east on one and west on the other, and a reader comparing two crossing
arcs saw an asymmetry that was not in the data.

Normals are now flipped into the -90/+90 degree window centred on
`PositiveAzimuth` — GMT's `-A` rule, one dot product once the normal
exists. The default is **90 (east)**: a near-polar ground track runs
roughly north-south, so its normal is roughly east-west.

**`PositiveAzimuth = []` restores the old traverse-relative normal.** A
breaking change needs an escape hatch, and this one does double duty —
it makes the invariant falsifiable without editing the library, because
with EMPTY the two ribbons *must* disagree. Measured: forward against
reversed, 236 vertices each, **max difference exactly 0** with the flip
and **1.115 without it**.

The metamorphic point needs no oracle — the same data traversed the
other way is the same data — and its premise is built explicitly,
because it silently failed to build the first time: drawn into ONE axes
the second overlay replaces the first and the comparison is an object
against itself, which passes whatever the code does.

`-I`, overriding the normal outright with a fixed direction, is not done
and remains the row's second half.

## 2.0.637 — 2026-08-29

**PV-165: the longitude range gets an authority — a split window says so,
and a year axis is refused.** Two symptoms, one missing thing: nothing
owned the question *is this a longitude range, and in which convention?*

**The dateline window.** `rollToCentre` wraps about the CRS centre and
SORTS, so a grid written 160 .. 200 — a 40-degree strip — has its eastern
half land at -175 .. -160, move to the far left, and come out as an axis
spanning **355 degrees**: the whole world with a hole in it, drawn in
silence. R4's forbidden fourth outcome. The detection is exact and needs
no threshold — compare the window's own span with the rolled one, since a
global grid is unchanged at 360 either way and a regional grid inside one
window has permutation 1:n. `geo:basemap:WindowSplit` now names the
`CenterLongitude` that draws the strip, which the toolbox could already
do and nothing said so. It **warns rather than refuses**: the world view
is a legitimate thing to want.

**The year axis.** `geo.grid` accepted 2003 .. 2025 as longitude — span
22, so the one-turn check passed — and said nothing (R3: the property was
inferred from the argument's NAME rather than measured from the values).
The new bound is **derived, not chosen**: a window may start anywhere in
[-360, 360] and span at most one turn, so nothing legally written leaves
[-360, 720]. `grid.m`'s own trap 1 forbids a ±180 bound, and the shifted
window -276 .. 84 it names as legal is asserted still to pass.

**The advice is asserted to work, not merely to be printed.** Following
the named centre draws the 40-degree strip and is silent — a diagnostic
that names a fix which does not fix it is worse than none.

**Found while doing it, and recorded on PV-192 rather than repaired
here:** `docs/html/geo_splitTracks.html` already ships the corrupted
sentence *"fewer than two samples remain after applying Region
WARNINGS"* — a section heading absorbed into the preceding entry, in the
manual, today. This round nearly shipped a second instance and caught it
only by reading the artefact diff, which is the one instrument that sees
it.

## 2.0.635 — 2026-08-29

**PV-167: an arrow whose tip crossed the antimeridian was drawn across
the whole map, and the row's own explanation of it was wrong.**

The row said `geo.overlayVectors` *does not scale with latitude*. It has
divided by `cos(lat)` since its first commit, and that factor is what
makes a diagonal arrow's ground bearing correct — removing it, which is
the repair the wording implies, would have been a regression. On
equirectangular the drawn length already matched the projection's own
parallel scale `k` to four decimals at every latitude from 0 to 80.

**The defect is at the seam.** `dLon = s/cos(lat)` reaches 34.6 deg at
80N for the gallery's own settings; `geo.project` wraps its input, so a
tip past 180 comes back at -178 and the arrow is drawn straight across
the map. Measured on Robinson, constant eastward field, at 60N: **34 of
35 arrows exactly right at 0.14195, and one, based at lon 170, at
4.11661 — twenty-nine times too long.** The wrapped count follows dLon
and so latitude — 0 at 40N, 1 at 60N and 70N, 3 at 80N — which is what
made an inflated mean read as *the high latitudes are stretched*. The
base longitude was already wrapped before the extent test; the tip never
was.

**The tip is now the tangent, not a chord.** A short step is taken along
the same offset and its projected image scaled back up, so the probe
cannot cross the seam whatever `dLon` is, and the result is the
projection's own tangent. Bit-identical wherever the projection is
locally linear — secant over tangent measured 1.000 at every latitude on
Robinson — so every arrow that was already right stays right,
recertified against `geo.scaleFactors`.

Two regression points guard the two halves and **fail differently**,
which is the evidence they are not one test: on the old code
`noArrowWrapsAroundTheMap` reads 29.000000000000014 while
`anArrowIsDrawnAtTheProjectionsOwnScale` passes.

## 2.0.633 — 2026-08-29

**PV-185b: a standard parallel is REFUSED where it is not read, instead
of being stored and ignored.** `geo.crs` validated `StandardParallel`,
recorded it in the struct, and exactly three sites ever read it — the
two conics and the polar case — so
`geo.crs("equirectangular", StandardParallel = 45)` was accepted,
filed, and had no effect whatever. That is R4's forbidden fourth
outcome, degrading silently, and R5's exact failure mode: the caller's
intention sat in the struct beside a result that ignored it.

The cost is not hypothetical. A caller asking for a standard parallel is
asking to fix the 1/cos(phi) stretch — about **2.9x at 70N**, which is
the Greenland window — and received a Plate Carrée with their parameter
stored next to it. `geo:crs:ParallelNotUsed` now says so.

**Refusing is not honouring, and the other half of PV-185 stays open.**
`equirectangular` could take the parallel, as GMT's `-Jq` does, and one
day should; until then the honest answer is to say the option cannot be
met, because an ignored option and an applied one are indistinguishable
in the result.

**The check runs BEFORE the range check, deliberately.** Telling a
caller that 95 is beyond a pole, for a projection that would never have
read the number, names the wrong problem and sends them to fix the value
when the fault is the option. `theRefusalNamesTheOptionAndNotItsRange`
asserts that ordering from both sides: `ParallelNotUsed` for
equirectangular, `BadStandardParallel` for a conic, same value.

## 2.0.631 — 2026-08-29

**D-058: the version literal is now checked against the EVIDENCE, and
`geo.version` is the single point of access.** `tools/version_sync.py`
compares Contents.m, CITATION.cff and this file TO EACH OTHER and never
to a run, so a chain that is internally consistent and collectively
behind the evidence was invisible to it — which is how 2.0.619 stood
against 620 through a green gate, found only by a missed prediction.
The green gate gains an eighth condition, `version chain`, asserted in
the one instrument that knows both numbers.

**The patch component is the DECLARED point count, not the passed one.**
Passed is machine-dependent: the same tree reads 627 on the bridge and
615 on hosted CI, and even the bridge's number moves when
`GEOMAP_V1_ROOT` is set, so a passed-count rule cannot be asserted on
two tiers at once. Suite size is identical on both. **This required a
one-time rebase, 2.0.624 to 2.0.631**, which is the drift being paid
off rather than a jump.

`geo.version` returns Major, Minor and Patch as NUMBERS beside the
composed string, so the gate never splits text to recover a component —
the defect that cost a sibling project an entire test report. It holds
no literal of its own and derives from `Contents.m`, located relative to
its own file: `geoMapRoot` lives in `tests/` and library code may not
call up into the harness (PV-115's shape), and `ver("geoMap")` resolves
by folder name, which CI checks out as `geomapper`. Nothing is cached,
deliberately — a version bump is an ordinary mid-round edit, and a
memoised value would make the gate read a stale number and blame the
suite.

**Two findings from the round.** An UNTRACKED duplicate of
`tests/EXEMPTIONS.md` sat at the repository root, byte-identical, and
silently absorbed the first attempt at the exemption rows while every
instrument read the tracked one; it is deleted. And the new gate block
took `rungeoMapTests` to 417 lines — the condition was extracted to its
own local function rather than taking the 400-line rule's justification
escape hatch, because a guard is not a fix.

## 2.0.624 — 2026-08-29

**PV-203: the layout stopped following the page, and three reported
symptoms were one defect.** `makeRoomBelow` set the tiled layout's
`Units` to points, slid it up, grew the figure beneath it - and left
the units in points. From that moment the layout is an ABSOLUTE
rectangle on a page that has just changed size. The overall title
looked GONE because it sits at the top of a layout that had stopped
reaching the top of the page; the gap under the bottom tiles was the
layout floating above a bar anchored to the figure; and the bar's
label clipped because the bar had nothing beneath it but the page
edge. The layout is now restored as a FRACTION of the page it ends up
on, scaled from the box it actually had rather than an assumed
`[0 0 1 1]`, and the figure resize stays last for the
`getpixelposition` reason the original comment measures.

**Re-measured against `main` after #71 and #72 rather than inherited.**
The original reading was taken on a base neither had landed on and no
longer describes the tree: the width half is already gone on `main`,
and what survives is the height. `main` puts the layout's top edge at
**1.0863 - 54.4 pt above a 630 pt page**; after, it is
`[0 0.0795 1 0.9205]`, top edge exactly **1.0000**.

`TestE4_panel/theSharedBarLeavesTheLayoutOnThePage` is the regression
point the original fix shipped without. It asserts the PAGE and not
the numbers - the box a correct layout takes moves with the tiles, the
bar and the fonts, while *a layout may not extend past its figure*
does not - and it was fault-injected in the same round: 1.086258085279643
against `main`, silent here.

## 2.0.623 — 2026-08-29

**PV-171: a graticule may annotate any subset of WSEN, and a panel's
interior tiles stop repeating their neighbour's labels.**
`LonLabelEdge` and `LatLabelEdge` each take a LIST now -
bottom/top/both/none crossed with left/right/both/none reaches all
sixteen combinations GMT's `-B` can spell - and they stay two options
rather than one WSEN string, because a single `LabelEdges` spelling
both would be a second authority for one fact.
`geo.internal.outerTileLabels` decides which edges a tile annotates
from its position in the layout, so only the outer ones carry an axis.
A capitalisation defect went with it: `geo.grid` returns `Lon`/`Lat`,
the suppression tested for lowercase, and the whole feature was inert
while looking present - the wrong answer was the SAFE one, so nothing
failed differently.

Measured on the bridge, the [1 3] polar panel, this tree against
`main`: **33 text objects and 42.044 pt** minimum cross-tile
separation becomes **23 and 49.953 pt**. The number matters less than
the CLASS: on `main` the binding pair is `15W`(tile 1) against
`60N`(tile 2) - a meridian label against its neighbour's PARALLEL
label, which is the class this row deletes outright. Afterwards the
binding pair is meridian against meridian, which PV-198 already
governs. The two rows are orthogonal, as the work order said, and
neither is the other's fix.

## 2.0.621 — 2026-08-28

**PV-198: an end label is justified inward, and the outward push is
re-read for the alignment (V17's real subject).** A label centred on
its tick hangs half its width past the edge of its own map, and in a
panel that half points at the neighbouring tile's first label across
the seam - the 1.22 pt and 0.48 pt pairs hosted CI has been reporting
since #68. The first attempt at this justified the label and stopped
there, which halved its clearance from the frame on every slanted
edge: measured on the polar tile, 0.0259729 centred against 0.0129272
justified, 3.94 pt of a 7.84 pt gap given away, and one red point
became two. GEO.GRATICULE now re-reads the block's support along the
outward normal for the alignment it chose, so the near edge sits at
the gap whichever side of the anchor the glyphs occupy; on a straight
edge the correction is identically zero, so the V17 geometry is
bit-identical to the version CI passed. The invariant is
ANCHOR-RELATIVE - the westernmost anchor sits 0.030047 data units
outside XLim, so the obvious form is unachievable.

The patch component moves 619 -> 621, not 619 -> 620: the green gate
on the bridge reads **621 + 0 + 4 = 625** and `main` therefore stood
at 620 passed against a literal of 619. tools/version_sync.py compares
Contents.m, CITATION.cff and this file TO EACH OTHER and never to a
run, so a chain that is internally consistent and collectively one
behind the evidence is invisible to it. Found by a missed prediction,
which is the only instrument that was looking.

## 2.0.619 — 2026-08-25

**The version-chain gate (D-048).** tools/version_sync.py compares
Contents.m, CITATION.cff and the CHANGELOG's top entry — the exact
seam where 2.0.603 and 2.0.610 were silently lost — with fault
injection proving the gate fires before it is trusted; wired into
gates.sh and CI. The planned exit-code hardening of the two sync
gates dissolved on reading: they were already hard, and the
misdiagnosis is recorded in D-048.

## 2.0.618 — 2026-08-25

**The G.6 gallery grows four families and a rot guard (D-047).**
Vectors over a front, the particles-into-GIF animation, the
Hovmoeller with its honest non-geo-axis question, and the
basin-outline/basin-mean pair. TestG6_gallery renders two cheap
representatives in CI and asserts the files appear and are
non-trivial — the gallery can no longer rot silently.

## 2.0.617 — 2026-08-25

**G.5: the Scientific Colour Maps and the GMT palette verbs
(D-045).** vik, roma and broc (Crameri, MIT) ship as vendored tables
with their provenance and citation in the file header, loaded by a
sibling of the CVD loader and reachable as plain colormap names. Two
new verbs speak GMT: `colormaps("read", path)` parses a `.cpt` into
its verbatim slice table plus a drawable colormap, and `("write", S,
path)` re-emits the slices so file integers survive bitwise. O20
confirmed against a published fixture (cmocean thermal.cpt, Thyng
2016, vendored unmodified): control rows read back verbatim, and the
round trip re-reads bitwise. figure_review/ joins .gitignore.

## 2.0.616 — 2026-08-25

**PV-163 repaired: the parallel export carries the main process's
figure context into the workers (D-044).** Each worker derived the
page height from its own headless default figure proportion, so
serial and parallel exports disagreed by 0.145% — deterministically,
and only where a desktop session makes the two worlds differ: the
bridge tier's textbook catch, structurally invisible to CI. The
main DefaultFigurePosition now travels into each worker (set before
the builder, restored by cleanup), so a worker-born figure inherits
the same proportion it would have had serially — for builders with
and without their own Position. The test forces distinct defaults so
it bites on CI as well.

## 2.0.615 — 2026-08-25

**PV-162 repaired: a degenerate automatic box is widened, not obeyed
(D-043).** A constant-latitude track hands the automatic box a ~zero
height and `axis equal` then collapses the map to a sliver — correct
geometry, unreadable picture (the E4 panel tile). The one box
authority trackmap and pointmap share now raises the shorter side to
at least an eighth of the longer, symmetric about its midpoint,
before the padding rule — the strip-shaped sibling of the ±0.5°
single-point case that already lived there. Explicit limits stay
literal, per the help's own doctrine.

## 2.0.614 — 2026-08-25

**PV-158 repaired: the fill breaks where the lines break (D-042).**
The basemap surface's per-face drawable mask now refuses any face
whose projected edge exceeds the jump detector — D-040's medicine in
its third application — so no filled quad spans a branch cut the
graticule's NaNs already respect. The review image's sawtooth
fringing is a regression criterion beside the line test it escaped.

## 2.0.613 — 2026-08-25

**PV-159 repaired: the inset's anchor is normalized (D-041).** The
root was the anchor, not the arithmetic: pinned in figure points, the
inset was the one far-corner decoration that did NOT rescale when
`print` rendered at page geometry — no resize event fires there — so
on the export route it overflowed exactly as the review image shows,
and only there. The placement arithmetic stays in points (box,
margins, collision solver, registry); only the final anchor converts,
which is exact because `figurePage` preserves the aspect. The north
arrow draws in data coordinates and already rescales; its cosmetic
grazing of the ellipse edge is noted on the PV row.

## 2.0.612 — 2026-08-25

**PV-160 and PV-161 repaired at their one root — `overlayTrack`'s
ribbon (D-040).** The clipped line was honest; the band was not: a
boundary exit/re-entry pair lands in one run, a centred normal flips
across the jump (the bow-tie), and the projected-space offset pushed
frame-pinned vertices over the frame by the band's own amplitude. Now
the normals go one-sided at jump ends, the faces that would bridge a
jump are deleted, and the band's width tapers to ZERO at every vertex
the clip invented — recognised by the fractional source indices the
clip already carried — so the ribbon ends exactly ON the frame. Both
review images are regression criteria now.

Housekeeping found by its own failure: the 2.0.603 and 2.0.610 bumps
never landed in Contents.m and CITATION.cff (an unchecked replace is
a silent no-op), and no gate compares the Contents version to the
CHANGELOG's top entry — recorded for the instrument round.

## 2.0.610 — 2026-08-25

**`geo.particles` — tracers through the one kernel (G.4b(ii), D-039).**
Fixed-step RK4 in lon/lat with velocities read through
`geo.internal.gridInterpolant` at every stage (the R-043 binding), so
the flow a tracer feels is bitwise the field `geo.sample` reports.
Death is explicit: NaN velocity — off a regional grid, in a gap, past
a pole — kills the particle from that step on, a gap in the trail,
never a silent freeze. Drawing delegates to `geo.animate`, which gains
the `FrameFcn(ax, k)` overlay hook instead of particles growing an
encoder. Certified against O19, the solid-body rotation about an
equatorial axis: closure after one period within two DERIVED error
terms (RK4's h^4 and the bilinear floor of the velocity grid), the
convergence point asserting the RK4 slope until the floor takes over,
and time-reversal retracing to the seed.

## 2.0.603 — 2026-08-24

**`geo.overlayVectors` — arrows honest on every CRS (G.4b(i), D-038).**
Directions go through the projection itself: tip =
`geo.project(lon + dLon, lat + dLat)` with the tangent-map components,
so an eastward arrow bends exactly as the parallels do on all sixteen
CRSes, and no per-projection rotation formula exists to drift from the
graticule. Magnitude encodes linearly (longest arrow = Scale decimated
grid steps); NaN draws nothing — the gap convention, never a
zero-length arrow lying about a measured zero. Particles are G.4b(ii),
their own round: advection is a different failure profile from arrow
drawing.

## 2.0.597 — 2026-08-24

**`geo.animate` — a stack of grids to GIF/AVI/MP4 under ONE colour
scale (G.4a, D-034/D-036).** Frames come from the page, not from the
screen: the export page machinery moved verbatim to
`geo.internal.figurePage` (the D-035 extraction pattern, second use)
and every frame is `print -RGBImage` at that geometry, so pixel
dimensions equal the ask BY CONSTRUCTION and the getframe transient
shAnalysis measured — wrong-size captures 2 in 20 after settling — is
bypassed rather than fought. Their acceptance criteria survive as
tests: a re-rendered frame is byte-identical, every frame has the
first frame's size, and the container reads back to exactly what was
asked (O18).

The scale is pooled from the whole stack before the first frame,
FieldKind-aware exactly as `writeAnimation` proved out, and inserted
into the caller's Basemap only where the caller said nothing. Bridge
payloads animate directly — their Names become frame labels, and a
geocentric element is refused by `geo.grid`'s own identifier before
anything touches the disk. MP4 availability is MEASURED from
VideoWriter's own profile list, never assumed from an OS name; GIF and
AVI write everywhere.

## 2.0.589 — 2026-08-24

**`geo.sample` — the map and its profile cannot disagree (G.3, D-035).**
The value of a grid under a point set or a `geo.track`, through the SAME
interpolation authority `geo.regrid` uses: the kernel — flip, F4 seam
pad on a measured IsGlobalLon, the bilinear-to-'linear' spelling,
extrapolation 'none' — moved verbatim to `geo.internal.gridInterpolant`,
and the two consumers differ only in evaluation shape. Sample-equals-
regrid is asserted BITWISE, because with one kernel there is no second
bilinear to drift. Queries wrap into the source window, so a track
crosses the antimeridian of a global grid straight through; outside a
regional grid the answer is NaN, the gap convention everything here
already speaks.

**The oracle earned its keep on its first run (O17).** GMT `grdtrack`
disagreed with the mirror's bilinear by 2.05e-5 — almost exactly the
bilinear's own 2.04e-5 distance from the closed form — because
grdtrack's default is BICUBIC and it was sitting closer to the truth
than the expectation it was checked against. With `-nl` recorded as the
oracle configuration, agreement is 3.7e-8: the float32 level GMT stores
grids at.

## 2.0.578 — 2026-08-24

**The shAnalysis bridge, accepting half (G.2, D-033).** The producing half
shipped over there in shAnalysis's 3.32 line — `toGrid` returns the field together with
what it is — and the handover into geoMap is now one argument:
`geo.grid(b)` recognises the payload by its field signature, Units and
Source flow without a keystroke, and `FieldKind` rides on the returned
grid, surviving `geo.regrid` (an interpolated anomaly is still an
anomaly). The one mismatch geoMap can prove is **refused rather than
drawn**: `LatType = "geocentric"` earns `geo:grid:GeocentricLatitude`,
because a geocentric field against geodetic coastlines is shifted by up
to 21.4 km at mid-latitudes, in the direction a reader would take for
signal.

**`geo.symmetricLimits` accepts a grid whole** and warns once —
`geo:symmetricLimits:FullField` — on the input it can prove is wrong for
it: the static field expressed as water, 1.16e7 m everywhere, which
symmetric limits render as one flat colour. The limits are still
returned; refusing a lawful computation is not its call.

Also decided this round (D-034): animation encoding is display-side —
`geo.animate` will be geoMap's (G.4a), and `shLowLevel.writeAnimation`
becomes a thin delegator once it is verified. For calculation the
authority is shAnalysis; for every drawn or encoded pixel it is geoMap.

## 2.0.571 — 2026-08-24

**G.1c: `geo.readGrid` reads registered images, and the return kind follows the content.** The stub identifier `ImageInputNotYetAvailable` is gone; `.tif`, `.png` and `.jpg` now register **from the file, never from an argument** (D-031) — GeoTIFF `ModelPixelScale` + `ModelTiepoint` with the two GeoKeys that change a read (a projected model is refused; `PixelIsArea` puts the tiepoint on the pixel corner, `PixelIsPoint` on the sample), or the world file beside the image, whose six numbers reference pixel centres and map to `Registration="cell"` verbatim. Rotation terms are refused: resampling is processing (D-025).

**D-032 verbatim: `geo.imageGrid` if no information is lost.** 8-bit RGB(A) and exactly-expanding indexed images are pictures; a single band of any depth is data and returns a `geo.grid`; 16-bit colour is refused with the depth named rather than quietly truncated. `Region` and `Stride` run through the same selectors every other reader uses, and row order is preserved on every branch — the consumer canonicalises, and `geo.imageGrid` records `Flipped`.

**The fixtures are GDAL's bytes, and the bytes overruled both drafts.** Five registration fixtures are authored by the second toolkit from constants the mirror states, committed under `mirror/geomap_mirror/out/fixtures/`, and the `reference` points meet GDAL on those files. Writing them surfaced a fact neither draft of the mirror had right: GDAL keeps the transform corner-anchored **and** writes a Point raster's tiepoint half a pixel inside — measured `(-29.5, 44.75)` against a `(-30, 45)` corner — so Area and Point land on the same locations and only their *meaning* differs, which the registration label carries.

**O15's synthetic twin, not O15.** The committed fixtures certify the parsers against GDAL's writer on every machine; the real-product points (Blue Marble, `E:\DATAPOOL\Borders`) still filter loudly until the machine that holds them fills O14/O15.

## 2.0.557 — 2026-08-23

**PV-157 closed, and it was never about panels.** `geo.panel`'s first tile got a different plotted height because of how it was **read**, not how it was drawn. Seven places in the toolbox — plus two test helpers and, decisively, a third — each carried the same four lines: save `Units`, set `'points'`, read `Position`, put `Units` back. On an axes managed by a `tiledlayout` that read is not free. It flushes a relayout the layout had pending, the axes being read keeps the **pre**-flush rectangle while its siblings get the **post**-flush one, and the difference is permanent.

The experiment that settled it took two runs. Reading the tiles with `getpixelposition` diverged **0 times in 8**; reading them through the Units toggle, **7 in 12** — and reversing the read order moved the divergence to the **last** tile, **8 in 12**. The odd tile is the first one *read*, never the first one *drawn*. That is why "the layout gives the first tile a different Position" was the symptom and survived four wrong diagnoses.

`geo.internal.axesRectPoints` is now the one authority, and it does not touch what it measures. Before and after, same protocol, warm session, N = 40: **9/40 → 0/40**, worst spread 0.153 → 3.5e-16.

**The same defect on a figure, in `geo.export`.** `pageHeight` set `figH.Units`, read `Position` and set them back — and that round trip is not the identity. Only the *aspect* was wanted, and an aspect is unit-independent, so it reads pixels now and converts nothing.

**`Position` joins the restored state, because MATLAB moves it.** Both write routes leave a figure at its outer rectangle: measured with no geoMap code involved, a bare `exportgraphics` took `[583 398 560 337.4462]` to `[583 646 576 398]` and a bare `print` to `[583 337 576 398.4462]`. Until this was put back, the *second* export of a figure sized its page from the wrong aspect — a 327 px image where the next two gave 285 — and `PaperPosition` read back changed under `PaperPositionMode = 'auto'`, which derives it from the figure.

**Two findings that changed the design rather than decorating it.** MATLAB converts a *child's* units against the figure's pixel size **rounded to an integer**, while `getpixelposition` uses the unrounded value. The obvious repair was to reproduce the rounding; a sweep over 46 figure sizes found `[640.5 480.5]` → `[641 480]`, half-up in one axis and half-down in the other. The rule is not consistent, so it is deliberately **not** implemented — the difference is bounded by half a device pixel and asserted as such, with its derivation. And text extents are now read **normalized to the axes** and scaled by the axes rectangle, so no sum in the toolbox straddles the two conventions; mixing them made `theTitleClearsTheMapByTheFractionAskedFor` fail at 0.0203 against 1e-9.

**The speed row is measured, not predicted.** The non-mutating read costs ~3.9× the toggle (four trials: 3.373, 4.064, 3.867, 3.917; 190–246 µs against 38–70 µs). Budget 12 against expected 3.9. Its first version said expected 1.0, budget 3, and failed at 3.147 — replaced by its first real measurement, which is what V11 asks for, not widened to pass.


## 2.0.544 — 2026-08-23

**`geoMapRepeatRate` — V17.** Runs a selected point N times and reports the failure **rate** with its Wilson interval, rather than an outcome.

It exists because PV-157 fails about 40% of the time and **both tiers run every point exactly once**, so neither can see it — CI has been green on PV-157 throughout not because it starts fresh, but because it rolled well. Worse, a once-per-point suite actively misleads: at a 40% rate two arms of one run each agree by chance about half the time, so a bisect over such a symptom is a coin toss dressed as evidence. Four consecutive wrong diagnoses of PV-157 were recorded as findings before anyone counted.

**The interval is Wilson, not the normal approximation**, and that is the point rather than fastidiousness: with zero failures the normal interval collapses to `[0, 0]` and would report twenty lucky runs as proof of a zero rate. Wilson gives `[0, 0.161]`. The `precision` point asserts exactly that against the published value.

**It does not judge.** No pass, no fail, no gate condition — a rate is evidence, and what rate is acceptable depends on the point. `rungeoMapTests` remains the one runner whose count is authoritative.

## 2.0.541 — 2026-08-23

**G.1c(ii) — the data-flow sweep.** `TestC1_io` named `E:\DATAPOOL\Borders` in a property: one machine's drive letter written into the suite, so the oracle points could only ever run for one person. `DataRoot` now asks `geo.dataFolder()`, and a machine that has not set one **filters loudly** instead of failing on a path that was never going to exist there.

**The sweep enumerated consumers by data flow, not by literal text**, which is the correction `CODING_GUIDE` Part 9 records after a sibling project's first sweep found the two functions that *wrote* a location and missed the seven that *read* it. Doing it that way surfaced the thing a text search would have got wrong:

**There are two data locations and they must not be merged.** `geo.internal.dataFile` finds the *shipped* samples relative to the code's own file — that is the fix for PV-115, where a reader composing its path from `geoMapRoot` passed every test and failed in an installed toolbox, because the harness has `tests/` on the path and a user's session does not. Routing those through a user setting would reintroduce that defect and make a shipped file's location depend on a preference. The rule is now written at the accessor: **shipped data is found from the code, user data is found from the setting.**

Also: the filter messages distinguish *no folder configured* from *file missing*. `fullfile("", name)` is a bare filename, and a filter reporting the product "not present at ne_110m_coastline.shp" sends the reader looking for a file rather than for a setting (R3).



**`geo.dataFolder` (G.1c).** One authority for where data lives. The repository carries no data and geoMap fetches none (D-028); the user provides the files and says once where they are.

**There is no default, deliberately.** `CODING_GUIDE` Part 9 is a worked example of this function going wrong in a sibling project: the location lived in two private helpers, each composing `<root>/data` from its own file path, and a user who moved their data to an external drive got seven tests reporting as unexpected filters. The first repair deleted the two helpers that *wrote* the location and missed seven that *read* it — including an installer branch that would have re-fetched 700 MB into the toolbox tree. A default inside the tree is what made that defect expensive, so an unconfigured toolbox **refuses** with an identifier whose message names the call that fixes it.

The query raises rather than returning a flag, because R4 forbids a returned status: it is useful only if the caller checks it, and in practice nobody does.

**Also:** HANDOVER 10.3's GMT comparison is marked **provisional in writing** and the feature-parity framing is withdrawn. It is a reading, not a measurement, and it had already misfired twice — once caught by D-025, once caught before it was written down. 10.11 records the gaps that survive scrutiny and the figure survey that should replace guessing.

## 2.0.535 — 2026-08-22

**PV-153 — the colorbar clamp silently overrode its own clearance.** `anchorBox` ends with `pos(2) = max(pos(2), 2)` to keep the bar on the figure; when the bar does not fit below the map, that clamp undid the clearance `labelOverhang` had just computed and pushed the bar back through the graticule's label row. Measured on a 700×400 figure: the bar wanted y = −39.8 / −52.9 / −69.8 at FontSize 9 / 14 / 20 and was clamped to 2.0 every time. R4's forbidden fourth outcome.

- `makeRoom` grows the **figure** and moves the map up with it, so the map keeps its size and its position within its own box. Shrinking the map was rejected: it would move plotted heights, title clearance and panel geometry in the ordinary case.
- It declines to act when the axes' immediate parent is not a figure — a `TiledChartLayout` owns its children's geometry, and setting `Position` there raises `MATLAB:handle_graphics:Layout:NoPositionSetInTiledChartLayout`.
- Overlap after repair: **0.00 pt at FontSize 9, 14 and 20**.

**PV-154 — a warning about the machine failed a gate about the toolbox.** `MATLAB:graphics:HardwareUnavailable` is raised by MATLAB on a runner with no GPU, non-deterministically. The runner now reports the renderer in its header (D-029) instead of letting the fact arrive as a stray warning — and `WarningInventoryPlugin` asks `warning('query', id)` before recording, because **`lastwarn` is set even for a disabled warning**: turning an identifier off suppresses its display, not its record.

**`geo.imageGrid` and the image backdrop (G.1a/G.1b).** A true-colour raster is a separate *kind* (D-024) but not a separate *renderer* (D-027): `geo.basemap` branches once and carries the bands through an **index map**, so the seam roll reaches the picture by the same code that rolls a field. `CLim`, `Colormap` and `Mask` are refused for an image; `Hillshade` and `Divergent` cannot be, and that asymmetry is written down.

**`tools/oracle_sync.py` (G.0a).** The oracle register had no instrument and four of its rows were wrong. O7 was **split** — it bundled two claims with different evidence, and `gdalwarp -r average` cannot certify mass closure at all.

**Also:** `opengl('data')` was removed in R2026a; `geo.internal.textRects` and `labelOverhang` measure text in points rather than deriving it; the graticule drops a colliding label and reports it in `H.LabelsOmitted`.

## 2.0.532 — 2026-08-22

**PV-152 — six pairs of overlapping labels in the flagship output**, and 518 green points saw none of them, because every graphics assertion measured one element against its own claim and none compared two elements to each other. `GeoMapTestCase.verifyNoTextOverlap` is that comparison.

- `geo.colorbar` anchored to the **map** while the graticule's labels sit outside it → `geo.internal.labelOverhang`.
- `placeLabels` compared each label to nothing → a collision pass, meridians winning by placement order.

The first repair *derived* the overhang and was wrong in the way that looks like success: it said 6.9 pt where the truth was 44.8, so six pairs became five with the vertical overlaps getting worse.

## 2.0.521 — 2026-08-22

**PV-152 — six pairs of overlapping labels in the flagship output, and 518 green points saw none of them.**

Measured on the toolbox's own showcase call: a global field on Robinson with graticule, frame, colorbar and title. Two causes.

- `geo.colorbar` anchored to `geo.internal.plottedBox`, which is the **map**; the graticule's labels sit outside it, so `southoutside` put the bar's numbers through the longitude label row. `geo.internal.labelOverhang` now reports how far the labels reach past the box, per side, and `anchorBox` adds only the side it is going.
- `placeLabels` compared each label to nothing. On a projection whose parallels converge, the extreme parallel and the seam meridian meet at the same corner. Meridian labels are kept; a colliding parallel label is dropped and reported in `H.LabelsOmitted`.

**The first repair was wrong in the way that looks like success.** `labelOverhang` initially *derived* the overhang by mapping data-unit extents onto `plottedBox`. That assumes `plottedBox` is the rectangle the axis limits map onto — it is not, and `geo.frame` widens the limits after the graticule has drawn. The derived figure said 6.9 pt where the truth was 44.8, so the colorbar moved a seventh of what it needed and six pairs became five, rearranged rather than repaired. `geo.internal.textRects` now owns measure-don't-derive and the obligation to restore the Units it changes.

**Why no gate saw it.** Every graphics assertion in the suite measures **one element against its own claim**. Not one compared two elements to each other, which is the one thing a finished map is. `GeoMapTestCase.verifyNoTextOverlap` is that comparison.

**`LabelsOmitted` is a returned field, not a warning.** A warning was written first and withdrawn: on a pseudocylindrical projection that corner collides on almost every global map, so the warning would have fired on the most ordinary call in the toolbox and taught its users to silence the identifier.

## 2.0.518 — 2026-08-22

**PV-149 — a green run left four figures open, and nothing could see them.**
`geo.basemap` creates the figure; `geo.map` then climbs a fourteen-rung
ladder into it. Any rung may raise, and until now nothing owned the
figure while it was climbed: a front that failed left a visible,
half-drawn map on screen. Four survived every 516-point green run. Two
of them showed only the basemap surface, because `Polygons` and
`Stipple` sit below `Graticule` on the ladder — the "unfinished plot" a
reader sees is not unfinished, it is abandoned.

- `geo.internal.discardOnFailure` is the one authority for the rule:
  delete a figure this toolbox created and did not finish, never one the
  caller supplied.
- `geo.basemap` returns `H.CreatedFigure`; `geo.map` reads it rather than
  testing `Parent` a second time.
- The basemap body, the draw ladder and the export step are each inside
  the guard.
- `FigureCensusPlugin` counts figures around every test method, and the
  green gate now includes it. It reports and never closes: cleaning up
  here would make the gate green by destroying its own evidence.
- Two `robustness` points in `TestE1_map` assert both halves of the
  rule — a failing front leaves no figure, and never deletes the
  caller's.

**Why no instrument caught it.** Every gate the runner applies reads
results, warning identifiers, filter reasons, speed records, category
coverage or source files. Not one read the graphics root. The leak was
found by a human noticing windows on a desktop, which is not an
instrument.

**CI no longer runs everything twice.** `on: push` was unrestricted and
paired with `on: pull_request`, so every push to a branch with an open
PR bought two identical runs. The duplicate was defended in a comment as
a hang-diagnosis instrument; the step-level timeout on the MATLAB setup
step already does that job for eight minutes instead of for a permanent
doubling of every job. Now `push` on `main` only, plus `pull_request` —
which still fires on every push to an open PR.

**Stale prose behind a correct stamp.** `Contents.m` and `README.md` both
said "491 test points" while the version had moved to 516. The
`versionAgreement` check compares version *declarations*; a count written
into prose is not one.

## 2.0.516 — 2026-08-22

**First release.** 516 test points, reconciled three ways, green on both
hosts. The patch component is the verified test-point count; it moves
when the evidence moves.

### Verified for this release

- `rungeoMapTests("all")` on the target machine: **516 passed, 0 failed,
  0 filtered**, green gate on all six conditions.
- The same commit on CI: 500 passed, 16 filtered, every filter carrying a
  registered reason. Neither host runs the whole suite alone; the union
  does.
- A **fresh clone with only the repository root on the path**: `geo.map`
  resolves, `tools/` does not, `GettingStarted` runs end to end, and
  `info.xml` points `doc geoMap` at a `docs/html` that is there.
- The rendered manual rasterised and read by a human. There is no
  automated oracle for "the figure is right".

### Fixed since the last entry

- **The frame is drawn all the way round.** On mollweide, hammer,
  robinson, sinusoidal, equirectangular and winkeltripel a global map's
  frame was drawn on the western half only: a boundary ring is a map
  edge, and it was being projected in the window meant for data, so its
  eastern meridian folded onto its western one (PV-145).
- **A frame band no longer collapses at a point pole.** mollweide, hammer
  and sinusoidal map the pole to a single point, and the band tapered to
  nothing there — the frame read as a triangle (PV-135).
- **Overlays are cut at the frame.** The coastline, contours, polygons,
  points, stipple and tracks were clipped to the projection's domain and
  never to the map's extent: on a regional map, 92% of the coastline
  drawn lay outside the frame (PV-136, PV-142, PV-144).
- **A grid says whether its values sit at points or over areas.**
  Registration — gridline versus pixel, in GMT's terms — is inferred from
  the axes and decides the region a map covers. Without it a global grid
  was one cell short of the world and every cell sat half a step from
  where its value belonged (PV-140).
- **Lambert azimuthal clips short of its antipode**, where a meridian
  crossing the singularity jumped the full diameter of the disc (PV-141).
- **A coordinate axis is checked for being angular.** A NetCDF on a
  projected grid was read straight through and produced a blank figure
  with no cause attached (A-3).
- **`geo.readGrid` distinguishes an absent file from an unreadable one**,
  and attaches the underlying error as a cause (A-4).
- **The manual ships with the toolbox.** Distribution is git, so an
  ignored `docs/html` was an undelivered manual (PV-146, D-020).

### Instruments added

- **A filter register.** Every point that does not run names a registered
  reason, and an unregistered one fails the gate. Before this, 42 of 491
  points could vanish and the gate still printed PASS (A-1).
- **A reference-sync gate.** The committed mirror reference is checked
  against what the mirror computes, with a register naming which values
  may move between environments and by how much (A-2).
- **A ledger gate.** The handover's status and the records' evidence are
  checked against each other (PV-130).
- **A GSHHG oracle subset ships with the tests**, so the real-data reader
  tier runs on CI and not only on one machine (A-6).

---

---

## Superseded — 2.0.491-alpha.1

### Fixed
- **The toolbox now runs when installed.** `geo.cache` called `sha256OfText`
  from `tools/`, which the `.mltbx` does not ship, so drawing a coastline
  raised `Undefined function 'sha256OfText'` on every installed copy while
  passing every test in the repository (PV-127). The function now lives in
  `+geo/+internal/`, and the harness calls the package's copy rather than the
  reverse.

### Added
- Audit check `packageClosure`: nothing in `+geo` may reference a file the
  toolbox does not ship. It states the rule rather than listing names, which
  is what let the same defect recur after PV-115 (PV-128).
- Two integration tests reading the same closure through MATLAB's dependency
  analyser, and asserting that drawing needs base MATLAB plus at most the
  optional Parallel Computing Toolbox.

## 2.0.0 — unreleased (Stage F in progress)

A complete rewrite. v1 (`geoImagescToolbox`) is replaced, not extended.

### Every claimed defect was measured before it was designed against

Part 5 of the handover listed eighteen defects derived by **reading** v1.
Before any of them was used to justify a design, each was **probed against
the installed v1** — because a design justified by a defect that does not
exist is a design without a reason. Result: **17 reproduced, 0 refuted,
1 blocked**. `blocked` is never reported as a pass.

| # | Defect | Probe | What was measured | Fixed by |
|---|---|---|---|---|
| F1 | Statistics Toolbox called while claiming none | counted | **32** call sites of `range()` across 5 files — the handover said ~15 | `geo.quantile`, base MATLAB only, enforced by the audit's banned list |
| F2 | Robinson used unwrapped longitude | executed | `geoProject(359, 10, "robinson")` returned x = **5.293**; correct is ≈ −0.0148. Wrong by about 200 map widths | `geo.wrapLongitude`, asserted exactly |
| F3 | Mercator clamped where others return NaN | executed | y(87°) − y(85°) = **0.000e+00** — data at 87° drawn on the parallel of 85°, 222 km out of place, silently | domain table returns NaN outside; clip is declared and queryable |
| F4 | `regrid` not longitude-periodic | executed | at lon 179.5 returned the **hull-edge value to 0.0e+00** — extrapolation, not interpolation. Control at lon −0.5 exact, so the probe measures the seam | periodic wrap, mass closure asserted at 2.6e-14 |
| F5 | No inverse projection anywhere | counted | 36 files, **none** named for an inverse | `geo.unproject` for all sixteen |
| F6 | Local functions duplicated across plotters | counted | **3 bodies** in more than one file | duplicate-local check — has now rejected **seven** copies, every one inside the round that wrote it |
| F7 | 15 positional arguments | counted | `geoNorthArrow`, **15** | D-003: three, enforced |
| F8 | One 3413-line function, two near-clones | counted | `geoImagesc` **3414**, Track 1159, Points 1320 | `geo.map` **128** executable lines; `trackmap`/`pointmap` **17** each |
| F9 | Renderer-dependent OpenGL hillshading | counted | `light` + `shading interp` + `FaceAlpha` co-occur in **3 files**. *The co-occurrence is measured; the renderer dependence it implies is inferred, and Stage B settles it against oracle O8* | `geo.hillshade`, analytic, no lights anywhere in `+geo` |
| F10 | Percentile by index rounding | executed | `geoPercentileRange([1 2], 50)` → **1.0**; the type-7 quantile is **1.5**. An index rule cannot return a value between two samples | `geo.quantile`, type 7 |
| F11 | Variable `clim` shadowed `clim()` | counted | **7** assignments across 2 files, forcing deprecated `caxis` | banned; `clim` and four block keywords watched |
| F12 | Domain clipping by magic literals | counted | **7** bare `cosc` thresholds in one file, each both a guard and a cosmetic clip with nothing saying which | one domain table, three arguments, queryable |
| F13 | Array growth in the record loop | counted | **5** growth pragmas across three readers; full GSHHG is ~180 MB | banned in `+geo`; accumulate and join once |
| F14 | No caching | counted | `persistent` appears **0** times in 36 files | `geo.cache`; cold/warm ratio measured at **629×** |
| F15 | appdata and manual callback chaining | counted | **3** appdata calls; any other toolbox setting the same property breaks the chain | one listener per figure, `geo.internal.layout` |
| F16 | Graticule step snapped to nearest | executed | over 13 spans it differs at 4; worst **10 lines against a target of 6**. *The handover illustrated this as "3 or 11"; the measured worst is 10, so the defect reproduces and the illustration does not* | ceiling policy, never overshoots |
| F17 | GSHHG pole closure unhandled | **blocked** | needs oracle O6, a real GSHHG `.b` file, still unfilled. **Reported as blocked, never as passed**; the reader ships with provenance `unverified` | debt V3 stays open |
| F18 | Tests were smoke tests | counted | `test_geoImagesc.m`: **0** assert/verify calls, **0** round-trip mentions | 487 points, seven categories, reconciled three ways |

### Added

- Sixteen projections **forward and inverse**, with a queryable domain per
  projection: singularities, clip limits, and whether the clip is
  cosmetic or mathematical.
- Value structs validated once — `geo.crs`, `geo.grid`, `geo.track`,
  `geo.points`, `geo.region` — so nothing downstream re-checks them.
- Fifteen composable elements, each drawing one thing into an axes on a
  documented z-ladder.
- Six one-call fronts: `map`, `trackmap`, `pointmap`, `timeseries`,
  `panel`, `export`.
- `geo.export`, which delivers a page in **centimetres**. `exportgraphics`
  ignores `PaperPosition` and crops to content: a 17.0 cm request measured
  **12.58 cm** in one configuration and **27.7 cm** in another. `print`
  with an explicit page gives **17.004 cm**.
- CVD-safe colormaps with provenance, and truecolor mapping in one place.
- A documentation build that counts completeness **in the written HTML**:
  43 functions, **398 of 398** arguments rendered, 0 broken links.
- `geo.v1.imagesc`, so a v1 script runs with one edit.

### Changed

- The six loose projection options become one `geo.crs`. Passing
  `Projection` raises `geo:map:ProjectionOption`, naming the replacement.
- Topography reading leaves the plotter's locals and becomes
  `geo.readGrid`.
- Colour limits, gap detection and the plotted-box computation each have
  **one** owner instead of five.

### Removed

- `Material` and `SpecularStrength` — renderer-dependent (D-009).
- v1's `Style` preset bundle: three options are set as three options,
  because a preset that silently moved settings a caller had not named
  was worth losing.

### Known gaps, carried openly

- **O11 unfilled.** No published GRACE mascon product is checked against.
  The integration scenario uses a field labelled *synthetic in the code*.
  An invented number here would be indistinguishable from a real one.
- **O6 unfilled**, so F17 stays blocked and the GSHHG reader ships
  `unverified`.
- **No panel labels** — (a), (b), (c). A corner annotation is not a title
  and no element draws one; flagged rather than improvised.
- **Export pixel content is not reproducible on software OpenGL.** Four
  renders came back A, A, B, B, differing by exactly 42 176 pixels every
  time. Page size, route and dimensions are asserted exactly; the pixel
  content is the rasteriser's and has been measured not to be stable.

---

## 1.x

See the v1 repository. Not maintained.
