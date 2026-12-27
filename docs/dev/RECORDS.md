# geoMap v2 — RECORDS

**Archived round-by-round evidence for completed work.**

**This file holds evidence. It holds no status.** Status lives in `HANDOVER.md` Part 1 and nowhere else. If you find yourself writing "done", "in progress" or "blocked" here, it belongs in the handover; if you find yourself writing a measurement in the handover, it belongs here.

**Do not read this file as background.** It is for when you need the evidence behind a decision. Reading it up front costs every fresh session its token budget for no benefit — which is the measurement that produced the split (BEST_PRACTICE §6.1: narrative records reached 50% of one source handover, growing ~4600 tokens per package, projecting ~190 000 tokens paid in full by every session).

**Entry template** — copy for each stage at its green gate:

```markdown
## R-00n — Stage <X>, <date>, tier <A|B>

**Confirming run.** Runner invocation, machine tag, wall time, predicted
vs executed point count reconciled three ways, warning inventory.

**Pre-validation findings.** Each with its measurement, and whether it
changed the specification, the code, or nothing.

**Findings from the run.** Each with the log excerpt that showed it.

**Numbers measured this round.** The table later stages cite.

**Superseded scripts.** Frozen verbatim, as the record of their own round.
A superseded verification script is left as the record of its own round;
rewriting a record is not the same as keeping it.

**PV-132 — the mass-closure floor is environment-dependent, and the
checked-in reference file was nearly overwritten without a machine tag.**
Re-running the mirror here rewrote
`mirror/geomap_mirror/out/reference_values.json`. Two things moved:

| | recorded baseline | this sandbox |
|---|---|---|
| GDAL | 3.10.3 | **3.12.4** |
| regrid mass-closure floor, pairwise | 2.150e-14 | **3.936e-14** |
| two sphere-area totals | — | last 1–2 ULP |

`TolMass` = 1e-13 survives either way, with 2.5× headroom here against
4.7× on the baseline. **The floor is not a constant of the algorithm; it
is a constant of the algorithm *and* the summation blocking of the numpy
build underneath it.** V7 is still discharged — the tolerance was set one
decade above a measured floor and both measurements sit under it — but
the margin is smaller than the baseline number suggests, and a future
environment that widens it further would be a finding rather than a
surprise.

**The regenerated file was reverted, not committed.** It is the record of
a specific run on a specific machine; replacing its contents from an
unrecorded environment would substitute one measurement for another with
nothing saying so, which is debt V1's failure mode with extra steps. CI
uploads its own copy as an artefact rather than committing one, and that
is the right shape.

**Binding items a later stage could be wrong for not reading.** Short.
This is the section the next session actually reads.
```

**Shrinking rule (BEST_PRACTICE §6.1).** When a defect recorded here has been encoded as a check whose self-test reproduces it, the narrative paragraph shrinks to one sentence and a pointer at the check. The check's docstring tells the story to a script that enforces it; a paragraph tells it to a reader who may not be looking. Duplication is what goes stale. Existing paragraphs are grandfathered and shrink when next edited.

---

## R-001 — v1 review, 23-Jul-2026, tier B (no execution)

*Moved here from handover revision 1.1 Part I, per Change Log C-012. The eighteen findings are now one table row each in `HANDOVER.md` Part 5, pointing at the check that replaces them. This entry keeps only what a row cannot carry.*

**Verification mode: reading only.** The v1 tree was unpacked, all 37 files (~12 000 lines) were read, and the findings were derived by static reading and grep. **No line of v1 was executed.** Handover debt V4 exists because of this, and Stage 0's `records/v1_defect_probes.m` is what discharges it. Until those probes run, every F-number in Part 5 is a reading, not a measurement.

**Method.** Full read of `geoProject.m`, `geoImagesc.m` (3413 lines), the four coastline readers, the five plumbing functions, the frame/scalebar/northarrow/colorbar elements, `geoResampleGrid.m`, `geoSplitTracks.m`, `geoPercentileRange.m`, `geoNiceGraticuleStep.m`, `test_geoImagesc.m`, `Contents.m`, `README.md`. Grep sweeps for: removed/deprecated MATLAB functions; toolbox-only functions; `eval` family; array growth; `appdata`; shadowed builtins; version guards.

**The one finding with a measurement attached.** `range()` (F1) was located at 15 call sites across 5 files by grep, and `range` is a Statistics and Machine Learning Toolbox function. This makes v1's shipped claim "no toolboxes required (Mapping Toolbox, Image Processing Toolbox, etc. are **not** needed)" false on a stats-free installation. This is the finding most likely to survive its probe, and the one that most directly justified a v2 rather than a v1.3.

**The three findings weakest without execution**, flagged for the probes to settle first:

- **F4** (regrid seam) — inferred from reading `griddedInterpolant`'s construction without the wrapped padding column. The extrapolation *mode* is set to `'nearest'`, so the failure is silent rather than NaN, which is what makes it worth a probe: a silent wrong value is F1's plausible wrong answer.
- **F9** (renderer dependence) — inferred from `light` + `shading interp` + `FaceAlpha` co-occurring on one surface. The bad interaction is documented in earlier sessions of this project rather than measured here.
- **F12** (magic thresholds) — the literals are certainly present (`cosc < -0.9`, `cosc < 0.1`, `cosc < -0.9994`, `sind(89.5)`); what is *inferred* is that they serve simultaneously as mathematical guard and cosmetic clip, which is a reading of intent.

**What the review did not do, and should have.** It named no oracle. Sixteen projections were assessed by reading their formulae against remembered Snyder forms — precisely the F2 failure mode (a value recalled rather than read). Handover debt V2 records this; oracle O4 (`pyproj`) is the repair, and it should have been named before the first formula was assessed rather than three weeks later.

**Binding items a later stage could be wrong for not reading:**

1. v1's shapefile reader traverses records **by declared content length**, not by parsing each shape type. This is why it survives Z/M payloads. Port it; do not "simplify" it.
2. v1 deliberately omits an `isfile` pre-check before `fopen`, with a comment saying why: `fopen` searches the MATLAB path and `isfile` does not, so a pre-check rejects files reachable only via the path. Keep both the behaviour and the comment.
3. v1's GSHHG reader carries an honest CONFIDENCE NOTE stating it has never been verified against a real GSHHG file. That note is four years old and still true. It ships unchanged until oracle O6 exists.
4. `set(ax,'Position',…)` is blocked under `tiledlayout`; `PlotBoxAspectRatio` is the equal-height mechanism that works. This was established by execution in an earlier session of this project and is the one v1 behaviour here that *does* carry a measurement.
5. v1's mask warnings (`MaskThresholdOutOfRange`, `MaskCoversEverythingOrNothing`) are genuinely useful and diagnose a real user error — pixel values that are not elevation. Port them; they become the reason Stage D needs `suppressWarning` under the §2.5 gate.

---

## R-002 — Stage 0, checkpoint 0.1 (mirror), 13-Aug-2026, tier B

**Scope.** Pre-validation only. No MATLAB was written; per BEST_PRACTICE
§3.1 the specification is run against the mathematics first, and this
checkpoint is that run. Delivered: `mirror/geomap_mirror/{kernels,oracle,
references}.py`, `LIMITS.md`, `README.md`, `out/reference_values.json`.

**Confirming run.** `python -m geomap_mirror.references`, pyproj 3.7.2 /
PROJ 9.5.1, numpy 2.4.4, scipy 1.17.1. 37 values recorded, 4 handover
claims refuted. Round trips: 10 000 quasi-random in-domain points per
projection, seed 42.

**Findings.** Eleven, of which four refute a handover number and four are
defects in the instrument itself — recorded because an instrument's own
defects are the ones that make its numbers untrustworthy (§F3).

| id | Finding | Evidence | Disposition |
|---|---|---|---|
| PV-001 | Handover §2.2 said the mirror should be "thin wrappers over pyproj". That collapses two jobs: mirroring the MATLAB algorithm, and being an independent oracle. Wrapped, a MATLAB disagreement cannot distinguish an implementation defect from an algorithm difference, and the round-trip suite checks PROJ against itself. | Design | Rejected. Two modules. **D-010** |
| PV-002 | **Polar stereographic ρ(70°)/R at SP=71 is not 0.6116372.** Mirror and PROJ both give **0.3430474163** = (1+sin 71°)·tan(10°), agreeing to 1e-10. A search over spherical and ellipsoidal evaluations at every integer latitude found no natural quantity equal to the quoted figure; the nearest, 0.6114614, is the spherical ρ at lat 56° with ts=90°, a coincidence. | `check_polar_stereographic` | Handover corrected. **C-017** |
| PV-003 | **PROJ defaults `+lat_1` to 0 for `+proj=wintri` when it is absent**, silently making it a different projection. Symptom: a clean `0.18169·λ` offset in x at every point, with y matching to 0.00e+00 — which looks exactly like a kernel bug. | Forward comparison at 6 points | Oracle fixed; **D-011**, limit L6 |
| PV-004 | **The handover's prescribed Robinson inversion cannot meet the handover's prescribed tolerance.** PCHIP on the swapped table gives 0.30° round-trip error against a budgeted 5e-4°, because near the pole `dY/dlat ≈ 0.0048/deg`. Root-finding on the *forward* PCHIP gives **1.4e-13**. | `check_round_trips` | Method and tolerance changed. **C-020** |
| PV-005 | **The Robinson node claim is wrong twice over.** 0.9427 is the X-table entry at lat **35**, and 0.5722 is the X-table entry at lat **85**; neither is a Y value and neither is at lat 50. Correct at lat 50: X = 0.8679, Y = 0.6176, y = 0.8351805 R. | `check_robinson` | Handover corrected. **C-018** |
| PV-006 | Equal-area integral fixture double-counted the seam column: `wrap_longitude` maps +180 to −180, so the final quad spanned the whole map. Measured 99.4% error before the fix, 2.5e-5 … 9.8e-5 after. **A fixture defect, found only because the number was absurd rather than merely wrong.** | `check_equal_area` | Fixture fixed |
| PV-007 | The global quad-integral test is invalid for Lambert azimuthal and Albers: the antipodal rim and conic apex are singular, so it measures discretisation. `AreaScale` passes for all five at ≤ 2.4e-8 and is the right instrument. | ditto | Test scope narrowed. **C-021** |
| PV-008 | `geo.scaleFactors` returns NaN when evaluated exactly on a domain boundary, because the central difference steps outside. Seen at Mercator lat = ±85. | `check_scale_variation` | Limit L7; binds `geo.scalebar` |
| PV-009 | **The scalebar validity gate must read linear scale (h, k), not area scale.** An equal-area projection has area scale 1 everywhere by construction, so an area-based gate passes global Mollweide — the exact case the gate exists to catch. | ditto | **C-022** |
| PV-010 | The Winkel Tripel inverse must verify convergence by re-evaluating the forward, not trust the loop. Without that check the mirror returned errors up to **174°** near the antimeridian while looking like a successful inverse. ~0.8% of a uniform in-domain sample. | `check_round_trips` | Fixed; handover prescription strengthened |
| PV-011 | **The LCC cone constant 0.6304962 is the ellipsoidal Clarke-1866 value**, matching to 2.6e-7. The spherical value geoMap needs is **0.6304776973**. The *point* values from the same example (0.2966785, 0.2462112) are spherical and confirmed exactly — so the handover took two numbers from one worked example and one of them from the wrong model. | `check_cone_constant` | Handover annotated. **C-019** |

**Numbers measured this round** (full set in `out/reference_values.json`):

- Round trips, max degree error: 13 of 16 at ≤ 4e-12; Robinson 1.4e-13,
  Winkel Tripel 4.6e-13, **Lambert azimuthal 4.6e-9** — above the
  handover's blanket 1e-9, inherent to `asin` conditioning at the
  antipodal rim.
- Mirror vs PROJ, max absolute difference in projected units: 15 of 16 at
  ≤ 6e-13; **Robinson 8.9e-4**, because PROJ uses a different interpolant
  for the Robinson table (limit L5).
- Analytic invariants: Mercator k = sec φ to 5.1e-9; equal-area
  `AreaScale` = 1 to ≤ 2.4e-8; conformal h = k to ≤ 9.4e-8; LCC k = 1 on
  both standard parallels to 2.5e-9. **All within the handover's 1e-6
  tolerances with roughly a decade of headroom.**
- Great circle Paris→New York: spherical 5837.2 km (handover's 5837 ± 15
  confirmed), WGS84 geodesic 5852.9 km, difference **−0.268%** — inside
  D-001's ≤0.3% claim, now measured rather than asserted.
- Scale variation (max h,k / min h,k) across extents, 14 projections ×
  4 extents: the table that sets the D-006 threshold.

**Binding items a later stage could be wrong for not reading:**

1. **The mirror is two modules, not one.** Import kernels from
   `kernels.py`; use `oracle.py` only as an authority. Do not merge them.
2. **Write every PROJ parameter explicitly.** A PROJ default is not a
   documented contract (PV-003).
3. **Never build a PROJ transformer from EPSG:4326** for this project: it
   inserts an ellipsoid→sphere datum shift and the comparison then measures
   that shift, not the projection.
4. **Robinson inverts by root-finding on the forward interpolant.** Any
   swapped-table shortcut reintroduces a 0.30° error.
5. **Any Newton inverse verifies its own convergence** by re-evaluating the
   forward and NaN-ing the residual failures. The Winkel Tripel case
   returned 174° errors that looked like successes.
6. **Lambert azimuthal needs a 1e-8 round-trip tolerance, not 1e-9.**
7. Read `mirror/LIMITS.md` before trusting any mirror number.

**Superseded scripts.** None yet; this is the first round.

---

## R-003 — Stage 0, checkpoint 0.2 (MATLAB harness), 13-Aug-2026, tier B

**Scope.** The instruments. Delivered: `tests/GeoMapTestCase.m`,
`geoMapTestRecord.m`, `geoMapMachineTag.m`, `geoMapRoot.m`,
`rungeoMapTests.m`, `WarningInventoryPlugin.m`,
`TestStage0_instruments.m`, `EXEMPTIONS.md`, `tests/README.md`,
`tools/{makeManifest,verifyManifest,sha256OfText}.m`, `tools/mcheck.py`.

**Verification mode: STATIC ONLY. This checkpoint is PROVISIONAL.** No
MATLAB interpreter was available. Every file carries a PROVISIONAL stamp
in its footer, and none may be cited as working until the first green run.
This is a debt entry, not a status.

What *was* verified: `tools/mcheck.py` checked block balance, help-block
presence and the forbidden-function ban across all 10 MATLAB files — 0
problems. The checker was fault-injected two ways: against synthetic
fixtures (unclosed block, extra `end`, missing help, a planted `range()`
call, and a healthy control to catch false positives), and against **the
real files**, by deleting one `end` from each of the four largest and
confirming detection in every case. A checker proved only on synthetic
fixtures can be blind on real ones.

**Findings.**

| id | Finding | Disposition |
|---|---|---|
| PV-012 | **The source guidance conflicts with itself on repeat count.** "Use 15 repeats" (spread 5→31.2%, 9→14.0%, 15→10.2%, 21→4.4%) and "prefer a repeat count that is a multiple of the number of points" cannot both hold for a two-point budget: 15 is odd, so one point is timed first eight times and the other seven, leaving exactly the always-identically-signed bias rotation exists to remove. Resolved in favour of balanced rotation at **16**, the smallest multiple of 2 not below 15. | Implemented and documented at the argument default |
| PV-013 | **The warning inventory under-reports.** MATLAB offers no global warning hook, so the plugin resets and reads `lastwarn` around each test method and captures only the **last** identifier raised per method. A method raising two distinct identifiers reports one. | Recorded in the plugin's LIMITATIONS block. Adequate for the gate it serves — which asserts the inventory is *empty* apart from one probe, so any leak shows regardless of ordering — and **inadequate for counting**. No count from it may be quoted |
| PV-014 | Two instruments were not separately testable as first written: the ratio *statistic* was fused to the *measurement*, and `verifyManifest` was a local function inside the runner. Neither could be fault-injected. | Refactored: `GeoMapTestCase.ratioStatistic` is a static method provable on synthetic timings with no timer involved; `verifyManifest` extracted to `tools/` |
| PV-015 | Three uses of undocumented or fragile MATLAB API in the first draft: `feature('timing','cpucount')` for a scratch directory name, `meta.class.fromName` passed a string rather than char, and a `suppressWarning` test that asserted nothing observable. | Replaced with `tempname`, `char(cls)`, and a proper positive/negative pair (`suppressWarningTurnsTheIdentifierOff` / `restoreIsObservable`) |

**Design notes a later stage could be wrong for not reading:**

1. **`assertRatioBudget` is the only timing instrument.** Do not write a
   local median helper. Eleven near-copies in a reference project meant
   thirteen places for the next repair to be applied twelve times.
2. **`ratioStatistic` is deliberately not `median(tA)/median(tB)`.** The
   self-test `driftIsCaughtByPairedStatistic` constructs a sequence whose
   true ratio is exactly 2 while the machine slows 3× across the run, and
   asserts the paired statistic reads 2 while the unpaired shape is
   visibly wrong. If a refactor makes that test pass trivially, the
   instrument has been broken.
3. **`TolMass` is a method that errors**, not a constant that guesses.
   Debt V7 is open; the mirror has not yet measured the achievable
   double-precision mass-closure floor at production grid size.
4. **CRS fixtures are lazy.** Stage 0 suites must not request one; the
   harness must be usable before `geo.crs` exists.
5. **The category-coverage report requires each test class to declare a
   `CoveredFunctions` constant.** A class without one is skipped with a
   note rather than silently passing.
6. `%#ok<AGROW>` appears in `geoMapTestRecord` and `makeManifest`. This is
   deliberate and confined to tooling: both are cell accumulators, which
   are O(1) amortised. The audit's AGROW ban applies to numeric
   concatenation inside `+geo`, and Stage 0.3 must scope it that way.

**Open for checkpoint 0.3.** The static audit `tools/geoMapAudit.m` with
its per-check fixtures, `records/v1_defect_probes.m`, the v1 option
inventory, and `buildfile.m`.

**What Matthias must run first.**

    >> cd <toolbox root>
    >> addpath(pwd, fullfile(pwd,'tests'), fullfile(pwd,'tools'))
    >> makeManifest
    >> ok = rungeoMapTests("all")

Expected on a first run: this is untested code, so expect failures rather
than a green gate. **Predicted point count for this round: 19** (13
correctness + 3 speed + 3 manifest robustness). Reconcile that against the
three sums the runner prints; a miss is the cheapest available signal that
something did not load.

---

## R-004 — Stage 0, checkpoint 0.2 EXECUTED, 14/15-Aug-2026, tier A

**The round that made checkpoint 0.2 real.** R-003 shipped eleven files
that had never run. This entry records what happened when they did.

**Confirming run.** `rungeoMapTests("all")` on `win64 | R2026a Update 4 |
16 threads`, Windows 11. **20 points: 18 passed, 0 failed, 2 filtered.**
Green gate on all five conditions — zero failures, manifest verified (11
files), warning inventory empty, speed budgets met, category coverage
clean with no gaps outside `EXEMPTIONS.md`. Total 1.80 s.

The two filtered tests await the Python mirror's `reference_values.json`,
which has not been transferred. They filter **loudly**, naming the reason.

**Measured ratios** (the first real numbers this project owns):

| budget | ratio | band | verdict |
|---|---|---|---|
| sum of 4N squares / N squares, N=4e6 | **4.273** ≤ 6 | 3.70 .. 4.36 | recovers a constructed 4.0 to 6.8% |
| identical tiny workloads | 0.9831 ≤ 3 | 0.930 .. 5.68 | inner batch engaged as designed |
| speedup direction | 3.979 ≥ 2 | 3.67 .. 4.32 | `">="` direction works |

**Findings — six, every one from running code that static analysis had
already passed clean.**

| id | Finding | Why no static check could see it |
|---|---|---|
| PV-016 | **The speed fixture was measuring call overhead.** A constructed 4× workload read **1.434** at N=2e5. Solving `f + v` and `f + 4v` gives fixed cost 0.52 ms — **85% of the small point**. The two arrays were also 1.6 MB and 6.4 MB, straddling L3, so they were not even in one memory regime. Ladder: 2e5→1.434, 1e6→3.491, **4e6→4.111**, 1.6e7→3.942. | Requires timing on real hardware |
| PV-017 | **`sha256OfText` threw `NullPointerException` on empty input.** `uint8('')` is 1×0 and reaches Java as `null`. | Requires executing the Java path |
| PV-018 | **`TolMass` reported `MirrorMissing` where it meant "not measured"**, leaking an implementation detail and making its contract untestable whenever the mirror was absent. | Requires the absent-mirror state |
| PV-019 | **Predicted 19 test points; actual 20.** A miscount of the contract tests. | The prediction *is* the instrument |
| PV-020 | **Tests reset the record store**, erasing what earlier tests recorded. Report read "0 ratio records" while three speed tests passed. | Requires a multi-test run |
| PV-021 | **`recordStoreRoundTrips` is the test that proves `reset` works, so it must reset — and destroyed the run's measurements doing so.** Now saves and restores via `onCleanup`. | Requires a multi-test run |

Plus three stale `%#ok<AGROW>` pragmas caught by **MATLAB's Code
Analyzer**, which `tools/mcheck.py` cannot see.

**The lesson worth carrying forward.** PV-020 and PV-021 both **passed the
green gate**. Zero failures, manifest verified, inventory empty, budgets
met, coverage clean — and the report was silently discarding the numbers
it existed to preserve. *Read the log, not the pass count* stopped being
advice and became a measurement.

**Transfer findings.**

- **Bulk archive transfer is unsafe on this channel.** A 60 kB base64
  chunk arrived as **55,317 bytes with a PNG terminator appended** —
  content never in the payload. Caught by checking the byte count before
  proceeding; untarred it would have produced a corrupt tree. Decision
  D-012: one file at a time, verified by byte count **and byte-sum**.
- The channel **drops one trailing newline**. Immaterial to MATLAB
  parsing, but the verification must expect it.

**Git state.** Branch `claude/v2000-stage0-harness` pushed to origin at
`0d4d254`. `main` untouched at `6400a9b`. PR not opened: `gh` is absent
and a credential-manager token is not Claude's to extract (D-013).

**Binding items a later stage could be wrong for not reading:**

1. **`PROVISIONAL` stamps in all eleven shipped files are now false.**
   Remove them in the next commit; the provenance audit lists them on
   every run precisely so the debt stays visible.
2. **Never call `geoMapTestRecord('reset')` in a test.** The runner resets
   once. Assert on the delta.
3. **`clear classes` clears variables too.** It bit three probes this
   session. Re-establish paths and locals after it.
4. **Measure the fixture before writing a growth budget.** Solve for the
   fixed term and check the memory regime, every time.
5. The commit on the branch does **not** include the mirror, the CI
   workflow, or the documents. CI will not fire until
   `.github/workflows/ci.yml` is pushed.

---

## R-005 — Stage 0, checkpoint 0.3, 15-Aug-2026, tier A

**Scope.** The instruments Stage 0 still owed: the static audit with a
fault-injection fixture per check, the mirror modules that fill oracle
rows O7 and O8, and the two v1 measurement scripts that discharge V4 and
V9. Delivered: `tools/{geoMapAudit,geoMapAuditFixtures}.m`,
`tests/TestStage03_audit.m`, `records/{v1_defect_probes,
v1_option_inventory}.m` and their two reports,
`mirror/geomap_mirror/{gdal_oracle,regrid,hillshade}.py`, `Contents.m`,
`.gitattributes`.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`.
**Predicted 36 points before the run; suite size 36, per-class sum 36,
36 passed + 0 failed + 0 incomplete.** Green gate on all six conditions —
zero failures, manifest verified (42 files), warning inventory empty,
speed budgets met, category coverage clean, **static audit 0 findings**.
Total 5.30 s. Python gates: `mcheck` 17 files 0 problems, `provenance_audit`
0 problems, mirror **65 frozen criteria, 0 breaches**.

The two tests filtered in R-004 for want of the mirror JSON now run.

**Numbers measured this round.**

| quantity | measured | consequence |
|---|---|---|
| Conservative-regrid mass closure, 2161×4321 → 181×361, worst of three summation orders | **2.150e-14** | **V7 discharged.** `TolMass` = **1e-13**, one decade above the floor — *tighter* than the handover's 1e-12 guess, not looser |
| … by order: pairwise / naive / `fsum` | 2.15e-14 / 1.65e-14 / 6.48e-15 | the tolerance is set from the worst realistic order, never the best |
| Conservative remap vs the analytic affine-field mean | 7.105e-15 | the weights are certified against closed-form integration, not against a second copy of themselves |
| The same remap with latitude weighted in **degrees** | 4.098e-3 | the analytic check is *shown to discriminate*, by twelve orders of magnitude |
| Horn hillshade vs `gdaldem hillshade` (uint8), interior | **0 DN over 18 094 px** | exact reproduction of GDAL's byte output |
| … vs `gdaldem slope` / `aspect` (Float32) | 4.196e-5° / 8.188e-4° | the gradient itself, certified where the instrument has resolution |
| Flat-terrain shade vs `Ambient + (1−Ambient)·sin(elev)` | 1.11e-16 | analytically exact |
| Metric ratio, same E–W ramp at lat 60 vs lat 0 | 1.9999878 (6.1e-6 rel.) | the test that catches a missing `cos(lat)`; no oracle supplies it |
| `gdalwarp -r average` vs conservative, ±10° band | RMS 5.5e-4 on a field of RMS 0.98 | corroboration only |
| … globally | **RMS 0.207 on a field of RMS 1.00** | **21% of the signal.** O7 as the register names it is not an authority |
| v1 defect probes | **17 reproduced, 0 refuted, 1 blocked** | **V4 discharged.** F17 blocked on O6 |
| v1 option inventory | **177 options: 159 carried, 15 renamed, 3 dropped, 0 unmapped** | **V9 discharged** |

**Findings — thirteen. Ten came from running code that had already passed
every static check in the project.**

| id | Finding | Why nothing else could see it |
|---|---|---|
| PV-022 | **The v1 tree was not installed anywhere on the machine**, breaching OB-7 and leaving O12 unreachable. Supplied mid-session as `maptoolbox.zip`; now at `Documents/MATLAB/maptoolbox_v1`. | Requires looking, which no gate did |
| PV-023 | **O7 and O8 are fillable after all.** The sandbox has no root, so `apt-get install gdal-bin cdo` fails and PyPI's `gdal` sdist cannot build — but the `rasterio` wheel bundles **libgdal 3.10.3**, and `GDALDEMProcessing` and `GDALWarp` are the exact C entry points `gdaldem` and `gdalwarp` call. Both register rows now filled for real. | Requires trying the third option after two failed |
| PV-024 | **MATLAB's `regexp` does not implement `\b` as a word boundary** — it is the backspace escape. `'^\s*function\b'` matches *nothing*, silently. Every help block was reported absent, including on the healthy control. Use `(?![\w])`. | The pattern is valid; only its meaning is wrong |
| PV-025 | **`for id = setdiff(a,b)` runs once when the result is an empty COLUMN vector**, because a for-loop iterates over columns and a 0×1 array has one. Two findings were raised against a file with no identifiers at all. | Requires the empty case, on the healthy control |
| PV-026 | **The one-line form `if cond, continue, end` broke the block-depth counter.** The first parser read only each line's leading keyword, so the trailing `end` was never counted, depth drifted upward, and `GeoMapTestCase.seedRandom` — four lines long — was reported at **404**, over the 400-line rule. A length rule fed by a counter that never returns is not strict, it is random. | Requires executing the parser on real source |
| PV-027 | **The comment stripper handled single-quoted strings only.** `geoMapAuditFixtures.m` writes MATLAB source as *double-quoted string data*, so its literals contain `"function"`, `"if"` and `"end"`; the depth counter read them as code and reported a 25-line function at 407. | Requires a file that contains code about code |
| PV-028 | **GDAL's `aspect` is the direction of steepest DESCENT.** The expectation first written here was `atan2(3,4)` = 36.87°; the self-test returned an error of exactly **180.0000059°** — a residual that names its own cause. An oracle convention recalled rather than checked is F1's plausible wrong answer. | The self-test on an analytically known plane |
| PV-029 | **`tools/gates.sh` cannot run from a Windows working copy.** Git for Windows defaults `core.autocrlf` to true, so the LF-committed script is checked out with CRLF and bash fails on `set: pipefail: invalid option name` — naming neither the file nor the cause. **The local gate WORKFLOW.md tells every contributor to run before pushing had never been runnable locally.** It ran in CI, so the failure was invisible from the side that matters least. Fixed by `.gitattributes`. | Requires running it on Windows, which CI never does |
| PV-030 | **Two of eighteen v1 probes initially REFUTED their own claim, and both probes were wrong.** F4 queried lon −0.5, the obvious seam, which v1's rewrap puts comfortably *inside* the interpolation hull; the hull's real upper edge is 179, and a query at 179.5 returns the value *at* 179 — nearest extrapolation, silently. F16 tested span 120, where nearest-snap and the ceiling policy happen to agree exactly; over a ladder of 13 spans they differ at 4, worst 10 lines against a target of 6. **The probe point is part of the probe** — the same lesson as C-026, in a new place. Diagnosis order (configuration → criterion → code) is what caught both. | Requires distrusting a refutation as much as a confirmation |
| PV-031 | **`[f.check]` on an empty struct array is a 0×0 double, not a string array**, so `strjoin` errors. Both of this suite's diagnostic messages therefore errored **on a clean tree**, while the assertions they carried were true. A diagnostic that can only fail when everything is fine is worse than no diagnostic. | Requires the passing case |
| PV-032 | **`gdalwarp -r average` is not a conservative remap.** It is an unweighted mean of source pixels whose centres fall in the target pixel — no spherical area weighting, no partial cells. Measured 21% of signal RMS globally. O7's row is **annotated, not ticked**, and the weights are certified analytically instead. Limit L11. | Requires measuring the oracle rather than adopting it |
| PV-033 | `references.py::scale_factors` carries a dead assignment (`area = cross / coslat * coslat` immediately overwritten by `area = cross`). Harmless — the surviving line is correct — but recorded rather than silently tidied, since §6.6 forbids mixing an unrelated repair into this round. | Reading, not running |
| PV-034 | **Operator error: `git rm --cached -r . && git reset --hard`, run to renormalise line endings, destroyed every uncommitted edit to tracked files.** Eleven files' changes were lost and had to be redone from the session record; the ~3 600 lines of *new* files survived only because `reset --hard` does not touch untracked ones. **Rule earned: commit before any command that rewrites the index.** The safety commit that should have come first came second. | Nothing in the project could have caught this; it is recorded because a process defect that goes unrecorded recurs |

**Confirming run, CI.** Four rounds were needed and all four failures are
recorded below rather than squashed away. Final state, both twin triggers
green on `94b53bd`:

| job | result |
|---|---|
| static gates | `mcheck` 17 files 0 problems; `provenance_audit` 0 problems |
| mirror + frozen acceptance | 65 criteria, 0 breaches, on **GDAL 3.8.4 via the CLI** |
| MATLAB suite | `glnxa64 \| R2026a \| 1 threads`: 34 passed, 0 failed, **2 filtered loudly** (the v1 tests, where the tree is deliberately absent). Green gate on all six conditions |

**The cross-route certification worked, and is the strongest single result
here.** The sandbox reaches GDAL **3.10.3 through `ctypes`** on a wheel's
bundled libgdal; CI reaches GDAL **3.8.4 through the command line**.
Different version, different call path, and both reproduce the analytic
plane's slope to **3.57997724620418e-06** and aspect to
**5.918609105037831e-06** — the same digits. An oracle agreeing with
itself across two implementations of itself is evidence; one route alone
would have been an assumption (limit L12).

**Findings from CI — three more, none visible from the desk.**

| id | Finding | Why the local run could not see it |
|---|---|---|
| PV-035 | **The growth fixture compared two different arrays**, 4N elements against N, which is two memory regimes as soon as one leaves cache — the first thing §3.4.3 says to check. On a 1-core runner the constructed 4.0 read **5.536** (band 4.70..6.03) and, on a re-run of the *identical commit*, **4.885**, against 3.84 (band 3.67..4.15) on the 16-thread box. **The twin CI triggers disagreed on the same commit**, which is precisely the comparison they exist to make. Repaired by changing the fixture's shape to one array, four passes against one — true ratio exactly 4 by construction, one memory regime by construction. Measured after: 3.929 / 3.955 / 3.955 locally, **4.07 (band 3.49..4.36)** on the runner. **The tolerance never moved.** | A 16-thread machine keeps both arrays fast enough that the regime split does not show |
| PV-036 | **Calibrating around the fixed term does not work: `f` is a difference of two nearly equal times, so its relative size is badly conditioned.** It read **+0.98%** locally and **−70.3%** on the runner. Worse, the first calibration *selected* the −70.3% rung, because it minimised the **signed** fraction and negative is smaller than small — while a large negative `f` is not a small fixed cost but the regime violation itself. Modelling the confound failed; removing it worked. | Requires a machine where the regime actually splits |
| PV-037 | **`tools/mcheck.py` reported "unmatched `end`" 228 lines away from the cause, in a function that is correct.** Its comment stripper chose transpose-or-string by the last **non-space** character, so `err.identifier '].  Run the Python mirror first.']);` read as a transpose after `identifier`; the `]` inside the string literal was counted as a real bracket; the file's bracket depth ran at −1 from that line onward; and with depth negative the guard that ignores `end` inside brackets stopped firing, so every `x(end+1)` after it was counted as a block terminator. Repaired by testing the **immediately preceding** character — a transpose never has a space before it, which is how MATLAB itself disambiguates. Two fixtures added, and **the pre-fix parser was shown to fire on the new one**: a fixture that passes before and after a change proves nothing. | Latent since Stage 0.2; exposed only when a later function used `x(end+1)` past line 251 |

**Instrument integrity.** `geoMapAudit` refuses to report a clean tree
unless its self-test has passed in the same invocation: **13 fixtures, one
planted defect per check plus a healthy control on which nothing may
fire.** Four of the findings above (PV-024, PV-025, PV-026, PV-027) were
caught *by that control* rather than by the defect fixtures — the half of
the discipline that is usually skipped is the half that paid.

**Binding items a later stage could be wrong for not reading:**

1. **`\b` is not a word boundary in MATLAB `regexp`.** Use `(?![\w])` or
   `(?<![\w.])`. It fails silently and looks like a data problem.
2. **Never `for x = setdiff(...)`.** Index with `1:numel(...)`.
3. **`TolMass` reads `.tolerance` from the mirror JSON, not `.measured`.**
   They are deliberately different numbers: 1e-13 asserted, 2.15e-14
   measured.
4. **O7 is annotated, not filled.** `gdalwarp -r average` corroborates in
   a near-constant-area band and is wrong globally. Stage B's conservative
   regrid is certified against the **analytic** affine-field oracle, and
   that check must keep its degree-weighted counterfactual, which is what
   proves it discriminates.
5. **O8 certifies the Horn kernel on a constant-spacing tile only.** The
   spherical `cos(lat)` metric has no oracle and is checked analytically
   by the lat-0 vs lat-60 slope ratio. Do not delete that test as
   redundant; nothing else covers the metric.
6. **The v1 tree lives at `Documents/MATLAB/maptoolbox_v1/maptoolbox`**
   and must stay there until Stage F (OB-7). It is deliberately outside
   the repository.
7. **Stage E reads `records/v1_option_inventory.md`, not its
   recollection.** 177 options, 0 unmapped.
8. **Handover Part 5's F16 wording is wrong and should be corrected**:
   the illustration "3 or 11 lines for a 6 target" does not reproduce; the
   measured worst is **10 lines at span 45°**. The defect is real, the
   illustration is not.
9. `Contents.m` now exists and is the **version authority**
   (`2.0.0-alpha.0`). `README`, `CHANGELOG`, `CITATION.cff`, `geoMap.prj`
   and `info.xml` are checked against it and never independently
   maintained.
10. **A constructed speed fixture must compare two sides doing the same
    work on the SAME array.** Different array sizes are different memory
    regimes, and the difference shows on a small machine and hides on a
    large one. Stage A's four speed budgets should be read against this
    before they are written.
11. **The baseline machine is `win64 | R2026a | 16 threads`; CI is
    `glnxa64 | R2026a | 1 threads`.** They are different instruments. A
    budget that must hold on both has to be constructed so that it is
    machine-independent, not tuned until both happen to pass.
12. **Do not run a command that rewrites the git index without committing
    first.** See PV-034.

---

## R-006 — Stage A, 15-Aug-2026, tier A

**Scope.** L0 data model and longitude topology, in three checkpoints, each
with its own confirming run. Delivered `+geo/{crs,wrapLongitude,
splitAntimeridian,grid,track,points,region,greatCircle,splitTracks}.m` and
`+geo/+internal/{projectionNames,mustBeCrs,mustBeIdentity,mustBeSeries,
countGaps}.m`, with `TestA1_crs`, `TestA2_structs`, `TestA3_region`.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`.
**Predicted 113 before the run; suite size 113, per-class sum 113, 113
passed, 0 failed, 0 incomplete.** Green gate on all six conditions.
Mirror 74 frozen criteria, 0 breaches; `mcheck` and `provenance_audit`
clean. Checkpoint counts along the way: A.1 → 63, A.2 → 88, A.3 → 113,
each predicted correctly before its run.

**Numbers measured this round.**

| quantity | measured | bound |
|---|---|---|
| LCC 33/45 cone constant vs mirror | **0** (exact) | 1e-12 |
| Albers 29.5/45.5 cone constant vs mirror | **0** (exact) | 1e-12 |
| Paris–NY spherical distance vs mirror | **0** (exact) | 1e-6 km |
| Paris–NY initial bearing vs mirror | **0** (exact) | 1e-9° |
| Spherical vs WGS84 geodesic, Paris–NY | **0.268%** | 0.3% (D-001) |
| `greatCircle` destination round-trip | 1.14e-13° | 1e-9° |
| Antimeridian crossing latitude error | **0** | 1e-12° |
| `wrapLongitude` / `mod(x,360)`, N=1e7 | 1.03 | 5 |
| `splitAntimeridian` / scan, N=1e6, 15 crossings | 11.3 | 15 |
| `splitTracks` / scan, N=1e6, 100 passes | 12.8 | 20 |
| `geo.grid` / one pass over Z, 2161×4321 | 0.071 | 0.1 |

**D-001 now rests on a measurement.** Its "at most about 0.3%" is asserted
as **0.268%** against oracle O4's WGS84 geodesic, in a test, on every run.

**Pre-validation findings — six, before any code.**

| id | Finding |
|---|---|
| PV-038 | **The declared projection domains are v1's magic literals with the decimals shaved off.** v1's `cosc` thresholds mean 154.158°, 84.261°, 178.015° and 90.000°; the handover declared 154, 84, 178, 90, each rounded INWARD. And only **orthographic** is a real limit: gnomonic diverges at 90 not 84, stereographic at 180 not 154, and azimuthal equidistant has no forward singularity at all. F12's complaint was that v1's literals served as mathematical guard AND cosmetic clip with nothing saying which; declaring the same numbers in a tidier struct reproduces that with better manners. **`Domain` now carries `MaxAngularDistanceDeg`, `SingularityDeg` and `ClipIsCosmetic`** (D-017). The clip values stay v1's so no existing figure silently changes. |
| PV-039 | **Conic degeneracy is EXACT, not approximate.** `p1 = -p2` gives identically zero for both conics at every pair measured; LCC returns negative zero, so the guard reads `abs(n)`. |
| PV-040 | **The wrap formulation is load-bearing.** `mod(lon-lon0+180,360)-180+lon0` is bitwise exact at every point tested; the tidier form folding the offset into one term returns **0.09999999999999432** for `lon = lon0 = 0.1`. Pinned as a frozen criterion so a later tidy-up cannot reintroduce it. |
| PV-041 | **The crossing parameter must use the WRAPPED longitude delta.** The naive delta puts the 179→−179 crossing at latitude **9.97** instead of 15.0 — barely off the start, and entirely plausible on a plot. |
| PV-042 | **The handover's `geo.greatCircle(lon1,lat1,lon2,lat2)` breaks the toolbox's own arity rule.** Four positional arguments against a cap of three, written because v1's `geoNorthArrow` took fifteen (F7). Resolved by pairing coordinates as Nx2 (D-018) rather than exempting the first function to find the rule inconvenient. |
| PV-043 | **A DISABLED WARNING STILL SETS `lastwarn`.** Measured. The runner's warning inventory reads `lastwarn` around each method, so a test that provokes a documented warning and suppresses it *exactly as handover §2.5 prescribes* still fails the warning gate with the identifier reported as new. §2.5 names `geo:splitTracks:TracksDropped` as one such identifier, so the situation was anticipated and the prescribed mechanism did not cover it. `suppressWarning` now restores `lastwarn` as well as the enable flags. **Found the first time any geoMap code raised a warning at all.** |

**Findings from the run — ten, and eight of them were caught by this
project's own instruments on their first contact with real library code.**

| id | Finding |
|---|---|
| PV-044 | **MATLAB's `switch` takes a CELL of alternatives, not a string array.** `case ["a" "b"]` matches nothing and falls silently to `otherwise`, so every conic was classified azimuthal, its cone constant was never computed, and `geo.crs("lambertconformal", ...)` returned `ConeConstant = NaN` without complaint. |
| PV-045 | **Jump DETECTION uses the raw step; only the interpolation uses the wrapped one.** The first draft wrapped first, which makes every crossing a small step by construction, so nothing was ever split. PV-041 and this are the same distinction read in opposite directions. |
| PV-046 | **`geoMapAudit` rejected my own `%#ok<AGROW>` inside `+geo`** — F13, in the first function of the stage. Fixed by preallocating, not by silencing. It then fired on the COMMENT explaining the ban, so the check now requires code on the line and ships a fixture for that false positive. |
| PV-047 | **`provenance_audit` rejected a test file for citing the refuted cone constant without its correction beside it.** Correct, and fixed. |
| PV-048 | **`check_acceptance`'s dotted paths split keys in the middle of a number**, reporting seven present criteria as absent. Stage A criteria use LIST paths: §2.7 forbids parsing a composed value back apart, and this is that rule earning its place inside the instrument that enforces it. |
| PV-049 | **A composed error identifier is invisible to every static reader.** `mustBeSeries` built `[prefix ':NotAVector']`, so the identifier existed nowhere in the source as a literal and the audit reported it as documented-but-never-raised while it worked perfectly. Callers now pass the complete identifier. Generalises D-011: a value assembled out of sight is not a documented contract. |
| PV-050 | **`identifierAgreement` could only see literals handed to `error()`.** Two legitimate patterns break that — a shared validator raising on its caller's behalf, and an identifier arriving through a variable. Now package-wide over the two sets; the superseded per-file form is frozen in place. |
| PV-051 | **The rewritten identifier scan read the comment-stripped code, which blanks string literals too** — and an error identifier IS a string literal, so it found nothing. Caught by the healthy control within seconds. `codeKeepingStrings` is the complement of `stripComments`; both are needed. |
| PV-052 | **`error()` rejects a non-scalar formatted argument**, so `geo.region`'s invalid-box rejection raised `MATLAB:error:nonScalarInput` instead of its own identifier — the rejection path failing to reject. Found by the contract test on its first run, which is the entire reason error branches get tests rather than a reading. |
| PV-053 | **The handover's `geo.grid` speed budget is refuted.** §2.4.3 specifies "at 4× elements / at 1×", expected ~1.0, budget 1.5, claiming validation cost must not depend on `numel(Z)`. The claim is right and the experiment cannot test it: `numel(Z) = nLon·nLat`, so quadrupling Z means doubling BOTH axes, and validation is O(nLon + nLat). Measured **1.82** — a correct implementation reading what the specified comparison actually measures. Replaced by `geo.grid` against **one pass over Z**, which reads 0.071 against 0.1. Corroborated: `struct()` assembly costs 1.54e-06 s at both 18.7 MB and 74.7 MB, ratio 0.99. |

**Binding items a later stage could be wrong for not reading:**

1. **`crs.Domain` has three fields, not one.** `MaxAngularDistanceDeg` is
   what Stage B's `geo.project` must clip at; `SingularityDeg` is where
   the mathematics fails; `ClipIsCosmetic` says whether they differ.
   `MaxAngularDistanceFrom` is `"centre"` for the azimuthals and
   **`"centralMeridian"` for transverse Mercator**, whose limit is a
   distance from a LINE.
2. **`geo.greatCircle` takes Nx2 pairs**, and the destination form takes
   `Bearing` and `Distance` by name. Stage D's scalebar calls it that way.
3. **`geo.splitTracks`' `SpatialJumpThreshold` is in KILOMETRES**, via
   `geo.greatCircle`, not v1's degree-space `hypot`. A degree of longitude
   at 70 N is a third of one at the equator, so v1's option needed a
   different value per latitude band. **This changes the meaning of a
   carried-over option name** and is D-019.
4. **`geo.region` refuses filenames with `geo:region:FileInputNotYetAvailable`.**
   Stage C **converts** that contract test into a success test; it does
   not delete it and write a new one.
5. **`suppressWarning` restores `lastwarn`.** Any future test that
   provokes a documented warning must use it, and must not simply call
   `warning('off',...)` — that silences the display and still fails the
   gate.
6. **Grid orientation is canonicalised** (Lon row, Lat column); tracks and
   point sets preserve theirs. That asymmetry is deliberate and is the
   only place in the toolbox where an input's shape is not returned.
7. **`IsGlobalLon`'s 1.5-step allowance separates one-cell-short from
   two-cells-short**, for every step size. That is why it is 1.5 and not
   1 or 2.

---

## R-007 — Stage B, 15-Aug-2026, tier A

**Scope.** L1 core math, in three checkpoints. `geo.{project, unproject,
scaleFactors, quantile, symmetricLimits, niceTicks, regrid, hillshade,
colormaps}` plus `geo.internal.{robinson, mollweideTheta,
pairCoordinates}`, with `TestB1_projection`, `TestB2_fields`,
`TestB3_colormaps`.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
182; suite size 182, per-class sum 182, 182 passed, 0 failed.** Green gate
on all six conditions. Checkpoints 138 → 164 → 182, each predicted
correctly before its run. **61 value records and 12 ratio records** left
behind by passing assertions.

**The numbers this stage exists to produce.**

| claim | measured | bound | oracle |
|---|---|---|---|
| Mercator y(35°) | 1.1e-16 | 1e-12 | O1 via mirror |
| LCC at (35N, 75W), Snyder p.296 | **0** | 1e-12 | O1 |
| Polar stereographic ρ(70°), SP 71 | **0** | 1e-12 | O4 (the value PV-002 refuted) |
| Robinson PCHIP vs its own table nodes | **0** | 1e-12 | O2 |
| Round trip, 13 of 16 projections | ≤ 4.5e-12° | 1e-9° | O3 |
| Round trip, orthographic | 1.63e-11° | 1e-9° | O3 |
| Round trip, Lambert azimuthal | 2.07e-09° | **1e-8°** | PV-010's exception, and better than the mirror's 4.6e-9 |
| Mercator k = sec φ | 5.0e-9 | 1e-6 | O3 |
| Equal-area AreaScale = 1, worst of five | 1.86e-8 | 1e-6 | O3 |
| Conformal h = k, worst of three | 3.91e-8 | 1e-6 | O3 |
| LCC k = 1 on both standard parallels | 2.52e-9 | 1e-6 | O3 |
| Conservative regrid mass closure | 2.60e-14 | 1e-13 | V7's measured floor |
| F4 seam, longitudes −0.5 **and 179.5** | **0** | 1e-12 | analytic |
| Flat-terrain shade | **0** | 1e-14 | analytic |
| Hillshade metric ratio, lat 60 / lat 0 | 6.09e-6 relative | 1e-5 | analytic (no oracle exists — L10) |
| truecolor Shade = 0.5 composition | **0** | **0** | exact by specification |

**Pinned v1 regressions, all three measured on the installed v1 first.**
F2: `project(359, 10, robinson)` gives −0.0147 where v1 gave **+5.29**.
F3: `project(0, 87, mercator)` is NaN where v1 returned the value for 85°.
F10: `quantile([1 2], 50)` is **1.5** where v1 gave 1.
F16: the ceiling policy at span 45°, where v1's nearest-snap gives ten
lines against a target of six.
F4: the seam, exact at **both** ends.
F5: an inverse exists at all, which is why the round-trip table above can
be written.

**Findings — twelve, and the important ones are about MATLAB itself.**

| id | Finding |
|---|---|
| PV-054 | **MATLAB's MIN and MAX with a scalar bound IGNORE NaN.** `max(NaN, 0)` returns 0. Every guard written the obvious way therefore converts a missing value into a plausible one, silently. **Five sites in one checkpoint**: the conic radicands, the azimuthal denominators, the Tissot sine and both Tissot semi-axes. Repaired with an explicit NaN-in-NaN-out contract at the end of `project` and `unproject`, and a named `clampKeepingNaN` in `scaleFactors`. Every instance was found by a test; none by reading. |
| PV-055 | **The Mollweide early exit the handover asks for breaks the vectorisation contract.** A break on `max(|step|)` over the array makes each element's ITERATION COUNT depend on its neighbours, so a batched result differs from a scalar one in the last ulp. Fifteen unconditional iterations instead — deterministic, and independent of how the caller batched their data. §7.4's instruction is reversed, deliberately. |
| PV-056 | **`geo.scaleFactors` on a domain boundary is HALF defined**, more precisely than mirror limit L7 recorded: `h` is NaN because its central difference steps outside the limit, `k` is finite because its difference does not. A caller testing only `k` sees nothing wrong. This is why `geo.scalebar` must sample strictly INSIDE its extent rather than test for NaN. |
| PV-057 | **`TolMass` was computed as 1e-12, not the 1e-13 documented everywhere.** The mirror used `10^ceil(log10(worst)+1)`, which for a floor of 2.15e-14 returns 1e-12 with 46× headroom — **equal to the handover's guess**, not tighter than it. `regrid.py`'s own comment, debt row V7, change-log C-031 and `geo.regrid`'s ACCURACY block all said 1e-13. **No check could have found this**: every check was comparing the measurement against the wrong tolerance and passing comfortably. It was caught by reading the bound printed beside the measurement in a GREEN run. This is debt V1's failure mode committed inside the instrument built to prevent it. Formula corrected to `10^(floor(log10(worst))+1)`. |
| PV-058 | **MATLAB's `switch` takes a CELL of alternatives, not a string array** (carried from Stage A, and it recurred here in the projection dispatch draft). |
| PV-059 | `griddedInterpolant` calls bilinear interpolation `'linear'`. The public option stays `"bilinear"`, which is what it is called on a 2-D grid and what v1's users will look for; the translation happens once, inside `geo.regrid`. |
| PV-060 | **Three of v1's six colormap presets are not ported.** `viridis`, `magma` and `cividis` exist only as third-party tabulated data, and reproducing those tables here would be copying somebody else's work into this repository — which the handover forbids in the same breath as it asks for an original ramp. `parula`, `jet`, `turbo` and `gray` are delegated to base MATLAB, so this toolbox neither copies nor maintains them. The error message names the three and says to pass an Nx3 array instead. **A change to v1's option surface**, recorded rather than slipped in. |
| PV-061 | The audit flagged four more documented-but-never-raised identifiers across the stage, each one an `arguments`-block validator whose real identifier is MATLAB's. Documented as MATLAB identifiers instead of coining `geo:*` twins — a deprecated alias for an error is still an alias. |
| PV-062 | `geo.region`'s invalid-box rejection raised `MATLAB:error:nonScalarInput` because `error()` refuses a non-scalar formatted argument: the rejection path failing to reject. Carried from Stage A; noted here because the same shape recurs wherever a message quotes a vector. |

**Binding items a later stage could be wrong for not reading:**

1. **Never write `min(max(x, lo), hi)` on data that may contain NaN.** Use
   `clampKeepingNaN` or restore the mask afterwards. Stage D's mask
   handling and Stage C's readers are both full of clamps.
2. **`geo.project` and `geo.unproject` guarantee NaN in BOTH coordinates**
   when either input is NaN. Consumers may test one.
3. **`geo.scaleFactors` returns a half-defined result on a boundary**, so
   `geo.scalebar` samples strictly inside its extent (D-006, L7, PV-056).
4. **`geo.colormaps` accepts an Nx3 array anywhere it accepts a name**,
   which is the migration path for the three dropped presets.
5. **Shade composition is exactly `rgb .* Shade`** with no gamma and no
   clamp. The Ambient floor that stops shadows going black lives in
   `geo.hillshade`, and Stage D must not add a second one.
6. **`geo.regrid`'s conservative path requires uniform axes** and says so
   with its own identifier; Stage C's readers must not hand it a
   non-uniform grid silently.

---

## R-008 — Stage C, 15-Aug-2026, tier A

**Scope.** L2 I/O and caching, plus the CVD colormap reinstatement.
`geo.{readCoastline, readGrid, cache}`, `geo.internal.cvdColormap`,
`data/cvd_colormaps.txt`, `tools/extract_cvd_colormaps.py`, the closed
`geo.region` file hook, and `TestC1_io`.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
205; suite size 205, per-class sum 205, 205 passed, 0 failed.** Green gate
on all six conditions. **68 value records and 13 ratio records.**

**DEBT V3 IS DISCHARGED, and it is the oldest debt in the project.** The
GSHHG reader was inherited from v1 with an honest CONFIDENCE NOTE saying
it had never seen a real GSHHG file. That note was four years old. Real
files arrived at `E:\DATAPOOL\Borders` and the reader was checked against
them:

| oracle | file | result |
|---|---|---|
| **O6** | `gshhs_c.b` L1 | 7 286 pts / 746 parts, lon within ±180, lat −55.67..83.53 |
| **O6** | `gshhs_i.b` L1 | 340 364 pts / 32 835 parts |
| **O6** | `gshhs_c.b` L5/6 | southernmost vertex at **exactly −90** — defect F17 |
| **O5** | `ne_10m_coastline.shp` | 410 957 pts / 4 133 parts |
| **O5** | `ne_10m_ocean.shp` | 446 789 pts / 6 822 parts |

Shapefile coordinates are exact doubles (residual **0**, asserted with
ISEQUAL rather than a tolerance, because anything looser would hide an
endianness error). GSHHG quantisation residual 2.98e-8 microdegrees
against the format's own 1e-6 floor. `Provenance` is now PER FORMAT and
reads `"verified"` for both paths — one claim per code path, because the
GSHHG and shapefile readers share no code and were verified by different
files.

**Cache: cold read / warm cache measures 665× against a budget of ≥10.**
Direction reversed, because this budget asserts a speedup. Defect F14 was
that v1 re-read and re-projected on every call and had no cache at all —
"persistent" appears zero times in its 36 files.

**The Stage A hook is CONVERTED, not deleted.** `geo.region` on a filename
raised its own "not yet available" identifier from Stage A with a contract
test already written against it; Stage C routed the path to
`geo.readCoastline` and turned that failing test into a passing one. The
identifier is now gone entirely.

**Findings — five.**

| id | Finding |
|---|---|
| PV-063 | **The three CVD colormaps should never have been dropped.** B.3 reasoned that reproducing third-party tables is copying. Half right: copying WITHOUT PERMISSION would be, but viridis and magma are CC0 via BIDS/colormap and cividis is CC0 via PLOS open access, so no restriction exists. The stronger point is the opposite of the original one: a GENERATED substitute would have been a lie, because these ramps encode a measured perceptual property and this project has no instrument that measures perception. Reinstated with attribution in LICENSE. |
| PV-064 | **viridis is NOT monotone in Rec.601 luma** — measured maximum decrease 1.70e-3, and the first version of the test failed correctly. Rec.601 is a broadcast approximation of luminance; these ramps are uniform in CIELAB L\*, a different quantity. Asserting the right one was the repair. Measured in L\*: all three strictly monotone (max decrease −0.28, −0.076, −0.20, i.e. no decrease anywhere). |
| PV-065 | The audit rejected `%#ok<AGROW>` in the GSHHG pole-closure branch — F13 again, for two vertices. A ban with an exception for small cases is not a ban; restructured to assign into new variables. |
| PV-066 | **Naming a retired identifier in a help block brings it back to life.** The audit reported `geo:region:FileInputNotYetAvailable` as documented-but-never-raised after the hook closed — because the prose EXPLAINING its retirement quoted it in full. The check cannot tell a documented identifier from a described one, and that is a real limit of a text-scanning gate. Repaired by describing the retired identifier without spelling it. |
| PV-067 | `geo.readGrid`'s GeoTIFF and worldfile paths are DEFERRED to their own round, with a named identifier and a contract test shipped now, on the §6.6 grounds that a binary TIFF tag parser does not belong rushed in beside three other readers. Same pattern the region hook just closed. |

**Binding items a later stage could be wrong for not reading:**

1. **`Provenance` is per format, not per function.** Stage D's coastline
   element should surface it, and a text-file coastline still reads
   `"unverified"` because no canonical real file of that kind exists.
2. **Nothing is cached until the value exists.** A reader that throws
   half way must leave no entry, and the test that proves it is
   `aFailedParseLeavesNoPoisonedEntry`.
3. **Cache keys are structs, hashed whole.** Never compose a key string
   and split it back apart.
4. **GeoTIFF/worldfile remains open**, with its identifier and test in
   place for the round that closes it.

---

## R-009 — Stage D, checkpoint D.0, 16-Aug-2026, tier A

**Scope.** Windowed and strided reading in `geo.readGrid`, the shipped
10-arc-minute topography sample and its builder, oracles **O9 and O10
filled**. A Stage C reader amended in Stage D's branch, because Stage D's
basemap is what needs it and the alternative was a graphics checkpoint
quietly containing a reader change.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
227; suite size 227, per-class sum 227, 227 passed, 0 failed.** Green gate
on all six conditions. **71 value records and 14 ratio records.**

**Why it was needed at all.** ETOPO 2022 arrived at `E:\DATAPOOL\Borders`
in both variants and both resolutions. `ncread` returns double, so the
60-arc-second global field is **1.74 GB** resident and the 30-arc-second
one is **6.95 GB**, before `orientZ`'s transpose doubles the peak. A
regional basemap needs a few thousand cells of that. `geo.readGrid` had no
way to ask for them.

**What the file itself settled — four facts, none of them assumed.**

| fact | measured |
|---|---|
| `z` is stored **(lon, lat)** | dimension names read from the file, not inferred from size |
| **Cell-centred** (`node_offset = 1`) | `lon(1) = −180 + half step` to **0**; span vs 360 − step to **0** |
| Latitude **ascends** in the `.nc` | but the embedded `GeoTransform` says north-up with a negative step — NCO flipped it, so **`.nc` and `.tif` of the same tile disagree on row order** |
| Vertical datum is **EGM2008**, not the ellipsoid | recorded in provenance rather than assumed |

The cell-centred result matters beyond ETOPO: this is the first real
global file to exercise `geo.grid`'s 1.5-step allowance, and `topo.mat`
exercises the other storage convention (0–360, span 359 of 360). Both
measure as global, which is what the allowance was written for.

**Oracles O9 and O10 filled.** O9 by both ETOPO variants; O10 by MATLAB's
own `topo.mat`, which carries no coordinate vectors at all — only
`topolatlim`, `topolonlim` and `topolegend`. The axes are derived from the
**limits and the array size**, two facts that cannot disagree with each
other, rather than from the legend's corner convention, which requires
knowing which corner. Checked against four named places (Himalaya 2850 m,
Mariana −6578 m, Sahara 1036 m, mid-Atlantic −4283 m) so that an axis
derived upside down fails rather than passes.

**`coast.mat` is absent from R2026a base MATLAB**, so that half of O10
cannot be filled and is not pretended otherwise.

**Findings — five.**

| id | Finding |
|---|---|
| PV-068 | **Selecting cells by centre-in-region is wrong twice over, and the second way is invisible.** A region narrower than one cell selects nothing; every other region comes back inset by up to half a cell. Worse, the comparison `centre >= lo − h` puts the same real number on both sides computed two different ways, so a region boundary landing exactly on a cell edge is decided by the last bit. Measured: asking for latitude 30–72 of a one-arc-minute grid returned an axis starting at **30.008**, one cell short, because `30 − 1/120` came out a half-ulp above the centre it should have equalled. **No epsilon was added.** The rule changed: bracket by centres, then step one cell outwards in INDEX space. Coverage is now guaranteed by construction at a cost of at most one surplus cell per edge. Regression test `aRegionBoundaryOnACellEdgeStillCovers`. |
| PV-069 | **A speed fixture too small to see the property it asserts is worse than no fixture.** The windowed-read budget of ≥5 failed at 1.67 — and investigation showed **no implementation could have passed it**: on a 2000×1000 uncompressed file the fixed cost (`ncinfo` plus two axis reads, 8.0 ms) exceeded the data cost (5.9 ms), capping the achievable ratio at **1.26**. A correct reader and one that read everything and trimmed afterwards scored the same. The budget was not loosened. The fixture was made representative — deflate-5 in 250×250 chunks, as ETOPO itself is stored — after which the reader measures **7.91** and a deliberate trim-after-full-read regression measures **1.07**. §4.6 says never loosen a tolerance to pass; it is equally true that a tolerance no fixture can discriminate is not a test. |
| PV-070 | **`verifyError` cannot be used to capture the exception it checks.** `err = tc.verifyError(fh, id)` invokes `fh` with `nargout` matching its own output list, so the call dies with `MATLAB:maxlhs` before the real error is raised — and the test then fails for the right-looking wrong reason. Replaced by an explicit `errorFrom` helper built on try/catch. |
| PV-071 | **Reading one output row at a time did not finish.** The sample builder first read 10 source rows per iteration; ETOPO's 2700×1350 deflate chunks mean a ten-row request decompresses the full width of the file, about 29 Mcell of work to deliver 0.2 Mcell, 1080 times over. Reading roughly a chunk's height at once builds the sample in **6.1 s**. The same arithmetic explains the reader's own measured 184× penalty for strided over contiguous reads. |
| PV-072 | **`readGrid(G, Region=…)` silently ignored the selection** when given a grid rather than a filename, so two arguments meant something on a path and nothing on the grid that path produced. Now applied in memory, with `Topo` carried through the same indices as `Z` — a hillshade built from a window of one and the whole of the other is wrong everywhere and looks right in the middle. |

**The shipped sample averages rather than subsamples, and the difference
was measured, not asserted:** mean |∂z/∂λ| is **91.95 m** for the block
mean against **124.55 m** for a stride of 10 — subsampled terrain is
**35% rougher**, and hillshade is a derivative. Cost of averaging, stated
in LICENSE rather than hidden: the global range narrows from
−10251..6344 m to −10082..6259 m, and a block straddling a coast averages
land and sea, so small islands vanish. Nothing derives a land mask from
this file.

**Ice surface, not bedrock, and the reason is measurable.** At 80°S,
100°W — inside the GSHHG coastline — the surface is **+2 080 m** and the
bed is **−1 158 m**; median ice thickness over the sampled degree square
is 2 213 m. A bedrock basemap paints the interior of the coastline as
ocean. Both variants are supported; only the default is chosen.

**Binding items a later stage could be wrong for not reading:**

1. **A window is guaranteed to COVER the region and may exceed it by one
   cell per edge.** Anything that assumes an exact extent is wrong.
2. **A seam-crossing window returns longitude continuing past 180**
   (e.g. 169.99..190.01), monotone, never wrapped. `geo.grid` requires
   monotonicity and `geo.project` wraps internally, so this is safe —
   but a consumer that assumes ±180 is not.
3. **`Stride` subsamples and is 184× slower per cell than a contiguous
   window on a compressed file.** A decimated global overview belongs in
   `geo.cache`, computed once.
4. **When the GeoTIFF round arrives it must not assume the `.tif` and
   the `.nc` of the same tile agree on row order.** They do not.

---

## R-010 — Stage D, checkpoint D.1, 16-Aug-2026, tier A

**Scope.** The L3 cartographic frame: `geo.internal.layout`,
`geo.internal.avoidRectCollisions`, `geo.internal.elementExtent`,
`geo.basemap`, `geo.graticule`, `geo.frame`, and `TestD1_elements`. Five
of v1's plumbing functions absorbed; its 3413-line monolith replaced for
the raster path.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
262; suite size 262, per-class sum 262, 262 passed, 0 failed.** Green gate
on all six conditions. **77 value records and 15 ratio records, one of
them weak.**

**The largest departure from v1 is that the shading is computed, not
lit.** v1 drew a real three-dimensional surface whose ZData was
exaggerated topography and let OpenGL shade it with `light`, `material`
and `shading interp`. That is defect F9 — the output depended on the
renderer, the driver and the view, so no two machines agreed and nothing
was assertable. `geo.hillshade` computes an intensity array, and the
surface is flat at z = 0 with `FaceColor` flat. **The shading is now a
deterministic array of numbers, which is the only reason any of it can be
tested.**

**Three properties are asserted rather than described:**

| property | measured |
|---|---|
| `Hillshade = "off"` equals `truecolor` without `Shade` | **bit for bit**, `isequal` |
| equirectangular 0° meridian x | **0**, exactly |
| Mollweide global span vs 4√2 | 5.56e-4 relative, bound 1e-3 |
| worst graticule segment, 15 of 16 projections | 0.0049 of the map diagonal, bound 1/200 |
| label anchor unprojected to its own longitude | 2.84e-14° |
| axis-limit drift over ten resize cycles | **0** |
| frame resize / frame draw | 1.009 |

**Findings — seven.**

| id | Finding |
|---|---|
| PV-073 | **`geo.crs`'s domain table was keyed on the projection NAME, but three domains depend on a parameter.** Polar stereographic diverges at the pole opposite its own, so north and south are mirror images; a conformal conic diverges at whichever pole its cone does not wrap, decided by the sign of the cone constant and therefore by the caller's standard parallels. The table could not express any of that and silently returned [−90 90]. **Measured cost:** `geo.project(0, −90, polarstereographic north)` returned **3.266e+16** — not NaN, not an error, a finite number that set the axis limits and made the map one pixel. Lambert conformal was worse because it was subtler: its longest projected graticule segment GREW with sampling, 7.1 at 64 points to 98.6 at 4096, so any refinement loop would never terminate. Fixed by giving `domainOf` the hemisphere and the cone constant, and clipping five degrees short of the divergence — the margin Mercator already used for the same reason. Albers is deliberately NOT clipped: it is an equal-area conic, its ρ is bounded at both poles, and adding a clip would remove map for no reason. **No existing test changed**, which is itself informative: nothing had ever asserted anything at those poles. |
| PV-074 | **An invisible figure does not emit `SizeChanged` when its Position is set.** Measured, not assumed — the first layout probe reported zero listener hits and looked like a broken listener. It fires when the figure becomes visible and on every resize thereafter. Every figure in the harness is invisible so the suite can run headless, so the resize tests raise the real event with `notify(fig, 'SizeChanged')`, which exercises the listener, the registry and every element's update exactly as a drag would. |
| PV-075 | **v1's resize ratchet, reproduced and then solved in closed form.** v1 UNIONED the axis limits on every redraw, so shrinking the figure widened them, which lowered the points-per-data-unit, which widened them again: the map crept smaller inside its own axes. Setting the limits from `geo.basemap`'s pristine `DataLimits` fixed the direction but still left the thickness converging rather than fixed, because drawing the band widens the limits the band is measured in — measured drift 0.0022 units over ten cycles. The relation has an exact solution, `t = target·(D + 0.04·diag)/(W − 2·target)`, and with it the drift is **0** and the thickness change on halving the figure width is **0.00%** against a 5% budget. Converging is not the same as correct. |
| PV-076 | **A speed budget that asserted the wrong relation.** The first Stage D budget required a frame resize to be cheaper than a basemap redraw, reasoning that a resize does less work. Measured: basemap **5.2 ms**, frame draw **12.5 ms** — one `Surface` is cheaper than 28 `Patch` objects, so the premise was false and nothing could have passed. Replaced with the property that actually matters, that a resize costs ONE frame redraw and nothing more, which is what would break if the resize path ever started rebuilding the raster too. Measures 1.009 against a budget of 1.5. Same lesson as PV-069 from D.0, arrived at from the opposite direction. |
| PV-077 | **`verifyEqual(a, b, AbsTol = t, 'diagnostic')` is a syntax error** — name-value arguments must follow every positional one, and the diagnostic is positional. Cost two suite loads, because MATLAB reports it as "unsupported use of the '=' operator" from inside the test framework's file scanner rather than at the line. |
| PV-078 | **The audit caught F6 before it shipped.** `geo.graticule` and `geo.frame` were written with an identical `resolveCrs` and `resolveExtent` each, and the duplicate-local-function check rejected both. That is exactly v1's defect — six locals duplicated across its plotters — caught this time in the same round rather than four years later. Promoted to `geo.internal.elementExtent`. |
| PV-079 | **Transverse Mercator's clip is 0.5° inside its singularity where Mercator's is 5° inside the same kind.** It is the one projection whose graticule cannot meet the smoothness criterion: its equator runs to a real singularity 90° from the central meridian, and at the 89.5° clip the scale factor is **115**. Uniform sampling in longitude needs about **262 000 points on that one line** to get under 1/200 of the diagonal — measured by refining until it did (4096 → 0.147, 32768 → 0.021, 262144 → 0.0027), so it converges and is a resolution limit, not a mathematical one. **Left as an open question rather than repaired**, because widening the clip changes what a v2 figure covers relative to the v1 figure it replaces, which the handover deliberately preserved. Pinned by its own test so that answering the question shows up as a change. |

**Binding items a later stage could be wrong for not reading:**

1. **Nothing rediscovers a handle.** An element's own objects live in the
   layout registry under its kind, so a redraw deletes what it drew.
   `findobj` is banned and there is now no reason to want it.
2. **`H.DataLimits` is pristine and every resize must recompute from it**,
   never from the current axis limits. That is the ratchet fix and it is
   one line away from being undone.
3. **The z-ladder is a contract**: basemap 0, contours and polygons 2,
   graticule 3, coastline 4, overlays 5, frame 6. Asserted, not assumed.
4. **`geo.internal.elementExtent` is where an element gets its projection
   and extent.** D.2 and D.3 must call it rather than growing a fourth
   copy of the same twelve lines.

---

## R-011 — Stage D, checkpoint D.1b, 16-Aug-2026, tier A

**Scope.** One function, `geo.graticule`'s line sampler. **This entry
exists to correct PV-079 in R-010, which was wrong twice over**, and the
wrong versions are left standing above rather than edited away, because
the order in which a thing was understood is part of the evidence.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
263; suite size 263, per-class sum 263, 263 passed, 0 failed.** Green gate
on all six conditions.

**The question that started it, from Matthias: "Is it necessary to fix the
Mercator projections?"** The answer was no, and finding out why exposed a
defect that would have shipped.

**Wrong diagnosis 1 — under-sampling.** D.1 measured that transverse
Mercator's graticule needed about 262 000 uniformly-spaced points to get
every segment under 1/200 of the map diagonal, and concluded the criterion
was out of reach there. The arithmetic was right and the question was
wrong: **the same line's projected arc length is 28.0 against a target
segment of 0.0466, so 601 segments was all it ever needed** — a factor of
**436** wasted by sampling uniformly in degrees, which spends its points
in the middle of the line where the curve barely moves.

**Wrong diagnosis 2 — the projection's clip.** D.1 then reasoned that
transverse Mercator is clipped 0.5° inside its singularity where Mercator
is clipped 5° inside the same kind, and wrote the difference up as an open
question about whether to narrow the strip. That is a real inconsistency
and it is **not what was causing this**.

**What it actually was.** The offending segment measures **6.2832 —
exactly 2π** — and it lies on the meridians **120° from the central
meridian**, on the back of the transverse cylinder, where `cos(Δλ)`
changes sign and the `atan2` giving y flips branch. It is a branch cut,
not a curve. **Bisection cannot shrink it**, which is precisely how it can
be told apart from a curve: a real curve halves when you halve its
parameter interval; a cut does not.

**Without this, every transverse Mercator map would have carried a
spurious straight line across it** — defect F2's cousin. F2 was Robinson's
wrap; this is the same class of error on a different projection, and v2
came within one merged PR of shipping it.

**What changed.**

| | before | after |
|---|---|---|
| sampling | uniform in degrees, resampled whole | bisect only over-long segments |
| points, whole graticule, worst projection | 4 096 **per line** | ~1 800 **for all lines** |
| worst segment, all 16 projections | 0.674 (TM excluded from the claim) | **0.005, none excluded** |
| orthographic horizon shortfall | not measured | **1.5e-9** Earth radii |
| branch cuts | drawn across | broken with NaN |

Three pieces of machinery went with the wrong diagnosis: the 8192-point
cap, the "refining made it worse" guard, and the transverse Mercator
exclusion in the test. **All three were scar tissue around a mis-reading
and all three are gone.** The guard in particular is now unnecessary by
construction — bisection can only shorten a segment.

**Lines now reach the map edge.** A segment with one endpoint inside the
domain and one outside is bisected too, so a meridian arrives AT the
boundary instead of stopping at whichever sample happened to be the last
finite one. Measured on orthographic, whose horizon is at radius 1
exactly: the graticule reaches **1.000000**, short by 1.5e-9.

**Findings — one.**

| id | Finding |
|---|---|
| PV-080 | **A segment that will not shrink under bisection is a discontinuity, not a curve**, and that is a projection-agnostic test requiring no table, no per-projection special case and no knowledge of where a given projection's branch cut lies. It is the general form of the rule `geo.splitAntimeridian` applies to tracks, and it caught a 2π jump in transverse Mercator that two rounds of reasoning about clips and sampling densities had both missed. **PV-079 is superseded**: transverse Mercator's clip needs no change, and the criterion is met by all sixteen projections. The 0.5°-versus-5° margin inconsistency noted there is real but is a separate and much smaller matter, and is no longer blocking anything. |

**Binding items a later stage could be wrong for not reading:**

1. **D.2's coastline and overlays project polylines too**, and every one
   of them can carry a branch cut. They must break the same way — the
   rule lives in `geo.graticule`'s `traceLine` today and should be
   promoted to `geo.internal` the moment a second caller needs it.
2. **`MaxSegment` excludes broken segments**, because a gap is not a
   segment. Anything reading it should know that.

---

## R-012 — Stage D, checkpoint D.2a, 16-Aug-2026, tier A

**Scope.** `geo.internal.projectPolyline`, `geo.coastline`,
`geo.scalebar`, `geo.northarrow`, the shipped Natural Earth coastline and
its builder. **D.2 is split**: the colorbar and the map inset are D.2b.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
285; suite size 285, per-class sum 285, 285 passed, 0 failed.** Green gate
on all six conditions. **79 value records and 16 ratio records, two weak.**

**v1's SCALE BAR DID NOT MEASURE WHAT IT SAID, and that is the largest
defect found in this project so far.** It drew a bar of FIXED width - 90
points, always - then computed the ground distance those 90 points
happened to span and printed the nearest entry of a hard-coded ladder
beside it. **The bar was never resized to match.** A bar spanning 3 km was
labelled "2 km"; one spanning 750 km was labelled "500 km". Errors
approaching 50%, on the one element of a map whose entire purpose is to be
measured against. Three further faults compounded it: the calibration was
taken along a MERIDIAN and applied to a HORIZONTAL bar; the ladder clamped
at 1 km and 5000 km, mislabelling every regional and every planetary map;
and the nice value was chosen nearest in linear space, biasing to the
smaller neighbour across every decade.

v2 chooses the ground distance first and draws the bar exactly that long.
**Asserted by walking it**: 16 000 points unprojected across the drawn bar
and the great-circle steps summed, which accumulates a different quantity
from the single derivative the bar was built from. Agreement **7.75e-10
relative**.

**Getting that right took two corrections of my own, both measured.**

| what | measured error |
|---|---|
| calibrated at the map centre, drawn at the corner | **59%** |
| calibrated at the bar's baseline, not its centre | **9.3%** |
| final | **7.75e-10** |

The second is the instructive one: a half-thickness offset, invisible
reading the code, worth 9% because cos(66°) and cos(63.5°) are not the
same number and the bar sat between them.

**Findings — five.**

| id | Finding |
|---|---|
| PV-081 | **`geo.readCoastline("builtin")` could not work on R2026a.** It loaded `coastlines.mat`, which shipped with base MATLAB for years and now ships only with the Mapping Toolbox - whose absence is the point of F1. Stage C shipped it, Stage C's tests passed, and nothing caught it because no test had ever asked for the builtin coastline: the reference tests used real GSHHG and Natural Earth files and the contract tests used arrays. **A path with no caller is a path with no test, whatever the coverage table says.** Repaired by shipping a Natural Earth 110m coastline, which is public domain and therefore redistributable where GSHHG is not. |
| PV-082 | **A scale bar must be calibrated where it is DRAWN, not where the map is centred** - and the difference on a global map is 59%. Then, having fixed that, the calibration must be taken at the bar's vertical CENTRE and not its baseline, which is another 9.3%. Both were found by walking the drawn bar rather than by reading the code, which is what that instrument is for. |
| PV-083 | **The calibration step is a secant and its error is O(step²).** Measured against the closed form R·cos(lat): 1.3e-6 at width/1e3, 1.3e-8 at 1e4, 1.3e-10 at 1e5, **5.3e-12 at 1e6**, then DEGRADING to 2.9e-10 at 1e7 as floating-point cancellation in the unprojection takes over. The step is set at the floor of that curve, which is a measurement and not a preference. |
| PV-084 | **A third Stage D speed fixture was too small to ask its own question.** The coastline budget failed at 3.29 against a toy 36×72 basemap; against the shipped 10-arc-minute grid it measures **0.139**. Nobody draws a coastline over 2 592 cells. With PV-069 and PV-076 this is now a named pattern rather than three accidents: **a graphics speed fixture must be the size of the thing it is about.** |
| PV-085 | **The audit caught F6 for the third time**, `mapBox` duplicated between `geo.scalebar` and `geo.northarrow`. Absorbed into `geo.internal.elementExtent`, which now answers the whole of "what am I drawing over" - projection, geographic extent, projected box and its diagonal. Each catch has been within the same round; v1 shipped its six for four years. |

**North is measured AT the arrow.** v1 computed one bearing at the
projection's reference point and used it wherever the arrow sat. On a
Lambert conformal conic the two upper corners differ by **205.7 degrees**
of convergence between them; an arrow drawn with the centre's bearing
points somewhere that is not north. Asserted both ways: exactly 0 at every
corner on equirectangular, and provably different between corners on the
conic.

**Binding items a later stage could be wrong for not reading:**

1. **`geo.internal.projectPolyline` is where a polyline becomes drawable.**
   D.2b and D.3 must call it. `Densify` is TRUE only for generated lines;
   a data polyline gets `false`, because inventing vertices between two
   survey points invents geography.
2. **`geo.internal.elementExtent` returns the projected box and diagonal.**
   Nothing may recompute them; that is what F6 keeps being.
3. **The shipped coastline is a fallback, not a recommendation.** Anything
   that cares about the shoreline should take a GSHHG path.

---

## R-013 — Stage D, checkpoint D.2b, 16-Aug-2026, tier A

**WRITTEN LATE, AND THAT IS ITSELF THE FIRST FINDING.** This entry should
have shipped with PR #10 and did not: the shell command that wrote it was
chained after an `rm` with `&&`, the `rm` failed on a read-only mount, and
the Python that wrote the record never ran. The commit went out with the
code and without its evidence, and nothing caught it — the gates check the
tree, not whether the tree was described. Recorded as **PV-094**.

**Scope.** `geo.colorbar`, `geo.inset`, `geo.internal.plottedBox`.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
305; suite size 305, per-class sum 305, 305 passed, 0 failed.** Green gate
on all six conditions.

**Four implementations become one.** v1 had the native path,
`geoGmtColorbar`, TWO byte-identical copies of `localAddHalfColorbar` in
different files, and `localAddDualScaleColorbar`.

| | v1 | v2 |
|---|---|---|
| objects, continuous bar | ~283 | **9** |
| colour strip | one `patch` per colour | one truecolor `surface` |
| tick marks | 2 objects each | one NaN-separated `line` |
| handles after a resize | **all invalid** | live |

**Findings.**

| id | Finding |
|---|---|
| PV-086 | **All three of v1's custom colorbars returned handles that went stale on first resize.** Each captured what its first draw created, then deleted and recreated everything on every resize, so `H.Colorbar` held only invalid handles the moment the window was touched. |
| PV-087 | **An end cap meant nothing.** GMT's convention, which v1's own docstring cites, is that a cap means the data CONTINUES past that end. v1 drew both triangles whenever `Arrows` was on and varied only their colour. |
| PV-088 | **v1's half colorbar overlapped its own text** by about 14 points whenever a label was set, while leaving 15 points of dead space above the bar. Its dual-scale sibling had already been fixed; that version was kept. |
| PV-089 | **F6 a fourth time.** `plottedBox` written twice in v2 and rejected in the round; v1 carried the same computation five times, with comments recording two more. |

**A gap the coverage gate could not see.** `geo.internal.plottedBox` was
created without a `CoveredFunctions` entry and the runner reported no
gaps, because the coverage table only checks functions some suite has
DECLARED. PV-081's lesson in a different costume.

---

## R-014 — Stage D, checkpoint D.3a, 16-Aug-2026, tier A

**Scope.** `geo.overlayPolygons`, `geo.stipple`, `geo.overlayContours` —
the three overlays that describe the FIELD and therefore sit under the
graticule. **D.3b** is `overlayTrack` and `overlayPoints`, at z = 5.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
327; suite size 327, per-class sum 327, 327 passed, 0 failed.** Green gate
on all six conditions.

**Two of these are new, and they are why this toolbox is worth rewriting
for this project.** `geo.overlayPolygons` draws a value per irregular
cell, which is what a mascon solution IS; a regular grid cannot represent
one, and v1 forced such a field onto a lon/lat raster, inventing
boundaries the solution does not have and smoothing across the
discontinuity that is the point of the parameterisation. `geo.stipple`
draws a significance mask, which v1 could not do at all — so every figure
it made either overstated its result or carried the mask in a separate
panel nobody put beside it.

**Two exact claims, asserted:**

| | measured |
|---|---|
| polygon colour vs the basemap's for the same value | **0**, bit for bit |
| seam-crossing polygon's parts vs its own width | 5.6e-12 of the map |

**Findings — five.**

| id | Finding |
|---|---|
| PV-090 | **A RING IS NOT A POLYLINE, and treating it as one loses the polygon entirely.** Splitting an open line at its seam crossings leaves the pieces OPEN, and a patch closes whatever it is given by joining its last vertex to its first — straight across the map. Measured on a 20-degree box across the seam: with no split, **one patch spanning 94% of the map width**; with a break-based split, **three fragments of one or two vertices, all discarded, and the mascon gone**. A ring has to be CLIPPED — Sutherland-Hodgman against each 360-degree window — so every part closes along the meridian it was cut on. The two parts then total exactly the polygon's own width. |
| PV-091 | **The projection's longitude window is HALF-OPEN, and a clipped polygon's edge lands on the boundary.** A part correctly clipped to [170, 180] came out spanning **97% of the map**, because its 180-degree vertices wrap to −180 and project to the far edge. Clipping to [lo + 1e-9, hi − 1e-9] leaves no vertex on the seam. A choice of REPRESENTATION, not a tolerance on a measurement: 1e-9 degrees is a tenth of a millimetre on the ground. |
| PV-092 | **v1 broke contours with two heuristic passes and three tuned constants** — a longitude difference above 180, then `min(0.5*diag, max(30*medSeg, 0.02*diag))`, described in its own comments as "belt-and-suspenders". Both caught one class of error. `geo.internal.projectPolyline` catches it with **no constants at all**. Three functions have now been written against that rule and none needed a threshold. |
| PV-093 | **Ten array-growth findings in one round**, the largest batch of the project: six in `overlayContours`, three in `overlayPolygons`, one in `stipple`. Every one was a loop whose iteration count is unknown until it runs — contour runs, polygon parts, hatch strokes — which is exactly the shape F13 describes and exactly the shape that invites `end + 1`. |
| PV-094 | **A record entry was lost to a shell `&&`.** See R-013's header. The lesson is narrow and worth having: a chained shell command that writes evidence must not depend on the success of an unrelated command before it. Separated with `;` since. |

**The stipple is deterministic by construction.** A random thinning would
be prettier and untestable, and a reader with the same data could not
reproduce the figure. The stride is `ceil(masked / Density)` — asserted
both ways: the stride matches the formula, and two calls give
bit-identical coordinates.

**Binding items a later stage could be wrong for not reading:**

1. **A closed ring needs clipping, not breaking.** D.3b's tracks are open
   polylines and may use `geo.internal.projectPolyline` directly; anything
   filled may not.
2. **The seam nudge is in `geo.overlayPolygons` only.** Anything else that
   clips to a longitude window meets the same half-open boundary.

---

## R-015 — Stage D, checkpoint D.3b, 16-Aug-2026, tier A. **STAGE D CLOSES.**

**Scope.** `geo.overlayTrack`, `geo.overlayPoints`,
`geo.internal.colourScale`. **Stage D is complete**: fourteen L3 elements
and five internals, replacing v1's 3413-line plotting function, its two
near-clones and its five plumbing functions.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
347; suite size 347, per-class sum 347, 347 passed, 0 failed.** Green gate
on all six conditions.

**Two exact claims, both of which v1 would have failed:**

| | measured |
|---|---|
| wiggle peak amplitude vs max\|Obs\| × Scale | **2.7e-16** relative |
| legend circle radius vs its own marker's radius | **0** points |

**Findings — five.**

| id | Finding |
|---|---|
| PV-095 | **v1 computed the wiggle's "auto" scale PER RUN.** It lived inside the per-run drawing function and took that run's own maximum, so a track broken by a single missing sample drew two ribbons at two different scales with nothing on the figure to say so. A wiggle is a QUANTITATIVE display whose entire content is the amplitude; two segments of one orbit could not be compared by eye, which is the only way anybody reads them. One scale for the whole track now, asserted by drawing a track and the same track with a gap punched through its quiet half and requiring the two to report the same number. |
| PV-096 | **v1's size legend was 11% wrong and decoded its own markers incorrectly.** It drew reference circles at radius `sqrt(area/pi)` — the radius of a circle of that AREA — while MATLAB's `scatter` treats `SizeData` as the area of the marker's BOUNDING BOX, giving radius `sqrt(area)/2`. The factor is `sqrt(pi)/2 = 0.886`. A reader measuring a bubble against that legend read the wrong number, which is the one thing a legend exists not to allow. |
| PV-097 | **SCATTER3 CLEARS THE AXES, and in a composable toolbox that is a landmine.** It is a high-level plotting call and resets the axes unless `hold` is on. Measured: a map carrying **fifty objects came back with five** — the basemap and every element drawn before it, gone. v1 never met this because it drew everything inside one function in a fixed order; v2's whole design is that any element may be called at any time. The hold state is now saved, forced and restored, and a regression test draws a populated map and requires the count to GROW. |
| PV-098 | **A missing size is not the smallest size.** v1 mapped a NaN in `SizeData` to fraction zero, so a point with no measurement rendered identically to the smallest real one. "We did not measure this" and "this is the minimum" are different statements and now look different. |
| PV-099 | **Adding a method to the shared test base class silently EXCLUDED two existing suites.** `mapAxes` was promoted to `GeoMapTestCase`, and the two suites that already had a private one of that name were dropped by the framework for an access-permission mismatch — reported as a warning, not an error. The suite would have run smaller and still called itself green. **The reconcile-three-ways caught it**, which is exactly the signal that instrument exists to give: the count moved when nothing should have moved it. |

**F6 for the FIFTH time.** `colourFrom` was written identically in
`geo.overlayTrack` and `geo.overlayPoints` and rejected within the round;
promoted to `geo.internal.colourScale`, which `geo.overlayPolygons` now
uses too. v2 has been stopped from committing a duplicated local on five
separate occasions, every one inside the checkpoint that wrote it. v1
shipped six of them for four years.

**PV-077 recurred a THIRD time** — `verifyEqual(a, b, RelTol = t,
'diagnostic')`. Three checkpoints, three occurrences, one suite load lost
each time. Worth a habit rather than a note: the diagnostic goes before
the tolerance.

**Stage D, complete:**

| | |
|---|---|
| elements | basemap, graticule, frame, coastline, scalebar, northarrow, colorbar, inset, overlayPolygons, stipple, overlayContours, overlayTrack, overlayPoints |
| internals | layout, avoidRectCollisions, elementExtent, projectPolyline, plottedBox, colourScale |
| v1 code replaced | one 3413-line function, two near-clones, five plumbing functions, four colorbar implementations |
| suite | 347 points |

---

## R-016 — Stage E, checkpoint E.0, 16-Aug-2026, tier A

**Scope.** `geo.export`, `geo.internal.writeFigureFile`, and the audit's
thirteenth check — `orchestrationPurity`, which is the Stage E hard rule
made mechanical.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
370; suite size 370, per-class sum 370, 370 passed, 0 failed.** Green gate
on all six conditions. Audit: 15 fixtures, every check proved, 0 findings.
Also green on `glnxa64` CI, which for this checkpoint is not a formality:
three of the five findings below are visible only there.

**Four claims, all read off the file the operating system wrote:**

| | measured | bound |
|---|---|---|
| PDF page width vs the requested 17.0 cm | **0.00389 cm** | ≤ 0.05 |
| PNG pixel width vs 17.0 cm at 300 dpi | **0.126 px** | ≤ 1 |
| spread of one page expressed in cm, in and pt | **exactly 0 cm** | ≤ 0.05 |
| bare `exportgraphics` width vs the requested page | **0.2605 relative** | ≥ 0.05 |

The third is the one to notice: 17 cm, 6.69291 in and 481.89 pt produced
**byte-identical page widths**, so nothing in the unit handling rounds in
one path and not another. The fourth is the defect, asserted as a test:
the naive route is 26% off on the same figure.

**Speed.** `geo.export` vs bare `print` on the same paper setup:
**0.988** against a weak budget of 1.6. The sizing, state-saving and
routing cost nothing measurable next to the file write.

**Findings — five, and the fifth was invisible on the development machine.**

| id | Finding |
|---|---|
| PV-100 | **v1 could not be asked for a figure of a given physical size, and neither of MATLAB's two export routes gives one by itself.** v1's entire export path is `exportgraphics(fig, path, 'Resolution', dpi)` over a figure sized in SCREEN PIXELS, so the centimetres delivered are a function of the machine's `ScreenPixelsPerInch`. Worse, `exportgraphics` **ignores `PaperPosition` and crops to content**: a figure set to 17 × 12 cm exported to PNG at 300 dpi came back 1486 × 711 px = **12.58 cm, 26% narrow**; the same figure at its default on-screen size, with a 17 cm page requested, came back 3269 px = **27.7 cm, 63% wide**. Both measured. A journal asks for 17.0 cm. `print`, driven by `PaperPosition` and `PaperSize`, delivers 17.004 cm — so `print` is the primary route here and `exportgraphics` is used only where it is the better instrument (a content crop, and `.gif`, which `print` has no driver for). |
| PV-101 | **`geoImagescMulti` has no export at all.** The one v1 function whose output is most likely to reach a paper — the multi-panel figure — never gained an `ExportPath`. `grep` over the v1 tree finds `exportgraphics` in exactly three of its five front functions. |
| PV-104 | **The first export of a figure is a different image on software OpenGL, and every export after it is identical — and the tests that caught it were asserting the wrong thing.** Windows passed both metamorphic tests; headless Linux CI failed both. The instinct is to call that renderer noise and loosen the claim; §4.6 forbids exactly that, so the test was made to **diagnose** instead — export three times, report 1-vs-2 against 2-vs-3. The answer was unambiguous: **1 vs 2, 42 176 of 134 805 pixels differ (31.29%), max channel delta 254; 2 vs 3, 0 pixels, exactly.** Not an irreproducible renderer — a first render that differs from every later one. It does not reproduce on Windows, interactively **or** under `-batch`, so it belongs to that rasteriser's warm-up and not to anything geoMap decides. **The real finding is what that exposed about the tests.** Both compared each figure's FIRST render against its second, so neither could isolate what it existed to test: the batch test called a warm-up difference an ordering effect. Removing the confound — one discarded export first — is not weakening the claim, it is the only way to make it testable. And what `geo.export` *does* control across a first export is now asserted on its own: same pixel dimensions, same route, same reported page. Somebody who builds a figure and exports it once, which is the entire builder and batch workflow, still gets the size they asked for. **A `drawnow` before the write was tried first and changed nothing — the numbers came back identical to the digit — so it was removed rather than left in looking like a fix.** |
| PV-103 | **A variable named `methods` made the text gate lose its place, and MATLAB did not care.** `methods = strings(1, n)` is legal and ran correctly through every MATLAB test; `tools/mcheck.py` read the assignment as the start of a class block and reported `export.m` **unbalanced by three levels**, with two functions and a phantom `methods` block unclosed. The two gates read the source differently on purpose (§2.9), and that only pays if the disagreement is treated as a finding rather than as a false positive. It was: the variable is now `routes`, and `methods`, `properties`, `events`, `enumeration` and `arguments` joined the `shadowedBuiltins` watch list, which had `clim` and `figure` but no block keyword. **This is the second time the Python gate has caught what the MATLAB gate could not**, in the opposite direction to R-004, where the Code Analyzer caught three stale AGROW pragmas the text checker was blind to. |
| PV-102 | **The new purity check fired on the file that merely EXPLAINS it.** Written as a `contains`, `orchestrationPurity` flagged `+geo/export.m`, which declares no marker and only describes the rule in its help. **This is the third time this project has met the same shape**: `arrayGrowth` fired on the file documenting why `%#ok<AGROW>` is banned, and `checkPrinting` carries a comment about it. Prose about a token is not the token. The marker is now structural — the help line, stripped of its comment character and trimmed, must BE the marker — and the healthy fixture tree carries a compliant front so the control proves the lookbehind on every run. |

**Two things the audit caught inside this checkpoint.** `export.m` came in
at 441 lines, over D-003's 400. The fix was not a justification line but a
split: format routing — which instrument writes which extension, and the
fallback — moved to `geo.internal.writeFigureFile`, which is a better
design independently. And the purity check's own 200-line budget rejected
`export.m` at 233 executable lines, which is how it was established that
**`geo.export` is an L4 *utility* and not an L4 *front*** and carries no
marker. Marking it would have meant a false pass or a raised limit; §4.6
forbids the second.

**The parallel path, measured end to end.** Three builders on a 16-worker
pool wrote three correctly-sized, correctly-coloured PNGs in 2.82 s and
leaked no figure to the client. The first attempt failed with
`Unrecognized function or variable 'localBuild'` — a builder that reached
a local function of the calling script. That message names the symbol and
not the cause, so it is now wrapped as `geo:export:WorkerFailed`, which
names the cause. **A builder must be self-contained**, and that is the
sharp edge of the parallel form.

**One warning suppressed, with its cause named.**
`MATLAB:graphics:HardwareUnavailable` fails the warning gate on CI. It is
a statement about the host — no hardware OpenGL, software rasteriser in
use — and not about anything geoMap does, and it is **the exact condition
behind PV-104**. Suppressed per test method in `TestE0_export`, with that
connection written at the suppression rather than left for someone to
rediscover.

**An exemption withdrawn.** `geo.export | reference` was reserved in
advance as *"no external authority certifies a PDF's byte content"*. True
and irrelevant: nothing certifies the content, but the file's own
`MediaBox` certifies its **size**, and the size is the whole claim.
`geo.export` has four reference tests. Second exemption withdrawn on
inspection, after `geo.cache | metamorphic`.

---

## R-017 — Stage E, checkpoint E.1a, 16-Aug-2026, tier A

**Scope.** `geo.map`, the first L4 front, and `geo.title`, the L3 element
it turned out to need.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
392; suite size 392, per-class sum 392, 392 passed, 0 failed.** Green gate
on all six. Audit: 15 fixtures, every check proved, 0 findings.

**The number this checkpoint is about:**

| | |
|---|---|
| v1's `geoImagesc` | **3413 lines** |
| `geo.map`, executable | **128 lines**, against a 200-line budget |

**Composition is exact.** A map built in one call and the same map built
element by element give identical `CData`, identical `DataLimits`, the
same registered elements and the same object count on the axes. That is
the only claim that makes a front safe to use instead of the elements,
and it is the one asserted.

| | measured | bound |
|---|---|---|
| title clearance above the map vs Gap × diagonal | **2.28e-15** relative | ≤ 1e-9 |
| `geo.map` vs the same four elements by hand | **1.121** | ≤ 1.3, weak |

**The rule bit twice, which is the point of having it.**

| id | Finding |
|---|---|
| PV-105 | **`geo.map` needed a title and there was no element for one.** The Stage E rule says a front that needs a drawing primitive stops and flags the missing L3 capability rather than inlining it, and this is the first time it fired on real code. `GEO.TITLE` was written instead of a `text()` call, and `title`, `xlabel`, `ylabel`, `legend` and `sgtitle` joined the audit's banned list on the same day so that no front can quietly acquire one later. **Writing the element found a defect that inlining would have shipped**: MATLAB's `TITLE` anchors to the AXES box, and under `axis equal` an axes letterboxes — measured on a 2:1 world map in a default axes, the map's top sits **53.03 points** below the axes' top, so a stock title floats three quarters of an inch clear of the map with nothing in between. `GEO.TITLE` anchors to the plotted box. (The horizontal centres *do* agree, because letterboxing is symmetric — checked before it was claimed, and the first draft of the help claimed the opposite.) |
| PV-106 | **There is no element that draws a region outline, and it is flagged rather than improvised.** v1's `AreaOfInterest` drew a dashed outline of a rectangle or polygon. `geo.coastline` draws coastlines; `geo.overlayPolygons` fills. Rather than bend either, `Region` is absent from `geo.map` and named in its LIMITATIONS. Second thing the rule has caught and the first it has not resolved — which is the honest state to be in, and visible rather than papered over. |
| PV-107 | **A front cannot hand every option to every element, because MATLAB's `arguments` block REJECTS an unknown name-value pair rather than ignoring it.** `geo.coastline` draws no text and refused `FontSize` on this file's first run. That is correct on its side — a front that could pass anything to anything would have no contract — so the ladder table carries a column saying which elements draw text, and a regression test asserts the shared typeface reaches the graticule and not the coastline. |
| PV-108 | **`geo.crs` is the one constructor in this toolbox that is not idempotent**, and a front is exactly where that bites. `geo.grid`, `geo.track`, `geo.points` and `geo.region` all accept their own output; `geo.crs` takes a name and rejects a crs struct. `geo.map(G, geo.crs("mollweide"))` — the call every element example in the documentation makes — failed on the first run. Guarded, and asserted rather than remembered. |

**A missed prediction, reported.** The E.1a suite was predicted at 21
points and came in at 22: the contract block has eleven methods, not ten.
The count was miscounted, not the change misunderstood — but the
instrument did what it exists to do, and a miss is worth recording even
when it is benign, because a record of only the alarming ones teaches
that a small miss is not worth checking.

---

## R-018 — Stage E, checkpoint E.1b, 16-Aug-2026, tier A. **A finding withdrawn.**

**Scope.** The region outline, and the instrument that will drive the v1
option compatibility layer.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
394; suite size 394, per-class sum 394, 394 passed, 0 failed.** Green gate
on all six. Audit 0 findings.

**PV-106 IS WITHDRAWN. It was wrong, and it shipped.** E.1a reported that
no L3 element draws a region outline and left `Region` out of `geo.map`
on that basis. `geo.coastline` has taken **`Kind = "outline"`** since D.2,
with its own colour and width, and its own H1 line reads *"Shorelines,
rivers or an outline"*. The claim was made after reading the function's
`arguments` block out of a bulk grep and never reading its help. It went
into `geo.map`'s LIMITATIONS, into R-017, and into a merged PR.

| id | Finding |
|---|---|
| PV-109 | **The gap was real but in a different place, and one layer down.** `geo.region` left `Outline` **empty for a box** and filled it only when the caller happened to pass a polygon — so `Outline` meant *"the polygon, if this region was given as one"*, a field whose meaning depended on how the value was built. There were no vertices for the outline element to draw, and the element got the blame. A box has four corners; they are now computed once in `geo.region`, closed with a repeated first vertex, and `Outline` means *the vertices of this region* for every region. `geo.map(Region = ...)` is then a pure forward to `geo.coastline(Kind = "outline")` with no geometry in the front. |

**The old assertion is worth reading.** `TestA3_region` required
`isempty(named.Outline)`, with the diagnostic *"a preset is a box; an
empty outline is how a caller knows"*. The test did not fail to catch
this — **it specified it**. That is the sharper lesson than the missed
help text: a test can lock in a shape that no single function is wrong
about and that nothing downstream can use. It was replaced with the
corrected contract and the reason written at the assertion.

**What the false flag cost, and what it did not.** It cost a wrong
sentence in three places and one merged PR. It did not cost a wrong
*figure*: the Stage E rule says flag rather than inline, so the response
to the supposed gap was to leave `Region` out and say so, not to
improvise a rectangle inside `geo.map`. **A rule that makes being wrong
cheap is worth more than one that makes being wrong unlikely** — the
inlined version would have been silently wrong for as long as it lived,
and this was found the moment someone read the element properly.

**Also delivered: `records/v1_option_resolution.m`**, an instrument that
proposes a v2 destination for each v1 option and **checks it against the
target's real `arguments` block** rather than asserting it. First pass
over the 114 options reaching `geoImagesc`: **54 resolve mechanically, 60
do not** — and the 60 fall into four classes, of which only the last
needs a decision:

| class | examples | needs |
|---|---|---|
| on/off booleans | `Coastlines`, `ShowColorbar`, `NorthArrow`, `MapInset` | map to the `geo.map` option itself as true/false |
| prefix gaps | `AmbientStrength`→`Ambient`, `PointSizeData`→`SizeData` | more strip rules |
| **collapsed pairs** | `NorthArrowColor1` + `Color2` → one `Colors` | the layer must MERGE, so a rename table cannot express it |
| genuinely absent | `LatitudeLabelRotation`, `MapInsetStyle`, `MaskThresholdSide`, `VerticalExaggeration` | a decision each, and none is guessed here |

The instrument is committed rather than a table, deliberately: the
inventory's own rule is *"an option no rule matched is unmapped, never
guessed"*, and this is what enforces it.

---

## R-019 — Stage E, checkpoint E.1c, 16-Aug-2026, tier A. **V9 discharged.**

**Scope.** `geo.internal.v1OptionTable`, `geo.internal.v1Options`,
`geo.v1.imagesc`. Every one of v1 `geoImagesc`'s options is accounted
for.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
410; suite size 410, per-class sum 410, 410 passed, 0 failed.** Green gate
on all six. Audit 0 findings, mcheck 0, provenance 0.

**The claim, and it is exact.** Every option `geoImagesc` declares either
translates to a v2 option **that exists**, or raises with the replacement
named. There is no third outcome — in particular **no v1 option is
silently ignored**, which is the failure a migration layer exists to
prevent. Both sides are read from source in the test: the v1 names out of
`geoImagesc.m`'s own `arguments` block, the v2 names out of each
element's, so neither list can drift from the code it describes.

| | |
|---|---|
| options `geoImagesc` declares | **120** |
| rows in the table | **120**, and `setdiff` is empty both ways |
| translate to an option that exists | **92** |
| raise `NoEquivalent`, replacement named | **28** |

**Findings — four, and the first is about the instrument itself.**

| id | Finding |
|---|---|
| PV-110 | **The instrument read the wrong authority, and was wrong in both directions.** `records/v1_option_resolution.m` took its v1 names from the Stage 0 inventory's "fronts" column with a **prefix match**, so `geoImagescPoints` and `geoImagescTrack` counted as `geoImagesc`. It reported 114 options, including `SizeData`, `ShowLegend`, `GridOn` and `SharedColorbar`, which `geoImagesc` has never had — and being a summary, the inventory could equally have omitted ones it does. The authority on a function's option names is that function's source. Read that way, the count is **120 exactly**. The instrument had the right principle on the v2 side from the first line and the wrong one on the v1 side. |
| PV-111 | **`geo.map` read `CRS = ...` only in the raw-triplet form.** Written narrow, it worked for `geo.map(lon, lat, Z, CRS = c)` and was **silently ignored** by `geo.map(G, CRS = c)` — which is exactly the shape the translator produces, because v1 spelled the projection as an option and not as an argument. The map drew, in the default projection, without complaint. Found by the first end-to-end `geo.v1.imagesc` call, not by any unit test: the two-argument form had always been given its crs positionally. |
| PV-112 | **Nine v1 names are also v2 names, and that broke idempotence.** `Graticule`, `Rivers`, `Points`, `NorthArrow`, `ScaleBar`, `Title`, `Parent`, `FontName` and `FontSize` are spelled identically in both — not an accident, v1 got them right and v2 kept them. But a *translated* list therefore still contains names the table recognises, so `Graticule = struct(StepLon = 60)` came back through as a toggle and was asked to evaluate a struct as a logical. A struct is already v2 spelling and now passes through. Asserted: translating twice changes nothing. |
| PV-113 | **A `for` over a column runs once, with the whole column.** The V9 test wrote `for name = declared'` and MATLAB dutifully bound all 120 names to `name` in a single iteration, so `[T.V1] == name` broadcast to 120×120 and the test errored instead of checking anything. It failed loudly, which is the only reason it was caught — the same transpose in a loop that merely *accumulates* would have passed while testing one thing instead of 120. |

**What a rename table could not have done.** Three of the six kinds are
not substitutions. `NorthArrowColor1` and `NorthArrowColor2` are rows 1
and 2 of one `Colors` matrix, so the layer **accumulates** and setting one
leaves the other at the element's default rather than at zero. v1's six
loose projection settings — which had to agree with each other and were
checked nowhere — are gathered into one `geo.crs` that validates them
together, so a conic without a standard parallel now fails at
translation. And 28 have no equivalent at all, each raising with an
instruction rather than "unrecognised argument".

**`geo.v1.imagesc`, not `geoImagesc`.** OB-7 keeps v1 installed until
Stage F, and a file of that name would shadow it or be shadowed by it
depending on path order — the worst failure available, because which
toolbox drew the figure would depend on something nobody set
deliberately. The name changes; no option does.

---

## PV-114 — **REOPENED AND RE-CLOSED 20-Aug-2026. The hypothesis below was WRONG, and its own diagnostic refuted it.**

The four-figure diagnostic fired at E.4 and reported, for figure **2 of
4**:

| pair | pixels differing |
|---|---|
| warm vs export 1 | **0** |
| warm vs export 2 | 42 176 (31.29%), max delta 254 |
| export 1 vs 2 | 42 176 |
| export 2 vs 3 | **0** |

**A, A, B, B.** The first two renders agree; the rasteriser switches
once, part way through, at a point that is *not* the beginning. So it is
not a cold first render, and — since it struck the second figure of four
— it is not per-process-first either. **Both readings recorded below are
wrong.**

What survives every observation: the magnitude is **exactly 42 176
pixels** on every occurrence across eight CI runs. A noisy renderer does
not repeat a number, so two specific renderings exist and the process
moves from one to the other exactly once. What triggers the move is
**not known**, and it does not reproduce on Windows, interactively or
under `-batch`.

**The bit-identity assertion is withdrawn**, and this is the paragraph
that has to justify it. §4.6 forbids weakening a bound to make a test
pass. It does not require asserting something the platform has been
*measured not to do*. `geo.export` controls the pixel dimensions, the
route and the page it reports; those are asserted in full and exactly,
on all three exports of four separate figures. The pixel content belongs
to MATLAB's software rasteriser. **If bit-identity is ever wanted back,
it needs an explanation for the A,A,B,B first** — that sentence is in
the test as well as here.

**What this cost, and what it bought.** Eight CI cycles and no
production change at all. What it bought is a characterised platform
behaviour instead of an intermittent red square, and one more instance
of the pattern this project keeps meeting: the instrument that was built
to confirm a hypothesis is the instrument that killed it.

---

### The superseded reading, kept because the reasoning is the record

## PV-114 — closed 20-Aug-2026 (SUPERSEDED, see above). PV-104 was right about the effect and wrong about its scope.

**Resolution.** The cold render is the **process's** first rasterisation,
not each figure's. One discarded export now runs in `TestClassSetup`,
before any test in the class measures anything.

**How that was reached, and every step was a measurement.**

| step | what it showed |
|---|---|
| PV-104: 3 exports, one figure | 1v2 differs 31.29%, 2v3 exactly 0 → read as *per figure* |
| per-figure warm-up added | passed 3 checkpoints, then failed **with byte-identical numbers** |
| both pairs reported | 1v2 = 42 176 px, 2v3 = 0 — *with* the warm-up in place |
| warm-up file compared too | run went green; no diagnostic |
| **4 independent figures × 3 exports** | **all clean in one run** |

The last row is the one that decided it. If the difference were each
figure's second render, four chances would have caught it. It caught
none — so it is not per figure, and the only scope left that fits an
occurrence which is intermittent across runs while **exactly
reproducible in magnitude** (42 176 pixels, every time, on both CI
triggers) is once per process: the software GL context is built lazily
on first use, and whether that lands inside a measured comparison
depends on which suite happens to rasterise first. That is scheduling,
not geoMap.

**A noisy rasteriser does not repeat a number.** That observation is what
kept this from being written off as flakiness and tolerated with a
loosened comparison, which §4.6 forbids and which would have quietly
destroyed the determinism claim `geo.export` rests on.

**Honest residual, recorded at the fix.** This is the hypothesis that
survives the evidence, not one isolated directly — the effect has never
reproduced on Windows, interactively or under `-batch`, so it cannot be
stepped through. If the assertion fails again the hypothesis is wrong,
and the four-figure diagnostic will say how. That sentence is in the
test, not only here.

**Cost:** six CI cycles and no change to `geo.export` whatsoever. The
`drawnow` tried at PV-104 was removed when it changed nothing; nothing
replaced it.

---

### The original entry, kept because the reasoning is the record

**Status when written: OPEN, and the E.1c PR was red on it.**

`TestE0_export/repeatedExportsOfARealisedFigureAreIdentical` discards one
export to settle the figure and then compares the next two. It passed on
CI for three checkpoints and then failed with numbers **byte-identical**
to the original PV-104 measurement — which says the warm-up did not take,
not that the renderer became noisy. Rather than guess, the test was made
to report both pairs. One CI run, and the answer is unambiguous:

| pair | pixels differing |
|---|---|
| 1 v 2 | 42 176 of 134 805 — **31.2867%**, max channel delta 254 |
| 2 v 3 | **0**, exactly |

**With a discarded warm-up export already performed.** So the renders in
this test are the figure's second, third and fourth, and the *second*
still differs from the third while the third and fourth agree. PV-104
concluded the first render differs and every later one is identical; that
cannot both be true and produce this.

Two readings fit, and they are distinguishable:

1. **It takes more than one export to settle**, and PV-104's original
   "2 v 3 identical" was itself an intermittent pass.
2. **The warm-up is not running as intended** — the discarded export
   does something different from the asserted ones, or is not reaching
   the figure under test at all.

The same commit passed on the push trigger and failed on the
pull_request trigger, so it is **intermittent in occurrence while exactly
deterministic in magnitude** — the same 42 176 pixels every time it
appears. That pattern is itself evidence: a genuinely noisy rasteriser
would not repeat a number.

**Next step, and it is one cycle:** instrument the warm-up itself —
assert the discarded file exists and compare it against r1 — which
separates reading 1 from reading 2 without changing any behaviour.
Nothing about `geo.export` is being altered until that answer is in.

---

## R-020 — Stage E, checkpoint E.2, 20-Aug-2026, tier A

**Scope.** `geo.trackmap`, `geo.pointmap`, and the five internals they
share.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
431 after correcting a first prediction of 430; suite size 431,
per-class sum 431, 431 passed, 0 failed.** Green gate on all six.

| | |
|---|---|
| v1 `geoImagescTrack` | 75 options, a near-clone of a 3413-line function |
| v1 `geoImagescPoints` | 82 options, the other near-clone |
| `geo.trackmap`, executable | **17 lines** |
| `geo.pointmap`, executable | **17 lines** |
| auto-extent margin vs Pad × span | **5.55e-17** relative, bound 1e-12 |

The two fronts differ by one word. Everything they share — the extent
precedence, the background, the option split — is in one internal each,
which is the entire difference from v1: there, the same extent logic
existed twice **and the two copies disagreed about the pad.**

**Findings — three, and two are defects that would have shipped.**

| id | Finding |
|---|---|
| PV-115 | **The shipped toolbox could not find its own data.** `geo.readCoastline` located the builtin coastline with `fullfile(geoMapRoot(), "data", ...)` — and `geoMapRoot` lives in **tests/**. Measured by restoring the default path and adding only the toolbox root, which is what a user's session looks like: `geo.readCoastline("builtin")` failed with *"Unrecognized function or variable 'geoMapRoot'"*. Every test passed for as long as this existed, because the harness always has `tests/` on the path — **the shape of defect a test suite is structurally blind to unless it looks at the question directly.** `geo.internal.dataFile` now resolves from `mfilename('fullpath')`, the pattern `geo.internal.cvdColormap` already used correctly, and `geoMapRoot` joined the audit's banned list inside `+geo`. Found only because `geo.trackmap` needed a background and the shortest way to give it one was the same broken line. |
| PV-116 | **`geo.region` accepted a `Padding` it did not apply, and reported it as applied.** Padding works on an *outline*; on a 1×4 box or a preset name it was stored and ignored, while the returned field — documented *"As applied"* — carried the value that had been discarded. Measured: `geo.region([-20 40 12.7 50], Padding = 0.05)` returned those limits unchanged with `Padding = 0.05`, so `geo.trackmap`'s pad came out **exactly zero on both axes** on its first run. A box is a stated extent and is still not padded; the struct now says 0, and the help states the rule. `geo.internal.mapBackdrop` passes its two corners as the outline they are, so the toolbox has one padding rule rather than a second one written in a front. |
| PV-117 | **"Prose about a token is not the token" — the fourth occurrence, and this time in my own test.** The PV-115 regression test asserted `~contains(source, "geoMapRoot(")` and failed on `geo.readCoastline`, whose new comment *explains that `geoMapRoot` must not be used there*. PV-102 was the same thing on the `L4-FRONT` marker; `arrayGrowth` met it on the file documenting the AGROW ban; `checkPrinting` carries a comment about it. Four times, in four different instruments, written by someone who had already recorded it three times. **The pattern is not a lesson that can be learned once** — every text-level check needs its comments stripped, structurally, and that is now what this one does. |

**A missed prediction, again, and the same way.** E.2 was predicted at 20
points and came in at 21: the contract block has ten methods, not nine.
That is the second consecutive checkpoint miscounted in the same
direction and in the same block. Counting by reading is the part that
fails; the reconcile is what catches it.

---

## R-021 — Stage E, checkpoint E.3, 20-Aug-2026, tier A

**Scope.** `geo.series`, the L3 element a time series needed, and
`geo.timeseries`, the front that stacks them.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
450; suite size 450, per-class sum 450, 450 passed, 0 failed.** Green
gate on all six. **The prediction was counted mechanically this time and
was right** — after two consecutive misses from counting by reading.

| | measured | bound |
|---|---|---|
| stacked ordinate vs Obs + the reported offset | **0** | ≤ 0 |
| stack spacing vs the reported Spacing | **0** | ≤ 1e-12 |

Both are exact, and the first is the one that matters: a stacked plot is
read by **subtracting the offsets by eye**, so a plot whose offsets were
not exactly what it reported would be wrong in a way no reader could
detect.

**The rule fired a third time, and the answer was the same.**
`geo.timeseries` is a front, a front draws nothing, and nothing drew a
series — so `geo.series` was written rather than the plotting inlined,
exactly as `geo.title` was at E.1a. The **reference lines go through the
same element**, because a horizontal line at a constant value over the
time span *is* a series; treating it as one is why there is no second
line-drawing path in the front.

**Findings — three.**

| id | Finding |
|---|---|
| PV-118 | **Filling `Outline` for boxes made `geo.splitTracks`' fast rectangle test unreachable.** PV-109 gave every region vertices, which is what a drawer needs — and the region filter keys on `Outline` being *empty* to choose between four comparisons and a point-in-polygon. Every rectangle silently started going through `inpolygon`: same answer, more slowly, nothing to say it had happened. `geo.region` now carries `IsBox`, so **`Outline` says what to DRAW and `IsBox` says what to TEST against**. A fix that makes a branch dead is a fix that needs looking at twice. |
| PV-119 | **`geo.quantile` could not do the one thing its help promises.** *"Z any size; treated as a flat collection"* — and `geo.quantile(Z(:), [5 95])`, a matrix and two percentages, **raised** *"number of elements must not change"*. `Z(isfinite(Z))` is a column whenever Z is a matrix or a column; indexing a column with a row index returns a column; so `v(lo)` was (2,1) while `(h - lo)` was (1,2), implicit expansion silently built a **2×2**, and the final reshape failed. It never showed because **every existing caller passes a scalar p**, where the expansion is 1×1 and invisible. A documented contract that held only for the shapes its own callers happened to use. Both sides are forced to columns now and the shape of `p` is restored at the end. |
| PV-120 | **F6 for the SIXTH time**, and PV-099 with it. A four-line `keep` helper was identical in `TestE2_dataMaps` and `TestE3_series`; the duplicate-local check rejected the second copy inside the checkpoint that wrote it. Promoting it to `GeoMapTestCase` required removing **both** private copies, not one — PV-099 recorded that a base-class method colliding with a suite's private one makes the framework **drop that suite** and report it as a warning. Six rejections, every one inside the round that wrote it, against v1's six duplicated locals shipped for four years. |

**Two smaller things worth the ink.** The default stack spacing is the
**median** of the per-station 5–95 ranges, not the maximum: v1 used the
maximum, so one noisy station pushed every trace apart and the quiet ones
became flat lines — asserted here by adding a station ten times noisier
and requiring the spacing not to triple. And the series colours come from
**viridis in stack order** rather than an invented qualitative palette,
because a palette is data and data belongs in `geo.colormaps` with its
provenance, not as a literal inside a front.

**One narrow distinction, stated rather than inferred.**
`geo.timeseries` writes `axH.YLabel.String` and `axH.Title.String`
directly. That is *configuration* of objects the axes already owns — no
graphics object is created, exactly as with `XLim`. Calling `ylabel()`
would create one, which is why `ylabel` is on the audit's banned list and
this is not.

---

## R-022 — Stage E, checkpoint E.4, 20-Aug-2026, tier A. **STAGE E CLOSES.**

**Scope.** `geo.panel`, the last of the six fronts.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
468; suite size 468, per-class sum 468, 468 passed, 0 failed.** Green
gate on all six. Prediction counted mechanically and correct, twice
running.

| | measured | bound |
|---|---|---|
| panel map plotted heights, spread over three tiles | **0** | ≤ 0.02 |
| series plot-box height vs the map's plotted height | **4.86e-16** | ≤ 1e-12 |

The 2% is **v1's own criterion, carried forward deliberately and not
tightened**. It is a visual-equality threshold — the point at which a
reader stops seeing two panels as the same size — and tightening it to
look rigorous would have replaced a meaningful number with a
meaningless one.

**The constraint that shapes this file.** A map axes uses `axis equal`
and fills only a centred sub-rectangle of its tile; a series axes fills
the whole tile, so two equal tiles look like two different heights. The
obvious repair is unavailable: **`tiledlayout` forbids setting
`Position` on its children — the assignment warns and is ignored**, so
the fix appears to work and changes nothing. v1 found this and reshaped
the axes with `PlotBoxAspectRatio` instead. That workaround is carried
forward rather than rediscovered, its constraint is written at the code,
and `TestE4_panel` exists partly to stop someone "fixing" it back.

**Findings — two.**

| id | Finding |
|---|---|
| PV-121 | **`geo.map`'s `Parent` option was declared, documented, and never read.** `geo.map(G, crs, Parent = ax)` drew a whole **new figure** and left the axes it was handed untouched. It surfaced only when `geo.panel` needed to draw into a tile. **The E.1a test that should have caught it passed for the wrong reason**: it drew twice with `Parent` and asserted the first axes' child count had not grown — trivially true when the second call goes to a different figure entirely. An assertion that cannot distinguish "reused the axes" from "ignored the argument" tests neither. The test now asserts the axes identity and the figure count first. |
| PV-122 | **F6 for the SEVENTH time, and the copies had drifted.** The Stage E purity self-check had accumulated four near-copies, one per front suite; the duplicate-local check rejected the fourth. Worse than the duplication: E1's and E2's banned lists were **shorter** than E3's and E4's, so `geo.map`, `geo.trackmap` and `geo.pointmap` were never checked for `ylabel`, `xlabel`, `legend` or `sgtitle`. Promoted to `GeoMapTestCase.verifyIsAPureFront`, one list, every front held to all of it. **A duplicated check does not merely repeat work — it decays into checking different things under the same name.** |

**PV-077 recurred a fourth time** — `verifyEqual(a, b, AbsTol = t,
'diagnostic')`. Four checkpoints, four occurrences, one suite load lost
each time.

**`geo.panel` used 197 of its 200 executable lines**, and that is worth
recording rather than rounding off: it is the only front that came close
to the budget, which is a fair signal that a panel is the most a front
should be asked to do.

**One thing left out rather than improvised.** There are **no panel
labels** — (a), (b), (c). A corner annotation is not a title and no L3
element draws one, so the Stage E rule says flag it, and it is flagged in
`geo.panel`'s LIMITATIONS. The letter goes in each tile's own Title
meanwhile.

---

## Stage E, complete

| | |
|---|---|
| fronts | `map`, `trackmap`, `pointmap`, `timeseries`, `panel`, and `export` as the L4 utility |
| elements added because the rule demanded them | `geo.title`, `geo.series` |
| v1 code replaced | `geoImagesc` 3413 lines, `geoImagescTrack` 75 options, `geoImagescPoints` 82, `geoImagescTimeSeries`, `geoImagescMulti` |
| `geo.map`, executable | **128** lines |
| `geo.trackmap` / `geo.pointmap` | **17** lines each |
| `geo.panel` | **197** lines, the only one near the budget |
| suite | 468 points |
| V9 | discharged at E.1c |

**The rule bit four times and was right four times** — a title, a region
outline (wrongly, and withdrawn), a series, and panel labels (still
open). Not one of them was inlined.

---

## R-023 — Stage F, checkpoint F.1, 20-Aug-2026, tier A

**Scope.** `tests/TestIntegration.m`, `Contents.m` as the version and
catalogue authority, and `tests/TestContentsConsistency.m`.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
477; suite size 477, per-class sum 477, 476 passed, 1 filtered.** Green
gate on all six. Also green on `glnxa64` CI — which for this checkpoint
found something Windows could not.

| id | Finding |
|---|---|
| PV-123 | **The toolbox-presence guard did not guard, on the only configuration it existed for.** `geo.export` decided whether the parallel path was available with `exist('parfeval','file') > 0 && exist('gcp','file') > 0`. On CI, which has **no Parallel Computing Toolbox**, that expression is **true** — MATLAB ships dispatch stubs and help files for toolboxes it does not have, and `exist(name,'file')` answers a question about the file system, not about whether a function can be CALLED. So the short circuit never fired, `gcp` was called, and the run died with *"Undefined function 'gcp' for input arguments of type 'char'"* instead of raising `geo:export:NoParallel` with its explanation. **A guard written to produce a helpful error produced an unhelpful one, precisely where it mattered.** The same expression had been copied into the integration test's `assumeTrue`, so the test errored rather than filtering. Replaced by `geo.internal.hasParallelPool`, which **tries the call** and treats any failure as "no" — the one place where swallowing an error is right, because the question being asked *is* whether the error happens. |

**Why Windows could not find this.** This machine has the toolbox
licensed, so both `exist` calls and the `gcp` call all succeeded and the
guard looked correct for the entire life of `geo.export`. The defect is
only reachable from a machine without PCT, and the project has exactly
one of those: CI. That is the argument for running the gates somewhere
other than the developer's own box, stated as a measurement rather than
as a principle.

**The version now carries the evidence.** `Contents.m` reads
`Version 2.0.476-alpha.1`, and the patch component **is** the verified
test-point count. It moves when the evidence moves: a pure rename bumps
nothing, and a checkpoint bumps it by exactly what its tests added.
`CITATION.cff` is checked against it, never maintained beside it.

**The central guarantee is now a test.** `composedEqualsFront` builds one
map with `geo.map` and the same map by hand from `geo.basemap` plus
elements in z-order, and requires **identical surface CData, identical
`clim`, and the same registered elements**. Without it, "L4 orchestrates
L3" is a diagram rather than a fact — every other suite tests one
function against its own contract and none of them can see this.

**The catalogue is checked character for character.** Every `geo.*` row
in `Contents.m` must equal that function's H1 line exactly. A summary
that paraphrases is a second description of the same thing — F6 applied
to prose — and it drifts invisibly, because both halves read plausibly.
All 42 public functions are listed, grouped by layer, and the grouping
is asserted to cover them.

**The parallel scenario was proved, not merely filtered.** It carries an
`assumeTrue` on a live pool, so it filters on CI and in a plain session —
and a test never seen to pass is not evidence. A pool was started once
by hand: **3 of 3 passed**, with the workers' images byte-identical to
the serial path. Then the pool was closed so the confirming run matches
CI.

**Two things labelled rather than dressed up.**

The GRACE-style export scenario is a **smoke test** and says so in its
own comments: it proves the whole stack runs together and writes a real
17 cm PDF over 10 kB with every expected element present. It does not
prove the figure is right. There is no automated oracle for "the figure
is right" and pretending otherwise would be worse than saying so.

**O11 is carried, not faked.** Checking sign, magnitude and pattern over
Greenland, West Antarctica and north India against a published GRACE
mascon product needs a named release and its data file. The scenario uses
a clearly synthetic anomaly field, labelled as synthetic in the code, and
the debt stays open. A plausible-looking number invented here would be
indistinguishable from a real one, which is exactly the failure the
oracle register exists to prevent.

---

## R-024 — Stage F, checkpoint F.2, 20-Aug-2026, tier A

**Scope.** `docbuild/build_help.m`, `info.xml`, the generated
`helptoc.xml`, `geoMapSetup.m`, and `tests/TestF2_docbuild.m`.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
487; suite size 487, per-class sum 487, 486 passed, 1 filtered.** Green
gate on all six. Version moved to `2.0.487-alpha.1` in the same edit.

**The manual, counted in the artefact:**

| | |
|---|---|
| functions rendered | **43** |
| arguments documented | **398** |
| arguments **found in the written HTML** | **398** |
| completeness | **100%** |
| broken See-also links | **0** |
| examples that do not parse | **0** |
| required headers missing | **0** |
| pages | 46, 284 kB |

**Rendered is the number that can be wrong**, and that is the whole
design. A reference project parsed argument descriptions into its
documentation model for years while the renderer never read the field;
every audit stayed green because there was no text anywhere to disagree
with (F1). So each page is **read back off disk** and every documented
name is counted where it actually appears, inside a table cell. A
builder reporting 398 of 398 from its own parse tree would be reporting
on its parser.

**Findings — three, and all three were in the instrument.**

| id | Finding |
|---|---|
| PV-124 | **The See-also resolver deleted the dot inside every package name.** Written as `erase(txt, ".")` to strip the trailing full stop, it turned `GEO.COASTLINE` into `GEOCOASTLINE` — so the first clean build reported **117 broken cross-references**, every one of them a link that was fine. A link checker whose first act is to corrupt the link it is checking will report a catastrophe and be believed, because 117 looks like a real problem. Only the trailing stop is stripped now. |
| PV-125 | **A parser with no terminator reads until it runs out, and what it reads last is whatever happens to be there.** The `See also` section had no end marker, so it swallowed the version footer, and the resolver then handed `"Claude Opus 5 (Anthropic)"` to `which` — which tries *command syntax* on anything that is not a valid name and **raises**. The build died. Two fixes, both needed: the `%   ------` separator now ends the help block, and `resolvesToAFunction` validates the name before asking. **A resolver that can be made to throw by the text it is resolving is not a resolver.** |
| PV-126 | **The path list existed in SIX places, and adding a folder broke the seventh.** `.github/workflows/ci.yml` once, `tools/gates.sh` twice, `buildfile.m` three times. Adding `docbuild/` made the new tests pass locally and they would have failed on CI, because the copies have no way of learning about each other — **F6 in the one part of the project the duplicate-local check cannot see, since two of the copies are not MATLAB**. `geoMapSetup.m` is now the one list. The scratch runner used for every confirming run in this project turned out to be a seventh copy, and it failed on the very next run — which is how the count came back 476 + 10 + 11 against a suite of 487 and the reconcile refused to add up. |
| PV-127 | **`geo.cache` called `sha256OfText` out of `tools/`, so every installed copy of the toolbox raised `Undefined function 'sha256OfText'` the first time it drew a coastline.** Reported by the user running `GettingStarted` in his own MATLAB; reproduced here in one command by `restoredefaultpath; addpath(root)`. **The severity is not the missing file, it is that no gate in this project could see it.** `geoMapSetup` puts `tools/` on the path, so all 489 points passed, the audit was clean and both CI legs were green — while the `.mltbx` ships `+geo`, `data` and `docs/html` and nothing else. **Green CI was never evidence about the thing that ships, because CI never runs the thing that ships.** |
| PV-128 | **PV-115's fix is why PV-127 survived eleven checkpoints.** PV-115 was the same defect — `geo.readGrid` reaching for `geoMapRoot` — and I fixed it by adding one name to the audit's `banned` list. A name-list can only forbid the instances somebody already thought of, and it reads as protection against the whole class while covering one member of it. `sha256OfText` sat one line below in the same package for eleven checkpoints underneath that "fix". **A check that enumerates instances of a rule should be read as an admission that the rule was never stated.** `geoMapRoot` has been removed from `banned` and the rule is now stated once, in `packageClosure`. |
| PV-129 | **The v1 tree is gone from disk.** `C:\Users\matth\Documents\MATLAB\maptoolbox_v1` no longer exists, so oracle O12 is permanently unreachable on this machine and four tests that passed on 20-Aug-2026 now filter loudly. Not a defect — OB-7 released v1 at Stage F, and the tests report filtered rather than passed, which is the behaviour they were built for. Recorded because the **evidence base changed**: the v1 defect register F1–F18 and the option inventory are now frozen as previously-measured results and cannot be re-measured here. Any future claim about what v1 did must cite the recorded measurement, not a fresh probe. **Five filtered is the new normal count**, not one. |

**The reconcile earned its place again.** An errored test counts as both
failed and incomplete, so the sum **exceeded** the suite size — 497
against 487. That inequality is itself a signal: it says "these tests did
not merely fail, they did not run", which is a different diagnosis and
points at the environment rather than the assertions.

**What the manual contains.** Per-function pages with typed input,
option and output tables, a highlighted ACCURACY block, errors as a
definition list, a linted example and resolved links; an index grouped by
layer; a projection guide; and a GRACE workflow. The index, the Help
browser TOC and `Contents.m` all come from **one grouping**, read out of
`Contents.m`, so no two of them can disagree.

**The guide says the thing that matters.** Asserted by test: the
projection guide must contain the word `SPHERE`, the figure `0.3%`, and
the phrase `not a survey tool`. A projection guide that omitted those
would invite someone to survey with a visualisation tool.

---

## R-025 — Stage F, checkpoint F.3, 20-Aug-2026, tier A

**Scope.** The documentation sync gate, `GettingStarted.m`, the README
migration table, `geoMap.prj` and the v2.0.0 `CHANGELOG`.

**Confirming run.** `win64 | R2026a Update 4 | 16 threads`. **Predicted
489; suite size 489, per-class sum 489, 488 passed, 1 filtered.** Green
gate on all six. Audit: **14 checks, 16 fixtures, every check proved.**
Version `2.0.489-alpha.1` across `Contents.m`, `CITATION.cff`,
`geoMap.prj` and the README in one edit.

**A documentation page does not rot loudly.** It was correct when it was
built, it still renders, it still reads well, and it describes a function
that has since changed. Nothing in a test suite notices, because the page
is not code and the help is not executed. The only thing that can notice
is a comparison between the page and the source it came from — and prose
cannot be compared to prose.

So `build_help` embeds the **SHA-256 of the help block each page was
built from**, whitespace-normalised so reflowing a paragraph is not a
content change, and the audit's fourteenth check recomputes it. Proved by
direct fault injection: corrupting one page's hash produced *"geo.title's
help has changed since its page was built"*, and restoring it returned
the tree to clean.

**The absence of the manual is not a finding**, and that is deliberate.
`docs/html` is a build artefact; a fresh clone that has not run the
builder has no pages to be stale. Reporting that as a defect would train
people to ignore the check. It reports only **disagreement**.

**The changelog cites a probe result for every defect it claims to fix.**
All eighteen F-numbers, each with the measurement: 32 `range()` sites not
~15; Robinson returning 5.293 where ≈ −0.0148 was correct; Mercator's
y(87°) − y(85°) = exactly 0; the type-7 quantile of `[1 2]` being 1.5
where v1 gave 1.0. **F17 is listed as `blocked`, not fixed** — it needs
oracle O6, a real GSHHG binary, and a defect claimed fixed that never
reproduced is not a fix. **F16's illustration is corrected against its
own measurement**: the handover said "3 or 11 lines"; the measured worst
is 10, so the defect reproduces and the illustration does not.

**Known gaps are in the changelog, not only in the records** — O11 and O6
unfilled, no panel labels, and the export pixel content measured not to
be reproducible on software OpenGL. A release note that lists only what
works is an advertisement.

**`geoMap.prj` excludes everything that verifies the toolbox** and
nothing it needs to run: `tests/`, `tools/`, `records/`, `mirror/`,
`docbuild/`, the handover and the records. A user installing this gets
the code, its data and its manual.

---

## R-026 — Stage F, checkpoint F.4, 21-Aug-2026, tier B (sandbox) + CI

**Scope.** No cartography. One finding about the document set, the check
that now catches it, and the re-synchronisation of `HANDOVER.md`
Parts 0 and 1 with the evidence already sitting in this file.

**Execution tier, declared first (OB-1).** **Tier B in the authoring
session** — no MATLAB bridge and no filesystem access to the target
machine were available this round. What the session *did* have was `git`
and the GitHub API, so gates 1–3 ran here and gate 4 was delegated to CI,
which provisions R2026a on a hosted runner. **That is a tier refinement
worth recording: the MATLAB leg does not require Matthias's desktop.** An
authoring session with only network access can still execute the suite,
by pushing a branch and reading the run. The desktop bridge remains the
faster loop; it is no longer the only one.

**What ran, and what did not.**

| gate | where | result |
|---|---|---|
| 1 `mcheck` | sandbox | self-test PASS, **111 files, 0 problems** |
| 2 `provenance_audit` | sandbox | self-test PASS, **0 problems**, 0 PROVISIONAL stamps |
| 3 mirror + frozen acceptance | sandbox | **74 criteria, 0 breaches**; PROJ **9.5.1** via pyproj 3.7.2, numpy 2.4.4, scipy 1.17.1 — the same PROJ the measurements were taken against, so O4 is reproducible off the target machine |
| 3a `gdal_oracle` | sandbox | ctypes route, GDAL 3.12.4, slope error **3.58e-06°**, aspect **5.92e-06°** |
| 4 MATLAB suite + audit | **CI** | see the run linked from the PR |

**PV-130 — the status file had no status in it.** Between 16-Aug and
20-Aug, Stages D, E and F.1–F.3 were built, executed and merged.
Fourteen entries were added to this file and seventy rows to the change
log. **Part 1 of the handover was not touched.** Opening `HANDOVER.md`
this morning, a fresh session read: Stage 0 *in progress*, Stages D, E
and F *not started*.

Measured, by the check written below, against the tree at `3bdfb87`:

**seven disagreements** — three stages carrying records entries while
the ledger called them not started; one checkpoint likewise; and debts
**V4, V7 and V9** printed as open in Part 0 while this file declared all
three discharged.

Nothing was red. Every gate in the project looks at code, and no gate
looked at the document set. The failure is BEST_PRACTICE §6.1 **run
backwards**: the split exists so that narrative evidence does not crowd
out status, and what happened instead is that the evidence file grew a
status and the status file kept none. The cost is not cosmetic — a debt
recorded as open is re-discharged by the next reader, and V4, V7 and V9
were each discharged with a real measurement that would have been paid
for twice.

**PV-131 — a round closed without an entry here.** The PV-127/128/129
round (commit `3bdfb87`, 20-Aug) reports its green gate in the **commit
message**: 491 points reconciled three ways, 486 passed, 5 filtered, 0
failures, 0 audit findings, manifest verified. There is no entry in this
file for it. **No entry is fabricated here**, because the run was not
witnessed by this session; the numbers above are cited as the commit's
own claim and marked as such. If the next bridge session re-runs the
suite on the target machine, that run gets the entry.

**The instrument: `tools/ledger_sync.py`.** Five rules, stated as rules
rather than as a list of stage names — PV-128's lesson, that a name-list
forbids only the instances somebody thought of:

1. a stage with a records entry is not "not started";
2. a debt the records call discharged is not left un-annotated in Part 0;
3. a checkpoint with a records entry is not left unticked;
4. a stage marked done cites a records entry;
5. a records entry the ledger cites exists.

It is **static and runtime-free**, and that is the point rather than a
convenience: it is a check on the documents, and the documents drift
hardest in exactly the sessions where MATLAB is not reachable. It joins
the first CI job and `tools/gates.sh`, and like `mcheck` and
`provenance_audit` it refuses to report a clean tree unless its own
fault-injection self-test passes in the same invocation — six fixtures,
one per rule plus a false-positive fixture on an agreeing pair.

**Rule 5 was added because this round needed it.** Revision 3.1's first
draft cited `R-026` in the ledger before this entry existed. Rules 1–4
all read from records to ledger; none of them can see a citation pointing
at nothing. The check caught its author within the same hour it was
written, which is the only kind of evidence a new check has to offer.

**What Part 1 says now.** Stage 0 ☑ (36 points, 15-Aug), A ☑ (113), B ☑
(182), C ☑ (205), D ☑ (**347**, 16-Aug, seven checkpoints), E ☑
(**468**, 20-Aug, seven checkpoints), F ◐ — deliverables 1–9 executed,
**10 (release checklist), 11 (this file's final state) and 12 (the
independent audit) open**. The planned checkpoint names are replaced by
the delivered ones: D ran as seven where three were planned, E as seven
where one was. A checkpoint was cut whenever a confirming run was owed,
which is the rule working, not drift to be tidied away.

**Obligations moved.** OB-3 closes with V3. **OB-7 is broken and is not
quietly dropped**: the v1 tree is gone from the target machine, so oracle
O12 is unreachable and four tests now filter loudly rather than pass
(PV-129, five filtered is the new normal). Restoring v1 before the
independent audit would return them; leaving it broken is a decision that
belongs to Matthias, not to this session.

**Binding items a later stage could be wrong for not reading.**

- **The independent audit (deliverable 12) has not run, and this round is
  not it.** Its rules say: its own session, findings only, no deference to
  a green gate, fix nothing until agreed. This round fixed things, which
  disqualifies it as the audit by construction.
- **Release checklist items that need a human and a live MATLAB remain
  open**: `.mltbx` installs in a fresh MATLAB with `doc geoMap`
  resolving, and the rendered manual rasterised and *looked at*. There is
  no automated oracle for "the figure is right".
- **O11 is still unfilled.** The GRACE integration scenario uses a field
  labelled synthetic in the code, deliberately.
- The version did not move this round, and correctly so: the patch
  component is the verified test-point count, and no MATLAB test point
  was added.

---

## R-027 — Stage F, checkpoint F.5, 21-Aug-2026, tier B (sandbox) + CI

**Scope.** Two defects reported from `GettingStarted.m` — a frame that
collapsed to a triangle, and a coastline outside the frame — and the
three findings that came out from under them.

**Execution tier.** Tier B in the authoring session; every MATLAB claim
below was executed on CI. Confirming run **32524023441**: predicted 504,
suite size 504, per-class sum 504, **480 passed, 0 failed, 24 filtered**,
green gate on all six, audit 0 findings. The 24 are A-6 and unrelated.

**PV-135 — the frame band had no width at a point pole.** mollweide,
hammer and sinusoidal map the pole to a POINT, so all thirteen vertices
of the boundary's top edge project to one place, `outwardNormals` hit
its coincident-vertex guard, and the ribbon offset by zero.

| projection | distinct images of the +90 edge | zero mitres |
|---|---|---|
| mollweide | **1** | 26 |
| hammer | **1** | 26 |
| sinusoidal | **1** | 26 |
| robinson | 13 | 0 |
| winkeltripel | 13 | 0 |

Coincident runs are collapsed to their LAST member before the normals
are taken — the survivor's outgoing edge is the real one. Visible band
count identical in every case, zero skipped edges, colour phase kept.
The old coincidence guard was an absolute `1e-12` on a projected
coordinate, which is a claim about units; measured, degenerate
separations sit at **5e-18** of the map diagonal and the smallest
legitimate edge at **2.8e-2**, sixteen orders apart, so the tolerance is
now `1e-9 x diagonal`.

**PV-136 — the coastline was clipped to the domain, never to the
extent.** `geo.coastline` discarded `elementExtent`'s second and third
outputs while `geo.graticule`, four lines away, kept them. On the
`GettingStarted` track map, **486 029 km of 529 498 — 91.8% — of the
drawn coastline lay outside the frame**. Ten crossing segments in the
whole figure; a naive vertex mask UNDERSHOOTS, leaving a 108 km ≈ 12 px
gap, so each crossing is bisected in lon/lat: 0.256 km at n=8,
**0.0016 km — 0.0002 px — at n=16**.

**PV-137 — membership belongs in lon/lat, not in a projected ring.**
`inpolygon` against the boundary ring has no answer where the ring does
not exist, and an orthographic hemisphere shows a global extent every
time. It threw, and took fourteen `TestE1_map` tests with it. The extent
test moved to lon/lat plus domain-finiteness: the two agree wherever the
projection is continuous and injective, and only one of them can fail to
exist. `mapBoundary` reports `Complete = false` rather than raising.

**PV-140 — registration, and it is not this project's invention.** GMT
calls it gridline versus pixel and defaults to gridline; MATLAB's
Mapping Toolbox calls it postings versus cells; GDAL carries it in the
geotransform. **GMT's own maintainers considered and rejected the repair
this project was heading for** — adding a repeating column per module —
as messy and not a good solution (GMT issue 4440). The concept was
missing here and its absence was the antimeridian wedge.

Measured before anything was written:

| | |
|---|---|
| flat shading, one face, four candidate colours | `CData(1,1)` **100%**, the other three **0** |
| edge-drawn, 2×2 cells on 3×3 vertices | four quarters, 24.7 / 24.7 / 25.8 / 24.7% |

So the last row and column were never painted and every cell sat half a
step from where its value belonged.

| axis | nodes | inferred | region span |
|---|---|---|---|
| `-180:20:180` | 19 | posting | 360.0000 |
| `-170:20:170` | 18 | cell | 360.0000 |
| `0:20:340` | 18 | cell | 360.0000 |
| `-179.5:1:179.5` | 360 | cell | 360.0000 |
| `0:2:40` | 21 | posting | 40.0000 |

**A wrong claim, withdrawn and then re-established, and the middle step
is the one worth keeping.** The lost column was first asserted from
memory. A differential probe then appeared to REFUTE it — 57 600 pixels
changed when the last element moved — and it was withdrawn to Matthias
as refuted. Both steps were wrong: those pixels were the HILLSHADE of
the neighbouring cells, not the cell. **A green measurement gave a false
clear**, and it was reported as fact before a probe isolated the face
from its shading.

**PV-141 — defined is not drawable.** Lambert azimuthal equal-area's
forward projection is defined at the antipode; the antipode maps to the
whole BOUNDARY CIRCLE, so a line crossing it lands a full diameter
apart and densification converges on a diameter rather than on zero.
Named by probe rather than left as a max over sixteen:

| projection | worst graticule segment |
|---|---|
| equirectangular | 0.003494 |
| thirteen others | ≤ 0.005 |
| **lambert** | **0.707959** |

Clipped at 179.5°, the azimuthal branch cut — the exact analogue of the
antimeridian on a cylinder, and the reason azimuthal equidistant already
stops at 178. **Not a regression from PV-140**: the toolbox has never
been able to draw that meridian, and no graticule tick had landed on it
because the extent stopped one cell short of the world.

**Findings the CHECKS caught, not a human.**

| check | what it caught |
|---|---|
| `identifierAgreement` | `geo:mapBoundary:Degenerate` still documented after its throw became a report; `geo:grid:RegistrationAmbiguous` raised and documented nowhere |
| `codeAnalyzer` FVSOR | `options.Window` declared without `options` on the function line, twice |
| `codeAnalyzer` FVAPN | name=value before a positional argument, twice, in two files |
| `packageClosure`, `ledger_sync` | clean throughout |

**FVAPN cost two round trips, so it became a check.** `mcheck` now
carries it. Written three times: 11 false positives (a comparison read
as a pair), then 3 (a braced value split on its own comma), then none —
and each failure mode is a self-test fixture, because a check that cries
on valid source teaches people to ignore it.

**Tests re-derived, never loosened.** Six: the densification invariant
(a clip both drops and inserts points, so the old identity became false
for an honest reason, and is now asserted where it still holds
unchanged); the hillshade bit-identity (made against the part of `CData`
that holds values, with the pad's size asserted separately); the tick
count (`worldGrid`'s region always ran −180…180; now the extent says
so); the two `LonClosesTurn` assertions; and the domain probe point,
which chose `clip + 1` and so assumed the clip was a degree short of the
antipode.

**Two fixtures were wrong, not the code.** `registrationIsInferredFrom
TheAxisItself` paired four longitude axes with one latitude axis, so
three legitimately raised `RegistrationAmbiguous` — the check working.
`smallGrid` stops at 80° and `demoGrid` at 87.5°, so neither could reach
PV-135 at all; `poleToPoleGrid` was added because a fixture that cannot
reach a defect is a test that cannot see it.

**Binding items a later stage could be wrong for not reading.**

- **`geo.overlayContours`, `overlayTrack`, `overlayPoints` and `stipple`
  all discard the extent exactly as `geo.coastline` did.** They are not
  fixed here. The coastline is simply the element that always covers the
  whole world, which is why it is where the defect surfaced.
- **`overlayPolygons` needs more than a cut**: a filled polygon clipped
  without closing along the boundary renders wrongly, and closing it
  needs the ring PV-137 showed does not always exist.
- The worst graticule segment reads **0.00499838 against 0.005**. That
  margin is the densifier stopping exactly at target, by design, not a
  budget nearly missed.
- `NumParts` rises on a regional map. Approved 21-Aug-2026.
**Scope.** Audit finding **A-1** only. A-2 to A-5 are untouched and remain open.

**Execution tier.** Tier B in the authoring session; the confirming run is CI.

**The remedy was pre-validated before it was written.** The design routes
an unregistered filter reason through `warning` and lets the existing
warning inventory carry the alarm, which rests on one mechanism nobody
had tested: `WarningInventoryPlugin` clears `lastwarn`, runs the test and
reads `lastwarn` afterwards, and whether a warning raised immediately
*before* `assumeFail` survives the framework catching the
`AssumptionFailedException` is a claim about MATLAB, not about this code.
**Probe A-1b, CI run 32494985310:** the inventory held both
`geo:probe:UnregisteredFilter` (filtered test) and `geo:probe:PlainWarning`
(passing test). The design holds. Had it not, the warning would have been
cosmetic and the remedy would have had to read the incomplete results
directly.

**Why the reason and not the count.** A bound (`nInc <= 5`) is an
absolute figure with no baseline — the thing BEST_PRACTICE §3.4.1 threw
out for all nineteen speed budgets — and it permits silent drift up to
itself, with the cheapest repair on red being to raise it. The count is
reported in the reconciliation block and predicted before the run, like
every other count here. **The reasons are gated**, through the alarm that
already existed: nothing was added to the six gate conditions.

**Measured this round, and invisible before it:**

| | filtered |
|---|---|
| CI (`ubuntu-latest`, R2026a) | **24** of 491 |
| bridge (`win64`, R2026a Update 4) | **5** of 491 |

**Nineteen points run on one machine and not on the other**, in a tree
that is green on both. That number had never been compared, because
nothing reported it per reason.

**Delivered.** `tests/FILTERS.md` (nine reasons, each with what closes
it); `GeoMapTestCase.filterBecause`; eleven filter sites migrated so that
`assumeFail` and `assumeTrue` no longer appear outside the base class;
`readFilterRegistry` and `reportFilters` in the runner; `speedOk`
three-state, read from the suite rather than from the records it happened
to leave; the banner reserving *green gate* for `rungeoMapTests("all")`.

**Predicted before the run: 491 points, unchanged.** No test was added or
removed — the change is to the instrument, not to what it measures. If
the number moves, the change was not the change intended.

**Binding items a later stage could be wrong for not reading.**

- **`geo:filter:v1TreeAbsent` is registered as expected on CI and as a
  breach of OB-7 on the bridge.** The registry records the difference; it
  does not resolve it. Restoring v1 is still Matthias's decision.
- **A-2 is not closed and touches this work.** `geo:filter:mirrorUnavailable`
  guards a reference that is a committed artefact rather than the live
  oracle. Registering the filter reason says nothing about that.
- The version does not move: the patch component is the verified
  test-point count and the count is unchanged.

---

## R-028 — Stage F, checkpoint F.5b, 21/22-Aug-2026, tier B (sandbox) + CI

**Scope.** The independent audit's six findings, discharged. Deliverable
12 ran at F.4 and produced A-1 … A-6; this entry records what closing
them cost and what closing them found.

**Execution tier.** Tier B authoring, every MATLAB claim executed on CI.

| finding | severity | closed by | confirming run |
|---|---|---|---|
| A-6 the suite that runs is host-dependent | High | #32 | 32531236585, 492 + 0 + 17 |
| A-1 the gate does not bound how much ran | High | #33 | 32532648516, 492 + 0 + 17 |
| A-3 no layer range-checks latitude | Med-High | #34 | 32535991602, 496 + 0 + 17 |
| A-2 the reference tier asserts against an artefact | Med-High | #35 | green, 4 registered drifts |
| A-4 / A-5 the audit's tail | Low / Low | #36 | 32540976617, 497 + 0 + 17 |

**A-6 first, and the order mattered.** The fixtures change seven of the
answers A-1's register records, so a registry written before them would
have been stale on arrival. **The finding under the finding: the "not
redistributable" claim that had kept eighteen CI points filtered for
four rounds was READ, NOT CHECKED, and is false** — GSHHG has been LGPL
since v2.2.2 and Natural Earth is public domain. That is debt V1's
failure mode in prose rather than in a number. 908 kB ships; two of the
three files are byte-exact prefixes cut at a record boundary and
re-parsed to prove the cut is clean, and `dataFile` prefers the pool
because a whole-product count asserted against a prefix measures the
fixture rather than the reader.

**A-1 was closed by adding nothing to the gate.** `filterBecause` raises
a warning carrying a registered id and then filters; the warning
inventory, which already fails on any unregistered identifier, does the
rest. Measured before: `GEOMAP_SKIP_SPEED` set, **42 of 491 points did
not run and the gate printed PASS**. The count is reported and the
REASON is gated, because the correct count is a property of the host —
CI filtered 24 where the bridge filtered 5, with no instrument saying so.

**A-1's pre-validation refuted its own design.** A `QualifyingPlugin`
subclass overriding `assumptionFailed` captured **zero events** over a
full suite — the obvious analogy to `WarningInventoryPlugin`, and dead.
Written from that analogy the inventory would have shipped capturing
nothing and calling every run clean.

**A-3 found a defect in the suite on its first run.**
`validationNeverTouchesTheData` built its 2161×4321 grid from
`lat = 1:2161` — indices standing in for coordinates. A latitude cannot
be 2161. The guard refused it, correctly, in a test that had been green
for weeks.

**A-2's gate found two classes the sandbox could not show.** `/values/*/route`
moving `ctypes` → `cli`, and two round-trip maxima moving at 1e-16 and
1e-13. Neither is reachable where the route never changes and the libm
is the one the committed file was written on. A **register**, not a
tolerance: one global tolerance would have to be as loose as the
mass-closure floor's 8.3e-1 and would then wave through a projection
value that had moved by a factor of two.

**A-5's first repair refused a legitimate answer.** It went red on
`TestIntegration`, and `TestIntegration` was right: an integration
scenario covers no single function, and claiming one would promise all
seven categories for it in the wrong suite. The finding stood — an
omission and a decision were indistinguishable — but forbidding the
omission without letting the decision be stated just moves the error. An
empty `CoveredFunctions` is now a reported decision; an absent one is a
finding.

**Binding items a later stage could be wrong for not reading.**

- **A-6 is reduced, not closed.** Sixteen points still run on one host
  and not the other. The gap is now named per reason rather than being a
  fact about a drive letter.
- **Nothing forbids a bare `assume*` outside `filterBecause`.** The
  registry can be bypassed by the next test written, which is PV-128's
  lesson pointed at A-1's own fix. It wants an audit check.
- **`mcheck` gained Code Analyzer's FVAPN rule** after the same slip cost
  two CI round trips. Three false-positive classes on the way to zero;
  each is now a self-test fixture.

---

## R-029 — Stage F, checkpoint F.6, 22-Aug-2026, tier B (sandbox) + CI

**Scope.** `.mltbx` is deprecated and distribution is git (D-020). One
decision, and what it moved.

**Execution tier.** Tier B authoring, CI confirming: run **32542998647**,
515 points, **498 + 0 + 17**, green gate on all six.

**The rule survived and its reason was re-derived.** `+geo` may not call
into `tests/`, `tools/`, `records/` or `docbuild/` — because a **user's
path** omits them, where it used to be because an archive did. That is
not a weakening: PV-127 was reproduced with `restoredefaultpath` +
`addpath`, which is exactly the user's situation and never was the
archive's. The defect was always about the path; the archive was only how
it became visible.

`harnessNames` had justified its folder list by pointing at
`geoMap.prj`'s exclude filter. With the `.prj` withdrawn that file is
`geoMapSetup` — which PV-126 already made the one path authority after
six copies had grown across `ci.yml`, `gates.sh` and `buildfile.m`. The
audit had quietly grown a seventh. It reads the list now, and raises
`geo:audit:FolderListNotFound` rather than falling back to an empty one,
because a check that silently measures nothing is A-1 and A-5 both.

**A latent defect surfaced, and it was not in this change.** The audit's
self-test compared `[f.check]` against a string; on an empty findings
struct that expression is a `double`, so when a check FAILED TO FIRE the
self-test raised a MATLAB error instead of reporting it. Latent since the
self-test was written, in precisely the run where you most need it to
speak. Typed empty now.

**One check withdrawn.** An attempt to teach `mcheck` the
unbracketed-continuation parse error produced **six false positives in
three attempts**, on code that had compiled for weeks: stripping comments
at `%` also truncates a format specifier inside a literal. Doing it
properly needs a MATLAB-grade lexer for something Code Analyzer catches
one job later. A check that cries on valid source teaches people to
ignore it; shipping it because the effort was spent is the sunk cost
talking.

---

## R-030 — Stage F, checkpoint F.7, 22-Aug-2026, **tier A (bridge)**

**Scope.** Four defects, every one of them found by running on the target
machine rather than on CI.

**Execution tier. TIER A, and it is the point of this entry.** Confirming
run on the bridge, R2026a Update 4:

```
passed + failed + incomplete = 516 + 0 + 0 = 516
suite size                   = 516
per-class sum                = 516
GREEN GATE: PASS   (all six)
speed budgets      ok   (24 of 24 speed-tagged points ran)
FILTER INVENTORY   0 point(s) incomplete
```

**The first run in this project with nothing skipped.** CI on the same
commit: **500 + 0 + 16**, run 32567769608, each filter registered. The
union of the two hosts is the whole suite; neither host alone is.

**PV-145 — the frame was drawn on the west side only.** Reported from
`GettingStarted`. Registration made a global extent run −180…180, so the
ring's eastern meridian is at +180, and `geo.project`'s half-open default
folds +180 onto −180: the east side landed on the west and PV-135's
coincident-vertex collapse removed what it correctly saw as duplicates.
Every link behaved as specified. **The ring is a map EDGE and was being
projected with the window meant for DATA.** Measured before: mollweide
frame x −2.9108 … −0.0000 against a surface at ±2.8282. Fourteen call
sites now take `Window = "closed"` — and the first pass fixed
`mapBoundary` and `graticule` and left `frame.m`, which does its own
projecting in seven more places. The option had been applied where the
symptom was, not everywhere the rule holds; then I repeated that inside
the repair.

**PV-146 — an ignored manual is an undelivered one.** `docs/html` was
ignored as a build output, right while the `.mltbx` shipped it and wrong
the moment a clone became the delivery. A user would have run
`doc geoMap` and found `help_location` pointing at a folder they did not
have — the checklist item F.6 had re-derived one round earlier. Found
because the manual exists on the bridge, so `documentationSync` had
something to compare against and reported **five stale help blocks, one
from each of the last five rounds**. On CI the folder is absent, the
check filters, and none of it is visible.

**PV-147 — validation walked each axis four times, and sorted to find a
constant.** Ratio 0.1075 against a budget of 0.1. Registration and the
angular guard had each added an innocuous O(n) pass; together they
crossed a line neither could cross alone. **The budget was not raised.**
Measured: `median` of both axes is 16.3 µs of 59.8, and it sorts. Mean
plus a one-pass uniformity check costs 4 µs, with median kept for
genuinely irregular axes. Ratio **0.0767**, six repeats, band 0.0747…0.0827.

*After sharing the diffs, validation fell 97 → 84 µs and the ratio did
not move, because one pass over Z got faster too. That is why the budget
is a ratio against work the caller already pays for, and it is what sent
me to measure components instead of guessing a third time.*

**PV-148 — the v1 tree was never absent, the path was.** Two copies of
one developer's absolute path, both one folder too deep. **Four points
filtered for four rounds**, and PV-129 recorded the cause as *gone from
disk*. Nobody looked, because the filter came with a reason that sounded
like an explanation: *"normal on CI and a breach of OB-7 anywhere else"*
— both halves true, conclusion false. **That is A-1's finding inside
out: registering the reason made the filter visible, and made it easier
to accept.** One resolver now, searching `GEOMAP_V1_ROOT` and every
sibling of the geoMap root.

Against the real tree: **17 of 18 probes reproduced, 0 refuted, 1
blocked** (F17, on O6), and **177 options, 0 unmapped**. V4 and V9 are
discharged by a run rather than by a record; **OB-7 is met and never was
broken**, and PV-129's diagnosis is withdrawn rather than amended.

**On PV-131, honestly.** The PV-127 round still has no entry of its own,
and none is fabricated here: its green gate is reported only in commit
`3bdfb87` and this session did not witness it. What has changed is that
the claim no longer matters much — the tree it described has been
superseded twenty-five commits over, and the run above is witnessed.

**Binding items a later stage could be wrong for not reading.**

- **O11 is still unfilled.** The GRACE integration scenario uses a field
  labelled synthetic in the code, deliberately.
- **The rendered manual has not been looked at.** There is no automated
  oracle for "the figure is right" and pretending otherwise would be
  worse than saying so. It is the last open item of deliverable 10 and it
  belongs to Matthias.
- **Four of this session's defects were found by a human running the
  toolbox**, not by 516 points. PV-135, PV-136, PV-145 and the stale
  manual all reached daylight through `GettingStarted` or through a
  bridge run. That is the strongest argument in this record for keeping
  the human step in the release checklist.

---

## R-031 — Stage F, checkpoint F.9, 22-Aug-2026, **tier A (bridge)**

**Scope.** The release checklist, verified item by item, and the version
chain moved to **2.0.516**.

**Execution tier. Tier A.** Every item below was executed, and the two
that have no automated oracle were done by the means the checklist names
rather than waved through.

| item | verified by |
|---|---|
| `rungeoMapTests("all")` green | bridge, **516 + 0 + 0**, gate green on all six, `speed budgets ok (24 of 24)` |
| the same commit elsewhere | CI 32568624405, 500 + 0 + 16, every filter registered |
| docs build, zero broken links | `build_help`: 43 functions, **398 arguments documented, 398 rendered**, completeness 1, 0 broken links, 0 bad examples |
| the rendered pages **rasterised and looked at** | Matthias, 22-Aug. No automated oracle exists and none is pretended |
| **a fresh clone, root on the path only** | see below |
| every Part 0 debt discharged or carried | V1 … V9, all annotated with the measurement that closed them |
| the ledger fully ticked | Part 1.1 and 1.2, and `ledger_sync` green |

**The fresh-clone check, which is D-020's whole claim.** Cloned from
GitHub into a temp folder, then run in a **separate MATLAB with
`restoredefaultpath`** so the path is a user's and not a developer's:

```
geo.map resolves      : 1
tools on path         : 0        <- sha256OfText must NOT resolve
GettingStarted        : ran      (wrote geomap_getting_started.pdf)
manual present        : 1        (46 pages)
info.xml help_location: docs/html  (exists)
```

**That is the package-closure rule verified from the user's side rather
than the archive's**, which is exactly the re-derivation F.6 argued for
and had not yet demonstrated. Had `docs/html` still been ignored, the
last line would have read `(MISSING)`, and PV-146 would have shipped.

**Version 2.0.491-alpha.1 → 2.0.516.** The patch component is the
verified test-point count, so it moves because the evidence moved: 491
was the count at PV-127 and twenty-five points have been added since,
each with a defect behind it. The `-alpha.1` is dropped because the
checklist it was waiting on is complete.

**What is NOT closed, and is carried rather than tidied.**

- **O11 is unfilled.** The GRACE integration scenario uses a field
  labelled synthetic in the code. Filling it needs a named mascon release
  and its data file, and the expectation re-derived when a newer release
  supersedes it. Carried openly rather than faked with a
  plausible-looking number.
- **PV-131.** The PV-127 round has no records entry; its gate is reported
  only in commit `3bdfb87` and no session witnessed it. Not fabricated.
- **Sixteen points do not run on CI** — A-6, reduced from twenty-four and
  named per reason. The union of the two hosts is the whole suite.

**The reading this release leaves behind.** Nine defects reached shipped
code across Stages C to F. **Seven were found by a human running the
toolbox or by a run on the target machine; none by CI.** A suite of 516
points is necessary and is not sufficient, because a figure and a host
are both outside what it can see.

---

*Entries R-032 onward are written at each stage's green gate.*

---

## R-032 — Stage F, checkpoint F.10, 22-Aug-2026, **tier A (bridge)**

**Scope.** A three-reviewer examination of the tree at **2.0.516** against the
four guides that became binding on 21-Aug (`CODING_GUIDE`,
`VALIDATION_GUIDE`, `DOCUMENTATION_GUIDE`, `WORKFLOW_GUIDE`), plus the three
defects it closed and the Stage G scope it set. Status lives in `HANDOVER.md`
Parts 0, 1, 3 and 10; this entry holds the evidence and no status.

**Execution tier. Tier A**, over the working tree itself — MATLAB
R2026a Update 4, `win64`, 16 threads, at `C:\Users\matth\Documents\MATLAB\geoMap`,
confirmed by `git rev-parse HEAD` in the same session that ran the suite. Not
a copy. The three Python gates ran in the authoring container.

### Confirming run

`rungeoMapTests("all")` on the bridge, 22-Aug 16:08.

| | |
|---|---|
| predicted, in the commit message before any run | **518** = 516 + 2 new `robustness` points |
| passed + failed + incomplete | 518 + 0 + 0 |
| suite size | 518 |
| per-class sum | 518 |
| wall time | 145.15 s |
| warning inventory | empty |
| filters | none raised; 0 incomplete |
| speed tier | 24 of 24 selected points ran |
| figure census | none — the graphics root ends as it began |
| static audit | 0 findings |
| **green gate** | **PASS** on all seven conditions |

The prediction was hit exactly, three ways. The count reconciled to 519
against a suite size of 518 in the preceding red run, which is not a defect:
an *errored* point is counted both Failed and Incomplete.

### The second tier, and the disagreement is the argument for running both

CI run **#220**, id `32579682725`, on commit `08f7333`, `ubuntu-latest`,
R2026a hosted. All three jobs green: static gates, mirror + frozen
acceptance, MATLAB suite.

| | bridge (`win64`, 16 threads) | CI (`ubuntu-latest`) |
|---|---|---|
| passed + failed + incomplete | **518 + 0 + 0** | **502 + 0 + 16** |
| suite size | 518 | 518 |
| speed points run | 24 of 24 | 23 of 24 |
| figure census | clean | **clean** |
| green gate | PASS | PASS |

**The two tiers differ by exactly 16 points, and every one is a registered
reason:** `geo:filter:oracleDataAbsent` ×10, `geo:filter:v1TreeAbsent` ×4,
`geo:filter:fullProductAbsent` ×1, `geo:filter:noParallelPool` ×1. The hosted
runner has no oracle data files, no installed v1 tree and no Parallel
Computing Toolbox; the bridge has all three. That number *is* the argument
for running both tiers (`VALIDATION_GUIDE` Part 8) — neither tier alone sees
what the other sees.

**The census is clean on a headless runner too**, which the bridge alone
could not have established: `FigureCensusPlugin` reads the graphics root, and
a reasonable worry was that it would read something different under the
action's display handling. It does not.

### PV-150 measured, not merely argued

This branch is the first test of the trigger change, and the measurement is
clean because the branch was pushed four times **before** the pull request
existed:

| | old config | measured now |
|---|---|---|
| runs for 4 pushes + 1 PR open | 4 `push` + 1 `pull_request` = **5** | **1** |

Four pushes to a branch with no pull request produced **zero** runs, which is
exactly what `WORKFLOW_GUIDE` Part 5 warns reads like a queue that has not
started — and is why the draft PR is opened at once rather than at the end.
The one run that exists carries `event=pull_request`.

### Finding PV-149 — four figures survived every green run

**Symptom, and where it came from.** Four figures were open on the target
machine at the start of the session, `Visible='on'`. Two carried a single
`Surface`; two carried 30 children. All four had `XLim` ±π, `YLim` ±π/2.

**How it was attributed — measured, not read.** A `groot` `ChildAdded`
listener was tried first and **did not fire**; that route is recorded here as
not working rather than quietly replaced. `set(groot,'DefaultFigureCreateFcn',…)`
does fire, and `dbstack` inside it carries the creating frames. Over a full
516-point run every figure creation was logged with its stack and matched to
the survivors by figure number. All four:

```
    resolveAxes (line 524)
    basemap (line 243)
    drawLadder (line 246)
    map (line 185)
    @()geo.map(G,args{:}) (line 88)
    Throws.throwsExpectedException (line 187)
    TestE1_map.anElementThatNeedsItsDataSaysWhichField (line 88)
```

**The defect.** `geo.basemap` creates the figure in `resolveAxes` when no
`Parent` is given. `geo.map` then climbs a fourteen-rung ladder into it. The
test asserts `geo:map:MissingField` for four element specs; the error escapes,
and nothing owned the figure already on screen.

**Why exactly two of the four look "unfinished".** The ladder order is
`Contours, Polygons, Stipple, Graticule, Coastline, …, Track, Points, …`.
`Polygons` and `Stipple` fail **below** `Graticule` and abandon a bare
surface — 1 child. `Track` and `Points` fail **above** it and abandon a map
with graticule and coastline — 30 children. 2 + 2, which is what the live
handles showed. **The "unfinished plot" is not unfinished; it is abandoned.**

**Why the assertion did not catch it.** The point asserted the *identifier*,
and the identifier was always right. A correct error can still leave wreckage
on screen. That is `VALIDATION_GUIDE` Part 3's **proxy**: asserting something
implied by the claim rather than the claim.

**Why no gate caught it.** Every condition the runner applies reads results,
warning identifiers, filter reasons, speed records, category coverage or
source files. **Not one reads the graphics root.** The leak was found by a
human noticing windows on a desktop, which is not an instrument.

**Repair.** `geo.internal.discardOnFailure` is the single authority for the
rule. `geo.basemap` returns `H.CreatedFigure`; `geo.map` **reads** it rather
than testing `isempty(Parent)` a second time — the same fact stated twice is
the defect class this project has spent the most repairs on. The basemap
body, the draw ladder and the export step are each inside the guard. `DELETE`
and not `CLOSE`: `CloseRequestFcn` is user-replaceable and may refuse, and
error unwinding must neither run user code nor be refusable.

### Fault injection of the new check (`VALIDATION_GUIDE` Part 3)

`FigureCensusPlugin` is a new instrument, so it was proved to fire before it
was trusted. The guard's condition was neutered to `if false && …` on a
working copy, `rungeoMapTests("TestE1_map")` was run, and the guard restored
by `git checkout --` with `git status --porcelain` confirmed empty.

| tree | census | figures open | gate |
|---|---|---|---|
| broken | `aFrontThatFailsLeavesNoFigureBehind +4`, `anElementThatNeedsItsDataSaysWhichField +4` | 8 | **FAIL** |
| healthy | none | 0 | clean |

It fires on a broken tree, is silent on a healthy one, **and it named the
original defect independently of the test written for it.**

### Finding PV-150 — CI bought two identical runs of everything

`on: push:` was unrestricted and paired with `on: pull_request:`, which
`WORKFLOW_GUIDE` Part 4 forbids by name. The file defended the duplicate in a
comment as a hang-diagnosis instrument. The defence does not survive costing:
a permanent doubling of every job for the project's life, to make one rare
diagnosis marginally easier, when the step-level 8-minute timeout on the
MATLAB setup step already turns a hang into a named failure. Nothing is lost
by the repair — `pull_request` fires on synchronize, so a branch with an open
PR still gets a run per push. What stops is the run on a branch nobody has
opened a PR for, which Part 5 says should not exist.

### Finding PV-151 — a count stale by twenty-five behind a correct stamp

`Contents.m` line 15 and `README.md` line 28 both read **491 test points**
while the version authority two lines above read **2.0.516**. Every gate
green throughout. `geoMapAudit`'s `versionAgreement` check compares version
**declarations** — `% Version X.Y.Z` and dotted triples declared as versions —
and a count written into prose is not one. Textbook `DOCUMENTATION_GUIDE`
Part 3: *a stamp is not the content*. `Contents.m` no longer restates the
count at all; the Version line is its one home.

Incidentally closed: the `Registration` field has been in `geo.basemap`'s
returned struct since Stage D and was **never documented**. The sync gate
could not see it, because it compares the page against the help block and
both were silent about the field.

### The reviewers' verdict, where it was that nothing needed changing

Recorded explicitly, because a reviewer who reports only problems is not
distinguishable from one who did not check. The sixteen projections are
certified against PROJ **and** against published point values, not against
themselves. The conservative regrid closes mass at **2.60e-14** against a
1e-13 bound derived from measurement rather than guessed. The hillshade
carries the spherical metric — the lat 60 / lat 0 ratio measures 6.09e-06
relative against a 1e-05 bound — and is checked against `gdaldem`. CIELAB L*
monotonicity holds for viridis, magma and cividis. The layering rule is
parsed, not drawn. None of this was changed.

### Oracle register: three rows were wrong, and nothing was watching

| row | was | is |
|---|---|---|
| O7 | `cdo remapcon` **or `gdalwarp -r average`**, certifying conservative weights and mass closure | `gdalwarp -r average` takes an **unweighted** mean of source centres in a target cell. On a geographic grid cell area goes as cos φ, so that is not the cell integral and does not conserve mass away from the equator. `mirror/geomap_mirror/gdal_oracle.py` states this in its own header; Part 3 never absorbed it. Re-specified; debt **V10** raised |
| O8 | ☐ | Filled, and had been for days — `gdal_oracle.py` exists to fill it and CI proves the route against an analytically known plane on every push |
| O12 | ☐ | Filled twice (15-Aug, 22-Aug): 17 of 18 v1 probes reproduced, 0 refuted, 1 blocked |

`tools/ledger_sync.py` compares the **stage ledger** against this file and
reads nothing in Part 3. The oracle register is the one status surface in the
project with no instrument, which is debt **V12** and package **G.0**.

### Binding items a later stage could be wrong for not reading

1. **A front that creates a figure owns it on every exit path.** Any new L4
   front goes inside the same guard, or it reintroduces PV-149.
2. **The green gate has seven conditions now, not six.** The figure census
   reports and never closes; making it green by closing figures would destroy
   its own evidence.
3. **Part 3 is provisional in writing until G.0 ships its gate.** Do not cite
   an oracle row's status without opening the module that implements it.
4. **O7 does not certify mass closure.** Cite the analytic invariant and the
   split/merge property, which are narrower and true.
5. Next action, as a command:
   `rungeoMapTests("all")` after `git checkout claude/g1-figure-leak-and-ci`.

---

## R-033 — Stage G, package G.0, 22-Aug-2026, **tier A (bridge)**

**Scope.** The oracle register's first instrument (G.0a) and PV-152's repair
(G.0b). Status is in `HANDOVER.md` Parts 0, 1, 3, 4 and 10; this holds the
evidence.

**Execution tier. Tier A**, over the working tree at
`C:\Users\matth\Documents\MATLAB\geoMap`. Python gates in the container; the
mirror tier is CI's, because the sandbox has no GDAL — stated rather than
left as an unexplained gap.

### Confirming run

| | |
|---|---|
| predicted, in the commit message before the run | **521** = 518 + 3 |
| passed + failed + incomplete | 521 + 0 + 0 |
| suite size / per-class sum | 521 / 521 |
| warning inventory | empty |
| figure census | clean |
| static audit | 0 findings |
| **green gate** | **PASS**, all seven |

New record: `worst text overlap, robinson, full front [none] — 0 points
(bound <= 0.5)`.

### G.0a — four register rows were wrong, and one gate found them all

`O2` open while `mirror/acceptance.json` cited it as the `source` of two
frozen criteria; `O7` bundling two claims with different evidence; `O8` open
while its module ran on every push; `O12` dated without a year. O7 was
**split** rather than reworded — mass closure is now O13, open, debt V10.
O13–O20 seeded for the Stage G packages.

**The self-test was vacuous for two runs.** Its third planted defect called
`ROW.sub()` without `re.M`, so the anchors bound to the whole string and it
planted nothing. It passed regardless, because `check()` was returning real
findings from a dirty register — **the dirt was hiding the vacuum**. It
surfaced the moment the register came clean. Repaired, and a *silence half*
added: the gate must also be quiet on a repaired register.

**V12 discharged by this package.** The oracle register now has an
instrument, it runs in CI and in `gates.sh`, and it found four wrong rows on
its first clean run. Recorded explicitly because the gate cannot infer it:
`ledger_sync` compares a discharge note in this file against the debt row in
the handover, so a debt that is satisfied in FACT but declared in NEITHER file
is invisible to it. It reads two statements; it cannot notice that neither was
made. That is the same shape as the stage-alphabet defect above and belongs
beside it.

**This is a question the other three gates have not been asked.** `mcheck`,
`provenance_audit` and `ledger_sync` all inject a defect and check they fire;
none, as far as this session checked, verifies it is silent on a repaired
tree. Not a claim that they are vacuous — a claim that the question now has a
precedent and has not been put to them. Recorded here so a later session
cannot mistake the omission for a finding of health.

### G.0b — PV-152, and a first repair that was wrong in the way that looks right

Two causes. `geo.colorbar` anchored to `plottedBox`, which is the **map**,
while the graticule's labels sit outside it. And `placeLabels` compared each
label to nothing, so on a projection whose parallels converge the extreme
parallel and the seam meridian met at the same corner.

**The first `labelOverhang` DERIVED the overhang**, mapping data-unit extents
onto `plottedBox` on the assumption that `plottedBox` is the rectangle the
axis limits map onto. It is not, and `geo.frame` widens the limits after the
graticule has drawn:

| | derived | measured |
|---|---|---|
| labels reach below the map | 6.9 pt | **44.8 pt** |
| colliding pairs after "repair" | 5 | — |

The colorbar moved a seventh of what it needed, six pairs became five, and
the vertical overlaps got *worse* (4.3 → 9.8 pt): rearranged, not repaired.
**Had the count been read as progress the defect would have shipped.**
CODING_GUIDE R3 — read the property from the object, never infer it from a
convention about how the object was built. `geo.internal.textRects` now owns
measure-don't-derive and the restoration of the Units it changes.

**`LabelsOmitted` is a returned field and not a warning.** A warning was
written first and withdrawn: that corner collides on almost every *global*
map, so it would have fired on the most ordinary call in the toolbox, taught
its users to silence the identifier, and put a permanent entry in an
inventory whose entire value is being empty.

**Three defects came out of the red run**, all mine: `tc.worldGrid()` is a
local of `TestE1_map` and not a base-class fixture (`demoGrid` is) — the
second time this session a per-suite helper was reached for as if shared;
`%#ok<AGROW>` inside `+geo`, which the audit bans on F13's evidence; and a
stale `geo_graticule.html`. The suite size read **521 in the red run too**,
so the prediction was right and only the outcomes were wrong — which is the
signal the prediction discipline exists to give.

### Binding items a later stage could be wrong for not reading

1. **A graphics assertion that measures one element against its own claim
   proves nothing about the map.** Six pairs overlapped for a whole release
   behind 518 such assertions. New front-level work adds a
   `verifyNoTextOverlap` point.
2. **Ask every instrument whether it is silent on a repaired tree**, not only
   whether it fires on a broken one.
3. **A symptom count going down is not evidence of a repair.** 6 → 5 here was
   a wrong fix.
4. Next action, as a command: `rungeoMapTests("all")` after merge, predicting
   521.

---

## R-034 — Stage G, package G.1a/G.1b, 22-Aug-2026, **tier A (bridge)**

**Scope.** The RGB kind and its renderer. `geo.imageGrid`, and `geo.basemap`
accepting it. Status in `HANDOVER.md` Parts 1, 4 and 10.

**Confirming run.** Bridge, `win64 | R2026a | 16 threads`. Predicted **532**
for G.1a and **535** for G.1b, in the commit messages before the runs; both hit
three ways. Green gate on all seven conditions, census clean, audit 0 findings.

| measurement | value | bound |
|---|---|---|
| `geo.imageGrid` / one pass over the raster, 1024x512 | 0.225 | ≤ 6 |
| imageGrid double→uint8 vs `round(x*255)` | 0 levels | 0 |
| imageGrid vs grid step on identical axes | 0 deg | ≤ 1e-12 |

`geo.imageGrid` ships **all seven categories with no exemption**.

### Why the reference point compares against `geo.grid`

The likeliest defect a new kind could introduce is a backdrop and a field
disagreeing about the seam. So the `reference` point puts both kinds on
*identical axes* and asserts they agree about `IsGlobalLon` and `LonStep`,
rather than checking the image against itself.

### The index-map carrier (D-027)

An image cannot pass through `rollToCentre`, which rolls one plane. The
carrier grid's `Z` is therefore `1:numel`, and the bands are gathered through
the rolled result — so the seam roll reaches the picture by the same code that
rolls a field, not by a copy that would drift. Alpha is gathered through the
same map, so a roll cannot move the picture and leave the transparency behind.

### R4 honoured where it can be, and the asymmetry written down

`CLim`, `Colormap` and `Mask` are **refused** for an image: their defaults
(NaN, empty, empty) make an omission distinguishable from a choice. `Hillshade`
and `Divergent` default to real values, so an omission cannot be told from a
choice and refusing them would reject the ordinary call — documented as not
read instead. That is R5's idiom showing its cost, recorded rather than left as
an apparent inconsistency.

### Three of my own errors this round

1. **The `Contents.m` summary must BE the H1, character for character.** I
   wrote a paraphrase with "(G.1)" appended — the exact drift
   `TestContentsConsistency` exists to stop.
2. **The first assertion tested the wrong thing.** It said the image leaves
   `clim()` numerically unchanged. Measured, it does not and should not: an
   axes auto-ranges `CLim` from whatever `CData` it holds, truecolour included.
   The real property is that the image does not **pin** the scale —
   `CLimMode` stays `auto` after an image and becomes `manual` after a field.
   Criterion before code (Part 9): the criterion was wrong, the code was right.
3. **A docs commit was never pushed and I did not check.** The bridge command
   ended `| tail -2`; `tail` does not exist on Windows, the pipeline failed,
   and the container then pushed past it, diverging the histories. Nothing was
   lost — the files are generated — but this is the **third** time in one
   session I read a command's output as evidence that its side effect
   happened. The other two were a `git push` exit status and a `write_text`
   that never ran.

### Binding items a later stage could be wrong for not reading

1. **Verify side effects, do not infer them from output.** Three instances in
   one session. On the bridge, prefer plain `git` with no pipeline: Windows has
   no `tail`, `head`, or `grep`.
2. **A new kind gets its `reference` point against the EXISTING kind on
   identical axes**, not against itself.
3. Next action, as a command: `rungeoMapTests("all")` after merge, predicting
   535.

---

## R-035 — Stage G, PV-153 and PV-154, 22-Aug-2026, **tier A (bridge) + CI**

**Scope.** Two defects that only the CI tier could see, and five rounds of
repair on one of them. Status is in `HANDOVER.md` Parts 1 and 4; this is the
evidence.

**Confirming run.** Bridge, **535 + 0 + 0**, green gate on all seven, warning
inventory empty, census clean, audit 0 findings. Predicted 535 throughout —
no round of this work added a test point.

### PV-153 — the colorbar clamp silently overrode its own clearance

`anchorBox` ends with `pos(2) = max(pos(2), 2)` to keep the bar on the figure.
When the bar does not fit below the map, that clamp **undoes the clearance
`geo.internal.labelOverhang` just computed** and pushes the bar back into the
graticule's label row. Measured on a 700×400 figure:

| FontSize | wanted y | clamped to | overlap after |
|---|---|---|---|
| 9 | −39.8 | 2.0 | 7.5 pt |
| 14 | −52.9 | 2.0 | 9.0 pt |
| 20 | −69.8 | 2.0 | 19.1 pt |

R4's forbidden fourth outcome: degrading in silence. Nothing about it was
platform-specific — only the symptom was, because `geo.map`'s default figure
on Windows happens to be tall enough.

**Repair.** `makeRoom` grows the FIGURE by the deficit and moves the map axes
up with it, so the map keeps its size and its position within its own box.
Shrinking the map was rejected: it would move plotted heights, title clearance
and panel tile geometry in the ordinary case to fix a case that only arises
when the figure is short. After the repair, overlap is **0.00 pt at
FontSize 9, 14 and 20** — font sizes CI never uses, chosen so the claim is not
about one machine's metrics.

### The four wrong repairs before it, and the signal each one wasted

1. **`lineH = FontSize * 1.4`** — an estimate of a line height, adequate for
   Helvetica on Windows, under-reporting on the runner. Corrected to a measured
   probe. A real bug, not the cause.
2. **`drawnow limitrate`** in `textRects` — `limitrate` exists to DROP updates,
   so it is free to do nothing, and it did. **The CI overlap came back at
   20.389651828325569 points, identical to fifteen digits before and after the
   change.** An unchanged measurement is the cheapest available evidence that a
   repair did not take effect.
3. **`makeRoom` read `geom.Position(2)`** — the value `anchorBox` had already
   clamped to the margin. It therefore saw exactly the margin every time and
   returned early; the figure height stayed **400**, measured. The clamp
   destroys the evidence the repair needs, so the unclamped `y` now travels
   separately.
4. **The guard was the figure's `Tag`**, used as a proxy for "someone else owns
   this layout". It is not one: `geo.panel` puts its axes in a
   `TiledChartLayout` on an **untagged** figure, so `set(axH,'Position')` raised
   `MATLAB:handle_graphics:Layout:NoPositionSetInTiledChartLayout` three times.
   Every test passed and the gate still failed. The guard is now the axes'
   immediate `Parent` type.

**The pattern, stated plainly because it is the finding.** The layout reasoning
was sound each round; the verification was not. Each time, the evidence that a
fix had not landed was sitting in the numbers — an overlap identical to fifteen
digits, a figure height unchanged at 400 — and each time a new hypothesis was
reached for instead of reading it.

### PV-154 — a warning about the machine failed a gate about the toolbox

`MATLAB:graphics:HardwareUnavailable`, once. It is raised by MATLAB, not by
geoMap, and it is **non-deterministic**: present in CI run 235, absent in run
234, on rendering code that had not changed between them.

Registering it in `FILTERS.md` was rejected — `VALIDATION_GUIDE` Part 5's
single-permitted-identifier rule exists precisely so that no allow-list has to
be maintained, and adding one to accommodate an environment fact would corrode
the rule for every future identifier. Instead the runner turns it off for the
duration with a cleanup-based restore and **reports the renderer in its header**
(D-029). The fact is not hidden; it is promoted from a once-per-session warning
to a measured line on every run.

### What only CI could see

Both defects were invisible on the bridge and neither was a test failure in the
usual sense: PV-154 was a gate condition with **519 + 0 + 16 and zero
failures**. Six of the seven green-gate conditions are not assertions, and this
session two of them — the figure census and the warning inventory — caught
things no assertion was looking at.

### Binding items a later stage could be wrong for not reading

1. **An unchanged measurement means the repair did not land.** Read it before
   forming a new hypothesis.
2. **A guard that reads a value another step has already clamped, defaulted or
   normalised cannot fire.** Pass the pre-clamp value.
3. **`drawnow limitrate` is not a settle.** It is licensed to skip.
4. **An axes whose immediate `Parent` is not a figure is inside a layout that
   owns its geometry.** Do not set its `Position`.
5. Next action, as a command: `rungeoMapTests("all")` after merge, predicting
   535.

---

## R-036 — Stage G, PV-154 closed, 22-Aug-2026, **tier B (CI only)**

**Execution tier. Tier B**, and it changed mid-package: the MATLAB MCP bridge
was withdrawn at 22:30. Nothing below is validated on Windows, on hardware
OpenGL, with a parallel pool, or against the oracle data, v1 tree and full
ETOPO product that only the target machine holds. That is debt **V16**, and
the ledger row for this work carries **◐, not ☑** (O2 as amended by O37).

**What CI 237 showed, and why the previous repair failed.** The inventory
reported `MATLAB:graphics:HardwareUnavailable` once — and the same log contains
**no printed warning anywhere**. The identifier had been disabled by
`rungeoMapTests` under D-029, so it was never displayed; it was nonetheless
*captured*.

**`WarningInventoryPlugin` reads `LASTWARN`, and `LASTWARN` is set even for a
disabled warning.** Turning an identifier off suppresses its display, not its
record. Suppression and a lastwarn-based capture do not compose, and the
capture won. D-029 was the right decision and an insufficient mechanism.

**The repair is at the capture, not at a list.** The plugin now asks
`warning('query', id)` and skips anything already off. That keeps the property
that makes this gate worth having — no allow-list — because the decision to
excuse an identifier still lives in exactly one place, the code that disabled
it, beside its reason. It also makes `GeoMapTestCase.suppressWarning` mean what
its name says: a test that documents and disables a warning it provokes is no
longer reported as having leaked one.

**Stated, not discovered later:** an identifier disabled globally by a careless
earlier session is now invisible to this gate. That is the exposure every
warning-state-dependent check carries, and `VALIDATION_GUIDE` Part 5's rule
about state-changing REPL experiments is what guards it.

### The chain this closes, and what it cost

Five CI reds on one defect family, each a different mechanism:

| run | identifier / condition | cause |
|---|---|---|
| 231, 234 | label overlap 20.4 pt | the colorbar clamp (PV-153) |
| 234 | `…Layout:NoPositionSetInTiledChartLayout` ×3 | `makeRoom` set `Position` on a tiled-layout axes |
| 235, 237 | `MATLAB:graphics:HardwareUnavailable` | environment warning; then the capture that ignored its suppression |
| bridge | Code Analyzer `OPGLD` | `opengl('data')` removed in R2026a — the audit named statically what a broad `catch` had hidden at runtime |

**Two of these were not test failures at all.** Run 234 reported 519 + 0 + 16
with zero failures and still failed the gate; run 237 the same. Six of the
seven green-gate conditions are not assertions, and in this stretch the figure
census, the warning inventory and the static audit each caught something no
assertion was looking at.

### Binding items a later stage could be wrong for not reading

1. **Disabling a warning does not hide it from `lastwarn`.** Any check reading
   `lastwarn` must ask the state as well.
2. **Every revision from here carries ◐ until the bridge returns.** Discharging
   V16 names the revisions it clears.
3. Next action, as a command, when the bridge is back:
   `rungeoMapTests("all")`, predicting 535.

---

## R-037 — Stage G, G.1c(i) and the V16 discharge, 23-Aug-2026, **tier A (bridge) + CI**

**Scope.** `geo.dataFolder`; the CI-generated manual route (D-030); the GMT
comparison withdrawn as scope; and the run that discharges V16.

**Execution tier. Tier A again.** The MCP bridge returned at 08:30 after a
CI-only stretch covering revisions 2.0.535 through 2.0.541.

### The discharging run

`rungeoMapTests("all")` on `win64 | R2026a | 16 threads`, over the working
tree itself.

| | bridge | CI (run on the same commit) |
|---|---|---|
| passed + failed + incomplete | **541 + 0 + 0** | 525 + 0 + 16 |
| suite size / per-class sum | 541 / 541 | 541 |
| speed points run | **25 of 25** | 24 of 25 |
| warning inventory | empty | empty |
| green gate | PASS | PASS |

**This clears V16 for revisions 2.0.535 through 2.0.541**, which is what O37
requires a discharge to name. The 16-point difference is the whole argument
for two tiers: the oracle data, the v1 tree, the full ETOPO product and a
16-worker pool exist on one machine only, and CI has never seen them.

Notable measurements this round: `conservative regrid mass closure`
**2.60e-14** against 1e-13; `worst text overlap, robinson, full front` **0
points** against 0.5 — PV-152 holding on the platform where it was originally
found; `geo.imageGrid / one pass over the raster` **0.189** against a budget
of 6.

### D-030 — the manual is generated by whoever can run the generator

`documentationSync` went red on `geo.dataFolder` being in the catalogue with
no page, at the one moment no authoring session could produce one. Recorded
now because it existed only in a CI comment and a commit message, and a commit
message may point at the record and never be it.

CI runs `docbuild/build_help` and uploads `docs/html`; a session downloads the
artefact and commits the generated file. **CI never commits.** Only the three
touched files were taken from the download rather than the whole folder, so a
stale page elsewhere could not ride in unnoticed.

**The step runs after the gate.** My first attempt placed it before, while the
comment beside it claimed otherwise — caught by parsing the workflow and
comparing byte offsets rather than by rereading my own diff.

### G.1c(i) — `geo.dataFolder`

One authority, **no default**, refuses when unset. The no-default choice is
taken from `CODING_GUIDE` Part 9's worked example rather than rediscovered: a
default inside the tree is what turned a sibling project's two-definitions
defect into a 700 MB re-download over a user's own data. A test asserts the
refusal **message** names the call that fixes it, not only the identifier.

Four exemptions, each a shape `VALIDATION_GUIDE` Part 2 names: no outside
authority on what one user set; no numerical claim; one folder so no batched
form; a `getpref` read below the timing floor.

### The GMT comparison, withdrawn as scope

HANDOVER 10.3 is marked **provisional in writing** and the feature-parity
framing dropped. It was a reading, not a measurement, and it misfired twice —
D-025 caught the first; the second never reached the page, when Lambert
azimuthal equal-area was about to be called missing and `lambert` is one of
the sixteen.

10.11 records what survives scrutiny and the **figure survey** that should
replace guessing. **G.6 is listed NOT SCHEDULED**, gated on that survey.

### Binding items a later stage could be wrong for not reading

1. **A decision invented in a CI comment is not recorded.** D-030 sat in a
   workflow comment and a commit message for a day.
2. **The manual route works and is deliberate for Tier B**, confirmed by
   Matthias. Do not "fix" it by having CI commit.
3. **The readers still reach for data by literal path** — `TestC1_io`
   hardcodes `DataRoot`. Routing them through `geo.dataFolder` is the
   data-flow sweep, where producers and consumers both count, and it is the
   next round.
4. Next action, as a command: `rungeoMapTests("all")`, predicting 541.

---

## R-038 — Stage G, PV-155 to PV-157, 23-Aug-2026, **tier A (bridge)**

**Scope.** The bridge returned mid-round. Three findings, one of them a
correction to my own diagnosis. **The branch is NOT green and does not merge
in this state.**

### The run that started it

`rungeoMapTests("all")` read **535 + 6 + 0**. The header line added in
G.1c(ii) earned itself immediately: `data folder: (not configured)` — the
preference had never been set on the target machine, so the previous
**541 + 0 + 0** green run had been resolving `dataFile` to the *shipped
subset* rather than the full products. Setting it turned four latent failures
visible.

**That is the finding, not the footnote: a green suite on an unconfigured
machine was worth less than it looked, and nothing in the log said so until
the header did.**

### PV-155 — a label must carry the value it names (FIXED)

`aLabelAnchorUnprojectsToTheValueItNames` indexed `H.Labels(k)` against
`H.LonTicks(k)`. PV-152's collision pass **deletes** a colliding label, so
that positional correspondence is not guaranteed. When it broke, the error
was **exactly 30 degrees — one graticule step** — which is what an off-by-one
looks like when it is read as a geometry failure.

Two arrays that must be indexed together are one fact stated twice.
`H.LabelValues` and `H.LabelIsMeridian` now travel *with* the labels, element
for element. Confirmed: the measurement returned to **2.84e-14** against
1e-06, and the graticule's own arithmetic reconciles (13 labels + 1 omitted =
7 LonTicks + 7 LatTicks).

### PV-156 — `makeRoom` on a resize (FIXED, but it was not the cause)

`geo.export` resizes the figure, firing every reposition callback, and
PV-153's `makeRoom` was moving the caller's axes during that. `layoutOf` now
takes `allowGrow`: true on the first draw, false on every reposition.

**It fixed none of the three remaining failures.** It was shipped on an
untested hypothesis, which is the same mistake as the four wrong repairs in
R-035, made again one day later.

### PV-157 — the panel height failure is NON-DETERMINISTIC, and my bisect was invalid

Three consecutive trials of one fixture, one session, one tree:

| trial | tile heights (pt) | spread |
|---|---|---|
| 1 | 60.49, 60.49, 60.49 | 0.000000 |
| 2 | 60.49, 60.49, 60.49 | 0.000000 |
| 3 | 62.21, 52.68, 52.68 | **0.153266** |

**I had already "isolated" this to `+geo/graticule.m` by file bisection and
said so.** That conclusion was wrong. I measured `main` once (good) and the
branch once (bad) and attributed a flaky phenomenon to the file that differed
— then confirmed only the *good* half of the bisect and never re-ran the bad
half. The diff is purely additive and touches no geometry, which should have
refuted the conclusion before the measurement did.

**Rule this earns:** *before bisecting, establish that the symptom is
deterministic.* A single measurement per side is evidence only when repeated
measurements on one side agree.

**CORRECTION, same session — it is not flaky either, and it is not mine.**
The hypothesis above and the "non-deterministic" label were both wrong, and
the measurement that settled it took two calls:

| tree | session state | bad runs |
|---|---|---|
| branch | warm | **12 of 12**, byte-identical every time |
| branch | cold (`clear classes`) then warming | 0, 0, then bad from trial 3 |
| **`main`'s `graticule.m` + `colorbar.m`** | **warm** | **6 of 6** |

So the symptom is **deterministic given a warm session**, latching after the
first few draws — and **`main` fails identically**. PV-157 is a pre-existing
defect, not a regression from this branch.

**My file bisect was wrong twice over.** The conclusion was wrong, and so was
the method: I compared `main` measured *cold* against the branch measured
*warm*, and read the difference as a property of the files. The confound was
the session, not the code. Adding trials made it look flaky; controlling the
session showed it was not.

**The rules this earns, and the second is the one I keep paying for:**

1. *Establish determinism before bisecting.*
2. **A bisect must hold every other variable fixed, and session warmth is a
   variable.** `clear classes` between arms is not neutral — it is a
   treatment applied to one arm.

**The export failures are the same story.** `theFigureIsHandedBackUnchanged`
was checked the same way, in one warm session, swapping only `colorbar.m` and
`graticule.m`:

| tree | warm | result |
|---|---|---|
| branch | yes | fails |
| `main` | yes | fails, **same numbers to the digit** — axes Position back at `[2.88 9.58 15.24 10.53]` where it had been `[3.09 10.39 14.82 8.93]` |

So **all three remaining failures are pre-existing on `main` and warm-session
dependent.** None belongs to this branch. My original reading — that setting
the data folder had exposed latent defects — was the right *shape* and the
wrong *variable*: it is session warmth, and the data folder had nothing to do
with it.

**Why CI never saw any of this.** Every CI run starts a fresh MATLAB. The
warm-state latch needs a session that has already drawn several figures, which
only a long interactive session or a repeated local run produces. That is a
genuine hole in the two-tier argument: CI covers Linux and a clean machine,
the bridge covers Windows and the real data — and **neither covers a warm
session**, which is what an actual user has after an afternoon's work.

**The real defect is still open and now correctly scoped:** something caches
after the first draws and makes `geo.panel` give its first tile a different
plotted height from the rest — 62.21 against 52.68, against a 0.02 relative
bound. It belongs to `main`, it has nothing to do with G.1c, and it should be
its own round rather than blocking this branch.

### Binding items a later stage could be wrong for not reading

1. **Establish determinism before bisecting.** PV-157.
2. **A green run on a machine with no data folder configured is weak
   evidence.** Read the header line.
3. **`drawnow` in library code during construction is not free** — it lets a
   layout manager act on a half-built figure.
4. 10.9 corrected: particle animation takes `shAnalysis`'s **`gradient`**, not
   `deformation`. Deformation is elastic loading displacement — a different
   physical quantity that merely happens to be vector-valued.
5. Next action: `rungeoMapTests("all")` repeated **three times**, predicting
   541 each time. One green run does not close PV-157.

---

## R-039 — Stage G, PV-157 characterised, 23-Aug-2026, **tier A (bridge)**

**Scope.** Measurement only. **No code changed.** The round set out to fix
PV-157 and instead established what it actually is, which refuted everything
previously written about it — including twice in this file.

### What PV-157 is

`geo.panel` with three map tiles gives its first tile a different plotted
height from the other two — 62.21 pt against 52.68, a relative spread of
**0.153266** against a 0.02 bound. It is present on `main`, unrelated to any
recent branch.

**It is INTERMITTENT, at a base rate of roughly 40–50%.**

| condition | bad runs |
|---|---|
| baseline | **8 of 20** |
| `drawnow` removed from `geo.internal.textRects` | **10 of 20** |
| after `clear functions`, 8 consecutive runs | `F F T F T T F F` |

### Three refutations, and the base rate is why all three happened

1. **"A regression in `graticule.m`."** Refuted in R-038: bisected cold `main`
   against warm branch.
2. **"Deterministic given a warm session."** Refuted here. It looked
   deterministic because 12 consecutive bad runs are unremarkable at a 40%
   rate once a run of bad has started, and 2 consecutive good ones equally so.
3. **"`clear functions` fixes it, so a persistent latches it."** Refuted here.
   Two good runs after clearing looked like a cure; eight runs showed
   `F F T F T T F F`. Clearing `geo.cache` and `geo.internal.robinson`
   individually changed nothing.
4. **"The `drawnow` inside `textRects` lets `TiledChartLayout` act on a
   half-built figure."** Refuted by measurement — the strongest of the four,
   and wrong: **0.40 baseline against 0.50 with the `drawnow` removed.**

### The finding worth more than the defect

**At a 40% base rate, a single-run comparison carries almost no information,
and every wrong diagnosis above was a single-run comparison.** Two arms of one
run each agree by chance 52% of the time and disagree 48% — so a bisect over
this symptom is a coin toss dressed as evidence.

**The rule: measure the base rate of an intermittent symptom BEFORE forming
any hypothesis about it, and state every subsequent claim as a rate over N,
never as an outcome.** Twenty runs distinguishes 0.4 from 0.0 decisively and
0.4 from 0.5 not at all — which is also why the `drawnow` result is reported
as "no effect detected at n=20" rather than as "made it worse".

### The mechanism, localised (same session, one BAD run inspected)

`matchHeights` is **not** involved: `geo.panel` line 165 runs it only when the
tiles are a *mix* of map and non-map, and this fixture is three maps. Nor is
`plottedBox` wrong. The difference is in the **axes Position the tiled layout
assigned**:

| tile | Position (pt) | Position aspect | `plottedBox` |
|---|---|---|---|
| **1** | 116.64 x 62.2144 | **1.875** | **28.08 115.73 116.64 62.21** — fills the axes |
| 2 | 113.4 x 52.679 | 2.153 | 162.72 97.99 **98.763** 52.679 — letterboxed |
| 3 | 113.4 x 52.679 | 2.153 | 290.82 97.99 **98.763** 52.679 — letterboxed |

All three carry `PlotBoxAspectRatio = [1.875 1 1.671]`, `PBARmode = manual`,
`DARmode = manual`, and identical limits. Tile 1's Position aspect **exactly
equals** its PBAR, so nothing is letterboxed away and `plottedBox` returns the
whole axes; tiles 2 and 3 are wider than their PBAR and are letterboxed to
`52.679 x 1.875 = 98.76` as they should be.

So `plottedBox` is right in all three cases and is faithfully reporting a real
difference. **Tile 1 simply has a different Position — wider by 3.24 pt and
taller by 9.54 pt — than its two siblings in the same one-by-three layout.**
It is also positioned higher (`y = 115.73` against `97.99`).

That moves the question from "why does the measurement differ" to "why does
`TiledChartLayout` give the first tile a different Position", and it rules out
two components that had been in scope.

### What is NOT yet known

The mechanism. `geo.panel` equalises tile heights from a measurement, and
something about that measurement is timing-dependent; the `drawnow` in the
graticule's collision pass is *not* it. The next candidate is `geo.panel`'s
own measure-and-equalise step, which should be read before anything else is
tried.

### Binding items a later stage could be wrong for not reading

1. **PV-157 is intermittent at ~40%. Never diagnose it from one run.** Any
   claim about it is a rate over N or it is not a claim.
2. **`clear functions` does not fix it.** That was coincidence at a 40% rate.
3. **The `drawnow` in `textRects` is not the cause** (n=20, no effect).
4. **`matchHeights` and `plottedBox` are both exonerated.** `matchHeights`
   does not run for an all-map panel; `plottedBox` correctly reports a real
   Position difference. Do not re-open either.
5. Next action: find why `TiledChartLayout` assigns the first tile a Position
   of a different size and origin from its siblings — the axes are created and
   configured in a loop, so the first differs from the rest in *when* its
   aspect ratio was fixed, not in *what* was asked for. Measure any change as a
   rate over at least 20 runs.

## R-040 — Stage G, PV-157 closed, 23-Aug-2026, **tier A (bridge) then tier B (sandbox push)**

**This entry supersedes R-039's conclusion, and says what it keeps.** R-039's
measurements stand and were the ground this round built on: the failure is a
rate, not an outcome (three diagnoses fell to that alone), and the tile's
Position delta — wider by 3.24 pt, taller, higher, with identical limits and
`PlotBoxAspectRatio` — is real data, reproduced here to the digit. What is
overturned is the localisation drawn from it: "the tile Position, not the
measurement". The new information is the read-order experiment below — the
divergent tile is the first one READ, never the first one drawn, at 7/12 and
8/12 with the odd tile following the order — so the measurement WAS the
mechanism, and the Position delta was its footprint. (Commits `509a121` and
`4115f50` refer to this entry as R-039; `main` took the number first, via
#46, and history is not rewritten to chase it.)

**Confirming run.** `rungeoMapTests("all")` on the target machine
(win64 | R2026a Update 4 | 16 threads), data folder `E:\DATAPOOL\Borders`:
**557 + 0 + 0, GREEN GATE PASS on all seven conditions** — manifest 167
files verified, warning inventory empty, 26 of 26 speed points, category
coverage clean, figure census 0, static audit 0. Predicted 557, ran 557,
reconciled three ways. One earlier prediction MISSED: 556 predicted where
557 ran, because the new class contributes 13 points and was counted as 12
— recorded per Part 7, the cheapest signal available that a change was
not the change one thought.

**The finding, and why four diagnoses missed it.** The odd panel tile is
the first one **read**, never the first one drawn. Measured on a bare
three-map `geo.panel`: `getpixelposition` reads diverged **0/8**; the
Units-toggle read diverged **7/12** with tile 1 odd, and reversing the read
order moved the divergence to tile 3, **8/12**. The prediction of that
order-reversal was written before the run. `set(ax,'Units','points')` on a
`tiledlayout`-managed axes flushes a pending relayout; the axes being read
keeps the pre-flush rectangle, its siblings get the post-flush one, and the
divergence is permanent — visible in the rendered figure, and still
present to a later non-mutating read. Eight copies of the idiom existed
(`plottedBox`, `frame` ×2, `panel`, `title` ×2, `textRects`,
`TestE1_map.axesPoints`, `TestE4_panel.seriesBoxHeight`), invisible to the
duplicate-local check because every copy had a different name.

**Repair.** `geo.internal.axesRectPoints` — `(1,:)` axes → `(N,4)`
figure points, the `textRects` grammar — is the one authority; all
eight readers route through it. `TestG2_axesRect`: 13 points, all seven
categories, and the `vectorisation` point (batched == singles, bitwise, on
real panel tiles, read in reverse) IS the PV-157 regression.

**Before/after, identical protocol** (one full suite run to warm, then
N = 40 panel probes): **9/40 → 0/40**, worst spread 0.153266 →
3.52e-16. Binomial p ≈ 4e-5. The cold rate is ~1/12 and unstable
across sessions (10/12 was observed earlier the same day), which is why
warmth was held fixed across arms.

**Findings that changed the design.**
1. *MATLAB rounds the figure's pixel size to an integer for child unit
   conversions* — four heights measured — and a 46-size sweep
   refuted round-to-nearest ([640.5 480.5] → [641 480], half-up in x,
   half-down in y). The rule is inconsistent, so it is deliberately NOT
   reproduced in library code; the half-pixel bound is asserted instead,
   with its derivation (oracle O21). Text extents are read NORMALIZED to
   the axes and scaled by the axes rectangle so no sum straddles the two
   conventions — mixing them failed
   `theTitleClearsTheMapByTheFractionAskedFor` at 0.0203 against 1e-9,
   through the EIGHTH toggle copy in the test helper.
2. *`geo.export`'s `pageHeight` carried the same defect on a figure*: the
   Units round trip is not the identity ([583 398 560 337.4462] →
   [583 646 576 398], the OUTER rectangle). Only the aspect is needed and
   an aspect is unit-free; it reads pixels now.
3. *MATLAB's write path moves figures it was not handed* — a bare
   `exportgraphics` and a bare `print` both moved a second, untouched,
   invisible figure to its outer rectangle. `Position` joined
   `geo.export`'s saved state (restore verified exact over repeated
   cycles); the collateral movement of OTHER figures is documented as a
   LIMITATION, not "fixed", because restoring objects the caller did not
   pass would be the worse trespass. The batch-order test had passed only
   because this defect made two different figures identical — its
   criterion is corrected (per-figure fields flip with the batch), per
   VALIDATION_GUIDE Part 9: corrected, not widened.
4. *Two speed budgets rebaselined from predictions to measurements* (V11,
   partial): `geo.grid / one pass over Z` 0.006→0.090 expected
   (five trials), budget 0.27; the new TestG2 row born measured at 3.9,
   budget 12.

**Numbers measured this round.** Toggle-vs-getpixelposition divergence
rates 7/12, 8/12, 0/8; panel rate 9/40 warm before, 0/40 after; figure
child-rounding samples 337.4462→337, 300.6→301, 300.4→300,
401.5→401, and the refuting [640.5 480.5]→[641 480];
axesRectPoints/toggle cost 3.373, 4.064, 3.867, 3.917 at 190–246 µs
vs 38–70 µs; `geo.grid` validation ratio 0.0967, 0.0898, 0.0858,
0.0899, 0.0906; export PNG heights [327 285 285] → [285 285 285].

**Superseded procedure, frozen.** The read-order probe: build the panel,
`drawnow`, then per tile either `getpixelposition(ax,true)` (arm A) or the
Units toggle in a stated order (arm B); classify by height spread > 0.02;
state the order-reversal prediction in writing before arm B'.

**Tier B postscript — how this push was made.** The machine went
offline after the green gate and before the commit. The tree was
reconstructed in the sandbox from the GitHub state at `8d181be` plus the
24 recorded edit diffs (each applied with an exactly-once assertion; all
24 matched) and the two new files. Licence-free gates on the
reconstruction: `mcheck` 130 files / 0 problems, `provenance_audit` 0,
`ledger_sync` 0, `oracle_sync` clean once O21/O22 landed. The regenerated
`docs/html/geo_export.html` exists only on the offline machine: it was
built by the real generator and verified by the green gate there, and it
is NOT hand-reproduced here, per DOCUMENTATION_GUIDE Part 3. CI's audit
is therefore expected to report exactly one finding, naming that page.

**Binding items a later stage could be wrong for not reading.**
1. **Never set Units to read.** `geo.internal.axesRectPoints` is the one
   reader; the toggle idiom survives only inside `TestG2.byUnitsToggle`,
   as oracle and speed baseline.
2. **The bridge injects into running code.** A call that outlives the
   ~4-minute MCP timeout keeps running; every later call is executed
   INSIDE it, through any `drawnow` — corrupting both. Standing
   rules: one suite run per bridge call, never more; after any timeout,
   zero further calls until the human confirms MATLAB idle. Three wedges
   in one day were caused by ignoring this.
3. `docs/html/geo_export.html` regeneration + one confirming
   `rungeoMapTests("all")` (predict 557) on the machine discharges this
   round's debt; commit the page, nothing else.
4. MATLAB's export routes move figures they were not given. `geo.export`
   restores its own figure exactly; a caller holding several figures
   reads their Position afterwards rather than assuming it.

---

## R-041 — Stage G, G.1c image branch, 24-Aug-2026, **tier B (sandbox + CI)**

**Scope, frozen before code (D-031, D-032).** The `.tif`/`.png`/`.jpg`
branch of `geo.readGrid` only: GeoTIFF tags and world files, `Region` and
`Stride` through the selectors every other reader already uses, a
projected model refused, rotation refused, and the return kind following
the file's content losslessly. Not touched: fetching (D-028),
reprojection (D-025), `geo.basemap`.

**The oracle wrote the fixtures, and its bytes overruled both drafts.**
Five fixtures under `mirror/geomap_mirror/out/fixtures/`, authored by
GDAL (rasterio's bundled libgdal — the route `requirements.txt` names as
load-bearing for exactly this no-root case) from constants
`image_registration.py` states. The Point-raster case was drafted twice,
wrongly, in opposite directions: first "GDAL half-shifts the transform on
write" (rasterio's read-back refuted it — the transform comes back
verbatim), then "the tiepoint IS the stated corner, unshifted" (the TIFF
bytes refuted that — tag 33922 reads `(-29.5, 44.75)` against the stated
`(-30, 45)` corner). The settled fact, measured at byte level and now
stated in the module: GDAL keeps the transform corner-anchored AND writes
a Point tiepoint half a pixel inside, so a spec-compliant reader lands on
the same locations for Area and Point, and only the registration LABEL
differs. `expected()` derives from that evidence; nothing in
`reference_values.json` was regenerated — the committed blob gained
exactly the 18 new `image_fix_*` keys and one comma, so the sync gate's
exact-by-default comparison is untouched for every pre-existing leaf.

**What ran, and what could not.** No MATLAB reaches this sandbox, so the
MATLAB-facing code is certified here only structurally: `mcheck` 0
problems, `ledger_sync` 0, `oracle_sync` 0 new findings,
`provenance_audit` 0, and the mirror's `verify_roundtrip` reading all
five committed fixtures back to their stated constants through rasterio.
Behaviour is CI's to judge; the bridge tier is owed per O37 and this
entry names it. Known unverified-by-any-run risks, stated rather than
hidden: MATLAB's `Tiff` accepting `setTag('ModelPixelScaleTag', ...)` in
the runtime-fixture test, and the `(1,2)` scalar expansion of `Stride`
inside an `arguments` block — both standard, neither measured here.

**Prediction, written before any run: 557 + 14 = 571** (fifteen methods
shipped, one of them the promised in-place conversion of
`theDeferredImagePathRefusesWithItsOwnIdentifier`, which raised the
deferral identifier before checking the disk and now must say
`FileNotFound` like every other format).

**Binding items a later stage could be wrong for not reading.**
1. A GDAL "Point" GeoTIFF's tiepoint is half a pixel inside its
   transform's corner. Do not "fix" `expected()` back to either draft;
   the bytes in `fix_point_dem.tif` are the arbiter and a one-line
   parser of tag 33922 re-proves it.
2. JPEG pixels are lossy-coded and are never reference values; only the
   world-file AXES of `fix_world.jpg` are asserted, deliberately through
   the `.wld` fallback spelling.
3. O14/O15 remain ☐: the fixtures are the parsers' twin, not the
   product. The real files resolve through `geo.dataFolder` and filter
   loudly until the machine that has `E:\DATAPOOL\Borders` runs them.

**Postscript — the suite's first execution, and what the bytes decided.**
Five findings across three CI runs, none reachable from a sandbox:

1. **Tag 34735 is unreachable through the Tiff class**, by name (run
   32689625666) and by numeric id (run 32690474348), while the sibling
   geo tags resolve by name in the same calls. Read from the bytes now,
   with a thirty-line classic-TIFF walk; BigTIFF returns empty and takes
   the documented AssumedGeographic path. This one defect carried three
   symptoms: the Point fixture half a pixel off (an Area shift applied
   to a Point tiepoint), the ProjectedCRS refusal never firing, and
   stray warnings failing the inventory.
2. **The photometric label lies about layout**: a GDAL-written 3-sample
   uint16 GTiff reports ColorType 'grayscale', and the one-band path
   then indexed the planes silently. Classification follows
   SamplesPerPixel now, and the one-band branch refuses a multi-plane
   decode.
3. **The stride criterion was wrong, not the reader**: striding does not
   commute with imageGrid's flip at even row counts ({1,3} vs {4,2}).
   Corrected to the axes-matched comparison, still bitwise per cell.
4. **A teardown deleted an empty string array** and took down the
   refusal test it cleaned for; guarded per candidate.
5. **A provoked warning must go through suppressWarning**, whose help
   documents the exact trap: a disabled warning still sets LASTWARN,
   which is what the inventory reads (run 32691165335, zero failures,
   one inventory entry).

The 572-point count of run 32689625666 was an artefact of the errored
teardown; the suite is 571, as predicted before any run.

**CI verdict, run 32701371669 on `3cbf861`: 555 + 0 + 16 = 571, GREEN
GATE on all seven, audit 0, inventory clean.** The bridge tier is owed
(O37): one `rungeoMapTests("all")` on the machine, predict 571 with the
16 filters filled where the oracle data lives.

---

## R-042 — Stage G.2 (accepting half), 24-Aug-2026, **tier B (sandbox), CI verdict**

**Scope.** D-033/D-034 as approved same day. The producing half shipped in
`shAnalysis` v3.32.0 (`toGrid`; cartography deleted; CI gate) — verified
there at the byte level before this round was scoped, which is what
shrank G.2 from "build a bridge" to "accept one".

**Implementation.** `geo.grid(b)` recognises the payload by field
signature ahead of the idempotent path; Units/Source flow; `FieldKind`
is an always-present constructor field (uniform struct shape, so grid
arrays still concatenate) set only by the bridge path and carried
through `geo.regrid` by explicit assignment. `LatType = "geocentric"`
refused (`geo:grid:GeocentricLatitude`, message carries the 21.4 km
consequence). `geo.symmetricLimits` accepts a grid whole and warns once
(`geo:symmetricLimits:FullField`) on the 1.16e7 m case; isfield-guarded
for pre-D-033 grids loaded from .mat, and the array form keeps `double`
coercion so logicals stay accepted.

**Confirming run.** CI run 32744133818 on `87d4531`:
**562 + 0 + 16 = 578, GREEN GATE on all seven**, audit 0, inventory
clean. Predicted 578 before any run; the +7 reconciles as TestA2 +5,
TestB2 +2. The docs first-red named `geo_grid` and `geo_symmetricLimits`
— two pages, not the predicted three: `regrid`'s change was a body
comment, and the artifact settled the count. Pages committed from the
artifact (D-030), the route's third routine use.

**Findings from the run, repaired in-branch before the green.** Three,
each named by the instrument that owns it (commits `4fccb4d`, `f01be5d`,
`953e6d1`): the oracle gate demanded O16 carry a CITED-NOT-CONSUMED
marker once the ledger row cited it without a consuming test; the audit
caught the new warning identifier undocumented and a version literal
from the other toolbox's changelog quoted where only this toolbox's may
appear; and one repair's second half did not land in its own commit and
followed separately - the push-verified SHA discipline is what made
that visible rather than silent.

**Numbers this round.** None measured; acceptance is routing plus one
field, asserted bitwise against the loose-triple path.

**Binding items a later stage could be wrong for not reading.**
1. **Only `shAnalysis` may author an `shAnalysis` fixture** — O16's
   committed-fixture half and the real ITSG crossing both wait for the
   machine (V13); the literal payload structs in TestA2 certify the
   ACCEPTING half only.
2. The bridge tier is owed for this round (O37): predict **578**.
3. `FieldKind` is set by the bridge path alone; a rebuild PRESERVES,
   never invents. `regrid` carries it; any future rebuilder must.
4. G.4a proceeds per D-034: `geo.animate` in geoMap, importing
   writeAnimation's acceptance lessons (resize race, byte-identity,
   365/340/365) into its test design; `writeAnimation` thins to a
   delegator only after `geo.animate` is verified, in its own round in
   that repository.


## R-043 — Stage G.3, 24-Aug-2026, **tier B (sandbox), CI verdict**

**Scope.** D-035 as recorded: `geo.sample` through one interpolation
authority shared with `geo.regrid`. Frozen out: along-track distance
(a track concern), any analysis (D-025), imageGrid sampling.

**Implementation.** The kernel moved VERBATIM from regrid's pointwise
local to `geo.internal.gridInterpolant` — flip normalisation, the F4
seam pad on a MEASURED IsGlobalLon, the bilinear→'linear' spelling,
extrapolation 'none' — and the two consumers differ only in evaluation
shape: regrid on a tensor, sample at points. Sample-equals-regrid is
asserted BITWISE, which is the decision's own proof that no second
bilinear exists to drift. Tracks accepted whole through `geo.track`'s
own validation; NaN outside coverage and for NaN queries; queries wrap
into the source window.

**O17, confirmed the interesting way.** grdtrack's first run
"disagreed" with the mirror's bilinear by 2.050e-5 — almost exactly
the bilinear's own 2.043e-5 distance from the closed form — because
grdtrack's DEFAULT IS BICUBIC and it sat closer to the truth than the
expectation it was checked against. `-nl` is the recorded oracle
configuration (VALIDATION Part 2: configure the oracle deliberately);
agreement then 3.7e-8, the float32 level GMT stores grids at. Register
row ☑ 24-Aug-2026.

**Findings from the run, repaired in-branch before the green.**
1. The audit's first red was the PREDICTED documentationSync naming
   the touched pages — the D-030 route's fourth routine use.
2. `geo.sample` was absent from the Contents list, and two apparent
   failures shared that one defect.
3. `oracle_sync` REPORTS findings at exit 0: an incomplete O17 date
   ("24-Aug") slipped a `&&` chain because the gate does not fail the
   shell. Noted for an instrument round — a gate change is never
   mixed (WORKFLOW 6b). The date now carries the dd-Mmm-yyyy shape the
   gate re-derives.

**Confirming run.** CI run 32750457295 on `47a86cf`:
**573 + 0 + 16 = 589, GREEN GATE on all seven**, audit 0, inventory
clean, 26 of 27 speed points ran (the 27th is the registered filter).
Predicted 589 before any run; +11 reconciles as TestB2 +11.

**Numbers this round.** grdtrack(-nl) vs mirror bilinear: 3.699e-8
worst over six track points. Mirror bilinear vs closed form: 2.043e-5
(second order in the 1-degree step; informational).

**Binding items a later stage could be wrong for not reading.**
1. **`geo.internal.gridInterpolant` is the only interpolation
   authority.** Any future consumer — G.4b's particle advection
   included — evaluates it; writing a second bilinear reopens the F6
   shape D-035 closed.
2. The `geo.sample` speed row is PREDICTED (expected 2, budget 10);
   the first bridge measurement rebaselines it, V11 style.
3. Bridge tier owed for this round (O37): predict **589**.
4. `oracle_sync`'s exit-0-on-findings behaviour is an open instrument
   item; until that round, read its COUNT, not the shell's verdict.

## R-044 — Stage G.4a, 24-Aug-2026, **tier B (sandbox), CI verdict**

**Scope.** D-034/D-036: `geo.animate`, frames from the page.

**Implementation.** `pageHeight`/`applyPage` moved verbatim to
`geo.internal.figurePage` (D-035 pattern, second use); frames are
`print -RGBImage` at that geometry, so O18's dimensions hold by
construction and getframe's measured transient is bypassed. Pooled
FieldKind-aware CLim with writeAnimation's insertion rule; payload
Names become labels; geocentric refused before the disk; mp4 measured
from VideoWriter's own profile list, both arms asserted so no filter.

**Findings, each repaired against its run.**
1. **The extraction changed a signature** (run 32754845482): dropping
   figurePage's height return errored five export tests across four
   suites. An extraction is verbatim OR it is a change; this one was a
   change and had to say so.
2. Static round (run 32753897592): F13 growth pragma'd instead of
   removed; three help sections missing on figurePage — the audit read
   what mcheck does not, which is the second gate's whole job.
3. **imread's GIF 'Frames' hands back a file-level palette** (run
   32755903272), so two files' index planes are incomparable even with
   identical pixels. Both metamorphic points read back through
   VideoReader instead: RGB frames, no palette, bitwise.
4. The oracle gate's exit-0-on-findings caught the author AGAIN, one
   turn after R-043 recorded it (O18 cited-but-open sailed a && chain).
   The instrument round is now twice-motivated.
5. Contents summaries are H1s character for character; "one" is not
   "ONE" (TestContentsConsistency).

**Confirming run.** CI run 32756945979: **582 + 0 + 16 = 598, GREEN
GATE on all seven**, audit 0. (597 was predicted; the runner counted
598 and its three-way reconcile is the authority — the estimate was
one short, noted, not chased.)

**Binding items.**
1. `geo.internal.figurePage` serves export AND animate; its return is
   part of the contract.
2. Bridge tier owed (O37): one run discharges R-040…R-044 together —
   predict **598** on this content — and fills O14/O15/O16 plus the
   two PREDICTED speed rows (TestA2 geo.grid validation is DONE;
   TestB2 geo.sample and any remaining V11 rows are not).
3. G.4b's advection uses `geo.internal.gridInterpolant` (R-043 item 1)
   and `geo.animate` for its output; both authorities now exist.

## R-045 — The consolidated bridge discharge, 24-Aug-2026, **tier A (batch)**

**One run, six debts.** `rungeoMapTests("all")` on main `9f00621`
(#51 + #52 merged), executed through the new DETACHED BATCH model —
the bridge is a control plane, the suite runs as its own
`matlab -batch` process writing `gate_run.log`, so the 4-minute MCP
timeout and the injection hazard are structural non-events rather than
disciplines. The first attempt under the old model timed out and died
with the killed engine; the model changed instead of the rules
tightening again.

**Verdict: 598 + 0 + 0 = 598, GREEN GATE on all seven, warning
inventory EMPTY, zero filters, 27 of 27 speed points.** Predicted
verbatim before launch. This discharges the O37 rows of R-040, R-041,
R-042, R-043 and R-044 in one measurement; O14 and O15 are confirmed
on the real products (register rows dated); the two PREDICTED speed
rows held inside their wide budgets and keep their expected values
until a dedicated measurement session rebaselines them.

**One finding preceded it, found where only the bridge could** (R-044
sequence, shipped as #52): Windows has the MPEG-4 profile, the mp4
write arm ran for the first time anywhere, and VideoWriter's
mp4FramePadded exposed the H.264 even-dimension contract — repaired as
a refusal with the measurement in the message, and the follow-on
lesson recorded: a help edit ALWAYS pulls a docs cycle behind it, and
the prediction must contain it.

## R-046 — Stage G.4b(i), 24-Aug-2026, **tier B (sandbox), CI verdict**

**Scope.** D-038 as recorded: `geo.overlayVectors`, arrows through the
projection itself; particles are G.4b(ii), their own round.

**Findings, each repaired against its run.**
1. Static round (run 32771635421): five positionals against the
   element convention's three — U and V became required NAMED
   components (a pair that cannot be swapped silently), with
   `MissingComponent` documented at birth; and the test block had
   landed AFTER the classdef end because rfind took a local helper's
   `end` for the class's — placement is now asserted, not assumed.
2. **The element convention, joined instead of skipped** (run
   32772881289, four of five points errored on one cause):
   `geo.internal.elementExtent` normalises crs and reads the extent
   for EVERY element; `geo.project` wants the struct. The count that
   run reported (607 + 20 filters) was an artefact of the errors —
   burst points shift discovery and filters — and the original 603/16
   estimate was right.
3. **The extent mask wraps before it compares** (run 32774189891, two
   failures): a 0..350 grid on a −180..180 map belongs on that map;
   the raw comparison silently masked everything past 180.

**Confirming run.** CI run 32775169692: **587 + 0 + 16 = 603, GREEN
GATE on all seven**, audit 0. Predicted before the run; +5 reconciles
as TestD1 +5.

**Binding items.**
1. Every new element joins `geo.internal.elementExtent` FIRST — three
   positionals, crs normalised, extent masked with wrap. Two runs of
   this round are the price of learning that late.
2. Bridge tier owed (O37): predict **603**.
3. G.4b(ii) (`geo.particles`): advection through
   `geo.internal.gridInterpolant` (R-043 item 1), output through
   `geo.animate`, oracle **O19** = solid-body rotation — a tracer
   returns after exactly one period, closure error = integrator order;
   costless, fileless.

## R-047 — Stage G.4b(ii), 25-Aug-2026, **tier B (sandbox), CI verdict**

**Scope.** D-039 as recorded: `geo.particles`, RK4 through the one
kernel; `geo.animate` gains the `FrameFcn(ax, k)` overlay hook.

**Findings, each repaired against its run.**
1. Predicted docs-only red (particles' page new, animate's help
   changed) — the D-030 route, priced in and paid.
2. First execution, three byte findings in one commit (run
   32812170280): `solidBody` mixed cell-centred lon with posting lat
   and `geo.grid` MEASURED it (`RegistrationAmbiguous` on the round's
   own fixture); the death test's 10-day steps at 20 m/s moved 155
   deg per step so the RK4 midpoint left the window at step 1 —
   `AllDead` refusing a bad test, not a bad function; and the
   convergence threshold was mis-derived.
3. **The convergence claim was mislaid, and the run measured where it
   belongs** (run 32812893377): closure CONSTANT at 5.71/5.32/5.36/
   5.35e-3 deg from 50 to 400 steps — that whole range is the
   bilinear floor of the 1-degree velocity grid (the derived ~3.4e-3
   was the right order). The RK4 slope is asserted at 10 vs 20 steps
   per period, where h^4 towers over the floor; the floor at 200 vs
   400, measured ratio 1.002. Thresholds moved because the claim
   moved, never to let a miss pass.

**Confirming run.** CI run 32815550509: **594 + 0 + 16 = 610, GREEN
GATE on all seven**, audit 0. Predicted before the run; +7 reconciles
as TestB2 +6, TestE5 +1. The 616/22 of the error run was burst
distortion, the R-046 pattern.

**Numbers this round.** O19 closure floor: 5.3e-3 deg over one period
on the 1-degree grid, constant 50→400 steps. Register row carries it.

**Binding items.**
1. `FrameFcn(ax, k)` is `geo.animate`'s overlay contract: after
   geo.map, before the render; callback errors are the caller's,
   undisguised. G.4b(ii) consumes it; anything else may.
2. Bridge tier owed (O37): predict **610**.
3. Stage G remaining: G.5 (CPT/Crameri, design ready), G.6 figure
   survey (needs Matthias's 5–10 figures; the D-037 review set feeds
   it), G.2b path-persistence decision, the oracle_sync exit-code
   instrument round, and the pull_request-synchronize webhook round.

## R-048 — Stage G, bridge discharge + first figure review, 25-Aug-2026, **tier A (batch)**

**The discharge.** Batch on `33b478f` (main + #57), KeepFigures armed:
**610 + 0 + 0 = 610, GREEN GATE on all seven, inventory EMPTY, zero
filters, 27/27 speed** — predicted verbatim. Discharges the O37 rows
of R-045, R-046 and R-047. Batch #1 (old hook) had already confirmed
the same count with two hook-caused gate breaks; both hook defects
were measured live and repaired as #57 (DeleteFcn does not render:
exportgraphics throws FigureMayHaveBeenClosed, print returns 1x1;
warnings escape a try/catch into the inventory).

**The first review set: 402 PNGs, seven examined against their
tests' intent** (the reviewer read the images, not only the names):

| Figure | Verdict |
|---|---|
| D1 branch cut | Bareness INTENTIONAL (element tests draw bare axes; frame/title are the front's). But the image shows contour-FILL fringing across the cut (sawtooth triangles near 30N/30S): the test asserts lines break, nothing asserts fills do. **Candidate PV-A.** |
| D1 broken element (+ empty siblings) | INTENTIONAL: refusal tests open axes and then refuse; an empty capture is the correct picture of a refusal. |
| E1 everything | **Inset overflows the figure and collides with the map ellipse** (candidate PV-B). A teal band overlay degenerates into a bow-tie across the map — a wrapped polygon self-crossing (candidate PV-C). North arrow grazes the ellipse edge (minor, fold into PV-B's placement pass). |
| E2 front backdrop | **The track/swath band is not clipped to the map extent** — it crosses the frame and continues OUTSIDE it (candidate PV-D; the same clip discipline overlayVectors got at birth via elementExtent). |
| E4 four tiles | The profile/strip tile collapses to ~15 px: a fixed data-aspect forced onto a 45-deg-wide, sub-degree-tall strip (candidate PV-E), with PV-D's unclipped band on top. |
| Integration f1 red / f2 blue | INTENTIONAL, verified at the byte: `figure(Color=[1 0 0])` / `[0 0 1]` are the serial-equals-parallel fixtures — the cheapest deterministic renderings for a byte compare. |

**The full-set sweep (402 images).** Machine-side triage with five
detectors — uniformity (std < 2), emptiness (> 98.5 % white), tininess
(< 60 px), extreme aspect (> 8), and border-touch (> 10 % of the 2-px
rim non-white, the overflow detector that would have caught PV-159 and
PV-161): **38 flagged, all 38 explained by their tests' intent** —
refusal and mechanics tests whose empty picture IS the assertion, the
solid-colour export fixtures, and two deliberately squeezed figures
named as such. No sixth defect. STATED LIMIT of the sweep: it sees
emptiness, uniformity and overflow, not wrongness inside a plausible
image — label overlap stays `verifyNoTextOverlap`'s job (V14), and
content-level judgement stays with a reader who knows the intent,
which is how PV-158 (fill fringing) was found in an unflagged image.

**Binding items.**
1. Candidates PV-A…PV-E are REGISTERED as **PV-158…PV-162**, each
   repro-addressed by filename; they await and numbering;
   they are G.6 survey feed, each repro-addressed by its filename.
2. The review workflow is proven end to end: switch → set → the
   reviewer READS the images against test intent — "hard to judge
   without knowing the intent" is solved by giving the review to the
   party that knows the intent.
3. Next after PV triage: G.5 (design ready) or the PV round itself.

## R-049 — Stage G, PV-160 + PV-161, 25-Aug-2026, **tier B (sandbox), CI verdict**

**Scope.** D-040 as recorded: both findings share one root in
`overlayTrack`'s ribbon; one repair site.

**Repair.** One-sided normals at jump ends (a centred difference
across a boundary exit/re-entry flip was the bow-tie); the faces that
would bridge a jump deleted; and the band's amplitude forced to ZERO
at every vertex the clip invented - recognised by the fractional
`SourceIndex` entries the clip already carried - so the ribbon ends
exactly ON the frame. Both review images are regression criteria in
TestE2 (vertex-in-frame; no face base edge over a fifth of the map).

**Findings along the way, each named by its run or its own failure.**
1. TWO scripts died on misquoted anchors AND their command chains kept
   going, shipping half-commits (a heredoc's exit does not stop a
   chain whose next link was appended carelessly). The lesson is now
   procedural: anchors are READ before they are replaced, and a
   replace without an assert is a silent no-op.
2. Which is exactly how the version chain was found broken: Contents
   and CITATION still said 2.0.597 - the 603 and 610 bumps were
   unchecked replaces that never landed - and NO GATE compares the
   Contents version to the CHANGELOG top. Recorded in the changelog;
   owed to the instrument round beside oracle_sync's exit-0.
3. First execution: `findall` on the front's REPORT struct (H.Figure
   is the handle, run 32842305908); then `range` - Statistics
   Toolbox, absent on the base-MATLAB runner - killed both points on
   one line shape (run 32843365174). `diff` is the base spelling.

**Confirming run.** CI run 32847773592: **596 + 0 + 16 = 612, GREEN
GATE on all seven**, audit 0. Predicted. The 614/18 of the error runs
was burst distortion, the R-046 pattern, twice more.

**Binding items.**
1. Bridge tier owed (O37): predict **612**.
2. Instrument round now owes THREE gates: oracle_sync exit-0,
   ledger_sync exit-0 (same shape), and a Contents-vs-CHANGELOG
   version comparison.
3. Next per the confirmed order: PV-159 (inset placement + north
   arrow), then PV-158 (fill fringing at the cut), PV-162 (strip
   tile aspect), then G.5.

## R-050 — Stage G, PV-159, 25-Aug-2026, **tier B (sandbox), CI verdict**

**Scope.** D-041 as recorded: the inset's anchor.

**Diagnosis.** The root was the ANCHOR, not the arithmetic: pinned in
figure points, the inset was the one far-corner decoration that did
not rescale when `print` rendered at page geometry — no resize event
fires there — so on the D-036 export route it overflowed exactly as
the E1 review image shows, and only there (on screen it sat
correctly). The north arrow draws in data coordinates and rescales
already; its grazing of the ellipse edge is cosmetic placement, left
on the PV row for the G.6 survey. Colorbar and scalebar share the
points anchor but sit origin-near, inside every render seen; if a
review image ever shows them drifting, that is their own PV.

**Repair.** The placement arithmetic STAYS in points — box, margins,
collision solver, layout registry — and only the final anchor
converts to normalized, exact because `figurePage` preserves the
aspect. One regression point: anchor units, unit-square containment,
and the normalized rect times the figure point size recovering the
SQUARE the points arithmetic built.

**Confirming run.** CI run 32850460841: **597 + 0 + 16 = 613, GREEN
GATE on all seven**, audit 0 — on the FIRST suite execution: the
pre-push signature reads (basemap makes its own figure; inset takes
axes and crs) cost seconds and saved two repair cycles.

**Binding items.**
1. Bridge tier owed (O37): predict **613**.
2. Next per the confirmed order: PV-158 (fill fringing at the branch
   cut), PV-162 (strip tile aspect), then G.5.

## R-051 — Stage G, PV-158, 25-Aug-2026, **tier B (sandbox), CI verdict**

**Scope.** D-042: the fill breaks where the lines break.

**Repair.** The basemap surface's per-face drawable mask (FaceAlpha
'flat' — the channel already existed) now refuses any face whose
projected edge exceeds 8x the median finite edge: D-040's jump
detector, third application. Line authority and fill authority agree
by construction. The regression point recomputes the threshold
independently of the implementation, asserts no painted face spans
the cut AND that the mask did not erase the map.

**Confirming run.** CI run 32855046750: **598 + 0 + 16 = 614, GREEN
GATE on all seven**, audit 0 — first suite execution, second round in
a row: read-before-write is holding.

**Binding items.**
1. The jump detector now guards lines (D-040), band faces (D-040) and
   fill faces (D-042). A FOURTH consumer should extract it into an
   internal rather than write a fourth copy - noted for whoever gets
   there first.
2. Bridge tier owed (O37): predict **614**.
3. Next: PV-162 (strip tile aspect), then G.5.

## R-052 — Stage G, PV-162, 25-Aug-2026, **tier B (sandbox), CI verdict**

**Scope.** D-043: a degenerate automatic box is widened, not obeyed.

**Repair.** In `geo.internal.mapBackdrop` — the ONE box authority
trackmap and pointmap share — the shorter automatic side rises to at
least an eighth of the longer, symmetric about its midpoint, before
the padding rule: the strip-shaped sibling of the ±0.5° single-point
case already living in that function. Explicit limits never reach the
branch and stay literal, per trackmap's own help doctrine. The E4
tile collapse was `axis equal` doing correct geometry on an
unreadable request.

**Pre-push catch.** The regression first read `R.LonLimit` — the
region's fields are `LonLim`/`LatLim`, READ from the constructor
before CI could say so. Third first-execution green in a row;
read-before-write is now the round rhythm, not a resolution.

**Confirming run.** CI run 32860203086: **599 + 0 + 16 = 615, GREEN
GATE on all seven**, audit 0.

**Binding items.**
1. **PV-158…PV-162 are ALL repaired** — the full first-review-set
   defect list, each closed on its own image as a regression
   criterion, in four rounds (#59, #60, #61, #62).
2. Bridge tier owed (O37): predict **615** — one batch discharges
   R-049 through R-052, and a fresh KeepFigures set can photograph
   the repairs for Matthias's own eyes.
3. Next: **G.5** (CPT/Crameri, design ready); then the instrument
   round (three gates owed), G.6 survey, G.2b.

## R-053 — Stage G, PV-163, 25-Aug-2026, **tier A found it, tier B (CI) confirmed the repair**

**The catch.** The 615 discharge batch failed on ONE point:
`serialEqualsParallel`, Height 3.610242 vs 3.615495. Base rate
measured FIRST (the PV-157 lesson): 6/6 red, hook-independent,
values bit-identical - deterministic, not noise. Root measured to
six decimals: the worker's headless DefaultFigurePosition (703x423,
h/w 0.601707) vs the desktop session's (1394x840, h/w 0.602582) -
each worker derived the page height from ITS OWN default. CI is
structurally blind: headless equals headless there. The second
tier's textbook catch.

**Repair (D-044).** Export the CONTEXT, not the conclusion: the main
DefaultFigurePosition travels into each worker, set before the
builder runs, restored by cleanup - so a worker-born figure inherits
the serial context, for builders with and without their own
Position. Fixing Height up front was rejected (wrong for
self-positioning builders); widening 1e-12 was rejected (the
instrument was right).

**Test sharpened to bite on CI**: the point now FORCES the main
default to an aspect no worker shares. Its power is proven on the
live defect, not on an injected one.

**Confirming run.** CI run 32866631066: **599 + 0 + 16 = 615, GREEN
GATE on all seven**, audit 0. Fourth first-execution green in a row.

**Binding items.**
1. Bridge batch #2 owed: predict **615 = 599 + 0 + 0**, inventory
   empty - discharges R-049 through R-053 in one run and photographs
   the five PV repairs for Matthias's eyes.
2. figure_review/ belongs in .gitignore (the 615 batch found the
   tree "dirty" by one untracked folder) - a one-line rider for the
   next round that touches the repo root.
3. Then G.5.

## R-054 — Stage G, consolidated bridge discharge #2, 25-Aug-2026, **tier A (batch)**

**The discharge.** Batch on `00e724e` (main after #59–#63):
**615 + 0 + 0 = 615, GREEN GATE on all seven, inventory EMPTY, zero
filters, 27/27 speed** — predicted verbatim. Discharges the O37 rows
of R-049 through R-053. A fresh 407-image review set accompanies it
(20260825_180252).

**Repairs photographed and READ against the old defects.**
- E1: the inset sits fully inside the figure, locator and all —
  PV-159 confirmed by eye. It overlaps the ellipse corner by design
  (in-box placement clamps to the plotted box, whose corner lies
  outside a Mollweide ellipse).
- E4: the strip tile is READABLE (37–42°N over 45° width — the 1/8
  legibility floor at work), and the band ends inside the frame —
  PV-162 and the PV-161 clip confirmed by eye.

**A misreading corrected, on the record.** The teal "bow-tie" in E1
and E4 is the WIGGLE'S OWN SIGN CHANGE: obs = sin(lon) flips at 0°,
so the band runs below the line on one side, above on the other,
pinching to zero at the crossing — by design, and still present
after repair because it was never a defect. PV-160's image evidence
was misread; what WAS real is the face-bridging half (a boundary
exit/re-entry inside one run flipping the centred normal), which the
code allowed, the repair removed, and the TestE2 Mollweide
regression now forbids structurally. The lesson: a review image
convicts a MECHANISM only after the mechanism is read — the same
discipline that separated the red/blue integration fixtures from
defects applies to shapes inside real maps.

**Binding items.**
1. R-049…R-053 discharged; the ledger's ◐ rows for them close.
2. figure_review/ still owes its .gitignore line.
3. **Next: G.5** (CPT/Crameri, design ready), then the instrument
   round (three gates owed), G.6 survey, G.2b.

## R-055 — Stage G.5, 25-Aug-2026, **tier B (sandbox), CI verdict**

**Scope.** D-045: the Scientific Colour Maps and the GMT palette verbs.

**Shipped.** vik/roma/broc vendored as data/crameri_colormaps.txt
(cmcrameri distribution, MIT, Crameri doi:10.5281/zenodo.1243862,
provenance in the header), loaded by a SIBLING of the CVD loader and
reachable as plain names. colormaps("read"/"write") speak GMT .cpt:
read keeps the slice table verbatim, write re-emits %.10g via
writelines. figure_review/ joined .gitignore.

**O20 confirmed.** Fixture concretised at design time (the register
said "a published GMT .cpt"; GMT's repo carries none loose to
vendor): cmocean thermal.cpt (Thyng 2016), vendored UNMODIFIED.
Control rows asserted verbatim from the file's own lines; the round
trip re-reads BITWISE. "Unchanged" means values - comments are not
data.

**Findings.** One static red, four classes in one commit, each cured
by its own documented rule: F13 cell-and-vertcat for the grown
array; writelines for the three fprintf lines (the barePrinting gate
is categorical and right); four palette identifiers joined the
ERRORS block; the loader's EXAMPLE. The finding run's docs artifact
was stale by construction and discarded - the next cycle's was
committed. Suite green on its first execution: 604 + 0 + 16 = 620
(run 32881830270).

**Binding items.**
1. Bridge tier owed (O37): predict **620**.
2. **G.6 is the final test** (Matthias, 25-Aug): his 5-10 real
   figures through the toolbox, the north-arrow cosmetic from
   PV-159's remainder on the list. The review workflow (KeepFigures
   batch + machine sweep + read-the-images) is the instrument.
3. Still owed: the instrument round (oracle_sync/ledger_sync exit-0
   + Contents-vs-CHANGELOG version gate), G.2b, the
   pull_request-synchronize webhook.

## R-056 — Stage G.6 build, 25-Aug-2026, **tier B (sandbox), CI verdict**

**Scope.** D-046 + D-047: the acceptance gallery, fourteen depiction
families (STM-deck four, Swarm, Hawaii/ex02, splines/ex29,
wiggles/ex09, insets/ex44, clipping/ex17, Tasman/ex27, Greenland
five-panel, Sinai series, vectors, animate, Hovmoeller, basin), the
g6_all runner, and the rot guard TestG6_gallery (+2 points).

**Confirming run.** 32928418716, green: 606 + 0 + 16 = 622, exactly
as predicted; GREEN GATE all seven; audit clean.

**Findings from the build (each cured by reading, then asserted).**
panel takes a struct ARRAY; panel's Colorbar speaks last/each/none;
the spec carries per-tile Options, CRS and SharedCLim; series reads
NUMERIC Time (its help line 93 - two rounds spent not reading it,
via geo:series:NoTime then a datetime detour); a scenario suite
declares CoveredFunctions EMPTY (TestIntegration's idiom) or the
coverage gate rightly cannot measure it. Bridge-side (pre-MCP-loss):
figs 1, 2, 4a, 4b rendered on the machine; fig 3's 288-tile run was
cut by the MCP timeout and its status is unknown.

**The wishlist (the round's second product).** Panel row/col span;
between-row and embedded colourbar placement; track labels; wiggle
amplitude legend; land-polygon fill; a political-borders element; a
second clipped Basemap layer; a Vectors row in map.

**Binding items.**
1. G.6 is ◐ NOT ☑: built and CI-green, but the ACCEPTANCE is the
   bridge day - g6_all() on the machine, every PNG read against its
   reference - and it has not happened. MCP is down (tool absent).
2. Bridge day also owes: the consolidated suite debt (predict 622
   after merges), fig 3's fate, and one gallery figure with a real
   shAnalysis payload.
3. The wishlist above feeds the Stage-H triage after the verdicts.

## R-057 — Stage G, the instrument round, 25-Aug-2026, **tier B (sandbox), CI verdict**

**Scope.** D-048, honestly shrunk by reading before hardening.

**Confirming run.** 32928420472, green: 622 = 606 + 0 + 16; the new
version_sync gate ran in both gates.sh (4b/6) and ci.yml, self-test
first, zero disagreements.

**What dissolved, recorded per the reversal rule.** oracle_sync and
ledger_sync ALREADY return 1 on findings (oracle with a self-test).
The "exit-0 debt" was a misdiagnosis: the chains that ran past
findings were my own grep patterns in && chains - grep FINDS the
finding line, exits 0, the chain continues. Calling hygiene, not
instruments, was the hole; corrected in-session.

**What shipped.** tools/version_sync.py: Contents.m, CITATION.cff
and the CHANGELOG top entry must agree - the seam where 2.0.603 and
2.0.610 were silently lost (R-049). Fault injection plants a
walked-ahead CHANGELOG in a scratch copy and demands fire (exit 2 on
a silent gate) before the tree is judged.

**Binding items.**
1. Merge order: #66 first, then this (#67 shows only the delta).
2. My own chains: never gate on grep of a finding line; gate on the
   tool's exit code, which is already honest.

## R-058 — Stage G, G.6 verdicts, 27-Aug-2026, **tier A (bridge live) + CI**

**Tier A discharged.** GREEN GATE PASS, 618 + 0 + 4 = 622 on the
machine, all seven conditions. First attempt failed the manifest
condition at zero test failures: MANIFEST.txt is gitignored, is a
local Tier-B transfer artifact, and described a pre-G.5 tree. **CI
regenerates it before verifying and is structurally blind to that
drift.** Rule that was nowhere written: run makeManifest after every
checkout.

**Gallery repairs (mine).** Greenland upright (CenterLongitude -45;
the default is 0 and Greenland sits at -42); matrix stops drawing 288
labelled graticules, 1430 s -> 214 s and readable; wiggles via the
element route, leader track sets Scale for all (Scale is map units
per observation unit, not degrees); splines tiles carry their CRS;
overlayPoints speaks MarkerSize, not Size; a comment inside a
continuation chain ENDS it.

**PV-164, four findings, each measured before and after.**
1. Gap was a fraction of the map diagonal (data units), font is
   points: 523 pt axes 1.90x text height, 151 pt axes 0.05x. Floor
   derived in points.
2. The floor delivered 2.60 of 6.75 pt asked: the map is fitted by
   aspect ratio, so scale comes from the binding direction.
3. drawLabel CENTRES text on the anchor, so half the rectangle
   extends back to the boundary; on slanted edges a corner enters the
   frame. 9 of 10 labels overlapped on a polar tile. Correction is
   the rectangle's support along the normal.
4. THE ROOT: niceTicks' TargetCount was FIXED at 6, so a 151 pt map
   got as many labels as a 523 pt one. Budget now measured from axes
   width and a rendered probe. Same [1 3] polar panel: 33 labels and
   2 cross-tile collisions -> 18 and none.
5. Font was fixed at 9 pt: 2.6% of map height full-size, 9.1% in a
   tile. Now derived at 2.6%, floor 6 pt, cap 9 pt, R5 empty default
   so an explicit 9 is obeyed. map and panel were handing a hard 9
   down, which would have made the repair unreachable; a tile has ONE
   text scale, derived once and given to every front on it.

**Rejected and removed, unshipped.** A delete-the-loser collision
sweep (which label goes depended on drawing order) and a
shared-outer-labels pass that NEVER FIRED (tile list is a cell, the
check read it as a struct array). A guard not shown to fire is worse
than none.

**PV-166 partial.** "last" never meant one bar for the panel: the
last map TILE draws its own, which is why it crossed the fifth map.
"shared" anchors one bar and spans the panel, refusing to draw when
tiles carry different colour limits. INCOMPLETE: routing it through
geo.colorbar and then MOVING the axes loses the cap arrows and
subticks and drops the label on the tick row.

**Binding items.**
1. geo.colorbar needs to be TOLD where to live (explicit position or
   layout anchor). Drawing at one anchor and moving afterwards
   destroys its own geometry - caps, subticks, label.
2. Then: figure size doubled and clamped to groot ScreenSize, in
   geo.internal.figurePage, the one authority for page size.
3. Then PV-165: no authority over the longitude range. Two symptoms,
   one root - a dateline window (lon 160..200) is silently wrapped to
   [-180,180] and drawn as a whole world, and geo.grid accepts a year
   axis (2003..2025) as longitude without refusing or reporting.
4. Open from the reading: overlayVectors does not scale with
   latitude; hillshade default overrides colour (Ambient 0.85 helps);
   timeseries labels a single series "1"; coastline 110m too coarse
   for regional windows; panel wants row/column headers.

## R-059 — Stage G, PV-198 the seam overhang, 28-Aug-2026, **tier A (bridge live), CI outstanding**

**Confirming run.** `preflight()` in a DETACHED `matlab -batch` on the
bridge (win64, R2026a), 454.6 s wall. GREEN GATE PASS, all seven
conditions: **621 + 0 + 4 = 625**, reconciled three ways (suite size,
per-class sum, pass+skip), manifest verified, warning inventory clean,
27 of 27 speed-tagged points ran, figure census 0 leaking methods,
static audit 0 findings. The four filters are the v1-tree-absent
conditional in TestE1c_v1Options, unchanged from R-058. **PREDICTED
620, EXECUTED 621** - see the findings.

**CI verdict, 28-Aug, and it is the half that mattered.** Run
33200613189 on `f84cf28`: GREEN GATE PASS, **609 + 0 + 16 = 625**,
all seven conditions, 26 of 27 speed-tagged points ran. The suite
size is the SAME 625 as the bridge; the twelve extra filters are the
data-dependent `TestC1_io` set, the v1 tree and the parallel point -
all conditional and expected on a hosted runner.
`TestE4_panel/noLabelCollidesAcrossTiles` is absent from the skip
list and there are zero failures, so it RAN and PASSED on hosted
Linux, which it had never done in a fully green run since #68.
`noMeridianLabelReachesPastItsOwnAnchor` ran there too - the
separate confirmation that its premise builds on text metrics other
than this machine's, which was the one risk in choosing the polar
case for it.

**V17 is discharged**, on the condition the row itself named and
nothing less: 0 on BOTH tiers. It clears the D-049 deviation taken
at #68, and no later row may cite D-049 for this point. Both earlier
diagnoses were wrong and are recorded as superseded rather than
deleted: the page (PV-195) and timing were each sound readings when
made, and settling the grid moved the bridge's margin while leaving
CI at exactly 2 pairs - which is what should have pointed at
geometry a session earlier.

**Pre-validation findings.** All measured on the bridge before the
code was written, because the thing to establish was WHY the reverted
attempt failed, not that it did.

1. **The mechanism of that second failure, derived and then
   measured.** PLACEONE pushes a label out by `gap + support`, where
   `support = 0.5*(|nx|*w + |ny|*h)` is the support of a CENTRED
   rectangle along the outward normal. Re-justifying moves the block
   to one side of the anchor, so its reach BACK along the normal
   grows from `|nx|*w/2` to `|nx|*w`. Polar tile 330x260, label 75W:
   clearance **0.0259729** centred, **0.0129272** justified without
   the correction, **0.0255536** with it - 3.94 pt of a 7.84 pt gap
   given away. That is the CI-only frame overlap, quantified on the
   machine that cannot reproduce it.
2. **On a straight edge nx = 0**, so the correction is identically
   zero and the V17 panel geometry is bit-identical to the version
   hosted CI passed. The round therefore keeps the half that worked
   and repairs only the half that did not.
3. **The invariant is ANCHOR-RELATIVE.** XLim-relative is not
   achievable and was tried: the westernmost anchor sits 0.030047
   data units OUTSIDE XLim.
4. **`geo.frame` widens XLim by 8.2% AFTER the labels are placed**
   (0.615686 -> 0.665952 on the polar case), so a text's data-unit
   width grows 8.16% after the fact. Limits only ever move outward,
   so the invariant survives it - but it is why a probe reading
   Extent post-frame disagrees with the placement arithmetic by
   ~1.6%. PRE-EXISTING, not this round, and possibly worth a row.
5. **In the V17 panel, this machine justifies NOTHING.** 0 of the
   panel's meridian labels overhang here, which is the same reason
   the collision has never reproduced on the bridge. A regression
   point built on the panel would have been VACUOUS here and
   meaningful only on CI. It is built on the polar single map
   instead, where the westernmost meridian anchors AT the map's left
   extreme, so its centred block hangs half its width past that
   anchor whatever the font measures - decision margin 0.500 of the
   label's own width, the maximum available, so text metrics cannot
   unbuild the premise.

**Findings from the run.**

1. **The prediction missed by one, and the cause is not this
   change.** It adds exactly one point: TestD2_annotations reads 24
   before and 25 after, confirmed independently by the
   fault-injection run reading 24 + 1. So `main` stands at **620
   passed against a literal of 2.0.619**. `tools/version_sync.py`
   compares Contents.m, CITATION.cff and the CHANGELOG's top entry
   TO EACH OTHER and never to a run, so a chain that is internally
   consistent and collectively behind the evidence is invisible to
   it. The literal moves 619 -> **621** here, absorbing the drift.
   Whether that blind spot earns a ledger row is Matthias's: ids
   PV-199 through PV-205 are already taken on open branches.
2. **The audit caught the help edit in 13 s**, before any push:
   `documentationSync - geo.graticule's help has changed since its
   page was built`. Four of seven red runs on one branch last
   session were findings of exactly this class.
3. **CI's `ledger_sync` refused this record's first heading**, which
   read `## R-059 — PV-198, the seam overhang, ...` after R-058's
   style. `RE_RECORD` requires `## R-0nn — Stage <X>`, so the entry
   was invisible while the PV-198 row citing it was not, and rule 5
   fired: *Part 1.2 cites R-059, which has no entry in RECORDS.md.*
   **This IS PV-196**, met from the other side: the heading form in
   Appendix D is not decoration, and a record that deviates from it
   holds evidence no gate can see. R-058 still does.

**Numbers measured this round.**

| what | value |
|---|---|
| 75W clearance, centred (`main`) | 0.0259729 |
| 75W clearance, justified, no support correction | 0.0129272 |
| 75W clearance, justified, with it | 0.0255536 |
| gap, polar tile 330x260 | 7.84 pt; 302 pt per data unit; axes 201.1 x 182.8 pt |
| westernmost anchor outside XLim | 0.030047 data units |
| worst reach past own anchor: equirect / robinson / mercator | -2.228e-01 / -1.173e+00 / -2.839e-01 |
| worst reach past own anchor: polarstereographic | +0.000e+00 |
| the same on the centred tree (fault injection) | +0.02531, label 75W |
| meridian labels justified in the [1 3] polar panel, this machine | 0 |
| XLim widening by `geo.frame`, polar case | 0.615686 -> 0.665952 (+8.2%) |

**Fault injection.** `git stash push -- +geo/graticule.m` put main's
centred placement under the new point, which reported
*polarstereographic: 1 meridian label(s) reach past their own anchor:
75W by 0.02531* and was silent on the restored tree. The measured
0.02531 is the same overhang the hand probe read, from an instrument
that did not exist when the probe ran. THE VERIFY WAS MOVED BEFORE
THE PREMISE ASSERT in the same cycle: the first ordering aborted on
the premise and never named the label, which is a diagnostic that
tells the next reader the wrong thing.

**Binding items a later stage could be wrong for not reading.**

1. **V17 does not discharge here.** Its condition is 0 on BOTH tiers
   and this machine has always read 0. Only CI supplies the half
   that matters.
2. **PV-198 now has a row in two places** - here and on the
   unmerged #71, with different status. Reconcile at that rebase;
   do not merge both.
3. A full `preflight()` needs a DETACHED `matlab -batch` and
   polling: 454.6 s against the bridge's four-minute reply limit. A
   full run inside one MCP call returns nothing and looks exactly
   like a crashed bridge.
4. **The patch component is the passed count. Measure it; do not
   increment it.** Incrementing is what let 619 stand against 620.


## R-060 — Stage G, batch E the panel, 06-Sep-2026, **tier A (bridge live), CI outstanding**

**Confirming run.** `preflight()` in a DETACHED `matlab -batch` on the
bridge (win64, R2026a, 16 threads), started 23:40. Two runs. The FIRST, on the tree before the version bump and the doc build, read 719 + 2 + 4 = 725 with the two failures the unbuilt page (TestF2_docbuild/theSyncGateCatchesAStalePage, TestStage03_audit/theRealTreeIsClean), the census reporting ONE leaking method (TestE4_panel/aBadTileSizeSaysSo, +3 figures) and the version chain at 712 against 725, which D-062 expects mid-batch; manifest, warning inventory, speed (27 of 27) and coverage ok. The SECOND, after the leak repair, the bump to 2.0.725 and build_help: **GREEN GATE PASS, all eight conditions, 721 + 0 + 4 = 725**, reconciled three ways, figure census 0, static audit 0 findings, version chain 725 = 725, 542.1 s wall. The four filters are the v1-tree-absent set, unchanged.
**PREDICTED 725, EXECUTED 725, both runs** - 712 + 13: two points in
TestG2_axesRect (PV-211) and eleven in TestE4_panel (PV-195 three,
PV-204 one, PV-205 seven). Audit on the final tree: PASS, 0 findings, 18 self-test fixtures.

**CI verdict, run 34062882543 on `91625ac`: RED on the MATLAB suite, 718 + 3 + 5 with the count double-counting one point that both failed and did not complete; static gates and mirror green.** All three red points are TestE4_panel geometry points green on the bridge, and the bar point's premise read the figure 102 pt SHORTER than its page. Mechanism: the self-hosted runner's screen holds 704 px of an 840 px page and the window manager clamps a SHOWN figure after the sizing set has read back; the two rectangle sets of one metamorphic point were read on either side of that clamp. Repair in the same round: geo.panel builds and exports invisible and shows last (Visible option, EMPTY = the root default), the three points measure invisible figures, the suite banner prints the screen. Bridge after the repair: TestE4 35 of 35, audit 0 findings; the THIRD detached gate on that tree (`07ee62e`): **GREEN GATE PASS, 721 + 0 + 4 = 725**, all eight conditions, the banner now reading `screen: 2560 x 1440 px at 96 px/in`. **Second CI run, 34064025794 on `07ee62e`: the runner's banner reads `screen: 1024 x 768 px at 96 px/in`, the three geometry points are green there, and ONE older point is red on CI alone - `theSeriesBoxMatchesTheMapItSharesARowWith` at 6.36e-8 relative against its exact 1e-12 claim: its [1 2] page is 1120 px wide, the shown window is clamped, the height correction reruns on the resized figure and the re-derived positions carry rounding.** The claim is about the built layout, so that point and the pyramid point measure invisible figures like the other geometry points; no tolerance moved. **Fourth detached bridge gate on `f8b4914`: GREEN GATE PASS, 721 + 0 + 4 = 725, all eight conditions.** **Third CI run, 34064875366 on `f8b4914`: GREEN on all three jobs - MATLAB suite 721 + 0 + 4 = 725, all eight conditions on the self-hosted runner (`screen: 1024 x 768 px at 96 px/in`), static gates and mirror green.** Both tiers green on the same tree, which is the verdict; CI's four filters are the same v1-tree-absent set.

**Pre-validation findings, measured on the bridge before code.** Seven
probes, in order, because each one changed what the next asked.

1. **The bridge's default figure is 1045.5 x 630 pt** (a
   DefaultFigurePosition of 1394 x 840 px), a hosted runner's is 420 x
   315. On the [1 3] polar test panel that is 285 x 230 pt tiles here
   and 140 x 315 there: PV-195's premise, confirmed. A Position set
   AFTER creation in points read back exactly, 9 of 9 at three sizes,
   including 1680 x 945 pt on a 1440 px screen.
2. **`nexttile(tl, index, span)` seats and centres the pyramid
   exactly** (523.9987 against 523.9987), raises on a seat past the
   grid, and on an OVERLAPPING seat raises nothing and DELETES the
   earlier axes - a valid handle array with an invalid entry. PV-205
   refuses overlap itself.
3. **The Greenland panel's top-right tile had one text object where
   its neighbours carry six**: PV-171's Row < Rows rule dropped its
   longitude labels with nothing beneath it. A defect already present,
   independent of seats.
4. **The shared bar was still clamped after the room was made**:
   Reserved [50 2 948 36.5], Deficit 21.6 pt. And the readings
   disagreed with each other: `axesRectPoints` gave a tile 250 pt tall
   where a Units toggle gave 230, before and after a drawnow and after
   a resize nudge.
5. **Rendered pixels settled it.** `getframe` on the same panel: the
   map fill of the bottom tile spans y 87.4 .. 297.4 pt where every
   axes reading put its plotted bottom at 43.7 - 37.7 pt apart - while
   the Colorbar = "none" control agreed with its render to a pixel. The
   overhang the bar clears rendered at 6.8 pt against a reading of
   18.9. And the figure was STILL 630 pt tall although the code had
   grown it by 50.3.
6. **The growth is dropped by the window manager on an interactive
   Windows session**: a plain visible figure asked to grow 630 to 680
   read back 630; a tiledlayout figure and a geo.map figure grew; the
   panel's first set read 630 and the identical second set 684.67. The
   invisible build grew to 675 and reported Deficit 0. PV-207's race at
   a second site.
7. **Isolated on a plain layout, with and without a window**: at
   OuterPosition [0 0.25 1 0.75] on a 600 x 400 pt figure,
   `getpixelposition(ax, true)` reads y = 19.0, the rendered box starts
   at 113.6, the axes' fraction composed with the layout's OUTER box
   gives 114.25; `getpixelposition(tl, true)` returns the layout's
   INNER box. **This is PV-211**, the mechanism under 4 and 5, and
   under every "not refreshed" note in panelSharedBar.

**Numbers measured this round.**

| what | value |
|---|---|
| default figure, bridge / hosted runner | 1045.5 x 630 / 420 x 315 pt |
| panel page default, tile | 420 x 315 pt, MATLAB's factory 560 x 420 px at 96 dpi |
| [1 3] polar panel tiles, before / after the page | 285 x 230 pt at 6.00 pt text / 348 x 281 at 7.31; labels 11, 6, 6 both |
| tiled axes: getpixelposition / rendered / composed, y | 19.0 / 113.6 / 114.25 pt |
| Greenland panel bottom tile: read / rendered plotted bottom | 43.7 / 87.4 pt (shared bar); 44.5 / 44.6 (none) |
| label overhang: read / rendered | 18.9 / 6.8 pt |
| bar Clearance / Deficit at the default page | 55.6 / 25.6 pt |
| dead page under the bar, clearance strip | 30.5 pt (fault injection reads 30.54) |
| after the deficit strip: strip, gap, bar above margin, deficit | 27.0, 8.0095, 1.107 = 0.749 + 0.358, 0 |
| text-extent jitter under a 27 pt translation | 8.1687 -> 7.8086 pt |
| pyramid centres, top pair / bottom trio | 523.9987 / 523.9987 pt |
| geo.panel executable lines, before / after | 199 / 154 of 200 (149 before the discard guard) |

**Fault injection, one per row, all fired and all silent on the
repaired tree.** PV-211: the old `getpixelposition` read, 103.9 pt
against a 1.125 bound, full-page point silent both ways. PV-195: the
page authority bypassed, the host-default point reads 225 x 150
against 1045.5 x 630. PV-204: the clearance strip restored, 30.54 pt
against 1.5. PV-205: the Row < Rows and Col > 1 rules restored, both
neighbour points read one text object, the PV-171 full-grid point
silent - the shape of a rule right only where it was tested.

**Findings from the run.**

1. **The audit caught a fourth positional argument** on the new page
   authority (F7's limit is three) before any push; TileSize became an
   option. The other two findings were the unbuilt page, cleared by
   `build_help` after the bump.
2. **The PV-204 margin bound moved from one device pixel to two during
   the round, and the reason is written down**: PV-205's label
   correction moved the strip by a pixel and exposed that a rendered
   text extent moves by a fraction of a pixel under a translation. A
   bound derived from one mechanism had passed by luck; two mechanisms,
   both measured, are the bound now.
3. **The bridge's MCP reply timed out once** on a combined
   TestE4 + TestG2 run; the suites were rerun separately and the
   detached gate is the verdict.


## R-061 — Stage G, batch F the font authority, 07-Sep-2026, **tier A (bridge live), CI outstanding**

**Confirming run.** `preflight()` in a DETACHED `matlab -batch` on the
bridge (win64, R2026a, 16 threads, screen 2560 x 1440). FIRST run, on the tree before the bump and the doc build: 726 + 4 + 6 = 736 as the runner counts, suite size 734; the four failures were the twelve unbuilt pages (TestF2, TestStage03) and ONE real defect - geo.panel set its overall title's face from the option, and an empty face is no longer a face (`MATLAB:class:MATLABConversionError` in two shared-bar points); repaired through the authority. Version chain 725 against 734 as D-062 expects mid-batch; census 0. SECOND run, on the repaired and bumped tree (`c4854cc`): 730 + 0 + 4 = 734, every condition green but the MANIFEST - `altered: RECORDS.md` - because this record's numbering was edited while that run was in flight, an instrument reading its author's own hand; not the tree. THIRD run, same tree, nothing touched: **GREEN GATE PASS, 730 + 0 + 4 = 734, all eight conditions**, 561 s.
**PREDICTED 734, EXECUTED 734, first run** - 725 + 9: seven in
TestD4_textStyle, one each in TestE1_map and TestE4_panel. Audit on the final tree after build_help: PASS, 0 findings.

**CI verdict, run 34081562947 on `92c6dd3` (self-hosted runner, screen 1024 x 768, 8 threads): RED, 726 + 4 + 4 = 734 - four points red there and green on every bridge gate.** The two new ratio points read the title's basis LARGER than the labels': 0.07 per cent on one map, **17 per cent in a [1 3] tile** (ratio 1.684 against 1.444); and two TestE5_animate points saw frames differ between identical stacks. Mechanism, from the numbers: each element read the axes rectangle at its own moment, and on that machine the rectangle moves between the graticule's draw and the title's - limits reserved, a colour bar's room - by amounts the bridge never showed. **Repair: the basis is computed at the FIRST ask on an axes and kept in the layout registry; every later element on that axes derives from the stored number** (an explicit size bypasses the store - nothing was derived). One text scale per axes is only true if it is computed once. One point added, `theBasisIsFixedAtTheFirstAskOnAnAxes`: the axes resized 1.3x between two asks, the second returns 13/9 of the first bitwise. `TestIntegration/composedEqualsFront` followed: its hand composition said `FontSize = 9` where the front now derives and registers a basis, so it says nothing about fonts, as the front does. Suite size moves to 735. **FOURTH bridge gate on `a40f797`, pre-bump: 730 + 1 + 4 = 735, predicted 735**, the one failure `TestE1_map/oneCallEqualsTheElementsCalledByHand` for the same reason as the integration point - its hand composition named `FontSize = 9` and so registered one kind fewer than the front; it and the E1 speed pair now derive as the front does. Version set to 2.0.735 from the measurement. **FIFTH gate on the bumped tree `3aec64d`: GREEN GATE PASS, 731 + 0 + 4 = 735, all eight conditions.** **CI run 34083749506 on the same tree: RED on two points only, both `TestE5_animate` - `reversingTheStackReversesTheFrames` and `theStackWideScaleIsWhatEveryFrameIsDrawnUnder` - identical stacks rendering different frames; the ratio points are green there now, so the basis-once repair holds on that machine.** Measured on the bridge with the runner's default figure (560 x 420 px) set on the root: HEADLESS, both the pre-batch tree (2.0.725) and this one pass the two points twice of twice; INTERACTIVELY, both trees are nondeterministic at that size - `print -RGBImage` of ONE figure five times reads [0 2533 2533 2533 2533] differing pixels on the old tree and [0 2750 2750 2750 2750] on this one, fresh identical figures [0 237 237 2551 237] and [0 240 0 2807 0], an explicit integer FontSize = 7 no better ([0 2809 2752 2809 2752]). So the first render of a figure at that size differs from every later render in an interactive session, on a tree this batch never touched: a PV-207-family platform finding, recorded, not this row's. Its geometry is identical frame to frame (basis 6.6749, rect to the digit) and the pixels that differ sit in the bottom strip - the bar and the longitude labels. What CI does with it is unknown from here, so the two points now carry the instrument: each frame's figure size, axes rectangle, basis and label sizes travel in the diagnostic with the count and box of the differing pixels. The next CI run read it - **run 34089089320 on `01d3053`: geometry IDENTICAL on both sides (fig 703 x 442 px, basis 6.7225, rectangles to the digit) and 827 of 3950 pixels differing, rows 32..49 of 50, cols 16..65 - the colour-bar strip, whose numbers were 6.7225 pt.** Before this batch that text was 9 pt and the runner rendered every run identically; at a fractional size it does not. **Repair: a derived size is a WHOLE POINT** - the basis rounded, then each role - which is what typesetting and GMT's FONT_* defaults use; at the cap 9, 8, 11 and 13 stand unchanged, and below it a role is within half a point over the basis of its ratio, |round(r b)/b - r| <= 0.5/b, which is now the bound the three ratio points assert, derived rather than chosen (the old literal 13 over 7 pt labels is off by 0.41 against a bound of 0.071). Bridge after: D4 8 of 8, E1 and E4 ratio points, E5 10 of 10; tenth detached gate on `d402a4d` GREEN, 731 + 0 + 4 = 735, all eight. **CI run 34090406873 on the same tree REFUTES the whole-point hypothesis as the mechanism: basis 7.0000 on both sides, geometry identical, and 829 of 3950 pixels still differ in rows 32..49, cols 16..65 - the colour-bar strip, nearly all of it, which is a bar shifted or sized differently between two figures of identical axes geometry, not glyph noise.** The whole point stays (it is the right typographic unit and the tests are written to it), but it is not the repair. The instrument now carries the bar's own Reserved rectangle, clearance and deficit per frame; the next CI run reads it.

**Pre-validation, from reading rather than running, because the row is
a design consolidation with no numeric claim to mirror.** Measured
facts it rested on, re-read before code: the row counted eleven files
and there were twelve - `geo.overlayTrack`'s wiggle key carried a bare
`'Helvetica', 8` outside any option; and `geo.graticule`'s own
`resolveFontSize` still toggled the axes' Units to points, the PV-157
idiom that `tileTextScale` had removed from its copy. Both retired.

**What was decided, and where it is written.** D-066: the basis is
PV-164's, unchanged (2.6% of the axes height, floor 6, cap 9), and the
per-role ratios - annotation 1, inline 8/9, emblem 11/9, title 13/9 -
reproduce the 9, 8, 11 and 13 pt the toolbox shipped, so a figure at
the cap is unchanged to the bit. GMT's 4/3 and 2 were read and not
adopted; moving the defaults would be a second decision under the
D-063 rule. Every public FontSize and FontName default is EMPTY (R5),
the panel hands down only what its caller said, and one literal
"Helvetica" remains, in the authority.

**Numbers measured this round.**

| what | value |
|---|---|
| role sizes at the cap (500 pt axes) | 9, 8, 11, 13 pt, at TolGeom |
| basis on 100 / 300 / 500 pt axes | 6 (floor) / 7.8 / 9 (cap) |
| [1 3] polar tile: labels / title | 7.31 / 10.56 pt, ratio 13/9 to 8 eps |
| one map on the bridge: labels / bar numbers / title | 9 / 9 / 13 pt |
| fault injection, title fixed at 13: tile point | 1.78 against 13/9, reads 0.362 over |
| the same on the map point and the cap point, this host | silent - the default figure sits at the cap |
| suites rerun on the bridge before the gate | D1, D2, D3a, D3b, D4, E1, E2, E3, E4, E5, G6: 0 failures |

**Fault injection.** The title role's ratio replaced by the old
literal 13. The tile point fires on all three tiles (0.362 and 0.335
over 13/9); `everyTextOnAMapStandsInTheRoleRatios` and
`theRatiosReproduceTheShippedSizesAtTheCap` stay silent on the bridge,
whose default figure reaches the cap where 13 and 13/9 x 9 coincide.
That is the asymmetry PV-173 was filed on and why the tile point
exists; on the self-hosted runner's 420 x 315 figure the map point
bites too, which is a tier difference worth having.

**Findings from the round.**

1. **Twelve files, not eleven.** A literal outside an arguments block
   is invisible to a count of option defaults; the grep that found it
   looked for the face, not the option.
2. **A PV-157 idiom survived in `geo.graticule` for ten days after
   PV-193 retired it from `tileTextScale`**, because the two copies of
   one rule were never compared. R1's cost, measured in days.
3. **One interactive failure that did not reproduce**: `TestE4_panel/thePageDoesNotDependOnTheHostsDefaultFigure` read the second panel's tile rectangles about 1 per cent larger than the first's (354.3 against 350.6 pt wide, y 76.3 against 62.0) in ONE full interactive run of three, immediately after `clear functions`; alone it passed twice, in the next full interactive run it passed, and every detached gate passed it. Not this round's row and not a tolerance question - the point is bitwise on purpose - but written down as a watch item in the PV-207 family: something in an interactive session's first layout pass after a clear is not the same as the second.
4. **The MCP bridge timed out twice** on combined suite runs (E4 + G2,
   then E1 + E4); every suite was rerun alone and the detached gate is
   the verdict. Two suites per call is the limit on this machine.

**The animation points, closed as a NAMED DEVIATION under D-049, debt
V18.** Six CI runs on this branch, one thing left: TestE5_animate's
three render-identity points - `reRenderingAFrameIsByteIdentical`,
`reversingTheStackReversesTheFrames`,
`theStackWideScaleIsWhatEveryFrameIsDrawnUnder` - are red on the
self-hosted runner INTERMITTENTLY, one or two of three per run, never
the same set, and green on every bridge gate (eleven) and headless on
the bridge at the runner's own figure size on both the pre-batch and
this tree. What the instrument established on the runner, run by run:
geometry identical to the digit on both sides (figure 703 x 442 px,
axes, basis 7, the bar's rectangle, clearance and deficit), and 827 to
829 of 3950 pixels differing in the colour-bar strip - nearly all of
it; whole-point sizes did not change it; a `drawnow` added to the
instrument changed the frame heights it was there to observe (48
against 50 rows) and was removed. What the bridge established: at the
runner's figure size, interactively, the FIRST render of a figure
differs from every later one on the pre-batch tree as much as on this
one, and the first figure of a process lays its graticule labels out
differently from the second, headless, on both trees. So the runner
has a render path this batch's smaller bar text falls into and 9 pt
did not; which path is unknown from here.

**PV-212 was attempted in this round and REFUTED, which is why it is a
row and not a commit.** Building every frame on one tile's page
through `panelPage` (the panel's authority, 560 x 420 px on every
host) made the frames flip: interactively on Windows a figure sized
AFTER creation alternates between 560 and 576 px on fresh figures
(6 of 6 alternating), settles at the OUTER 576 x 459 on a figure that
is reused and reset each frame (6 of 6), and a figure created with its
Position in points reads 576.33 x 459 one time in six. Only the
default-sized figure never flips - which is what `geo.animate` had.
Reverted; the instruments stay.

**Discharge condition, named:** PV-212 lands with a mechanism that
survives the window manager, and the three points read green on both
tiers over three consecutive CI runs. Until then the deviation is
V18: red intermittently on CI, green on every bridge gate. **Final CI run on this branch, 34096385357 on `72ddbd4`: 728 + 3 + 4 = 735 - exactly the three named points and nothing else; static gates and mirror green.** The version chain, manifest, warning inventory, speed, coverage and census read ok there; V18 is the whole difference between the tiers.

## R-062 — Stage G, the animation render race, 07-Sep-2026, **tier A (bridge live) + CI**

**What this round set out to do.** #121 was merged with three
`TestE5_animate` render-identity points red on the self-hosted runner
under D-049 and debt V18, mechanism unknown. This round found the
mechanism, refuted two candidate repairs - including one of its own that
was briefly committed and reverted - and left the repair itself
undecided, because the two candidates that reach it are refuted and the
third is a promise-level decision.

**FINDING 1: geoMap draws the same scene both times, exactly.** Through
`FrameFcn`, inside `geo.animate`'s loop, both animations of one grid
were dumped in full: figure size, axes rectangle, text basis 7.0000, the
twelve graticule labels WITH THEIR STRINGS, their font size, the three
bar numbers with their strings and size, the bar's rectangle, clearance
and deficit, the cap count, `CLim`, the basemap surface's CData sum, and
the meridian and parallel counts. **Every one identical.** What differs
is the raster, not the drawing. That kills the whole family of
explanations this project had been carrying - a label budget read from a
warm-up-sensitive probe, a tick count on a knife edge, a stale
rectangle - and it is the finding the six earlier CI rounds could not
reach, because a count and a bounding box cannot tell a different
drawing from a different rasterisation.

**FINDING 2: the difference is the COLOUR BAR, and the codec spreads
it.** Raw `print -RGBImage` output, compared before any encoder: **181
pixels of a 79 x 50 frame, rows 45..49, cols 23..60 - the bar and
nothing else - amplitude max 191 of 255, median 86.** The AVI points on
CI report 827-829 pixels over rows 32..49, cols 16..65: that is the
16 x 16 chroma-subsampled MJPEG macroblock footprint of the same bar
region, not a bigger defect. The GIF point amplifies differently - the
two files get different 256-colour palettes, so the reconstruction
differs over 669 pixels. One small difference, three different-looking
numbers.

**FINDING 3: it reaches `geo.export`, so it is not a test artefact.**
Eight exported PNGs of one map, same conditions: **one of the eight
carried the odd bar**, same region, same amplitude. A published figure
can have it. Recorded as PV-214 - it is the part of this that is a
user-visible defect rather than a test disagreement.

**FINDING 4: a deterministic observable, and what it did not buy.**
After `geo.internal.figurePage` returns, the map axes STILL moves on the
next `drawnow` - 6 builds of 6. The figure is rasterised with a relayout
queued: `geo.colorbar`'s `makeRoom` grows the figure, that queues the
SizeChanged listener the layout registry attaches, and it runs at the
next flush. **The obvious repair was tried and is REFUTED.** A `drawnow`
at the end of `figurePage` stabilised a hand-rolled render loop (12 of
12 identical where the baseline gave 2 groups), and then, on
`geo.animate`'s own figure lifecycle - create the next figure, then
close the previous - it made the FIRST render differ from the following
nineteen where the unpatched tree was clean 20 of 20. It was committed,
measured, and reverted the same round. A second candidate, the same
settle inside `geo.animate` before `print`, showed no measurable benefit:
0 bad comparisons in 80 on the unpatched tree, the patched tree and the
pre-batch tree alike.

**FINDING 5: batch F did not introduce it.** The pre-batch tree
(2.0.725) and this one behave identically in every local experiment,
including at the runner's own default figure size. What batch F changed
is the odds: the bar's numbers went from a fixed 9 pt to a derived 7 pt,
which changes the bar's height and therefore how far `makeRoom` grows
the figure.

**FINDING 6: the strongest lever for a future repair.** The bridge at
its own default figure (1394 x 840 px) has never shown it: there the bar
fits and `makeRoom` does not resize the figure at all (deficit 0). At
the runner's 703 x 420 the bar grows the figure on every frame (deficit
14.767) and the race appears. **The race needs geoMap to resize the
figure mid-draw**, which is PV-153's clamp seen from a third side.

**Numbers measured this round.**

| what | value |
|---|---|
| raw bar difference, when it occurs | 181 px of 3950, rows 45..49, amp max 191 median 86 |
| the same through MJPEG (what CI compares) | 827-829 px, rows 32..49, cols 16..65 |
| the same through a GIF palette | 669 px, different palettes |
| rate with a prior 50 dpi print in the process | 1 odd render in 8 to 12 |
| rate without it | 0 in 80 comparisons, three trees |
| `geo.export` written files carrying it | 1 of 8 |
| axes moves on a drawnow after `figurePage` | 6 of 6 |
| settle in `figurePage`, animate's lifecycle | 2 distinct of 20 (unpatched: 1 of 20) - REFUTED |
| settle in `geo.animate` before print | 0 of 80 both ways - no measurable benefit |
| bar growth: bridge default / runner default | deficit 0 / deficit 14.767 |

**CI, and the merge.** #121 was merged accidentally at 12:58 with the
deviation standing. **The merge commit's own run, 34124827291 on
`93cb1c8`, is GREEN: 731 + 0 + 4 = 735, all eight conditions, zero
failures**, so `main` is not in a broken state - but the same tree was
red in seven consecutive `pull_request` runs on the branch. Identical
sources, different event: worth holding beside the `pull_request`
-versus-`push` nondeterminism this project already recorded at PV-194,
and not yet explained.

**FINDING 7, from CI run 34128273030, and it settles the biggest question: THE RUNNER'S RENDERER IS NOT THE PROBLEM.** The premise point shipped in this round draws no geoMap at all - a bare figure with a surface and one 7 pt text object, paged by hand - and on that machine one figure printed twice, and two identically built figures printed once each, come back IDENTICAL at 50 and at 200 dpi. So byte-identical frames ARE deliverable there, the three identity points are asserting a property the platform can keep, and the race is geoMap's to fix. The amplitude the same run reports on the failing comparison is the codec's signature and not a second defect: max 210 but median 4, with 547 of 829 pixels inside five levels and 185 of them near-white in both.

**FINDING 8: a THIRD settle placement, refuted the same day.** Settling where the disturbance is created - a DRAWNOW in GEO.COLORBAR's MAKEROOM, immediately after it grows the figure and moves the axes - halved the observable (the print before and after a settle differed 2 builds of 6 where it had differed 4, and the axes stopped moving in 1 of 6) and then FAILED for a worse reason: frame sizes varied, 44, 48 and 50 rows for one source, which GEO.ANIMATE refuses outright. Adding the FIGUREPAGE settle on top of it did the same. **Every settle tried so far - at the rasteriser, before the print, and at the disturbance - is refuted, and the third is the one that says why: the pending relayout cannot be applied from inside the drawing path without moving the geometry the page is then computed from.** What remains untried is removing the disturbance itself, which is PV-153's open repair.

**FINDING 9, and it is the root: THE GROWTH DOES NOT SURVIVE THE PRINT.** Reading the figure after `figurePage` and again after `print`, six builds of one map at the runner's figure size: **703 x 439.689 px before the raster in all six, and 703 x 420 after it in three of them** - 420 being the size before `makeRoom` grew it by the 14.767 pt deficit. Where the growth is lost the map axes moves 11.5 pt between the page and the raster, and the colour bar is drawn for a page that is no longer there. That is the whole defect, and it is not a queue, a flush or a font: an invisible figure grown mid-draw does not reliably keep the growth through `print`.

**FINDING 10, the control that says what to do about it.** The same six builds with the bar told the caller owns the page - `Anchor` set, so `makeRoom` never fires and the figure is never grown - give **zero variance: the axes does not move at all, the figure stays 703 x 420, and two prints of it are byte-identical, 6 of 6.** Remove the growth and the race goes with it.

**Route 1 is therefore EXHAUSTED, and the count of refutations is the finding.** Six placements tried against this: a `drawnow` at the end of `figurePage` (animate's lifecycle got worse), one in `geo.animate` before the print (nothing measurable), one in `makeRoom` (frame sizes varied 44, 48, 50), `drawnow nocallbacks` in `makeRoom` (still lost the growth, and the lifecycle regressed), a SYNCHRONOUS `layout("update")` in `makeRoom` (harmless - frame sizes stayed put, 20 of 20 - but the growth is still discarded), and growing the figure without touching its Units, which is PV-157's rule applied where it had been missed (also no change). Nothing that settles or re-settles the queue can help, because the queue is not the mechanism: the figure resize itself is what does not stick.


**THE REPAIR, and it is the one PV-153 named three months ago (D-067).**
Matthias took the decision on the measurement above: the colour bar makes
room by shrinking the MAP from its bottom edge, and the figure is left
alone. Nothing is resized, so nothing is queued, and there is no growth
to be lost. The geometry is RECOMPUTED after the shrink rather than
patched - the bar's length is a fraction of the map's width and its
clearance is measured from the map's labels, so a map that just moved
invalidates both - which is why `layoutOf` was split into a pure
`computeGeom` and a bounded loop around it. How much the map gives up
follows `plottedBox` read backwards: a map fitted by its HEIGHT moves its
plotted bottom by everything the axes gives up, a map fitted by its WIDTH
is re-centred in what is left and moves by half, so the ask is the
deficit or twice it. The loop is capped at four passes, the map may not
lose more than half its height, and a residual is still reported through
`H.Deficit` exactly as the clamp always did (R4).

**Measured after, on the bridge, at the runner's own figure size.**

| what | before | after |
|---|---|---|
| figure after the page vs after the raster | 439.689 px then 420 px, 3 builds of 6 | 420 px both, 6 of 6 |
| axes movement across the raster | 11.5 pt where the growth was lost | 0, 6 of 6 |
| two rasters of one map | differ 1 render in 8 to 12, 181 px, amplitude 191 | identical, 6 of 6 |
| animation comparisons | 1 bad in 45 locally, 2-3 per CI run | **0 bad of 80** |
| `geo.export` written files | 2 distinct of 8 | 1 distinct of 8 |
| the map's axes at 703 x 420 px | [68.54 49.38 408.62 256.54] | [68.54 64.18 408.62 227.19] |

The map gives up 29.35 pt of height - twice the 14.767 pt deficit,
because this map is width-bound and re-centres - and keeps its top edge,
its width and its position. That is the cost D-067 accepted, and it is
paid only where the bar did not fit: at the developer machine's own
default figure this never fires at all.

**Three points in TestD2b, each fault-injected against the old growth in
the same round.** The figure handed in is the figure given back and the
deficit closes (injected: the figure was resized and the deficit read
12.686); the map keeps its top edge and its width (injected: it lost
height from the top); two rasters of one map agree, before and after a
DRAWNOW (injected: both differ). The whole local suite is green with the
map geometry changed - 732 + 0 + 4 = 736 before the new points - which is
worth stating plainly: nothing in the acceptance set had been depending
on the page growing.


**V18 IS DISCHARGED, on the condition it set itself.** Run 34148124273
on `a9cefa0`, executed four consecutive times on the self-hosted runner:
**735 + 0 + 4 = 739 with zero failures every time**, all eight gate
conditions, the three render-identity points passing in each. Three of
the four were green on all three jobs; the odd one's mirror job was
cancelled by the workflow's own concurrency rule, which touches neither
the MATLAB suite nor these points, and a fourth run was taken rather
than argue the case. The bridge agrees at the same count. Six red runs
on the branch that raised this became four green in a row on the tree
that repaired it.

**What shipped from the forensic half of this round.** The forensics: `frameReport` now
prints the amplitude and its histogram beside the count and the box, so
a difference of one level and a difference of 191 can never again be
read as the same event; and a premise point asserts, with no geoMap
drawing in it, that this machine returns the same pixels for one figure
printed twice and for two identically built figures. **No repair**: the
two candidates that reach the mechanism are refuted above, and the third
- restating what an animation may promise about its frames - is a
promise, so it is Matthias's.

## R-063 — Stage G, batch G the residuals, 07-Sep-2026, **tier A (bridge live)**

**What this round set out to do.** Close batch G: PV-157's remainder, PV-180b's clipped ribbon, PV-210's corner normal. One of the three was work; the other two are refuted by measurement, and one of the two refutations found a defect in a measuring instrument that several rows have been reading.

**FINDING 1: PV-157's two stated debts are PAID, on evidence rather than on "CI has been green since".** (a) The regenerated `docs/html/geo_export.html` exists and its embedded `helpsha256` 381b700e75b97f8b16bed25aeed0fd3fe7c5223afbb3cb61a12923cfac84b974 equals the digest recomputed from `+geo/export.m`'s help block by the project's own algorithm (`docbuild/build_help.m:206`, `tools/geoMapAudit.m:591`) — a CONTENT comparison, not a version stamp. The replication was validated across all 51 `geo.*` rows in `Contents.m`, 51 of 51 matching, and it took reproducing MATLAB's `uint8()` Latin-1 byte truncation to get there: a first attempt in UTF-8 mismatched on exactly the six `+geo/*.m` files containing non-ASCII characters (`region`, `greatCircle`, `hillshade`, `cache`, `basemap`, `particles`), which would have been read as six stale pages. (b) The CI leg: `d02ed9b` is an ancestor of `main`, and run 34157908646 on `d996fe4` is green on all three jobs including the MATLAB suite, which runs `geoMapAudit()` and `rungeoMapTests('all')`; `tests/TestG2_axesRect.m` (15 points, PV-157's own regression suite) is collected by `TestSuite.fromFolder` and appears in neither `FILTERS.md` nor `EXEMPTIONS.md`. **Honest limit:** the run on that specific 23-Aug push does not exist and never will, so read literally the debt is undischargeable; what is paid is the same code plus its regression instrument, green on CI today.

**FINDING 2: the PV-157 REPAIR was incomplete — three copies alive in library code.** `+geo/graticule.m:375-378` (`labelBudget`, called from `graticule.m:285`), `+geo/graticule.m:611-614` (`minimumGap`, from `:504`) and `+geo/stipple.m:247-250` (`axesInches`, from `:196`). All three read Position after mutating Units, which is precisely what PV-157 removed, and all three run under the condition PV-157 measured: `geo.map` dispatches `geo.graticule` at `map.m:305` and `geo.panel` builds tiles of maps, so `labelBudget` and `minimumGap` execute on layout-managed axes — the case `d02ed9b` recorded as reading 62.214 pt against its siblings' 52.679. They were never in the repair's diff: `d02ed9b` touched `plottedBox`, `textRects`, `colorbar`, `frame`, `panel`, `title`, `TestE1_map`, `TestE4_panel` and the new `axesRectPoints.m`; `graticule.m` and `stipple.m` are not in it. Six more copies survive in `tests/TestD2b_colorbarInset.m` (:124-127, :150-151, :159-160, :172-173, :176-177, :488-491), on a colorbar's `H.Axes`; left for their own round and recorded here.

**FINDING 3: nothing in the audit looked for the idiom, which is why it leaked three times.** `grep` for "Units" over `tools/geoMapAudit.m` returned zero hits; `checkForbidden`'s banned list has no entry for it. PV-193 found an eighth copy in `tileTextScale` after the sweep; PV-173 retired `graticule`'s `resolveFontSize` for exactly this reason on 07-Sep and left the two copies above alive in the same file the same day. **Repair: `unitsToggleReads`**, the audit's seventeenth check. It flags a Units WRITE followed within ten lines by a Position READ of the same handle inside `+geo`. It needs no list of safe cases: a text object's Units are set to read its `Extent`, a layout's to read its `OuterPosition`, and a Position WRITE after a Units write is how a rectangle is applied (`colorbar.m:977`) — none match. A FIGURE is exempt and earns it by DECLARING the handle `matlab.ui.Figure` in an arguments block, never by its name (R3); `panelSharedBar`'s `makeRoomBelow` now declares its two handles for that reason.

**Fault-injected twice, and the first injection failed usefully.** `stripComments` blanks string LITERALS as well as comments, so in the stripped text `'Units'` is gone and the first version of the check matched nothing at all. The audit's own self-test said so on its first run — *"unitsToggleReads FAILED ... A CHECK IS NOT PROVED - its claims are void"* — which is the harness doing exactly its job. Every other check keys on a function NAME, which survives stripping; this one keys on an argument, which does not. It now reads the raw lines and uses the stripped line only to decide whether line k is code. Second injection, on the REAL tree: the pre-repair `+geo/stipple.m` reinstated, and the check named `+geo\stipple.m:248` with the read at 249. Silent on the healthy control, on the healthy fixture and on the repaired tree, 173 files scanned, 102 of them in `+geo`.

**FINDING 4: PV-210's defect DOES NOT EXIST, and the instrument that reported it is wrong.** The row states that at a boundary corner `outwardNormal` returns a sign that is not the outward one, and that two labels pay for it: *"with an inside frame, 18 of 20 labels move in and 90N/90S stay out, at y 544.4..556.8 against a map top of 542.1"*. Measured on the demo grid (`GeoMapTestCase.demoGrid`, cell-registered, extent exactly ±180 × ±90), `StepLon = StepLat = 30`, inside frame:

| | measured |
|---|---|
| labels | 20 — 13 meridians on the bottom edge, 7 parallels on the left |
| anchored on a corner | **4**, not 2: lon ±180 and lat ±90 |
| reported as escaping by `textRects` vs `plottedBox` | 2 — the parallels only |
| normal returned at 90N | (-1, 0) — which IS outward. The row's "wrong sign" is not reproduced |
| why the meridians do not escape | they are justified against `lonSpan` (PV-198); a parallel is passed `[]` and has no such bound |

Then the raster, which settles it. Two prints of the same figure, one with the label visible and one with it hidden, differenced: the differing pixels ARE the glyphs.

| label | glyphs DRAWN | `textRects` says | plotted box |
|---|---|---|---|
| 90N | y **253..258** | y 266.5..275.3 | 54.04..271.99 |
| 90S | y **69..74** | y 50.7..59.6 | 54.04..271.99 |

**Both labels are drawn 14 and 15 points INSIDE the plotted box.** They have never escaped. `geo.internal.textRects` over-reports by 13.5 to 17 points vertically, and PV-174's exemption, PV-210's whole premise and the row's 544.4/542.1 numbers are its output.

**FINDING 5, and the one that matters most: PV-215, the conversion in `geo.internal.textRects` is wrong on any letterboxed axes.** It reads the extent normalized to the axes and scales it by `geo.internal.axesRectPoints` — the axes POSITION rectangle — and MATLAB's normalized units are relative to the letterboxed PLOT BOX. Measured on this figure: axes rect y 34.65..291.375 (height 256.725), plotted box y 54.04..271.99 (height 217.95), so the vertical stretch is 256.725/217.95 = **1.178**, and for the label at data y = 1.509028 rad the plotted-box conversion predicts a glyph top of 258.32 against 258 drawn, while the axes-rect conversion gives 275.31. Horizontally it is right here only because this axes letterboxes vertically only — the width binds, so `plottedBox(1)` and `(3)` equal the axes rect's. `plottedBox` itself is CONFIRMED CORRECT against the raster: basemap alone, drawn ink x 69..478 y 60..266 against `plottedBox` 68.54..477.16 × 60.86..265.17.

**What PV-215 reaches.** `textRects` is called by `geo.internal.labelOverhang` (which feeds the colorbar's `Deficit`, so it reaches D-067's shrink), by `geo.graticule`'s collision pass, by `geo.overlayContours`, `geo.overlayTrack` and `geo.scalebar`, and by eight test points. The error is anisotropic, so it does not cancel even where rectangles are compared to each other. **Not repaired in this batch, deliberately:** it moves colorbar geometry, label collisions and several frozen numbers at once, one week after D-067 changed the colorbar's geometry for a different reason, and WORKFLOW_GUIDE Part 6b is explicit that a substantial change is not mixed with an unrelated repair.

**FINDING 6: PV-180b's premise is refuted — the drop it exists to remove is UNREACHABLE.** `frame.m:558-560` (*"a gap beats a wrong half"*) can never execute. `ribbonFrame` calls `mapBoundary` with `Densify = 12` at `:526`, and `densifiedRing` (`mapBoundary.m:243-278`) samples each edge with the identical `linspace(lonA, lonB, nSub)` after the identical `abs(lonA-lonB) > 180` unwrap and the identical `Window = "closed"`, setting `complete = complete && all(good)`. So any sub-sample that fails to project has already made `B.Complete` false, and `ribbonFrame` returns at `:533` before the loop. Probed on a global extent, `-180:60:180 / -90:30:90`:

| projection | `B.Complete` | edges | edges that would drop | `geo.frame` today |
|---|---|---|---|---|
| orthographic | 0 | 22 | 18 | **throws `geo:frame:NothingToDraw`** |
| gnomonic | 0 | 22 | 18 | throws |
| stereographic | 0 | 12 | 4 | throws |
| azimuthalequidistant | 0 | 12 | 4 | throws |
| orthographic, regional | 1 | 12 | 0 | 8 patches |
| mollweide | 1 | 12 | 0 | 12 patches |
| polarstereographic | 1 | 16 | 0 | 6 patches |

Every complete ring has zero droppable edges and every case with droppable edges is incomplete. **So the symptom is not a gap in the band; it is no band at all, and an error.** The row's stated regression — *"a non-rectangular projection whose band today shows a break must show none"* — has no subject: no such projection exists. The before-state is a throw.

**And the clip is a fit for the wrong half.** `clipToBoundary` takes lon/lat POLYLINES and returns NaN-separated open parts; it has no closing, no walk along the boundary between an exit and the next entry, and no polygon semantics, so it cannot clip a ribbon QUAD — half of whose vertices are projected-space offsets with no lon/lat pre-image, and the other half of which lie exactly ON the extent limit. It IS an exact fit for the ribbon's INNER edge, whose `lonS`/`latS` is already its input type and whose fractional `SourceIndex` is the documented mechanism (PV-144) for carrying the per-vertex mitre weight across a cut. **Incidental finding:** `clipToBoundary.m:39-43` says *"AN INCOMPLETE RING IS DECLINED ... the input is returned untouched"*. The body never reads `B.Complete`, and `TestD1_elements.m:1142` (`anIncompleteRingDoesNotStopTheClip`) asserts the opposite and passes. The capability PV-180b needs is present and its own documentation denies it.

**Numbers measured this round.**

| quantity | value | where |
|---|---|---|
| corner-anchored labels on the demo grid | 4 of 20 | probe, inside frame |
| labels reported escaping | 2 | `textRects` vs `plottedBox` |
| labels ACTUALLY escaping | **0** | raster difference |
| `textRects` vertical over-report | 13.5 .. 17.0 pt | raster difference |
| letterbox stretch on that axes | 1.178 | 256.725 / 217.95 |
| `plottedBox` against the raster | 68.54..477.16 × 60.86..265.17 vs ink 69..478 × 60..266 | basemap alone |
| Units-toggle copies left in `+geo` after this round | 0 | `unitsToggleReads`, 102 files |
| copies left in `tests/` | 6 | `TestD2b_colorbarInset` |
| audit fixtures | 19, every check proved | self-test |
| global-extent projections `geo.frame` throws on | 4 | orthographic, gnomonic, stereographic, azimuthalequidistant |

**The lesson this round paid for.** Diagnosis order is configuration, then criterion, then code. PV-210 was read as a placement defect for a fortnight; it is a criterion defect, and the criterion was one function converting between two rectangles. The row's own numbers came out of the instrument it was filed against. Two of batch G's three rows died on measurement, and neither would have died on reading.

### R-063 addendum — PV-180b decided, 07-Sep-2026, **tier A (bridge live)**

Finding 6 above left PV-180b as a decision rather than a repair. Matthias decided, with the measurement in hand: **drop the fancy ribbon for the domain-limited case.** That is D-068, and it narrows D-055 rather than reversing it — the ribbon is kept wherever the boundary closes.

**The plain fallback was measured before it was assumed, and it is refuted too.** GMT's own rule falls back from fancy to plain. Here plain has the same nothing to follow. `B.RingX`/`RingY` is documented as *"finite throughout"*, which made it look like a usable outline; it is the surviving subset of the densified extent boundary, and on a domain-limited projection that subset is debris:

| projection | ring pts | radius | bearings covered | shape |
|---|---|---|---|---|
| orthographic | 18 | 1.0000 .. 1.0000 (spread 0) | 180° of 360, one 180° gap | x ≡ 0, y −1..+1 |
| stereographic | 94 | 2.0000 .. 8.2441 | 180°, one 180° gap | x ≡ 0 |
| azimuthalequidistant | 130 | 1.5708 .. 3.0940 | 180°, one 180° gap | x ≡ 0 |
| mollweide (control) | 132 | — | closed | complete |

All three collapse onto the line x = 0: the visible sliver of the ±180 meridian. A neatline drawn on that is a line down the middle of the map. Meanwhile `geo.basemap` on the same grid succeeds and returns a square plotted box of 256.73 × 256.73 — the visible disc — so **the map has an edge and the boundary authority does not know where it is.** That is PV-216, filed rather than approximated: `geo.crs` already carries `Domain.MaxAngularDistanceDeg` (orthographic 90, stereographic 154, azimuthalequidistant 178) and `MaxAngularDistanceFrom = "centre"`, so the horizon is computable — but a horizon ring changes what `Complete` means, what `ColourIdx` indexes (a horizon arc spans no graticule interval, so a fancy band has nothing to alternate on there) and what `insideExtent` tests. That is a new boundary kind, not a repair.

**So the answer is a refusal, and R4 is why.** Drawing a frame on 18 points of debris is the silent degradation the rule forbids, and a frame is a statement about where the map *ends*. `geo.frame` now raises `geo:frame:DomainLimitedBoundary`, naming the projection, how many of its boundary vertices project, and how far it reaches from its centre — where it raised the generic `geo:frame:NothingToDraw` before, which told a caller nothing they could act on. Both identifiers stay: `NothingToDraw` keeps its own remaining cause, and ERRORS groups by cause.

**One authority, replacing three.** The `~B.Complete` early returns in `ribbonFrame`, `boundaryAnchors` and `neatline` are deleted. The decision is taken once, in `drawFrame`, before the style is chosen — three copies of one rule is what R1 forbids, and the copy that reaches a caller is the refusal.

**Measured after (bridge, R2026a Update 4).**

| case | before | after |
|---|---|---|
| orthographic / gnomonic / stereographic / azimuthalequidistant × fancy / plain / inside | `geo:frame:NothingToDraw`, 12 of 12 | `geo:frame:DomainLimitedBoundary`, 12 of 12 |
| orthographic, `LonLimit` [−30 30] `LatLimit` [−30 30] | 8 patches | **8 patches** |
| mollweide, global | 12 patches | **12 patches** |

The two controls are the half a refusal test usually skips: the refusal must not be blanket, and the projections whose boundary closes must be untouched.

**One point**, `aDomainLimitedExtentIsRefusedRatherThanFramed` in `TestD1_elements`, `contract` — it asserts its own premise (`B.Complete` is false for each of the four), the refusal for all twelve combinations, and both controls. Declared suite size **740**, measured by `TestSuite.fromFolder` before the version was written, per D-058.

**What the round changed in the documentation.** `frame.m`'s LIMITATIONS described a gap that cannot occur, and had done since Stage D.1; it now states D-068 and names PV-216 as the missing capability. `docs/html/geo_frame.html` regenerated — and it was the only page that moved, which is the doc-sync check working: the version was bumped first, then the generator ran.

## R-064 — Stage G, PV-215 the text rectangle's frame, 08-Sep-2026, **tier A (bridge live)**

**What this round set out to do.** R-063 refuted PV-210 by raster and named `geo.internal.textRects` as the cause: it scales a normalized extent by the axes POSITION rectangle where MATLAB's normalized units are relative to the letterboxed PLOT BOX. The row was filed rather than fixed, because it feeds the colour bar's `Deficit` and D-067 had just changed that geometry for another reason. This round measured which numbers move, and the answer is small: **one test point, and it fails because the repair removed its premise.**

**FINDING 1: the one-line fix proposed at the end of R-063 was WRONG, and measurement caught it before it was written.** That fix was "scale by `geo.internal.plottedBox` instead". `plottedBox` letterboxes unconditionally, inferring the aspect from `diff(xlim)/diff(ylim)`, so it is right on a map — where the axes holds exactly that aspect — and badly wrong on an axes holding none. Ground truth again by raster difference (print with the text, print without it, the differing pixels ARE the glyphs), on four axes:

| axes | glyphs drawn | via axes rect (today) | via `plottedBox` | via the plot box |
|---|---|---|---|---|
| map, basemap only | y 450..459 | 482.3..496.6 ✗ | 449.4..460.6 ✓ | ✓ |
| map, framed | y 441..450 | 462.3..475.7 ✗ | 440.7..452.0 ✓ | ✓ |
| plain axes, free aspect | x 490..502 | ✓ | 538.1..538.9 ✗ | ✓ |
| colorbar-shaped, 300 × 14 pt | x 204..216 | ✓ | 209.7..210.3 ✗ | ✓ |

So `plottedBox` reports a 300 × 14 point axes as **14 × 14**. Its own LIMITATIONS says the opposite — *"On an axes with a free aspect ratio the plotted box IS the axes box, and that is what comes back"* — which is how it survived: the claim was true of the intent and false of the code, and every caller passes a map axes, where the two agree.

**FINDING 2: `PlotBoxAspectRatio` IS NOT READY WHEN IT IS ASKED, and the stale value it holds is plausible.** The first implementation of `geo.internal.plotBoxPoints` read it, because it is the property that names the plot box. Measured on a square axes carrying a 2:1 map:

```
immediately    PBARMode manual  PBAR 400 400 200     <- the FIGURE's pixel size
after drawnow  PBARMode manual  PBAR 3.14159 1.5708 1
```

`PlotBoxAspectRatioMode` reads `manual` throughout, so the mode is no guard, and the stale ratio is **1.0** — which letterboxes a 2:1 map into a square and looks entirely reasonable. `DataAspectRatio` ([1 1 1]) and the limits are correct immediately. The suite caught it on `thePlottedBoxIsTheMapNotTheAxes`, which exists for exactly that geometry — a 2:1 map in a 300 × 300 axes, *"where the two answers differ by construction"* — and reported 300 where it wanted 150. A property that EXISTS is not a property that is CURRENT, which is PV-157's lesson arriving through another door.

**The repair.** `geo.internal.plotBoxPoints` reads whether the axes holds an aspect at all — `DataAspectRatioMode` manual — and letterboxes by (x-range / `DataAspectRatio(1)`) over (y-range / `DataAspectRatio(2)`), falling back to a caller-set `PlotBoxAspectRatio` and then to Position. `plottedBox` delegates to it, which leaves every map-axes answer unchanged **to the bit** (verified: `plotBox new == plotBox old` on both a bare and a framed map axes) and makes its own free-aspect claim true for the first time. `textRects` scales by it.

**FINDING 3: the blast radius is ONE POINT.** Full gate, fresh process: 735 + 1 + 4 = 740, and the single failure is `TestD2b_colorbarInset/theMapKeepsItsTopEdgeAndItsWidth` — on its last claim, *the map gave up no height at all*. It gave up none because the bar now fits. What the map surrenders to the colour bar, measured across seven pages before and after:

| page | before | after | |
|---|---|---|---|
| 703 × 420 | 25.3715 | **0** | the bar fits |
| 703 × 380 | 27.0000 | 11.6784 | −15.32 |
| 703 × 340 | 16.2412 | 16.2412 | unchanged |
| 703 × 300 | 19.4536 | 19.4536 | unchanged |
| 703 × 260 | 22.6627 | 22.6627 | unchanged |
| 560 × 420 | 29.8889 | **0** | the bar fits |
| 480 × 300 | 42.0700 | 4.1047 | −37.97 |

The map keeps up to **42 points** of height it was giving away to label overhang that was never there. Where the number does not move — 340, 300, 260 — the deficit is the page margin rather than the labels, which is why 703 × 300 is what both D-067 points now use: it tests the same geometry in both worlds. And the map's top edge and width are unchanged in every row, before and after, so D-067's contract holds either way.

PV-174's exemption goes to zero as predicted: **escaped 0 of 20 through the plot box against 2 of 20 through the axes rect**, on the same figure, in one run. The fancy-frame premise is untouched at 20 of 20 outside.

**FINDING 4, my own defect from the D-067 round: a premise that could not fire.** `theBarMakesRoomWithoutResizingTheFigure` asserted its premise as `axes height < 0.98 × page height`. A default axes occupies 81.5% of its page, so that passed whether or not the bar had taken anything — in the round that wrote it, and every round since. It now compares against the same map drawn on the same page with no bar on it, which is the quantity it was always about. A premise that cannot fail is not a premise, and this one was mine.

**FINDING 5, and it cost two wrong diagnoses in one session: the bridge's function cache goes stale after edits, and the stale geometry is plausible.** In-session, the bridge reported a map that got WIDER and TALLER when a colour bar was added — 417.92 × 280.56 against 408.62 × 256.73 — which looked exactly like the repair breaking the layout. The same tree in a detached `matlab -batch` gave the correct numbers, with the map only ever shrinking from the bottom. `clear functions; rehash` at the top of a probe fixes it; `preflight` and `rungeoMapTests` do not do it, so an in-session SUITE run after edits is unreliable too. Every number in this record is from a fresh process.

**The new authority's own coverage, and both fault injections.** `geo.internal.plotBoxPoints` joins `TestG2_axesRect`, the suite that owns rectangle authorities, with one point per failure mode this round found — `aFreeAspectAxesIsItsOwnPlotBox` (a 300 by 14 colorbar-shaped axes must come back 300 by 14, and the two authorities must agree) and `thePlotBoxIsRightBeforeTheFirstDrawnow` (a 2:1 map in a square axes, read with no `drawnow` first, must be 300 by 150). The second deliberately does not settle the graphics, because a point that did would pass on the implementation it exists to refuse.

Injected separately, and each fires only its own:

| injection | free-aspect point | before-drawnow point |
|---|---|---|
| letterbox unconditionally (the old `plottedBox` rule) | **FAIL** | pass |
| fall through to `PlotBoxAspectRatio` (the first version) | pass | **FAIL** |

And the tightened `anInsideFrameKeepsEverythingWithinTheDataExtent` was injected by putting `textRects` back on the axes rectangle: red with it, green without. Its exempt set is gone — it now asserts `verifyEmpty(find(escaped))` outright, which is the one-character edit PV-210 predicted its own repair would earn, arriving from PV-215 instead. The tick test and the premise stay, because they are what makes the point name WHICH labels it is about rather than counting them.

**Numbers measured this round.**

| quantity | value |
|---|---|
| `textRects` vertical over-report on a world map | 13.5 .. 17.0 pt, a stretch of 1.178 |
| `plottedBox` on a 300 × 14 colorbar-shaped axes | 14 × 14, before; 300 × 14, after |
| stale `PlotBoxAspectRatio` | [400 400 200] until the next drawnow |
| labels escaping an inside frame | 2 of 20 before, **0 of 20** after |
| height the map keeps, worst page | 42.07 pt (480 × 300) |
| pages where the bar now fits without taking room | 2 of 7 |
| test points that moved | **1**, plus one premise of mine that never fired |
| test points added | 2, for the new authority's two failure modes |
| declared suite size | 740 -> **742**, measured before the version was written |

**The lesson this round paid for.** Two authorities disagreed about one rectangle and each was right in the case its author had in front of them: `plottedBox` on a map, `textRects` on anything else. Neither was checked against the thing itself. The raster settled it in one measurement, and the same measurement then caught the first repair being wrong for a completely different reason.

## R-065 — Stage G, PV-216 the horizon boundary, 08-Sep-2026, **tier A (bridge live)**

**What this round set out to do.** D-068 refused every capped projection because the extent's boundary is not a closed curve there, and filed PV-216 for the capability that would end the refusal: a boundary that follows the projection's own rim. This round built it. The rim itself was the easy half; three defects were found on the way, two of them in this round's own first implementation and one pre-existing and silent.

**The construction, and why it is not a new formula.** `geo.crs` already carries `Domain.MaxAngularDistanceDeg` and `MaxAngularDistanceFrom`, and five projections clip to a cap around a centre — orthographic 90°, gnomonic 84°, stereographic 154°, azimuthal-equidistant 178°, Lambert azimuthal 179.5°. The rim is sampled in BEARING through `geo.greatCircle`'s destination form and projected like any other ring, so the sphere's radius stays that function's business: passing `Radius = 180/pi` turns its kilometres into degrees, measured identical to the kilometre form to the bit.

**FINDING 1: at exactly the limit the projection drops points, and the stale survivors look like a ring.** Sampling the rim at `MaxAngularDistanceDeg` itself:

| projection | cap | samples projecting, at the limit | at 1 − 1e-9 of it |
|---|---|---|---|
| orthographic | 90° | 72 of 72 | 72 of 72 |
| gnomonic | 84° | 66 of 72 | 72 of 72 |
| stereographic | 154° | **9 of 72** | 72 of 72 |
| azimuthal-equidistant | 178° | 20 of 72 | 72 of 72 |
| Lambert azimuthal | 179.5° | 20 of 72 | 72 of 72 |

The domain test treats the rim itself as outside. The rim is therefore sampled just inside it — a margin that bounds no physical quantity, since it steps off a boundary rather than approximating one, and on a 90° cap it is 9e-8 degrees.

**FINDING 2: the raster says the rim IS the drawn edge — on orthographic.** Ink out to 145.56 pt against a rim at 145.312–145.313, **zero pixels beyond it**, at centres (0, 0) and (−45, 30). On azimuthal-equidistant the ink stops at 143.08 against a rim at 152.47 — 9.4 pt short — and the cause is the data, not the drawing: the 5° grid's furthest cell centre sits 176.4984° from the projection centre against a 178° domain. So the rim is the PROJECTION's limit, and where the data stops inside it the frame stands off the map by that much. D-069 records it stated rather than clamped: a rim measured from the data needs the grid, and the boundary is built from the extent.

**FINDING 3, this round's own, and the suite caught it: a rim larger than a hemisphere cannot be densified in lon/lat.** `neatline` walks lon/lat between consecutive ring vertices, which is right for an extent edge. On a cap larger than a hemisphere the chord between two rim points passes OUTSIDE the cap, so every interpolated point projects to NaN. Measured on stereographic: all 864 vertices of the drawn line came back NaN — **an empty line object that reported itself as drawn**, and `numel(H.Patches)` said 1. orthographic (90°) and gnomonic (84°) survived it, which is exactly how a defect of this shape hides. The rim is now drawn from its own projected ring, sampled one point per degree of bearing; the chord sag of a 1° step is 1 − cos(0.5°) = 3.8e-5 of the radius, 0.006 pt on a 145 pt map. After: 361 vertices, radius constant to 1.1e-16 on orthographic and 4.7e-15 on stereographic.

**FINDING 4, pre-existing and silent: at an off-origin centre the extent's own ring can close INSIDE the map.** The first implementation built the rim only where the extent ring failed to close. Measured on stereographic centred (−45, 30): a global extent projects a COMPLETE ring of radius 1.1547 .. 5.8459 — the antimeridian and the poles — inside a map disc of radius 8.6630. That ring was the boundary, and a frame drawn on it runs through the middle of the map. It is not a PV-216 regression; it is what `geo.frame` would have drawn there all along, on the one path D-068's refusal never reached.

The rule is therefore not "where the extent ring fails" but **"where the cap lies inside the extent"**: the map then IS the cap, whatever the extent ring happens to do. That correction is what the record's own advance claim got wrong, and the measurement is what corrected it.

| projection | rel. radius spread, centre (0,0) | (−45,30) | (120,−60) |
|---|---|---|---|
| orthographic | 1.11e-16 | 1.11e-16 | 4.44e-16 |
| gnomonic | 1.72e-14 | 9.34e-15 | 9.15e-15 |
| stereographic | 4.72e-15 | 5.33e-15 | 5.13e-15 |
| azimuthal-equidistant | 2.07e-13 | 3.01e-13 | 1.09e-13 |
| Lambert azimuthal | 3.04e-12 | 3.06e-12 | **3.00e-12** |

Before the correction the same table read 0.802, 0.939, 0.578, 0.829, 0.472 and 0.770 in the off-origin columns — the extent ring, not a circle at all.

**The tolerance, and how it was set.** The points bound the rim's relative radius spread at **1e-10**. Its source is the table above: worst measured 3.06e-12, on the Lambert azimuthal, whose 179.5° cap puts the rim where the projection is least well conditioned; orthographic reads 1.1e-16. Thirty times the worst measurement. The first version asserted 1e-12 citing "4.7e-15 worst of the five" — a figure taken from the two projections measured at that point, not five. Lambert then failed. The bound was set from a full measurement rather than widened until green, and the record says so because the difference between those two acts is invisible in the diff.

**What the frame does now.** Fancy is refused on a rim (`geo:frame:HorizonHasNoIntervals`): the band alternates once per graticule interval and a rim arc spans none, which is D-068's reason surviving into a world where a boundary exists. Ticks likewise (`geo:frame:TicksNeedAnExtentBoundary`) — a tick marks a graticule break and the rim carries none, and the extent ring's vertices ARE the breaks, so the existing code would have drawn one tick per rim sample, 360 of them, marking nothing. Ticks at the crossings of the graticule with the rim are the right answer and are PV-218.

| case | before | after |
|---|---|---|
| five capped projections × plain / inside, global extent | `geo:frame:DomainLimitedBoundary` | draws, 1 neatline, 0 ticks |
| the same × fancy | `geo:frame:DomainLimitedBoundary` | `geo:frame:HorizonHasNoIntervals` |
| `Ticks = "on"` on a rim | — | `geo:frame:TicksNeedAnExtentBoundary` |
| half a world under orthographic, all three types | refused | refused, unchanged |
| mollweide, equirectangular | 12 and 28 patches | unchanged |

**Fault injection, both new points, each firing only its own.**

| injection | rim-boundary point | rim-frame point |
|---|---|---|
| the rim waits for the extent ring to fail | **FAIL** | pass |
| the rim is densified in lon/lat like an extent edge | pass | **FAIL** |

**Numbers measured this round.**

| quantity | value |
|---|---|
| capped projections | 5 of 18, plus one clipped to a central meridian |
| rim samples projecting at exactly the limit | 9 to 72 of 72, by projection |
| rim radius spread, worst of 15 combinations | 3.06e-12 relative |
| orthographic rim against the drawn ink | 145.31 pt vs 145.56 pt, 0 px beyond |
| azimuthal-equidistant rim against the drawn ink | 152.47 pt vs 143.08 pt, 9.4 pt short |
| stereographic frame vertices before Finding 3 | 864 of 864 NaN |
| extent ring inside the map, stereographic at (−45,30) | radius 1.1547 .. 5.8459 in a disc of 8.6630 |
| test points added | 2, one narrowed |
| declared suite size | 742 → **744**, measured before the version was written |

**The lesson this round paid for.** Three of the four findings were invisible at the default centre and the default projection. The rim looked right on orthographic at (0, 0) in every one of them: the NaN frame, the extent ring closing inside the map, and the tolerance. A fixture that varies only the thing under test is not a fixture — it is the same measurement repeated.

## R-066 — Stage G, batch H the last residuals, 08-Sep-2026, **tier A (bridge live)**

**What this round set out to do.** Finish five rows in one batch: PV-218, PV-212, PV-184, PV-190b and PV-201. Reading them first changed the list, which is the point of reading them first.

**FINDING 1: two of the five were not open.** `PV-201` reads ☑ DONE 03-Sep-2026, both halves, including the resize invariance. **There is no PV-190b row at all** - it appears once, in a dependency table, as *"PV-189 MATLAB half"*, and PV-189 itself is ☑ DONE with the note *"what is left is PV-190b's `geo.panel` side"*. That side is also done: `geo.internal.sharedShading` exists and cites PV-190b in its own DESCRIPTION, `geo.panel:291` calls it, and two points cover it - `tilesShareOneNormalisationScale` and `sharedShadingIsInertWithoutNormalisation`. It shipped without a row of its own, so nothing ever marked it closed.

`CLAUDE.md` listed both as open and called them *"PV-190b resize invariance, PV-201 resize invariance"*. PV-190b is the hillshade normalisation, not resize invariance. The handover is the authority and that line was stale in three ways at once - wrong status, wrong subject, twice over. It is corrected in this round.

**FINDING 2: PV-218's prescribed answer is refuted, and so is the regression the row predicted for itself.** It expected *"twelve meridians, and every one of them crosses the rim exactly twice"*. The crossings need no new geometry - `clipToBoundary`'s inside test on a capped projection reduces to "inside the cap", so clipping a meridian against the boundary returns its crossings with fractional `SourceIndex`. Measured:

| projection | centre lat 0 | centre lat 30 |
|---|---|---|
| orthographic | **0 crossings** | 11 |
| gnomonic | 12 | 12 |
| stereographic | 4 | 3 |
| azimuthal-equidistant | 4 | 3 |
| Lambert azimuthal | 4 | 4 |

Zero on orthographic centred on the equator - the commonest capped map there is - because the rim IS the ±90 meridian pair and every parallel ends exactly on it. Elsewhere the count runs 3 to 12 and moves with the centre. A tick scheme that puts no ticks on the commonest case and an unpredictable number on the rest is not a scheme, so the current behaviour - no ticks on a rim, an explicit request refused with a reason - is correct as it stands. What GMT does instead is tick an azimuthal rim at regular AZIMUTH intervals, which is a different object from a graticule tick and a decision rather than a repair: it puts marks on a map at positions the data does not have.

**FINDING 3: PV-212 was real, and its second shape was refuted before the third worked.** The row said the frame is built on the host's default figure. That was half true: `geo.animate` has owned a `Width` since it was written and calls `figurePage` - but **after** drawing the map. Measured on one frame at three host defaults:

| | plotted boxes across 703×423, 1394×840, 900×900 | worst spread |
|---|---|---|
| page after the map (before) | **three different rectangles** | 401.644 pt |
| page first, figure sized (after) | one rectangle | **1.7e-13 pt** |

and between the two extreme hosts, 7793 of 134805 rendered pixels differed.

Two candidate repairs were measured and refuted before the third:

| candidate | result |
|---|---|
| move the page call before the draw | **7793 pixels either way, identical to the pixel** |
| state a page Height | 7590 of 134332 - no better |
| size the ON-SCREEN figure to the page | 51 of 134332, and the geometry agrees to 1.7e-13 pt |

`figurePage` sets `PaperPosition`; the layout is computed against the ON-SCREEN rectangle. The two have to be the same rectangle, which is D-052's rule for a panel applied to a frame - a panel sizes its own page before it fills it.

**And the page is only determined when its height is.** With `Height` empty, `figurePage` derives it from `getpixelposition` - the host's figure - so the aspect still comes from the machine. `Height` is now an option, EMPTY by default (R5) so every existing call renders exactly as it did, and the point asserts BOTH halves: that an omitted height still follows the host (spread > TolGeom, which is what makes the option worth having) and that a stated one does not (1.7e-13 pt). A point that only asserted the second could pass on a tree where the option had quietly stopped mattering.

**R-061's own finding has also expired.** It measured that a figure given a points Position "reads 576.33 once in six" and concluded only the default-sized figure is stable. Re-measured today: **1 distinct size of 12**, at creation and after creation both. D-067 removed the figure growth that was destabilising it. A figure carrying a map and a colour bar still reads 2 distinct of 8, differing by 0.5 pt in width - recorded here, not chased.

**FINDING 4: PV-184 needs an oracle this machine cannot run.** Python IS present on the bridge - 3.14.7; the note in my own working memory saying otherwise was stale and is corrected - but **pyproj is not installed**, so oracle O4 cannot be evaluated locally, and OB-2 forbids asserting a number the mirror has not reproduced. Equal Earth's own paper is a legitimate published-formula oracle, but a mirror implementing the same polynomial as the MATLAB is not independent and would certify nothing. So the row needs either pyproj installed on the bridge - an environment change, and Matthias's to make - or the mirror written blind and evaluated on CI, which is a two-round loop rather than one go. It is also the only row left that adds PUBLIC API, and by D-062 it is a batch of its own.

**Numbers measured this round.**

| quantity | value |
|---|---|
| rows that turned out already done | 2 of 5 (PV-201, PV-190b) |
| graticule crossings of the rim, orthographic on the equator | **0** |
| the same, across five projections and two centres | 0 to 12 |
| plotted boxes across three host defaults, before | 3 distinct, 401.644 pt apart |
| the same, after | 1, agreeing to 1.7e-13 pt |
| rendered pixels differing between hosts, before → after | 7793 → 51 of ~134k |
| candidate repairs refuted before the one that worked | 2 |
| points added | 1 |
| declared suite size | 744 → **745**, measured before the version was written |

**The lesson this round paid for.** Two of the five rows were closed already and one of those had never been marked; a third predicted its own regression and was wrong about it. The open list is not the work list, and reading the rows cost twenty minutes against implementing two things that did not need implementing.

## R-067 — Stage G, PV-184 the equal-area hole, 08-Sep-2026, **tier A (bridge live, mirror live for the first time)**

**What this round set out to do.** Close PV-184: Equal Earth and the cylindrical equal-area family, the hole the row describes as sitting "exactly where a mass field needs it". It needed oracle O4, which the bridge could not reach; Matthias installed pyproj, and the round then found that half the row was already built and that the mirror had never been run on this machine.

**FINDING 1: Equal Earth was already there, in both halves.** The row lists it as absent. It is present and certified: `geo.crs`, `geo.project:162`, `geo.unproject:114`, `geo.internal.projectionNames`, coverage in `TestA1_crs`, and a frozen mirror block `projection_equal_earth_pv184` agreeing with PROJ's `eqearth` at 1.3e-15 in x and 6.7e-16 in y over 4000 points. Only the CYLINDRICAL half was missing. That is the fourth row this week found further along than its own text — after PV-201, PV-190b and half of PV-212.

**FINDING 2: the mirror had two portability defects, and both were found by running it here for the first time.**

`check_reference_sync.py` read `DRIFT.md` with `read_text()` and no encoding, so Python took the platform default. On Windows that is cp1252 and the file is UTF-8: the gate died with `UnicodeDecodeError` at byte 0x81 and **could not run on the bridge at all**. It has only ever run on Linux CI, where the default happens to be UTF-8.

`_find_bundled_libgdal` globbed `libgdal*.so*` only. rasterio 1.5.1 on Windows ships `rasterio.libs/gdal-<hash>.dll` — **GDAL 3.12.4, which loads and answers `GDALVersionInfo`** — so the oracle was present and the mirror reported "GDAL not reachable" because nothing asked for a `.dll`. The loader differs too: Windows resolves a DLL's siblings from directories on the search list rather than through `RTLD_GLOBAL`.

**FINDING 3: the bridge cannot regenerate the committed reference, and this constrains how any mirror row is done from here.** Sixteen leaves move between Windows and Linux — 1 ulp to 2e-9 relative — and `DRIFT.md` permits none:

```
stage_a_degenerate_conic/.../n_at_45       0.7071067811865475 vs ...476
scale_variation_max_over_min/winkeltripel  1.8502810749115028 vs 1.8502810712212188
stereographic_h_minus_k                    9.444223536547725e-08 vs 9.444223447729883e-08
```

The gate's own header records "40 of 48 values are bit-identical, measured across two environments" — both were Linux. **So the new block was SPLICED, not regenerated**: every leaf of it is either a literal constant or covered by a bounded register row, so it survives CI's exact comparison while the rest of the file stays byte-for-byte as CI produced it. Diff: 14 insertions, 1 deletion.

**FINDING 4: the oracle register's O4 row was stale by three weeks.** It declared `pyproj 3.7.2 / PROJ 9.5.1`, written 13-Aug. CI printed, on this session's own run, `pyproj 3.8.0 | PROJ 9.8.1`. `mirror/requirements.txt` pins lower bounds deliberately — "a version change that moves a measurement is a finding worth seeing rather than one worth preventing" — so pip resolves forward on every run and nothing wrote the result back. A declared value diverging from the measured one, in the document whose job is to name the oracle. Corrected, and the row now says the live value is the CI log's rather than the cell's.

The bridge was then installed to CI's exact stack — pyproj 3.8.0 / PROJ 9.8.1, numpy 2.5.3, scipy 1.18.1 — which also settles what Finding 3's differences are: same library versions on both sides, so they are **platform arithmetic**, not oracle drift.

**The work: the cylindrical equal-area family.** One formula whose standard parallel names the member — 0 Lambert's, 30 Behrmann's, 45 Gall-Peters' — with an omitted parallel being Lambert's, the convention `equirectangular` already uses for Plate Carrée (PV-185a).

| claim | measured |
|---|---|
| vs O4 (PROJ `cea`), max abs x, three parallels | **4.441e-16** |
| vs O4, max abs y | **2.220e-16** |
| round trip, mirror | 2.899e-12 deg |
| round trip, MATLAB | 3.070e-12 deg |
| area scale residual, mirror / MATLAB | 1.583e-06 / 1.815e-06 |
| parallel scale at the standard parallel | 2.525e-09 from 1 |

PROJ defaults `+lat_ts` to 0 when it is absent, which silently compares Behrmann against Lambert — PV-003's lesson, and why the mirror passes it explicitly.

**The equal-area property is exact in the algebra, so it is measured rather than quoted.** `dx/dλ = cos(φ_ts)` and `dy/dφ = cos(φ)/cos(φ_ts)`: the meridians shrink by `cos(φ_ts)`, the parallels stretch by its reciprocal, and the product is 1 at every latitude and every standard parallel. The two residuals left are the 1e-6 difference step's own roundoff, and they are registered in `DRIFT.md` as that — bounds 1e-5 and 1e-7, the ceilings `acceptance.json` now asserts. The register's own cross-check caught the first attempt writing one prose row for two enforced rules: *"DRIFT.md lists 11 rows, the check enforces 12. One authority per fact."*

**And the standard parallel is where the PARALLEL scale is true, not both.** `k = cos(φ_ts)/cos(φ)` is 1 there while `h = 1/cos(φ_ts)`. A point asserting both would be asserting the wrong half of the pair and would pass on a projection that was not equal-area at all, so the pair is spelled out.

**FINDING 5, and the new check that closes it: `geo.crs`'s help named sixteen projections and the toolbox had eighteen.** The INPUTS block read *"One of the sixteen supported projections"* and listed sixteen; `projectionNames` held eighteen, with `stereographic` and `orthographic` missing from the prose since they were added. The count was right about the list beside it and wrong about the toolbox. **It surfaced only because a nineteenth was added**, which is the wrong way round for a documented contract. `theHelpListsEveryProjectionThereIs` now reads the help back against the authority in both directions. Filed as PV-219 and closed in the same round.

**Fault injection, all three new points.**

| injection | which fires |
|---|---|
| the parallels stop stretching by 1/cos(φ_ts) | the oracle point AND the metamorphic point |
| `stereographic` dropped from `geo.crs`'s help list | the help-vs-authority point |

**FINDING 6, found by trying to state the board's status: three rows said OPEN and DONE at once.** The status cell's convention is to keep the original text and APPEND the outcome, and the leading marker is not flipped when that happens. `PV-173`, `PV-205` and `PV-216` each read `☐ **OPEN...**` followed later in the same cell by `**DONE ...**`. PV-216's was mine, three hours old — I appended the outcome to its own row and left the box unticked. Marker and prose are two authorities for one fact, and they had drifted apart in three places. All three flipped; `PV-191` stays open because D-056 parked it, which is a different thing from waiting.

A mechanical check is possible and is not written: a row whose cell contains "DONE" or "CLOSED" may not begin with `☐`. It would have caught all three, and it is the same shape as the audit's `identifierAgreement` — comparing two statements of one fact rather than trusting either.

**Numbers measured this round.**

| quantity | value |
|---|---|
| projections before / after | 18 / **19** |
| the help claimed | 16 |
| vs O4, worst of three standard parallels | 4.441e-16 |
| leaves moving between Windows and Linux | 16, none registered |
| oracle register staleness | 3 weeks, 3.7.2/9.5.1 declared vs 3.8.0/9.8.1 run |
| points added | 3 |
| declared suite size | 745 → **748**, measured before the version was written |

**FINDING 7, and CI caught it because I had not: the frozen-value COUNT is a tripwire and I tripped it.** `acceptance.json` declares `expected_value_count`, and `check_acceptance.py` refuses a run where the file holds a different number: *"value count 91 != expected 90. A count that moves without a stated reason means a measurement was added or lost; reconcile before reading anything else."* Adding the new block moved it. The count is bumped to 91 with its reason appended to the running history the field already carries.

**It fired on CI and not on the bridge because I ran only ONE of the two mirror gates here.** `check_reference_sync.py` passed locally and I took that for the mirror being green; `check_acceptance.py` is a separate instrument asking a different question, and it was never run. Both are run locally from now on. The same shape as this round's own lesson, one level up: a gate that has only ever been run in one place, and a gate that was never run at all, fail the same way.

**Also stale, and NOT fixed here:** `acceptance.json`'s own `oracle` field reads *"pyproj 3.7.2 / PROJ 9.5.1; GDAL 3.10.3 for O7/O8"*, the same declared-versus-measured gap as the O4 register row in Finding 4, in a second file. It describes the environment a frozen set came from, and the set has been regenerated on CI several times since 13-Aug under newer libraries, so the correct value is not a guess I should make - it is whatever the run that last regenerated the file printed. Recorded rather than invented.

**The lesson this round paid for.** An instrument that has only ever run in one place is only known to work in one place. The mirror has been the toolbox's numerical authority since Stage 0, and the first attempt to run it on a second machine found that its gate could not start and its GDAL oracle could not be found — neither of which any green run had ever been in a position to notice.

## R-068 - Stage I, the documentation round, 08-Sep-2026, **tier A (bridge)**

**What this round set out to do.** Four things Matthias asked for in one
message: audit the help text against the HTML docs, move everything
development-related under a `dev/` folder without losing functionality,
extend `geoMapSetup` to check an installation and to uninstall, and
produce a PDF manual covering purpose, installation, theory, every
projection, a worked example and the whole API.

**FINDING 1: the derived pages were in sync and the prose was not, and
only one of those two is checked.** The audit asked for has a strongest
form and it passes: regenerating `docs/html` from the current help blocks
produces a BYTE-IDENTICAL tree, so every page matches its source exactly.
Nothing there needed fixing.

What was wrong is the half no instrument reads. The number of projections
was stated wrongly in six live places:

```
+geo/+internal/projectionNames.m:2   "The sixteen supported projections"
+geo/graticule.m:22, :176            an ACCURACY claim, twice
+geo/project.m:64                    an ACCURACY claim
+geo/scalebar.m:38                   a measured refusal count
Contents.m:45, :46                   the catalogue's own summaries
```

The first of those is the AUTHORITY's own H1 line, sitting directly above
the list of nineteen names it returns. PV-219 fixed this sentence in
`geo.crs` last round and swept nothing else; the fact lived in six files.

**TWO OF THEM WERE MEASURED CLAIMS AND WERE RE-MEASURED, NOT
RENUMBERED.**

| claim | measured this round |
|---|---|
| graticule densification, met by | **19 of 19**, worst 0.0049973 (oblique Mercator) against 1/200 = 0.005 |
| graticule points, whole global grid | median **913**, range 633..1533, at 2-degree spacing |
| scale bar over 1.05, 10x10 regional | **11 of 19**, worst 1.50 |
| scale bar over 1.05, continental | **19 of 19**, worst 7.79 |

The graticule's help said "about 1 800 points" and named NO EXTENT, so
the claim could not be checked and was not. The criterion clears by 0.05
per cent, which the bare word "asserted" did not say. The scale bar's
figures were debt V8's, measured over 14 projections when there were 16;
the argument the paragraph makes - that a refusing gate would refuse on
too many real maps - is STRONGER now, not weaker.

**FINDING 2: one ACCURACY claim was false about its own committed
reference.** `geo.project` said "15 of 16 projections agree to <= 6e-13".
The committed `reference_values.json` says **14** of 16 at that bound:
`lambert` sits at 8.298e-13 and was never named as an exception, while
only Robinson was. Restated as measured - 18 of 19 to <= 1e-12, worst
8.3e-13 on Lambert azimuthal, whose inverse is asin-conditioned at the
antipodal rim. **This is a corrected report, not a widened tolerance**:
`acceptance.json` is untouched and asserts what it always did.

Three help blocks also still pinned `PROJ 9.5.1` three weeks after CI had
moved to 9.8.1 - the same defect the O4 register carried until R-067, in
files that round did not sweep. They now name the oracle and point at the
run that prints its version.

**FINDING 3: the projection guide omitted eight of nineteen, including
both equal-area projections and the default.** `projections.html`
recommended `mollweide, hammer` for "global anomaly or mass field" -
this toolbox's entire purpose - and never mentioned `equalearth`, built
for exactly that and shipped two batches earlier. `equirectangular`, the
DEFAULT, was absent altogether.

It is the one page in `docs/html` with no help block behind it, so
`documentationSync` - which compares a hash of the help a page was built
from - cannot see it, and REGENERATING DOES NOT HELP either, because the
prose IS the generator: a stale recommendation rebuilds byte-identically
and stale.

**Two new checks, both fault-injected, and the first was silent on its
own fixture.** `projectionCount` compares any stated count against the
register; `projectionGuide` requires the built page to name every
projection. The first draft of `projectionCount` matched NOTHING and
reported a clean tree, because **MATLAB regexp has no `\b`** - its word
boundaries are `\<` and `\>`. The audit's own self-test caught it. The
check then fired twice on my own new prose, and the prose was fixed
rather than the rule.

**FINDING 4: the check was still too narrow, and CITATION.cff proved
it.** Widened to read `README.md` and `CITATION.cff`, it saw neither
defect there: a claim wrapped across two lines ("Nineteen" ending one,
"map projections" opening the next) falls between a line-by-line scan,
and an intervening word defeats the pattern. It now reads a TWO-LINE
WINDOW and allows a WHITELISTED qualifier. Allowing any word at all fired
immediately on "the four clipped projections" and "the five capped
projections" - both true statements about a SUBSET - which is how the
rule got written down: a count is compared only when the noun phrase
names the whole set.

`CITATION.cff` also named the **wrong repository**, `matweigelt/GeoMapper`
against a remote of `astrobayer/geoMap`. A citation file is read by GitHub
and by reference managers, so a wrong URL there is a wrong URL in
somebody's bibliography.

**FINDING 5: `README.md` claimed two numbers could not drift apart, while
both had.** "544 test points" against a version of 748, "Fourteen static
checks" against seventeen, and in the same paragraph: *"the number above
and the one in Contents.m cannot drift apart"*. Both are now POINTERS
rather than numbers - the count is deleted, not updated, because a number
that restates an authority is the thing that drifts.

**The `dev/` move (PV-221).** Twenty-six root entries, nine of them
user-facing. The suite, tools, mirror, docbuild, gallery, records,
handover, workflow guide and buildfile moved; `+geo`, `data`, `docs`,
`Contents.m`, `info.xml`, `geoMapSetup.m`, `GettingStarted.m` and the
GitHub-facing files stayed. PV-127's closure rule is now VISIBLE in the
tree rather than only enforced by a check reading a list.

**One written "dev" in MATLAB code.** The folder names were joined to the
root at about twenty call sites, and moving them naively would have
written the new parent into every one - F6 at its most predictable.
`geoMapDevRoot` holds the layout and learns its own folder's NAME from
its own location; `geoMapSetup` carries the one literal, because it is
what puts `geoMapDevRoot` on the path.

**The suite refused a move I got wrong.** MANIFEST.txt went under `dev/`
with everything else, and `TestStage0_instruments/manifestFiresOnAlteredFile`
errored on an invalid file id: `makeManifest(root)` manifests an
ARBITRARY tree, and the scratch tree has no `dev/`. The manifest is a
property of the tree, not of its development half. Reverted.

**Evidence that functionality is preserved:** the full gate returns
`744 + 0 + 4 = 748` after the move, IDENTICAL to before it. That is the
only evidence that counts for a rename.

**`geoMapSetup` gains Check and Uninstall (PV-222), and Check found
something on its first run.** PV-221 had left four stale entries in this
machine's SAVED path - `geoMap\tests`, `\tools`, `\records`,
`\docbuild` - which MATLAB warns about at every start and which nothing
in the toolbox could report, because nothing had ever looked at the saved
path. Check also reports where `geo.version` ACTUALLY resolved from, so a
second clone shadowing the first shows as a file path rather than as a
puzzling result later.

Uninstall removes BY LOCATION and not by list, because removing exactly
what the installer adds leaves behind whatever a harness added, and one
folder of a toolbox left on the path is worse than all of it. Only
entries at or under this root are touched.

**Both of its adversarial points were wrong on the first draft.**
`builtin('path', saved)` in a teardown - PATH is not a builtin - threw,
left the toolbox OFF the path, and failed eleven unrelated points in the
same class with "seedRandom is not defined". And the identity was
asserted against the path the SUITE RUNS WITH, which is the installed
one, so it claimed an uninstall leaves the toolbox on. The full gate then
found two more: the suite does not run from the repository root, so
`geoMapSetup` is unreachable BY NAME after an uninstall, and the same
test read `which('geoMapSetup')` AFTER the uninstall, getting `""` and
asserting against an empty prefix - a test that had quietly stopped
testing.

**The manual (PV-223).** 132 pages, built in two halves, and the
arrangement is the point: **every snippet it prints is EXECUTED to make
the figure beside it**. The snippets are held as source text, written to
a scratch script and RUN, so a printed example cannot describe a call the
toolbox no longer accepts, and the build stops rather than shipping a
manual around a broken one. `run`, not `eval`.

The help comes from `build_help`'s own parse through a new `Dump` option:
one parser, two renderers. The projection gallery loops over the
register. The notes table both documents need lives in `projectionNotes`,
which refuses when it and the register disagree - it was about to exist
in two documents, which is how PV-220 happened in the first place.

The azimuthal examples are drawn at a REGIONAL extent, because a global
field on one is precisely the case D-068 refuses a frame for. Forcing a
picture by switching the frame off would document a map nobody would
draw; the manual explains the refusal instead.

**Two more gates were broken by the move and only running them showed
it.** `check_reference_sync.py` still asked git for
`mirror/geomap_mirror/out/reference_values.json` - it refused honestly
rather than passing falsely, but a gate that cannot run is a gate nobody
is getting anything from. And `provenance_audit` reported the manual
build's own scratch snippet as a source with no authorship footer: green
on CI, where the folder does not exist, red locally. The scratch file
moved out of the tree.

**A defect I nearly filed and did not.** The colour bar's label appeared
to sit ON its own tick labels in every figure, at two different widths.
Measured rather than eyeballed: the numbers occupy y in [13.38, 24.00]
points and the label [0.88, 11.50] - a 1.88-point gap. They do not
overlap. The layout is correct and merely tight, and the finding was
withdrawn before it was written down.

**Numbers measured this round.**

| quantity | value |
|---|---|
| `docs/html` regenerated vs committed | byte-identical |
| live places stating a wrong projection count | 6, plus README and CITATION.cff |
| ACCURACY claims re-measured | 2 |
| ACCURACY claims false about the committed reference | 1 |
| projections missing from the guide | 8 of 19 |
| root entries before / after the move | 26 / 15 |
| path call sites rewired | ~20, one written "dev" |
| full gate after the move | 744 + 0 + 4 = 748, unchanged |
| audit checks before / after | 17 / 19, 21 fixtures |
| manual | 132 pages, 51 functions, 19 projections, 6 steps |
| declared suite size | 748 -> **757**, predicted before the run |

**The lesson this round paid for.** A generated document proves only that
it matches its generator. `docs/html` regenerates byte-identically and
was still wrong, because three of its pages are prose the generator
OWNS - and the one instrument that reads them compares a hash of a help
block that does not exist. Regeneration is not verification; it is
reproducibility. What made the guide checkable was comparing it to an
authority, which is the same move PV-219 made for one help block and
this round made for the other five places the same fact lived.

## R-069 - Stage J, seven defects found by READING the manual, 08-Sep-2026, **tier A (bridge)**

**Where these came from.** R-068 shipped a manual with one page per
projection. Matthias read it and reported seven things wrong with the
pictures. Six were real; the seventh was a capability that already
existed and was undocumented. **Every one of them had been in the
toolbox for months and no gate had ever seen them** - the suite asserts
counts, tolerances and identifiers, and none of those is a picture.

**FINDING 1 (PV-228): a polar projection was framed on a needle.** A
full turn of longitude puts the extent's eastern and western edges on
-180 and +180, and a polar azimuthal projection sends both to ONE radial
line. The traced rectangle therefore ran out along it, round the inner
parallel and back in.

```
before   330 ring vertices, 68 of them sitting exactly on another
         vertex of the same ring; step ratio max/min 10.7
after    132 vertices, 0 revisited, step ratio 1.00 - a circle
```

**It is detected, not declared.** Whether two meridians coincide is a
fact about the PROJECTION: on mollweide they are the left and right
halves of the ellipse and are the entire outline. Both are projected and
compared.

**The first draft had no second guard, and broke oblique Mercator.**
That projection is periodic too, so its geographic meridians also landed
together - and the rule rebuilt its boundary as a parallel, a closed
loop 0.373 across on a map 6.253 wide. The candidate outline must now
also COVER the projected extent it claims to bound, at 90 per cent of
its bounding diagonal, or the rebuild is rejected.

**FINDING 2 (PV-225): a white band segment was a black rectangle with a
white core.** `set(patches, 'LineWidth', pen)` put the pen on every
patch, so it painted the two dividing edges as well as the two rails.
Measured on the shipped mercator: an 8.0 pt band with a 1.26 pt pen on
all four sides of every segment. GMT strokes the band once.

The rails are two continuous lines now, and they are kept OUT of
`Patches`. That matters: TestD1 asserts "twelve boundary vertices, so
twelve bands", and the first draft returned 14 and 26 where the suite
wanted 12 and 24. The suite was right - a rail is not a band.

**FINDING 3 (PV-226/227): the two polar defects had TWO DIFFERENT
CAUSES, and the first write-up ran them together.** A band shorter than
the band is thick cannot be read as a band, so consecutive intervals are
merged until the run is at least as long as the band is wide. Measured
with the merge disabled, on a 2-degree grid stopping at 88 degrees:

```
mollweide  24 bands, shortest 0.106 against a band 0.076  ->  0 below
hammer     24 bands, shortest 0.019 against a band 0.076  -> 12 below
```

So the merge fixes HAMMER and does nothing for mollweide at 60-degree
steps. Mollweide's dashes came from the GALLERY'S OWN GRID: a
whole-world projection shown on a field that stops at 88 grows a real
polar edge, and the manual was drawing one. The grid now runs to the
poles.

**AND THE TEST FOR IT WAS PASSING ON A CASE THAT DOES NOT EXERCISE IT.**
The point used `demoGrid`, whose 5-degree spacing puts the frame's
breaks somewhere that clears the band anyway; disabling the merge left
it GREEN. Caught by fault injection, which is the only reason it was
caught at all - the point had looked entirely reasonable, and it
asserted a property that held with the repair removed.

**FINDING 4 (PV-230): an extent across the branch cut is refused.**
Oblique Mercator wraps in x at +/- pi, so a global extent runs off one
edge of the map and back in at the other.

```
obliquemercator   one ring step spanning 98% of the map
lambertconformal  9%   (the worst honest projection)
mercator          2%
```

The threshold sits at 50 per cent, an order of magnitude clear of both
populations. D-068's reasoning applies unchanged: a boundary that is not
a simple closed curve on this projection has no frame, and saying so
beats drawing a line across the middle of the map.

**FINDING 5 (PV-229): a conic of the whole world is not a map, and
nothing was clipping it.** The report was "lambertconformal clips the
field, leaving a large white space". Measured:

| quantity | value |
|---|---|
| `Domain.LatLimit` | [-85 90] |
| global grid points that project | 97.8 per cent |
| cone constant / sector | 0.6305 / 227 degrees |
| radius at lat -85 | 13.45 |
| radius at lat +80 | 1.53 |
| median radius over the globe | 2.08 |

Nothing is clipped away. The far hemisphere is stretched by a factor of
nine, so half the world sits inside a sixth of the radius and the region
of interest becomes a small disc in a large empty fan. That is the
projection behaving as defined, used far outside its range. The gallery
now draws conics at the mid-latitude extent they are for.

**FINDING 6 (PV-224): the capability already existed.** `Type =
"plain"`, `EdgeWidth` in points, `Thickness` for the band. Verified
through `geo.map` - 2 objects at the requested pen against 28 for the
fancy band - and written into the manual as section 5.8 rather than
reimplemented. That is the third time this month a row turned out to be
a documentation gap rather than a capability gap.

**Fault injection, all four repairs.**

| injection | which point fires |
|---|---|
| the meridian test always says they differ | `aPolarProjectionIsFramedOnOneCircle` |
| nothing is merged | `noBandIsShorterThanTheBandIsThick` |
| every segment outlines itself again | `aBandSegmentCarriesNoOutlineOfItsOwn` |
| the cut is never wide enough | `anExtentAcrossTheBranchCutIsRefused` |

**Numbers measured this round.**

| quantity | value |
|---|---|
| defects reported from the gallery | 7 |
| real defects in the drawing layer | 5 |
| already available, undocumented | 1 |
| the projection behaving as defined | 1 |
| polar ring vertices revisited, before / after | 68 / 0 |
| hammer bands below the band thickness, before / after | 12 / 0 |
| ring step across the cut, oblique Mercator | 98 per cent of the map |
| points added | 6 |
| declared suite size | 757 -> **763**, predicted before the run |

**The lesson this round paid for, and it is the same one R-068 ended
on.** A gate reads what it was told to read. Seven defects sat in the
shipped drawing layer through 757 green test points, an audit with
nineteen checks proved against planted defects, and a frozen numerical
mirror - because not one of those instruments looks at a picture. What
found them was putting every projection on one page and reading it.
**The manual is now an instrument**, and the cheapest one in the
project: it costs a page of paper and it found seven defects on its
first use.

## R-070 - Stage K, PV-231's probe: a field over an image, 27-Oct-2026, **tier B (authoring) + self-hosted runner (execution)**

**Confirming run.** `dev/records/probes/pv231_layering_probe.m` at
`40fb4b8`, dispatched through `audit-probe.yml` (rewritten in the same PR
to run one named probe on `[self-hosted, Windows]`), run 40447666026,
job 122002688244: MATLAB 26.1.0.3346908 (R2026a) Update 5, PCWIN64,
04:48:43-04:49:52 UTC. Renders and GIFs are artefact 12710383263
(`probe-out`). The suite on the same commit is green on the same runner
(PR #135, job 122002875332). No test point added; nothing in `+geo`
changed.

**What the probe was for.** PV-231 asks for a data field over a
caller-supplied image with opacity following |value|. The row's first
step was to measure whether that needs a new API or a change to the
z-stack, before designing either. Fixture: a grey checkerboard image and
a -6 m / +2 m two-bump field on one 1-degree cell grid, 60.5-89.5 N,
north polar stereographic, a 360 x 360 px page.

**Numbers measured.**

```
C0  baselines        frame 360 x 360, interior 80 294 px (2-px eroded),
                     image and field meshes identical (isequaln)
C1  second basemap   surfaces 1 -> 1, registry IsImage false,
    on image axes    raster differs from the field ALONE in 0 px
C1b NaN hole         53 697 hole px: 0 show the image, 53 280 show the
                     axes background
C2  hand surface     renderer opengl, 2 surfaces; residual to
    z=0.5, a=|Z|/2   a*F+(1-a)*I: median 0.35, p99 29, max 48 levels,
                     91.7 % of interior px within the 3-level budget;
                     a<0.01 region: 32 622 of 34 520 px show the image
C3  colour bar       default call: MATLAB:validators:mustBeFinite;
                     explicit CLim+Colormap: drawn; the render after it
                     warned "Surface ZData wrong shape or size" twice
C4  geo.animate      3 frames, 360 x 360, colour bar on every frame,
    route            mesh matched every frame, two renders identical to
                     the pixel (0 px differ)
C5  geo.map(image)   geo:grid:NotAGrid, with and without a colour bar
C6  south polar      CRS="polarstereographic" + GeoArgs CRS=south:
                     drawn, hemisphere NORTH, no error; CRS=<struct>:
                     MATLAB:validation:UnableToConvert
```

**Finding 1 - layering needs an API, not a new renderer.** C1 confirms
what the source says: `geo.basemap` is idempotent per axes, so a second
call REPLACES the image (raster equal to the field alone, 0 px). But C4
shows the whole look is reachable with today's engine: the image as a
second surface below the basemap (z = -0.5) and the basemap's
`AlphaData` scaled by the opacity, rendered deterministically through
`geo.animate` with a colour bar on every frame. **The z-stack and the
renderer need no change; what is missing is a supported way to say it**
- C4 reached the surface through `geo.internal.layout`, which no caller
should.

**Finding 2 - the blend is right for 91.7 % of pixels and not yet
explained for the rest.** C2's residual meets the stated 3-level budget
on 91.7 % of the interior; p99 is 29 and max 48 levels. The candidate is
pixels that straddle cell boundaries, where a product of two
antialiased quantities is compared with the product of their separate
renders - largest near the pole, where cells are sub-pixel. **Not
measured**: the next probe should hold the same comparison on cell
centres only before any acceptance number is written for PV-231.

**Finding 3 (PV-235) - Antarctica cannot be animated, and the attempt is
silent.** `geo.animate`'s `CRS` is `(1,1) string`, so a south polar CRS
(which needs `Hemisphere = "south"`) cannot be passed; given through
`GeoArgs` it is overridden by the positional name and the frame is drawn
NORTH polar without a word. A struct is refused by the validator, not by
a `geo:` identifier. The reference film's larger map is therefore out of
reach of PV-234 until this is fixed.

**Finding 4 (PV-236) - `geo.colorbar` on an image basemap fails with
MATLAB's validator, and probably leaves debris.** `colourFrom` passes
the image's `[NaN NaN]` limits and empty colormap through, and the call
dies in `drawBar` - not with a documented `geo:` identifier. Read from
the code: `drawBar` creates its axes, then `drawStrip` builds the colour
strip from the image's EMPTY colormap, and only then `drawTicks` calls
`geo.niceTicks`, whose `lo` is `mustBeFinite`. The next render warned
twice about a Surface with wrong-sized `ZData`; that this is the strip
the failed call left behind is **read from the order of the code, not
measured**.

**Finding 5 (PV-237) - `geo.animate` reports limits it did not draw.**
`H.CLim` is the POOLED range ([-5.97727 1.98901] here) even when the
caller's `Basemap` struct in `GeoArgs` set the drawn limits ([-6 2]):
`animate.m` inserts `lim` only when `bm.CLim` is absent, but reports
`lim` unconditionally.

**Binding items a later stage could be wrong for not reading.** PV-231
is an API row, not a z-stack row: build on C4's mechanism (image below
at z < 0, basemap opacity from the field), and write its acceptance
number only after Finding 2 is explained. C5 is a refusal by design
(D-024), not a defect. Every case's renders are in artefact
12710383263.

## R-071 - Stage K, PV-231's unexplained 8.3 %: edge mixing, measured, 27-Oct-2026, **tier B (authoring) + self-hosted runner (execution)**

**Confirming runs.** Two dispatches of `dev/records/probes/pv231_layering_probe.m`
through `audit-probe.yml` on `[self-hosted, Windows]`, R2026a Update 5:
run 40460843416 at `8bb0823` (the first form of C7/C8, artefact
12717314650) and run 40470695496 at `05c5fdd` (the form that answered,
artefact 12723501588, 09:34:23-09:36:07 UTC). The suite on `05c5fdd` is
green on the same runner (job 122076895975). No test point added; nothing
in `+geo` changed. **C0-C6 reproduced R-070 to the last printed digit in
both runs**, so the comparison below is against a stable baseline.

**The question.** R-070 left 8.3 % of the hand-drawn blend (C2) outside
its 3-level budget - p99 29, max 48 levels - with a candidate it did not
measure: pixels that straddle a cell edge, where the product of two
antialiased renders is not the antialiased product. PV-231's acceptance
number was held until this was explained.

**The first form could not fire, twice.** At `8bb0823`, C7 counted pixels
whose 3x3 neighbourhood lies in one cell and found **0 of 80 294**: at 72
dpi a 1-degree rim cell is about 3 px wide, so the instrument had nothing
to classify. C8 turned `GraphicsSmoothing` off and reproduced C2 to every
digit; the revised C8 then measured why - **0 pixels differ** between the
smoothed and unsmoothed image render, because `print -RGBImage` does not
read that property. Neither case said anything about the candidate, and
neither is reported as if it had.

**The form that answered: resolution, not smoothing.** C7 renders the same
page at 72, 144 and 288 dpi and splits each residual by cell purity, read
from a render in which every cell's colour is its own index.

```
dpi   frame        interior    one-cell   all <=3   over budget   over budget
                   px          share                share         on edges
72    360 x 360       80 294   0.000      0.917     0.0826        100 %
144   720 x 720      325 477   0.122      0.959     0.0413        100 %
288   1440 x 1440  1.3105e6    0.431      0.979     0.0207        100 %

one-cell pixels   144 dpi: median 0.106, p99 0.894, max 1.035 levels, 100 % <= 3
                  288 dpi: median 0.094, p99 0.918, max 1.035 levels, 100 % <= 3
rings (<=3)       72: 0.835 / 0.911 / 0.938   144: 0.917 / 0.953 / 0.971
pole -> rim       288: 0.958 / 0.977 / 0.985
```

**Finding 1 - the 8.3 % is edge mixing in the instrument, not an error in
the blend.** Three measurements say the same thing: (1) every over-budget
pixel is an edge pixel, at every resolution; (2) the over-budget share
halves per doubling - 0.0826, 0.0413, 0.0207, ratios 2.00 and 1.99 - which
is what a share of pixels lying ON a fixed set of edges does; (3) where a
pixel lies in one cell the composite equals a*F + (1-a)*I to **1.035
levels at worst** over about 39 750 and 565 000 such pixels (the log prints
the 288-dpi interior to five digits). That is inside the
3-level budget with room, and of the size the budget's two named terms
predict (opacity quantised to 1/255, 8-bit blending). The rings rise from
pole to rim at every resolution because cells shrink toward the pole.

**Finding 2 - `GraphicsSmoothing` is not a lever for printed frames.**
`print -RGBImage` gave the same raster with it on and off (0 px). Anything
that wants to control antialiasing in `geo.animate` or `geo.export` frames
cannot do it through that property.

**Numbers measured this round.** The table above. For PV-231's acceptance:
the blend is held on ONE-CELL pixels, where 3 levels is the budget and
1.035 the measured worst; the edge share is a property of the comparison,
not of the code, and is not asserted.

**Binding items a later stage could be wrong for not reading.** Do not
assert a composite against separately rendered layers on ALL pixels: the
residual on edges is the instrument's, and it scales with 1/resolution.
Classify pixels by cell first (the cell-index render), or compare at a
resolution where cells are many pixels wide. And a variable that produced
an identical result was probably never varied - measure that before
reading anything into it.

## R-072 - Stage K, PV-235 confirmed and PV-236/PV-237 repaired, 27-Oct-2026, **tier A (bridge, R2026a Update 4) + self-hosted runner (CI)**

**Confirming run.** Branch `ccr-e78ce917-cp835m`, PR #139. CI run
40533110488 at `0854393`: static gates success, mirror + frozen
acceptance success, MATLAB suite success on the self-hosted Windows
runner - `passed + failed + incomplete = 762 + 0 + 4 = 766`,
`GREEN GATE: PASS`. Locally on the bridge, MATLAB 26.1.0.3312084
(R2026a) **Update 4**, over the working folder the branch builds from.
Note the patch difference from R-070/R-071, which ran on Update 5: the
two tiers are no longer the same MATLAB patch, and PV-239 is the row
where that matters.

**The prediction was exact, and it is the first evidence PV-238's
removal works.** `main` reported `759 + 0 + 4 = 763`; three points were
added for PV-235, so 766 was predicted before the run and 766 is what
ran. More to the point, the version is still 2.1.763 while the suite is
766 and **the gate passed**: under D-058 the green gate required
patch == suite size, which is exactly the bind PV-238 was filed to
remove. This is the first PR to add a test point since the condition
came out, and it did not have to choose between a red gate and the
owner's ruling.

**PV-235 - what the bridge added to the previous session's work.** The
three points pass here (`TestE5_animate` 15 of 15, 90.0 s) and the audit
is clean (19 checks, 0 findings, self-test 21 fixtures). The missing
piece was the regenerated `docs/html/geo_animate.html`, without which
`documentationSync` fails; `build_help` on the bridge changed EXACTLY
that one page, which was the stated stop condition.

**The page was verified across machines, not just regenerated.** The
`audit-probes` run 40519082169 had already rebuilt the same page on the
self-hosted runner and printed its hash. Bridge and runner agree
BYTE FOR BYTE: `sha256
728278025573532cd5ae8b969fd9390262b70e92fc1938e59b25e5c09e0b5c29`, 10010
bytes, measured independently on each. The hand-off had told this session
to cancel that run as redundant; by the time the session reached it the
run had already completed, so there was nothing to cancel and its log
became the cross-tier evidence instead. A generated artefact that two
machines produce identically is a stronger claim than one machine's
regeneration, which is all `documentationSync` can see.

**PV-237 - measured on Update 4 before repair, not carried over.**
R-070's Finding 5 was measured on Update 5, so it was re-measured here.
Reproduced to the digit: with `Basemap` carrying `CLim = [-6 2]`, all
three frames were DRAWN under `[-6 2]` and `H.CLim` reported the pooled
`[-5.97727 1.98901]`. `H.CLim` is now read off the axes immediately
before the frame is printed - after `FrameFcn`, so it is the state the
frame is printed in. The control matters as much as the case: with no
`CLim` asked for, the pooled range IS what is drawn and the report must
still agree, so a repair that merely echoed the option back would pass
one and fail the other. Both agree after the change.

Reading the limits back also made a disagreement expressible, so a frame
drawn under other limits is refused (`geo:animate:ClimDisagrees`) rather
than described by a number that fits only frame 1 - the shape
`geo:animate:SizeDisagrees` already uses in the same loop, and like it,
it fires after the container has opened, so the file is not asserted
absent. Two contract points, `TestE5_animate` 15 -> 17.

**PV-236 - the debris R-070 would not claim is measured, and the
inference held.** R-070 read off the order of the code that the failed
call leaves a strip behind and said it was not measured. It is now.
Before the repair, `geo.colorbar` on an image basemap died as
`MATLAB:validators:mustBeFinite` and left **+1 axes and +1 surface** in
the figure, after which the next render warned
`MATLAB:gui:array:InvalidArrayShape` about a Surface with wrong-sized
`ZData`. After it: `geo:colorbar:ImageBasemap`, **+0 and +0**, and no
warning from the next render.

The refusal is in `colourFrom`, which runs before `drawBar`, so nothing
is drawn to leave behind. **Only the case that TAKES its scale from the
image is refused**: a caller who states `CLim` and `Colormap` never
reaches that branch, and R-070's C3 measured that call to draw - the
control confirms it still does. Refusing it would overrule a caller who
said what they meant (R5). One contract point asserts the identifier AND
the absence of debris together, because the identifier alone would also
be satisfied by a refusal that still drew. `TestD2b_colorbarInset`
33 -> 34.

**Every new check was fault-injected in the same round**, one at a time,
and each failed alone:

```
injection                                     result
report the pooled range again                 theReportedLimitsAreWhatThe
                                              FramesWereDrawnUnder fails,
                                              16 passed / 1 failed
disable the ClimDisagrees comparison          aFrameDrawnUnderOtherLimits
                                              IsRefused fails,
                                              16 passed / 1 failed
disable the IsImage refusal                   aBarOnAnImageBasemapIs
                                              RefusedBeforeAnythingIsDrawn
                                              fails on BOTH halves - the
                                              identifier reverts to
                                              MATLAB:validators:mustBeFinite
                                              and the debris assertion
                                              fires - 50 passed / 1 failed
```

**Finding 1 - a cancelled CI job can read as green, and this one did.**
Run 40533110488's first attempt came back `completed/cancelled` with the
MATLAB suite and the static gates both `success`. The cause was
infrastructure, not code: the mirror job's step 4,
`sudo apt-get install -y -qq gdal-bin`, consumed the job's whole
`timeout-minutes: 10` and was killed, so the mirror and the frozen
acceptance criteria never ran at all - six of its ten steps read
`skipped`. That job takes **39-42 s** on the two runs either side of it
(40507798618, 40518997815), so this is a slow apt mirror and nothing
more; re-running the single job alone turned the whole run green.

What is worth keeping is how it LOOKED. The app's check summary reported
"2 passing, 0 failing, 1 skipped" - a cancelled required job counted as
*skipped*, which is indistinguishable at a glance from a job that was
never meant to run. Two of the seven gate conditions had not been
evaluated and the summary did not say so. **Read the jobs, not the
check count**, and treat `cancelled` as "did not run", never as
"nothing to report".

**Finding 2 - `preflight`'s LIMITATIONS block is stale about Python, and
it costs every session real time.** It states that Python is not
installed on this machine and that this is why it runs no Python gate.
Measured here: **Python 3.13.15 and 3.14.7 are both present**, and all
five static Python gates run and pass in seconds over this tree -
`mcheck` 180 files / 0 problems, `provenance_audit` 0, `ledger_sync` 0,
`oracle_sync` 0, `version_sync` 0, each with its own self-test passing.
The claim sends the next bridge session to CI for answers already
available locally, which is the specific cost `preflight` exists to
avoid. Corrected in the same change; the mirror half is still CI's,
since it wants the GDAL CLI.

**Numbers for the next run.** 766 + 2 (PV-237) + 1 (PV-236) = **769**
predicted for this PR's next full gate.

**Binding items a later stage could be wrong for not reading.** The two
tiers are now on different MATLAB patches (bridge Update 4, the runner's
probes Update 5) - a tier disagreement has one more candidate
explanation than it used to. `geo.particles` still declares `CRS` a
string and inherits PV-235's old limit; it was deliberately not widened.
And PV-236's refusal is scoped to the branch that reads the scale off
the basemap, so a bar over an image WITH a stated scale remains legal,
which is what PV-231 will need.

## R-073 - Stage K, PV-231 implemented: a field over a caller's image, 27-Oct-2026, **tier A (bridge, R2026a Update 4)**

**Confirming run.** Branch `ccr-e78ce917-cp835m` at `6a7ec6c`, PR #139.
FULL gate on the bridge: `passed + failed + incomplete = 772 + 0 + 4 =
776`, `GREEN GATE: PASS`, all seven conditions - zero failures, manifest
verified, warning inventory, speed budgets (27 of 27 speed-tagged points
ran), category coverage, figure census 0 leaking, static audit - in
686 s. The five static Python gates pass here too (see R-072, finding
2). CI's run on the same commit is the cross-tier confirmation.

**What shipped, and why each part is shaped the way it is.** R-070
answered the design question before any of this was written: the look
needs an API, not a renderer. Two options, both EMPTY by default, so an
omission is a different thing from a choice and no stored figure changes
(R5, D-063/D-065).

`Underlay` is a `geo.imageGrid` drawn at z = -0.5 - one rung below zero,
the first thing in the toolbox to go beneath the basemap, and the z-stack
R-070's C4 had already measured the whole look through. It must share the
field's grid: resampling one layer onto the other is processing and
belongs to shAnalysis (D-028), and sharing it lets the backdrop ride the
field's own rolled index map, so one implementation of the seam serves
both layers.

`Opacity` is either `"magnitude"` - transparent where the field is zero,
opaque at the colour limit, each side of the scale normalised by its OWN
end so an asymmetric scale saturates at both - or an alpha grid. On
limits that do not span zero, "transparent at zero" says nothing, so it
is REFUSED (`geo:basemap:OpacityNeedsZero`) rather than quietly given a
second rule, which would make one option mean two things depending on
the data. The opacity is MULTIPLIED into the transparency the map already
carries, never assigned over it, or a NaN hole would be painted back in
at whatever the value happened to be there.

**Numbers measured on the bridge.**

```
colour bar over a backdrop     reads the FIELD's scale, [-6 6]
z-stack                        field 0, backdrop -0.5, one shared mesh
one-cell share, 40-deg cells   0.803  (R-071 measured 0.000 at 72 dpi
                               on 1-degree cells - the instrument had
                               nothing to classify there)
composite vs a*F + (1-a)*I     median 0.32, p99 0.88, max 0.92 levels
                               on one-cell pixels, budget 3 (R-071)
NaN hole over a backdrop       33352 of 33352 px show the image; R-070's
                               C1b measured 0 of 53697 showing an image
                               with nothing beneath it
idempotence                    2 surfaces, 2 after a second call, 1
                               after a plain third
Opacity = ones                 0 px differ from no Opacity at all
refusals                       8 identifiers, each naming its own cause,
                               all before a figure exists
```

**Every mechanism was fault-injected, one at a time, and each failed
alone:**

```
injection                           fails
opacity not multiplied in           theCompositeIsTheBlendOnOneCellPixels
backdrop drawn above the field      aFieldDrawsOverABackdropOnTheRung
                                    BelowZero + theCompositeIsTheBlend...
                                    (correctly both: a backdrop above the
                                    field IS a different composite)
prior backdrop not deleted          aSecondBasemapReplacesBothLayers
extras not rolled with Z            theBackdropAndTheOpacityTakeTheSame
                                    RollAsTheField
```

**Finding 1 - `gatherBands` read its band stride off `numel(idx)`.**
`rollToCentre` DROPS a column where a grid holds both rims of the world,
so the index map can come back one column short of the picture it
indexes, and `numel(idx)` would then step into the middle of the green
band. The stride is passed in now. The two numbers agree whenever nothing
is dropped, which is why reading it off the index worked and why no
frozen image moved.

**Finding 2 - an explicit `Mask` is NOT rolled, and `Z` is.** Found while
deciding how the opacity should travel. `resolveMask` is handed the
ROLLED `Z` and checks the caller's mask against its size, then uses it as
given - so on a grid that actually gets rolled, an explicit mask lands on
the wrong cells. Not touched here: it is a different option, it wants its
own measurement and its own row, and PV-231's own grids ride
`rollToCentre` precisely so they do not join it. **Filed for a row of its
own.**

**Finding 3 - basemap could not accept a new option without a split, and
that is now measured rather than suspected.** Its main function sat at
EXACTLY D-003's 400 lines. The two options' MANDATORY help - OPTIONS
rows, ERRORS rows, an OUTPUTS row - pushed the span to 554 on its own,
before a line of logic. C-108 had already ruled on this shape: when
`export.m` reached 441 lines, "the audit's answer was a justification
line; the right answer was a split". So four blocks moved out whole, same
statements, same order - `cellMesh`, `faceColours`, `faceArrays` and
`drawAndRegister` - and the span is 390. A justification line was
considered and rejected on that precedent.

**Binding items a later stage could be wrong for not reading.** PV-234
wants this through `geo.animate`, which reaches it as
`GeoArgs = {'Basemap', struct('Underlay', ..., 'Opacity', ...)}` - the
same route `CLim` already takes, and no new option on `geo.animate`.
PV-236's refusal is deliberately scoped to the branch that reads a scale
OFF the basemap, so a bar over a backdrop with a stated scale stays
legal, which is what this row needed. And the acceptance is held on
one-cell pixels only: asserting the edge residual would be asserting a
property of the comparison, which R-071 measured and said so.

## R-074 - Stage K, PV-232 implemented: a time axis that can say WHEN, 28-Oct-2026, **tier A (bridge, R2026a Update 4)**

**Confirming run.** Branch `ccr-e78ce917-cp835m` at `d8feda5` plus this
entry, PR #140. FULL gate on the bridge: `passed + failed + incomplete =
795 + 0 + 4 = 799`, suite size 799, per-class sum 799 - reconciled three
ways and equal to the number predicted before the run (776 + 23) -
`GREEN GATE: PASS`, all seven conditions, 29 of 29 speed-tagged points
ran, 596.8 s. The five static Python gates and the audit's 19 checks
pass here too.

**Cross-tier, 29-Oct-2026.** CI run 40767708255 on the self-hosted
Windows runner read the SAME figures - `795 + 0 + 4 = 799`, suite size
799, `GREEN GATE: PASS` - in 18m41s, with the mirror and the static
gates green beside it. PR #141 green on all three checks. The two tiers
no longer cover different ground (same OS, same MATLAB), so this
agreement confirms the transfer and the manifest, not a second
platform.

**The probe came first, and it decided the design rather than confirming
it** (`dev/records/probes/pv232_cursor_probe.m`, twelve cases). Four of
its answers are the reason the code looks the way it does:

```
C3/C4  plot3 ACCEPTS a datetime XData; patch REFUSES one in the
       name-value form geo.series uses for the uncertainty band
       (MATLAB:handle_graphics:Patch:DatatypeSyntaxMismatch). A
       datetime ruler would therefore draw the line and SILENTLY LOSE
       THE BAND. The axis stays numeric; the convention travels beside
       it (R2).
C6     a patch at z = -1 drawn AFTER a line at z = 0 took 0 of that
       line's 1610 pixels and added 58490 of its own. Z beats painter
       order, so bands may be added to a figure already drawn.
C7     one ConstantLine moved by its Value: 2.6 ms. Delete the two
       objects and draw them again: 24.2 ms - MORE than the 19.0 ms it
       takes to redraw the whole series. The cursor is REUSED because
       the cheap-looking option is the expensive one.
C10/   XLimInclude/YLimInclude 'off' keeps an oversized band out of the
C11/   limit calculation (limits held at [1 10 1 10], 297 of 300 raster
C12    rows painted, still 298 after YLim moved). A ConstantLine is NOT
       the same: at 500 on a view of [1 10] it drags XLim to [0 500],
       and neither XLimInclude = 'off' NOR re-asserting XLimMode =
       'auto' undoes it. Hence a refusal rather than a rescale.
```

**What shipped.** `geo.internal.timeScale` is the one authority for what
a number on a time axis means, with three conventions - "datenum",
"posixtime", "decimalyear" - registered ON THE AXES by whichever element
states one first, so a second element reads it instead of being told
again, and a second DIFFERENT statement is refused rather than ranked.
It has to exist because the numbers cannot say: 736696, 1483228800 and
2017.0 are all 1 January 2017. `geo.timeCursor` draws one ConstantLine
with the date as its own label beneath it. `geo.timeBands` paints
alternating calendar periods, each patch larger than the view so a later
zoom cannot outgrow it, and refuses a band under one point wide measured
against `plotBoxPoints` (PV-215). `GapBridge` on `geo.series` draws one
line carrying every connector, NaN-separated, from the samples either
side of each break - taken from where the break was MADE, since a NaN in
the drawn array may be the record's own.

**Numbers measured on the bridge.**

```
year boundaries           exact: datenum and posixtime round-trip 1
                          January of 2016..2020 to 0 s; decimalyear's
                          edges are integers. Half a year differs by 12
                          hours between a leap and a common year, which
                          is why its interior is DEFINED as a fraction
                          of that year's own length rather than left to
                          be inferred
bands behind the series   0 of 1037 line pixels painted over, on the
                          raster, bands drawn after the line
cursor move               5.6 ms, and the same 5.6 ms at 19, 189 and
                          550 samples - the cost does not scale with
                          the record
series redraw             19.0 / 19.2 / 21.2 ms at 19 / 189 / 550
                          samples: also nearly flat, because a figure's
                          fixed cost dominates a few hundred points
ratio, healthy            3.834 (band 0.757..5.534 over 16 repeats in
                          the runner; 3.81, band 3.08..5.51 standalone)
ratio, cursor recreated   1.28 (band 1.19..1.49) - the fault the budget
                          has to separate from the healthy case
bands, 40 against 4       1.518 (band 1.489..1.683): ten times the
                          bands for half again the cost
refusals                  12 identifiers across the three files, each
                          naming its own cause
```

**Eight mechanisms fault-injected, one at a time, each failing alone**
(and two of them failing more than one point, correctly):

```
injection                        fails
cursor recreated, not reused     aSecondCallMovesTheCursorAndLeavesThe
                                 SeriesUntouched + movingTheCursorIs
                                 CheaperThanRedrawingTheSeries
bands at z = +1                  theBandsDrawBehindTheSeries
bridge endpoint off by one       aBridgeConnectsTheSamplesEitherSideOf
                                 EveryGap
the gap filled in                aBridgeLeavesTheBrokenLineUntouched
a second convention allowed      theTimeScaleVerbsRefuseWhatTheyCannot
                                 Mean
no epoch-in-view check           theCursorRefusalsNameTheirCauses
an edge always added past the    theYearBoundariesAreTheCalendarsOwn +
span's end                       theCalendarHoldsAtItsAwkwardPlaces +
                                 givenEdgesAndDerivedEdgesDrawTheSame
                                 Bands
no band-width check              theBandRefusalsNameTheirCauses
```

**Finding 1 - the raster point caught a defect in code written the same
hour, and nothing else could have.** The bands carried `ZLimInclude =
'off'` alongside the X and Y ones, for symmetry. With it, ZLim stayed at
its default `[-1 1]` and **291 of the series' 1037 pixels were painted
over**; without it, ZLim became `[-1 0]` and none were. Both ranges
contain -1, so why the two differ is not visible from outside the
renderer. X and Y are limits the bands must stay OUT of; z is the one
limit they have to be IN, because z is the claim. This is PV-215's rule
earning its place again: a geometry claim is settled against the raster,
not against another conversion.

**Finding 2 - the first speed fixture could not tell a working cursor
from a broken one, and it passed in the subset.** On the 20-sample
record both sides cost about 10 ms; the ratio read 2.396 against a
budget of 2.4 with a per-repeat band of 0.506..3.543. A band that
crosses 1 cannot discriminate: the broken case measures 1.28. Re-posed
on the 550-sample record the reference film actually plots, where the
redraw costs 21 ms, and the budget placed BETWEEN THE TWO MEASURED BANDS
- 2.2 is 1.4x above the broken band's top and 1.4x below the healthy
band's bottom - rather than at three times a prediction, because here
both values are known. The 7.3x this round predicted came from the raw
MECHANISM; see finding 3. The repeat count then went 10 -> 16 because
the runner's median moved (3.653) where standalone it had not; that is
improving the instrument, and the threshold did not move with it.

**Finding 3 - the element costs more than its mechanism, and PV-234
should know the number.** Moving a ConstantLine by hand is 2.6 ms;
`geo.timeCursor` doing it is 5.6 ms. The difference is the element's
own bookkeeping - `textStyle`, `timeScale("resolve")`, the view check,
the date format, `layout` register and setData, and one 11-property
`set` - and it is slightly MORE than the mechanism it wraps. At PV-234's
1280 frames that is 7.2 s of the film's render, against 3.3 s for the
bare mechanism and 27 s if the cursor were recreated per frame. Not
optimised here: a fast path conditional on "same options as last time"
is a second code path for a cost PV-234 can afford, and it would be
written without the per-frame measurement PV-234 is required to take.

**Finding 4 - `geo.track` accepts a `Time` that nothing can consume.**
A datetime or duration track BUILDS, exactly as its help promises, and
then `geo.series` and `geo.splitTracks` both fail on `double(T.Time)`
with `MATLAB:datetime:InvalidNumericConversion` - an identifier that is
not geoMap's and says nothing about geoMap. Not repaired here, and the
reason is the same one that filed PV-231's mask finding: the honest
repair is a CHOICE between refusing at the gate and converting through
`timeScale`, the second changes what every existing datetime caller
sees on the axis, and either wants its own measurement. **Filed as
PV-241.**

**Finding 5 - two of this round's own points were wrong on their first
run, and both were the test rather than the code.** One read the
`derived.Bands` handles AFTER the second call had replaced them
(`MATLAB:class:InvalidHandle` - the replacement working, not failing);
the other asserted that a one-sample record is a series, which
`geo.splitTracks` refuses at `MinTrackPoints 2`. Recorded because the
first ran green in the subset only after the fix, and a point that
errors for its own reasons proves nothing about the code it names.

**Finding 6 - `geo.series`' metamorphic exemption was false and is
withdrawn.** It read "its invariances are the gap rule's, asserted
there". The bridge creates one that is this element's own: the same call
with and without a connector draws the same line, NaN for NaN. OB-5 says
an exemption that has become false is a finding; this is the first time
the re-read has produced one in this batch.

**Finding 7, process - a session crash zeroed a driver file and
`matlab -batch` ran it silently with exit 0.** After the session that
started the first full-gate run was interrupted, `run_full2.m` was 194
NUL bytes on disk, having read back correctly before the crash. MATLAB
ran the file of nothing, printed nothing and exited **0**; three
successive attempts - backgrounded, backgrounded with `-wait` and
`-logfile`, then foreground - all produced an empty log and a zero exit,
which is indistinguishable from a gate that passed without printing. A
trivial `matlab -batch "disp(...)"` proving the installation healthy is
what separated the two. **An empty log with exit 0 is not a pass**, and
the existing pitfall - a long call that writes a file and runs something
can lose the write - now has a second half: verify the driver, not only
the file you meant to write.

**Binding items a later stage could be wrong for not reading.**
1. **PV-234 must wire the cursor into `geo.timeseries` itself**, and
   that is deliberate rather than forgotten. `geo.panel` reaches a
   series tile through `geo.timeseries(s.Data, nv{:})`, so the front is
   where a panel's cursor has to be declared - but the front is an
   L4 front at **183 executable lines against orchestrationPurity's
   200-line budget**, and the declaration (Cursor, CursorOptions,
   YearBands, BandOptions, SeriesOptions, TimeFormat plus the calls)
   costs about 16. PV-234 is the row that knows where a per-frame epoch
   comes from, and it is the row that should spend the headroom - or
   split the front, which is C-108's ruling and not PV-232's to make.
   Until then both elements take any axes directly, which is how every
   point here drives them.
2. **The cursor must be placed AFTER the series**, because it is refused
   outside the axes' x limits and an empty axes has the default ones.
3. **One cursor and one set of bands per axes**, by registry: a second
   cursor call MOVES the first (same handle, measured) and a second
   bands call DELETES the first set (the band count changes with the
   span, so stale bands are worse than none).
4. The decimalyear tolerance in the suite is **1e-3 s** and that is
   eps-derived, not chosen: a decimal year near 2016 has eps 4.5e-13
   years = 1.4e-5 s, and the round trip divides by the year's length and
   multiplies back.

## R-075 - Stage K, PV-233 implemented: one page, one ink, 29-Oct-2026, **tier A (bridge, R2026a Update 4)**

**Confirming run.** Branch `ccr-e78ce917-cp835m` at `30ba353` plus the
corrections below, PR to follow. FULL gate on the bridge:
`passed + failed + incomplete = 805 + 0 + 4 = 809`, suite size 809,
per-class sum 809 - reconciled three ways and equal to the number
predicted before the run (799 + 10) - `GREEN GATE: PASS`, all seven
conditions, 30 of 30 speed-tagged points ran, 593.8 s. The audit's 19
checks and the five static Python gates pass here too.

**What the row was, and what it was not.** The defect is not that a
dark page is impossible: it already was possible, awkwardly. A
`FrameFcn` setting `fig.Color` reaches a frame of `geo.animate`
(measured, corner [6 10 3] on a GIF, within palette error), and
`geo.export`'s `BackgroundColor` reaches a written file today (corner
[255 0 0] for red). The defect is that THE INK DOES NOT FOLLOW: the
furniture paints 2888 near-black pixels on a white page, and on a black
page those marks are the page's own colour. So the row is an authority
for colour, not a mechanism for a page.

**Every grey the toolbox ships is already a mixture**, which is what
made one authority possible without moving a stored figure. Read back
out of the code rather than invented:

```
role      fraction  literal            who asks
ink        1.00     [0 0 0]            title, labels, rules, bar box
grid       0.65     [0.35 0.35 0.35]   the graticule's lines
cursor     0.80     [0.2 0.2 0.2]      geo.timeCursor
band       0.08     [0.92 0.92 0.92]   geo.timeBands
page       0.00     [1 1 1]            the north arrow's light half
rail         -      [0 0 0; 1 1 1]     frame and scale-bar bands
```

0.35 IS 65 per cent of the way from a white page to black ink. The
frame's `[0 0 0; 1 1 1]` IS ink and page. Nothing was chosen here.

**Numbers measured on the bridge.**

```
furniture on a white page   11885 px (with minus without, same page)
furniture on a black page   11771 px, ratio 0.990 - the ink followed;
                            the 1 per cent is antialiasing against a
                            different background
default page declared       0 pixels differ from no declaration at all
asking the authority        63.9 us undeclared, 76.0 us declared
                            (the mixture path), against 548.1 us to
                            create one text object: ratio 7.8 in the
                            runner
derived ink                 white below luma 0.5, black at and above
refusals                    6 identifiers, each naming its own cause
```

**Eight mechanisms fault-injected, one at a time, each failing alone:**

```
injection                       fails
the mixture always (no literal) nothingStatedIsNothingChanged
a stated colour ignored         aStatedColourIsObeyedOnAnyPage +
                                thePageStyleRefusalsNameTheirCauses
the ink always dark             theDerivedInkFollowsTheRec601Threshold
                                + three more
a second statement allowed      thePageStyleRefusalsNameTheirCauses
fractional luma weights         thePageSurvivesTheAwkwardFigures +
                                theDerivedInkFollowsTheRec601Threshold
the page remembered, not read   thePageSurvivesTheAwkwardFigures
the rails reversed              aStatedColourIsObeyedOnAnyPage +
                                declaringTheDefaultPageChangesNoPixel
geo.title's ink hardcoded       theFrontsCanStateThePage
```

**Finding 1 - the obvious implementation step is both unnecessary and
fatal to the gate.** `InvertHardcopy` defaults to 'on' and forces a
white background on print, so forcing it off is the first thing anyone
would reach for. Measured: it is not needed - an explicitly set
`figH.Color` already wins, and a black page prints black with the
property on or off (corner [0 0 0] both ways, `-dpng` and
`-RGBImage`). Worse, setting it EXPLICITLY makes `print` warn
`MATLAB:print:InvertHardcopyIgnoredFigureColorUsed`, and the gate's
warning inventory allows exactly ONE identifier in a clean run. So the
step would have bought nothing and failed the gate. `geo.export` does
not warn today precisely because it never touches the property.

**Finding 2 - one role does not round-trip, and that decided the
design.** With the default page and ink stated, five of six roles
reproduce their literal bitwise; `cursor` does not - `1 - 0.8` differs
from `0.2` by 5.55e-17, one ulp of 0.2. So the table carries the
LITERAL as well as the fraction, and hands the literal back whenever
nothing has been stated: the "default unchanged" claim is structural
rather than arithmetic. Rendered, the two are the same 8-bit colour,
which `declaringTheDefaultPageChangesNoPixel` asserts at 0 pixels -
both points are needed, and they say different things.

**Finding 3 - the luma threshold was ill-conditioned at mid-grey.**
Written in the published fractional form, `0.299 R + 0.587 G + 0.114 B
< 0.5` put a page of exactly `[0.5 0.5 0.5]` at 0.49999999999999994
and gave it LIGHT ink - the wrong side of the rule as documented, and
decided by round-off rather than by the rule. The weights are scaled to
integers: `299 + 587 + 114` is 1000 exactly, every product of a halved
channel is exact, and mid-grey lands on 500. This is the arccos lesson
again (CLAUDE.md): improve the instrument rather than move the
threshold, and say which was done.

**Finding 4 - a suite can leave the run as a WARNING, and only the
predicted count notices.** Promoting a `scratch` helper to
`GeoMapTestCase` - which the audit's duplicateLocalFunctions asked for
- collided with `TestE5_animate`'s PRIVATE `scratch(tc, name)`, which
returns a file path. A subclass may not narrow an inherited method's
access, so the class failed to load, and MATLAB reports that as
`MATLAB:unittest:TestSuite:FileExcluded` - a warning. The suite
vanished from FILES LOADED, 17 points left the run, every remaining
point passed, and the gate's own count read 792 against a predicted
809. **A missed prediction is the cheapest signal available, and this
is the clearest case of it the project has had:** nothing else in the
run said anything was wrong. The helper is now `scratchDir`, named for
what it returns.

**Finding 5 - the audit's duplicateLocalFunctions fired three times on
the first run, all mine, and each wanted a different answer.**
`figureOf` in `pageStyle` was a copy of `layout`'s - fixed by measuring
that `ancestor(fig, 'figure')` returns the figure, so the `isa` branch
that made them identical was never needed. The probe's `runCase` was a
copy of PV-232's probe - differentiated because THIS probe's subject is
a print warning, so its case runner records `lastwarn` per case.
`scratch` was promoted, which is finding 4.

**Finding 6 - the footprint instrument is coarse, and the handle-level
one is sharp.** Hardcoding `geo.title`'s ink was NOT caught by
`theInkFollowsThePage`: one title is well inside that point's 10 per
cent budget on 11771 pixels. It was caught by `theFrontsCanStateThePage`,
which reads the colour off the handle. Neither point replaces the
other, and a reader of this file should not expect the raster count to
catch a single element.

**Finding 7 - `NaNColor` was in scope, was implemented, and was
reverted.** The axes background is the NaN colour, the NaN colour is
the page showing through where the field does not cover the map, and
making it page-derived is one option row. It does not work in that
shape: `faceColours` computes every colour BEFORE `resolveAxes` creates
the figure, deliberately, so that every refusal happens before a figure
exists - the property PV-231's `theLayerRefusalsNameTheirCauses`
asserts. Resolving a page from an axes that does not exist yet is not
possible, and moving figure creation earlier breaks a tested property.
Reverted whole rather than left half-done. **Filed as PV-242**, with
the design that would work: a pure mixing verb plus `Page`/`Ink` on the
basemap.

**Binding items a later stage could be wrong for not reading.**
1. **PV-234 gets the dark page through `geo.animate(Page = ...)`**,
   which declares on EVERY frame's figure. The statement is identical
   each time, so the page cannot drift between frame 1 and frame 1280 -
   and the figure is per frame, so there is nothing to clean up.
2. **The map area is still white on a dark page** (PV-242). The
   reference film's maps are full-coverage, so this shows only at the
   rim - but a reader comparing against the reference will see it.
3. **A stated colour is obeyed on any page.** A caller who wrote
   `Color = [1 0 0]` gets red on black, and nine elements were changed
   without changing that.
4. **`geo.timeseries` still declares nothing** - it is the front PV-232
   left at 183 of 200 executable lines, and PV-233 did not spend that
   headroom either.

## R-076 - Stage K, PV-234: a frame that is a whole panel, 29-Oct-2026, **tier A (bridge, R2026a Update 4)**

**Confirming run.** Branch `ccr-e78ce917-cp835m`. FULL gate on the bridge:
`passed + failed + incomplete = 815 + 0 + 4 = 819`, suite size 819,
per-class sum 819 - reconciled three ways and equal to the number
predicted before the run (809 + 10) - `GREEN GATE: PASS`, all seven
conditions, 31 of 31 speed-tagged points ran, 662.5 s. The audit's 19
checks and the four Python gates pass here too.

**What the row was.** `geo.animate` drew one map per frame; the
reference film is a composition - two caps in two projections at
different scales, a series with a moving cursor, a title, a date
counter, a shared bar. `Panel` now takes a `geo.panel` spec and the
frame IS that panel. The stack gains one ROW per tile filled from it
and keeps one COLUMN per frame; a tile marks itself animated by
leaving `Data` empty, a spelling that was FREE rather than chosen
(measured: `geo.panel` refuses such a tile today with
`geo:grid:NotAVector`, so nothing could already mean it by accident).

**Numbers measured on the bridge.**

```
a panel frame at 1920 x 1080   1.917 s: 1.633 s building, 0.283 s
                               printing. 1280 frames = 41 min
the same, end to end through   1.653 s a frame = 35.3 min for 1280
geo.animate
a kept figure, field and       0.310 s a frame - 6.2x less (PV-243)
cursor changed only
two builds of one spec         byte-identical, 0 of 4000500 pixels
a [2 2] layout of 460.8 x      prints 1920 x 1080 EXACTLY at r = 150
259.2 pt tiles
half that page                 prints 960 x 541 where the arithmetic
                               says 960 x 540
pooling per frame instead of   moves the lower limit by 8.44 of a
over the stack                 16-unit range, over three frames
the cursor moved on a panel    5.3 ms a call (5.6 ms in R-074)
tile
panel frame vs map frame,      1.211 standalone (band 1.085 .. 1.248),
same page                      1.306 in the runner (band 1.273 .. 1.371)
the same with the frame built  2.5 - the budget's broken band
TWICE
```

**Eleven mechanisms fault-injected, one at a time, each failing alone:**

```
injection                       fails
pooled from frame 1 only        oneColourScaleCoversEveryFrameAndEvery
                                Tile + theStackWideScale... + the
                                single-map reversingTheStack... too
the cursor frozen at epoch 1    theCursorStandsAtTheFrameEpoch
the row/tile counts unchecked   thePanelRefusalsNameTheirCauses
a frame's two names accepted    thePanelRefusalsNameTheirCauses
the page not the panel's        aFrameCanBeAWholePanel
CLim not read back off the axes aPanelFilmRefusedMidFrameLeavesNothing
                                + theReportedLimitsAre... + aFrame
                                DrawnUnderOtherLimitsIsRefused
the convention stated late      theTimeConventionIsStatedBeforeEither
                                ElementDraws
the time marks not declared     theSeriesDeclaresItsTimeMarks... +
                                theCursorStandsAtTheFrameEpoch + the
                                convention point
the frame built twice           aPanelFrameCostsLittleMoreThanOneMap
                                Frame (ratio 2.5 against budget 1.8)
the frame's figure not closed    aPanelFilmRefusedMidFrameLeavesNothing
a page stated in both places    thePanelRefusalsNameTheirCauses
```

**Finding 1 - the 400-line rule decided the architecture, and that is
the rule working.** `geo.animate`'s main function stood at 393 lines of
the 400 D-003 allows - the LONGEST function in the tree, `geo.basemap`
next at 389 - so a whole second mode, with three options and nine new
identifiers to document, could not go into it. The instrument counts
the HELP BLOCK too: `checkLength` measures a function's SPAN on code
whose comments are blanked but whose lines remain, so 195 lines of help
are 195 lines of the budget. That could have been read as a defect in
the instrument and answered by the documented escape hatch - a
`LENGTH-JUSTIFIED: animate` line in this file. **It was not.** There is
no such line anywhere in the tree and this round did not become the
first; the pressure was answered by decomposition instead, and the
decomposition is better than what it replaced: `geo.animate`'s body is
now TWO lines, one plan and one render, and
`geo.internal.filmPlan` creates no figure at all - so PV-231's
property, that every refusal precedes any figure, stopped being a
property of the order the body happened to be written in and became
structural. A rule enforced mechanically produced a design decision
nobody argued for. Widening it would have produced a 450-line function.

**Finding 2 - PV-232's reuse path is NOT what this film uses, and
saying so is the honest reading of its own row.** PV-232's text says the
cursor "must be movable without redrawing the series, because PV-234
moves it once per frame". Measured: `geo.animate` builds a FRESH
invisible figure for every frame (D-036, so that frames come from the
page and there is no capture race), so the film CREATES a cursor in
each frame and never moves one. The move path is real, re-measured here
at 5.3 ms on a panel tile, and it is what an interactive scrub and
PV-243's kept-figure film need - but it is not exercised by anything
that ships. R-074's claim was about a mechanism, not about this
consumer, and the distinction is worth a reader's attention because the
row's own wording invites the other reading.

**Finding 3 - the kept figure is 6.2 times faster, is a row of its own,
and the reason is layering rather than effort.** 0.310 s against
1.917 s a frame; 6.6 minutes against 41 for the reference film. The
saving is almost entirely real - the print alone is 0.283 s, so the
floor is the print - and the obstacle is that nothing can refresh a
basemap's field in place. The probe did it by reaching into
`geo.map`'s surface handles, which is exactly the coupling F8 forbids:
a renderer that knows which graphics object `geo.basemap` happens to
draw the field with is a renderer that breaks when the element changes.
Filed as **PV-243** with the design and the number. Its correctness
criterion is already in hand and strong: a refreshed frame must be
byte-identical to a rebuilt one, and this round measured that two
rebuilds agree to 0 of 4000500 pixels, so that comparison is
meaningful rather than aspirational.

**Finding 4 - an exemption became false, and OB-5 is what caught it.**
`geo.animate | speed` was exempt, and the reason given was sound:
"Cost is T frames of geo.map plus an encoder; geo.map carries its own
budgets, and an animate ratio would measure the renderer twice." That
is true while a frame is ONE MAP - there is nothing in the numerator
that is not in the denominator. It stops being true the moment a frame
is a COMPOSITION: both sides of a panel-frame-against-map-frame ratio
are the same renderer on the same page, and what differs between them
is exactly what this row added. The exemption is REMOVED and the budget
is born measured rather than set at three times the expectation: 1.211
standalone, 1.306 inside the runner, against 2.5 for a frame built
twice, with the threshold at **1.8** - between the two measured bands,
with 39 per cent of headroom to the broken one. A budget at 3 x 1.21 =
3.6 would have admitted the double build it exists to catch. The
exemptions file is re-read at every stage boundary for exactly this.

**Finding 5 - four locals in two files were one fact.** The film needs
a spec element's TYPE (to find the series tile), its OPTIONS (to merge
the colour flag in) and its VALUES (to pool a scale over the tiles that
are not animated); `geo.panel` had the first two as locals and
`geo.internal.panelSharedLimits` the third. Promoted to
`geo.internal.tileSpec`, one verb-dispatched authority in the shape
`pageStyle` and `timeScale` already use, rather than three files or
four copies. The audit's `duplicateLocalFunctions` also found the
PROBE's case runner copied from PV-233's probe and said so; that is now
`probeCase`, shared. The probes are record artefacts and they are also
code in this tree, held to the same rule - and re-running PV-233's
probe against the shared runner reproduced its answers.

**Finding 6 - the frame's pixel size is MEASURED, and one refusal's
remedy pointed at an option that does not exist in that mode.** A
921.6 x 518.4 pt page prints exactly 1920 x 1080 at 150 dpi; half that
page prints 960 x **541** where the arithmetic says 540. The window
held BOTH pages exactly - `geo.internal.panelPage` read them back to
the point - so the extra pixel is in `print`'s own rounding of
inches x dpi, not in the page. The report has always carried the
measured size, so nothing was wrong; but `geo:animate:
OddDimensionForMp4` said "Nudge Width or Resolution" and **Width is
REFUSED in panel mode**, so the remedy sent its reader at an error.
It now names TileSize there, and says why an odd dimension is likelier
in a panel film. A message is part of the contract.

**Finding 7 - the time convention's required location depended on which
element drew first.** `geo.internal.timeMarks` draws the bands before
the cursor, because the bands go behind. A caller who stated
`TimeFormat` only in `CursorOptions` therefore got
`geo:timeScale:FormatUnstated` from `geo.timeBands` - a refusal, in a
figure whose cursor had been told the answer perfectly well. Which of
two elements a caller happens to tell is not a fact about their figure.
The statement is lifted out of both and made to the AXES once, before
either draws; two DIFFERENT statements are still refused, by
`geo.internal.timeScale`, which is the only thing that may arbitrate
them. Found by the smoke run on the first film that asked for both
marks, which is the sort of defect no reasoning about the option table
surfaces.

**Finding 8 - the panel's own bar guard fires before the film's, and
both are right.** The robustness point expected
`geo:animate:ClimDisagrees` from a tile whose own `Basemap` fixed its
limits, and got `geo:panel:SharedBarNeedsOneScale`. The panel is
correct to refuse first and in a better place: with `Colorbar =
"shared"` the disagreement is visible AT THE BAR, and one bar cannot
honestly label two scales. Without a shared bar nothing in the panel
minds and the film's own read-back of every tile's limits is what
catches it. The point now asserts BOTH, which documents the
interaction; the reference film asks for a shared bar, so the panel's
refusal is the one its caller would meet.

**Finding 9 - a group heading mixed into an ungrouped ERRORS list is
absorbed, and it was the gate's only failure.** 1 of 819,
`TestF2_docbuild/everyGroupHeadingSurvivesIntoTheArtefact`:
`geo.timeseries` listed its three identifiers with no group heading at
all, and the heading added for the propagated ones was absorbed into
the row above it. This is the PV-192 / PV-209 family for the THIRD
time - an OPTIONS row needs two spaces after the name, an ERRORS entry
must not absorb the heading below it, and now an ERRORS block must be
grouped consistently or not at all. The block is regrouped by cause,
the shape `geo.timeCursor`'s page is already built from. The static
audit passed before and after; only the generated page could see it,
which is PV-220's lesson again.

**Binding items a later stage could be wrong for not reading.**
1. **PV-239 is the only row of batch K still open**, and it waits on
   one command on Matthias's own desktop; PV-240 to PV-243 are filed
   and not started.
2. **A panel film's report carries `Width` = NaN**, deliberately:
   nothing was stated, the panel owns the page, and `FrameSize` is the
   measured pixels in both modes. A reader expecting a number there
   would be reading an answer nobody gave (R5).
3. **`FrameFcn` is handed the panel's AXES VECTOR in panel mode**, not
   one axes. A composition has no single axes, and a hook given the
   first one would be drawing into whichever tile the spec listed
   first.
4. **The film's frames are byte-identical, and PV-243 must keep them
   so.** That is the criterion, not a nicety: 0 of 4000500 pixels
   between two builds is what makes "a refreshed frame equals a rebuilt
   one" a test rather than a hope.

## R-077 - Stage K, PV-239's probe on the build that crashed, 29-Oct-2026, **tier A (Matthias's desktop AND the bridge)**

**What was asked, and what came back.** PV-239 was filed on a crash on
Matthias's desktop: R2026a Update 4, 27-Oct-2026, an access violation
inside the VECTOR exporter while it painted a CIRCLE marker - `print`
-> `generateGraphicsOutput` -> `VectorDriver` ->
`PainterRenderer::drawMarker` -> `drawCircle` -> `QPainter::drawArc` ->
`memmove`, with registers at the edges of 32-bit integer range. The row
named one discharge: run `crash_vector_markers` on that machine, and a
case left at START means the crash reproduces.

It was run there on 29-Oct. **All ten cases wrote their files.**

```
machine                     build                       verdict
Matthias's desktop          26.1.0.3312084 Update 4     10 of 10 ok
the bridge                  26.1.0.3312084 Update 4     10 of 10 ok
CI, self-hosted (run        Update 5                    10 of 10 ok
40495391716)
```

Five cases use no geoMap at all - `scatter3` circle markers at finite,
Inf, NaN and far-out-of-axes positions, and a line with an Inf in it,
each exported to vector PDF - and five go through `geo.export`:
equirectangular PDF, Mercator with points at the pole, markers at
FaceAlpha 0.5, SVG, and PNG as the raster control. Each ran in its own
child MATLAB, so a crash would have cost only that case; the verdict is
read from the child's status file and not from its exit code, because a
crash leaves START written and an exit code says nothing.

**The reading, and it closes one half of the row.** The ten calls do not
contain the trigger, on either Update or on either machine. In
particular **MathWorks did not fix it between Update 4 and Update 5** -
the hypothesis the row's own discharge condition was built around -
because it does not reproduce on either. What remains is the REAL
figure: something it does that none of these cases does.

**Where to look next, from the dump rather than from a guess.**
`QPainter::drawArc` takes an integer device rectangle, so registers at
the edges of 32-bit integer range are DEVICE-space coordinates, not data
coordinates. The probe varied the data extremely - Inf, NaN, 1e10 out of
axes - and left every scaling factor at its default: page `Width`,
`Resolution`, and `MarkerSize` all multiply into device space and none
of them was moved. The next measurement is therefore the export that
actually died, and failing that a case matrix over those three. Until
one of them reproduces, nothing here licenses a repair: a case that does
not crash proves nothing about a call it does not make.

**Finding - a row can be parked on a resource the project already
has.** This row waited two days on "one command on Matthias's DESKTOP
(R2026a Update 4, where the crash happened)". The bridge prints
`26.1.0.3312084 (R2026a) Update 4` - the same build string, visible in
every probe banner this session printed, including PV-234's. The version
half of the question was answerable here the whole time, and the run on
the desktop adds only the machine, which for a CPU-side Qt paint is the
weaker of the two variables. The condition was written from where the
crash happened rather than from what would answer it, and nobody
measured the premise. A blocking condition is a claim about what is
unavailable; it is worth checking like any other claim.

**Still owed, and not done here.** The vector-export-with-markers test
point in `TestE0_export` is a coverage gap whatever the verdict - that
suite exports PDFs without markers only. It is held back from #143
deliberately: it moves the suite count, and 819 reconciled three ways is
that PR's evidence.

### R-077, addendum the same day - the owner's ruling, and a citation gap

**The ruling.** Matthias, 29-Oct-2026, asked for the crashing export
call: *"No, I do not have it. I just observed. Maybe it is fine now.
Just continue. We will review it if it occurs again."* PV-239 is
therefore **PARKED**, not open-and-waiting, and the distinction is the
same one D-056 drew for PV-191: the row stays on the board so the
knowledge is not rediscovered, and it stays OUT of the queue because no
measurement available here can advance it. Nothing else on the board is
blocked on it, and no repair is licensed - the probe's ten cases prove
only what they ran.

**What re-opens it, stated so the next occurrence is not wasted.** The
crash must be caught WITH its call: the figure, the page `Width`, the
`Resolution`, the `MarkerSize`, and the dump. The dump already says
where to look - `QPainter::drawArc` takes an integer device rectangle,
the registers sat at the 32-bit edge, and those three options are
exactly what scale data into device space, all three left at their
defaults by every probe case. A second observation without them would
leave the row exactly where it is now.

**Finding, found while writing this entry - two decisions are cited and
have no row.** `CLAUDE.md` states **D-070** (the development tree lives
under `dev/`; the root is what a user receives - PV-221) and **D-071** (a
generated document proves reproducibility, not correctness - PV-220),
and the hand-off block cites D-071. The decisions table in
`dev/HANDOVER.md` ends at **D-069**. So two decisions are quotable from
the summary and unfindable in the point of truth, which inverts the rule
that governs those two files - `CLAUDE.md` is supposed to be the stale
one. The facts behind both are real and recorded; what is absent is the
two rows, each of which must state the rejected alternative and the
deciding reason. Those are not reconstructed here: inventing a
decision's reasoning from a one-line summary is precisely what D-071
itself warns about, which is a small irony and also the reason to leave
it to the owner. `ledger_sync` does not inspect the decisions table at
all, which is why nothing caught it - noted rather than fixed, because a
gate that invents the rule it enforces is worse than the gap.

**Unchanged by this entry.** No code, no test, no help text, no
generated page. The 819-point verdict in R-076 still describes the tree.

## R-078 - Stage K, PV-239's owed coverage: the vector route over the toolbox's markers, 29-Oct-2026, **tier A (the bridge)**

**What was owed.** PV-239's row carried a clause independent of the
crash: `TestE0_export` exported a SURFACE only, so `print -vector` over
`geo.overlayPoints` - the only circle markers in the toolbox - was never
run in the suite that owns export. It was held out of #143 because it
moves the suite count and 819 reconciled three ways was that PR's
evidence. #143 merged, so it ships here.

**The first form of the point was wrong, and its own fixture said so.**
It compared byte counts: the same map exported to vector PDF with the
overlay and without it, the marker-bearing file asserted at >= 1.5x.
Measured on a bare graticule while the point was being designed: 7793
against 4080 bytes, **1.91**, with a spread of **0** over three repeats
of each. Run inside the suite it read **1.0955** and failed, because
`mapAxes` puts a full surface on the page and the surface dominates the
file - 13 051 `<path>` elements of it. A proxy whose margin depends on
what ELSE is on the page is not a claim about markers, and a bound
measured on a different fixture than the one that ships is not a bound.
The number to quote is always the one the shipped fixture produces.

**The repair is a content claim, and the file format decided which
file.** MATLAB's PDF writer Flate-compresses its content stream
(measured: `/FlateDecode` present, so the markers are not greppable),
while its SVG writer emits a literal `<circle cx=... cy=... r="4"/>` per
marker. Counted on the shipped fixture:

```
                      <circle   <path    bytes
with the overlay          289   13 340   4 829 034
without it                  0   13 051   4 615 327
```

The point asserts `>= numel(lon)` - one per point, 17 - and NOT 289,
because a count is a platform fact and the discriminator that matters is
between none and some. It also counts the marker-FREE file and requires
0: 289 is evidence of the overlay only if the same map without it
carries none. The PDF page width is read back in the same point, so the
PDF route is exercised over markers too and a route that wrote the
markers while mangling the page cannot pass.

**The second point ships the dump's geometry inside geoMap.** A NaN
coordinate, an Inf one, two points far outside the extent, and
`MarkerSize` at 400, to `.pdf`, `.eps` and `.svg`. Those are the marker
POSITIONS and the one marker-SCALING option that an access violation in
`QPainter::drawArc` with its registers at the 32-bit edge points at,
since `drawArc` takes an integer DEVICE rectangle. **Measured, not
assumed: `geo.points` accepts non-finite coordinates** (n = 19 from 17
finite plus a NaN and an Inf), so the whole family is reachable through
the public API rather than only through the raw `scatter3` the probe had
to build. The point claims only that each format is written and
non-empty, which is all that can honestly be claimed: an access
violation inside `print` takes the MATLAB process with it, so its
failure mode is the GATE dying rather than a red point - and an
unmissable gate death is the detection the row asked for.

**Both fault-injected, and each fails ALONE.**

```
injection                                            fails            passes
markers.Visible = 'off' after the scatter3           contract: 0      robustness
  (the markers exist as handles, draw nothing)         against 17
viaPrint returns early for .eps                      robustness:      contract
  (writes nothing and reports success)                 "no eps written
                                                        for a map whose
                                                        markers include
                                                        a NaN, an Inf
                                                        and two points
                                                        off the map"
```

**Side-finding from injection B, and it is the more useful half.** With
`.eps` silently unwritten, the ENTIRE suite passed except the new point.
`.eps` had no coverage anywhere in `TestE0_export` - the class exported
`.pdf` and `.png` - so a release that stopped writing EPS altogether
would have been green. That is now covered, by the robustness point
rather than by a point of its own, because the route and not the
extension is what was missing.

**One more number worth keeping.** Two exports of the SAME figure to PDF
differ by 11 bytes (7793 vs 7804); two separate figures built from the
same code do not differ at all (7793, 7793, 7793 and 4080, 4080, 4080).
So any future file comparison in this area gives each file its own
figure. This is consistent with the class's existing
`theFirstExportIsTheSamePageIfNotTheSamePixels`.

**The gate, on the bridge, R2026a Update 4 (26.1.0.3312084).**
Predicted **821 = 819 + 2** before the run; measured
`passed + failed + incomplete = 817 + 0 + 4 = 821`, suite size 821,
per-class sum 821 - reconciled three ways and equal to the prediction.
**GREEN GATE: PASS** on all seven conditions, 31 of 31 speed-tagged
points, static audit 0 findings, 660.2 s. The four Python gates re-run
clean with their self-tests passing.

**No version bump, deliberately.** `+geo/` is untouched by this round -
the change is two test points and these records - so what a user
receives is byte-identical to 2.2.0 and a bump would claim a change
nobody can observe. D-062 bumps once per BATCH, and batch K's bump
already happened at 2.2.0; the three literals stay equal and
`version_sync` stays green. The suite count is no longer a version
component (D-058, superseded by the owner's ruling), which is what makes
adding two points mid-release cost nothing.

**PV-239 itself is unchanged by this round: still PARKED.** The coverage
clause is discharged; the trigger is not found, and nothing here claims
otherwise.

## R-079 - Stage L, PV-244: oblique Mercator drew a mirror image of the Earth, 06-Nov-2026, **tier A (the bridge) and CI**

**How it was found.** Not by this suite. A GMT backend prototype (a
draft decision, outside the tree) compiles `geo.map`'s arguments into a
GMT script, and its projection table is certified against GMT 6.5.0
`mapproject` in scale form. Seventeen of nineteen projections agreed to
<= 2e-13 Earth radii; oblique Mercator agreed only up to a constant
x-offset of 1.4177 R and **a sign flip in y**. A reflection is not a
convention: one of the two had to be wrong.

**Three measurements, each independent of the others.**

```
                                                      sin(east->north)
geo.project obliquemercator (2.2.0), 3 points         < 0 everywhere
every other projection (18)                           > 0
PROJ 9.8.1 omerc, no_rot (PV-183's reference)         -1   (left-handed)
PROJ 9.8.1 omerc, rectified (its default)             +1
GMT 6.5.0 / 6.7.0 -JOc                                agrees with the
                                                      corrected y
```

And the raster settles it without arithmetic: on 2.2.0 a strip centred
10E 50N, azimuth 60, drew 60N below 40N with longitude still increasing
to the right - Scandinavia under Italy.

**Why PV-183's certification could not see it.** It WAS signed: v
absolutely, u as a constant offset, 1.2e-15. But the reference was
`omerc` with `no_rot`, whose raw skew axes are themselves a mirror. A
signed comparison against a mirrored reference certifies the mirror.
Every MATLAB point on the projection was sign-blind besides: v = 0 on the
oblique equator, h/k from `hypot`, the forms compared between AXES.
**The property nobody asserted was orientation**, and for a map it is
the first one.

**The repair, in the order the row set.**

1. `everyProjectionPreservesOrientation` (precision, O3) written and run
   on 2.2.0 FIRST: oblique Mercator **-0.999999999999898**, the other
   eighteen above the 1e-3 floor. The defect is the fault injection.
2. `geo.project` y and `geo.unproject`'s inverse change sign for this
   projection only. The mirror's kernel follows; its PROJ comparison is
   against no_rot's **-v** (u stays comparable as an offset, which is why
   no_rot is kept), and it now MEASURES orientation three ways - its own
   kernel, PROJ rectified (the reference direction certified rather than
   assumed) and the margin by which no_rot is left-handed. All three are
   last-bit noise about an exact value (3.3e-16, 5.6e-16, 3.3e-16),
   registered in DRIFT.md AND in `check_reference_sync.py`'s REGISTER at
   acceptance.json's 1e-6. **CI caught the second half missing**: DRIFT
   listed 13 rows, the check enforced 12. One authority per fact.
3. Re-read. Only `project` and `unproject` read `ObliquePole`; the frame
   and rim work (PV-228/230) go through them and the +/-pi cut is in x.
   **One fixture depended on the sign**: `TestA3_region`'s corner-form
   corners were lower-left/upper-right only on the mirrored map, and the
   corrected projection refuses them (`geo:region:InvalidBoundingBox`).
   Same two points, given the right way round. Its premise also moved
   axis: the extent's difference from the lon-lat box was 31.76-59.88 N
   against 35-55 (latitude) on the mirror and is -8.20..30.54 E against
   -5..25 (longitude) now, so the premise measures both axes. PV-186's
   row and the 2.0.706 CHANGELOG quote the mirrored numbers and are left
   as the history they are.
4. 2.2.1 (PATCH, the 21-Sep-2026 ruling), bumped FIRST, then
   `build_help` (byte-identical: no figures, no version) and the manual,
   whose 4.19 now reads Europe above Africa, Iberia west of Arabia.

**A session-state finding on the way, and it cost one red subset.**
Three `TestD1_elements` raster points failed on the bridge at 330 x 312
against 300 x 300 - in a session where earlier work had changed the
figure defaults. In a FRESH process the same three passed on `main` AND
on this branch. A cluster of unrelated failures sharing one symptom is
session state, not code; every number below comes from a fresh process.
Also: a `matlab -batch` started with `start /min` has no stdout, and
`fprintf` then throws "Error writing to output stream" - the first gate
attempt died in `geoMapAudit` after 30 s. Redirect stdout to a file.

**The gates, per tier.** Predicted **822 = 821 + 1** before either run.

```
bridge, R2026a Update 4, fresh process, c8a89be      818 + 0 + 4 = 822   PASS
  suite size 822, per-class sum 822, all seven conditions,
  31 of 31 speed-tagged points, 652.4 s
CI MATLAB (self-hosted, the same PC), c8a89be        817 + 0 + 5 = 822   PASS
CI mirror + frozen acceptance, b6c5355               FAIL -> repaired: the
  REGISTER entry above; locally check_reference_sync 0 unregistered,
  check_acceptance 113 criteria 0 breaches
```

**The bridge/CI difference is one point, and it is not this change.** CI
filtered `TestIntegration/serialEqualsParallel` on the registered
`geo:filter:parallelPoolWouldNotStart` (PoolRunValidation); the bridge
ran it. CI's MATLAB job started in the same SECOND as the first bridge
attempt, on the same machine, and the pool failed to validate while two
MATLAB processes were starting; run alone, it starts. The self-hosted
runner and the bridge share a PC, so **a bridge gate and a CI MATLAB job
must not overlap** - wait for one before starting the other.

**Binding for the next session.** Oblique Mercator's y now points to the
oblique pole. Any number measured on an oblique map before 2.2.1 -
extents, label positions, frame vertices - was measured on its mirror.
The orientation point is the guard; a projection added later inherits it
through `geo.internal.projectionNames`.

## R-080 - Stage M, D-072: an optional GMT backend, and the two copies it would have carried, 06-Nov-2026, **tier A (the bridge) and CI**

**What the batch is.** `geo.gmtScript` compiles exactly the arguments
`geo.map` takes into a GMT 6 modern-mode script and needs no GMT;
`geo.gmtRender` runs it as one shell process and needs GMT 6 on the
path. D-072 records why both are TOP-LEVEL: `Contents.m`, `docs/html`,
the coverage judge and `TestContentsConsistency` all enumerate
`+geo/*.m`, so the prototype's `+geo/+gmt` namespace would have shipped
outside every instrument that checks a public function.

**Built from a prototype outside the tree (05/06-Nov-2026), and the
prototype's numbers are not this record's.** What carried over is what
was measured there: the projection table against GMT `mapproject`
(O24), the offset-sign table of the anchor grammar, and three defects
only rendering on the real machine found - cmd.exe expanding `%` in a
.bat (a 60 cm colour bar), the scale bar's scale taken at the bar's own
position without `+c` (a 136 530 px page), and a rose GMT cannot orient
off the globe.

**PV-245 is the lesson of this batch, and it was found twice.**
`resolveCLim` was a local function of `geo.basemap`. The first move cut
it at the first column-0 `end` - which closes its `if`-chain, not the
function - and orphaned the widening of a range-less field into the body
of `geo.basemap`:

```
subset TestD1/D2/D2b/E1 on the truncated move     38 + 151 + 143
  143 x MATLAB:m_illegal_reserved_keyword_usage, basemap.m line 898
same subset after moving the WHOLE function       189 + 0 + 0
```

**The GMT prototype's hand copy of the same rule had the same
truncation**, so it never widened a constant or all-NaN field and refused
an all-NaN map where `geo.basemap` draws one. Its "bitwise" comparison
with the native renderer passed on five cases, none constant or all-NaN.
A copy that agrees on the cases someone thought of is the R1 failure
exactly; the promotion makes the comparison unnecessary rather than
passing, and `bothRenderersStateOneLimit` now includes the two cases the
copy missed. The instrument that found the truncation the second time
was the diff of code lines - after the same awk that cut the function
had also cut the comparison, and was replaced.

**And the static audit passed over a file that did not parse.** The
subset run's audit read `codeAnalyzer ok` on the truncated `basemap.m`.
Recorded as a finding, not repaired here: the audit's `codeAnalyzer`
check does not report a parse error as a finding.

**Scope, refused by name rather than dropped (R4).** Contours, polygons,
stipple, region, track, points, inset. `obliquemercator`: GMT reads a
lon/lat `-R` in the ROTATED system for `-JO` - rendered, a strip over
Europe came out as a box over North America - and documents the corner
form `-R...+r` for oblique maps; the translation is its own row.
`equalearth`: the PROJ string projects (O24) but GMT 6.5 cannot clip a
coastline to it ("Bad case in gmt_map_clip_path"). A north arrow on a
whole-world pseudocylindrical or azimuthal map.

**Oracle O24.** Frozen from GMT 6.5.0 by the committed
`dev/mirror/make_gmt_fixture.py`, re-derived on 6.7.0 at <= 3.6e-15 R.
After PV-244, oblique Mercator agrees with GMT `-JOc` up to the
translation of its centre, to 2.8e-15 - before it, by a reflection.

**A CORRECTION TO R-079, and it is a claim that was never measured.**
R-079 says the self-hosted runner and the bridge "share a PC" and that
the CI run's fifth incomplete point - `serialEqualsParallel`, filtered
on `parallelPoolWouldNotStart` - was the two tiers' MATLAB processes
starting together on one machine. **The runner is `A8`** (its own log:
`Machine name: 'A8'`, work tree `C:\actions-runner\_work`), **the
bridge is `MATTHIASPC`**. They are two machines. The coincidence in
time was real; the mechanism was invented to fit it. What R-079 should
have said: the pool failed to validate on A8 once and started on the
next run, cause unknown. Its "binding" rule - a bridge gate and a CI job
must not overlap - has no basis and is withdrawn. Asserting a mechanism
from a timestamp is the error R-063 warned against; a machine name
printed in the job log refuted it in one read.

**And A8 went offline during this batch.** The CI MATLAB job for
`a615cb0` sat `queued` with no `Runner.Listener` anywhere this session
could see. A8 also has no GMT, so on CI the three points that run GMT
filter on `gmtAbsent` and `gmtPresent` does not fire - the reverse of
the bridge, which is exactly what the two filters were registered for.

**The gates, per tier.** Predicted **847 = 822 + 25** before either run,
with 5 incomplete on the bridge (4 + `gmtPresent`) and 7 on CI if its
runner had no GMT (4 + 3 x `gmtAbsent`).

```
bridge MATTHIASPC, R2026a U4, fresh process, 6ed816f   842 + 0 + 5 = 847  PASS
  suite size 847, per-class sum 847, all seven conditions,
  32 of 32 speed-tagged points, 666.2 s
CI A8 (self-hosted, no GMT), 6ed816f                    840 + 0 + 7 = 847  PASS
CI static gates, mirror + frozen acceptance, 6ed816f    PASS
```

**Two red runs on the way, both caught by a gate and not by review.**
The first full bridge gate (`a615cb0`) counted 847 and failed the
WARNING INVENTORY: `shadingWarnsWhenItIsNotGeoMaps` used `verifyWarning`,
which observes the identifier and leaves it in `lastwarn`, so the runner
counted `geo:gmtScript:ShadingNotEquivalent` as new. Handover 2.5's
pattern - `suppressWarning`, provoke, read `lastwarn` - is now used, and a
disabled warning still setting `lastwarn` is what lets the silent half be
asserted the same way. Before that, CI's static gates failed `ee480a0`
on three findings the Python gates would have shown locally in seconds
(an inline `if ... end` that `mcheck` counts as an unmatched `end`, a
test class without DESCRIPTION and See also, O24 cited while still OPEN).
**Run the five Python gates before every push** - CLAUDE.md says so,
and this batch is what skipping it costs.

**The new budget was baselined, not widened.** The prototype predicted
`gmtScript / basemap` at 0.12 timing a new figure per native draw; the
harness redraws into one axes, a cheaper denominator, and measured
**0.2377** (bridge) and **0.2091** (CI), both inside the old 0.37. The
prediction is replaced by the baseline: expected 0.22, budget 0.66 = 3x.

**O24, as the gate measured it** (`[value]` records, bridge): 17 rows at
<= 1.3e-15 R, polar stereographic 6.2e-15, Winkel tripel 4.86e-5,
oblique Mercator 2.2e-15 after removing its translation. The CPT's
worst rounding 0.0019061 of full scale against 0.5/255 = 0.0019608. The
rendered page 1860 px wide, inside [1771.65, 2362.2] - the bound the
cmd.exe `%` defect crossed at 7103.

**Binding for the next session.** The GMT backend is optional by
construction: nothing outside `geo.gmtScript`/`geo.gmtRender` calls GMT,
and a host without GMT reports three points as not run, never as
passed. A projection added to `geo.crs` is REFUSED by
`gmtProjectionFlag` until it has a row there AND in
`make_gmt_fixture.py`, together. And the runner is a different machine
from the bridge (A8): a CI/bridge difference is a difference between
two hosts, as CLAUDE.md always said, not one host's state.

---

## R-081 - Stage N, PV-249: the audit already reads what MATLAB cannot parse, 06-Nov-2026, **tier A (the bridge, R2026a Update 4, 26.1.0.3312084)**

**What the row claimed, and what it is.** PV-249 was filed from batch M:
"the static audit passed a file that does not parse", with R-080 stating
the mechanism as "the audit's `codeAnalyzer` check does not report a
parse error as a finding". That mechanism is **false**. The check
reports one, has done since R-004, and an outside point has asserted it
since Stage 0.3.

**The claim had an artefact, which is the only reason refuting it was
cheap.** The truncated `geo.basemap` was COMMITTED: `6076dc6` carries it
and `0aca35f` repaired it by removing the nine orphaned lines. So the
file the row is about could be fetched and measured rather than
remembered:

```
geoMapAudit(<tree holding 6076dc6:+geo/basemap.m>, Only = "codeAnalyzer")
  ok        = 0
  findings  = 2
    [codeAnalyzer] +geo\basemap.m:1   FCONF  Unable to define local
                                             function 'basemap' ...
    [codeAnalyzer] +geo\basemap.m:898 SYNER  Parse error at END
```

Line **898** is the line `MATLAB:m_illegal_reserved_keyword_usage` named
in the 143 failing points. The audit names the same line, with two
findings rather than one, and returns `ok = 0`.

**And the behaviour was already under test.**
`TestStage03_audit/aFileThatCannotBeParsedIsAFindingNotAnError` asserts
`ok == false` and a `codeAnalyzer` finding on the `analyzer` fixture; it
is green in every gate, batch M's own 847 included. The fixture
register's row has read "a parse error MATLAB's own reader sees and a
text checker does not" since R-004. **The row was filed against an
instrument nobody re-read** - the same shape as R-033's four wrong
oracle rows, as (5) of the 29-Oct hand-off (a row parked on a resource
the project already had), and as this batch's own hand-copied rule.

**What the check actually covers, measured over eight planted shapes.**
`codeIssues` first, then MATLAB itself - `pcode`, which compiles a file
without executing it, and where noted the interpreter:

```
shape                                   codeIssues      MATLAB itself
-----------------------------------------------------------------------
6076dc6 basemap.m (the committed one)   FCONF + SYNER   143 points red
orphan end, minimal                     FCONF + SYNER   pcode refuses,
                                                        m_illegal_reserved_keyword_usage
unmatched bracket (shipped fixture)     NOPAR           pcode refuses,
                                                        m_improper_grouping
UTF-16LE + BOM, valid code              clean           pcode compiles,
                                                        interpreter RAN it
valid code + 50 NUL bytes               clean           pcode compiles
NUL bytes inside the body               clean           interpreter RAN it
5 000 bytes of binary                   BADCH (error)   -
a file named 9bad.m                     BDFIL (error)   -
```

Two consequences. First, where the check is silent, MATLAB accepts the
file - its silence tracks the interpreter rather than being blind. The
UTF-16 row matters on this machine specifically: PowerShell redirection
writes UTF-16LE with a BOM, and R2026a reads, compiles and runs such a
file. Second, **`codeIssues` threw on none of the eight**, so the
check's `catch ... continue` is not reachable from anything a file can
contain. It is defensive code, and a finding behind it cannot be
fault-injected from a tree fixture - which is why PV-250 is filed rather
than fixed here.

**A measurement of mine was wrong first, and the inconsistency caught
it.** The first version of that table had the UTF-16 and NUL-padded
shapes reported as parse errors. Their fixture was built with
`sprintf('function y = %s(x)\n...')` called with no argument, so sprintf
stopped at the unmatched `%s` and every file was the truncated header
`function y = ` - a parse error, measured honestly, of something I had
not planted. It surfaced when the same shape read differently in two
probes. A fixture is a measurement too, and the thing most worth
checking about it is that it contains what it was meant to contain.

**What ships anyway, because the register lacked it.** The fixture the
row asked for now exists: `analyzerorphan` plants `+geo/truncated.m` -
statements orphaned after a function's `end`, and one `end` closing
nothing. The shipped `analyzer` fixture is an unmatched bracket: a
defect nobody in this project has written. The orphan `end` is the one
that reached a commit, twice in one batch (the awk truncation and its
hand-copied twin, R-080). A check proved only against the imagined
defect is proved against the wrong thing, which is R-078's lesson in
another dress.

**One new point, for the reader it adds.**
`noFileTheAuditPassesIsOneMatlabsCompilerRefuses` (metamorphic) plants
four shapes and asserts that nothing `pcode` refuses is a file the audit
stayed silent about. `checkCodeAnalyzer` asks `codeIssues`, and the
older point asks the audit the same question again: one reader,
consulted twice. `pcode` is a second reader, and on the orphan `end` it
raises exactly the identifier the 143 points raised. The claim is
one-directional, because measurement says the readers are not equals:
the audit flags the UTF-16 source that `pcode` compiles, and a stricter
audit is safe. The unsafe direction - silence from the audit on a file
MATLAB will not compile - is the one asserted.

**Fault injection, and it found a second defect.**

```
A: checkCodeAnalyzer blind to SYNER and FCONF (the orphan-end shape)
   noFileTheAuditPassesIsOneMatlabsCompilerRefuses  RED, naming orphanEnd.m
   everyCheckFiresOnItsOwnDefect                    ERRORED
   aFileThatCannotBeParsedIsAFindingNotAnError      GREEN
   subset 14 + 2 + 3

B: the planted file repaired so that it parses
   everyCheckFiresOnItsOwnDefect                    RED, alone, naming
                                                    "analyzerorphan" and its why
   noFileTheAuditPassesIsOneMatlabsCompilerRefuses  GREEN
   subset 15 + 1 + 2

clean  16 + 0 + 2 = 18 points, where the class had 17
```

Two things to read there. **The pre-existing point is green under
injection A**: a check that went blind to the shape this project has
actually committed was invisible to the only point watching it, because
that point reads the bracket fixture, whose `NOPAR` error survives the
injection. That is what the new fixture buys.

And `everyCheckFiresOnItsOwnDefect` **errored where it should have
failed**: `[f.check]` on an empty findings struct is a 0x0 DOUBLE, so
`any([f.check] == reg(i).check)` raised
`MATLAB:string:ComparisonNotDefined` on the one outcome the point exists
to report. `geoMapAudit`'s own self-test fixed exactly this inside its
own loop, with a comment, and left the outside reader carrying it. An
errored point reports "Errored", never prints its diagnostic, and so
names neither the fixture nor the defect. Repaired with the same typed
empty; under injection A it now fails and prints the fixture's name and
its `why` line. `findingsAreIndependentOfCheckOrder` carried the trap in
the other direction - with no findings on either side both brackets are
0x0 doubles and `verifyEqual` HOLDS, so an audit gone entirely silent
satisfied it - and the fixture is now asserted to have produced a
finding before the two are compared.

**The gate.** Full gate on the bridge, R2026a Update 4: **GREEN GATE:
PASS**, `passed + failed + incomplete = 843 + 0 + 5 = 848`, suite size
848, per-class sum 848, against a prediction of **848** made before the
run - 847 + 1, because `analyzerorphan` adds no point: the audit's
self-test and `everyCheckFiresOnItsOwnDefect` each loop over the whole
register inside ONE point. All seven conditions, 32 of 32 speed-tagged
points ran, figure census 0 leaking methods, static audit 0 findings,
706.3 s. The five Python gates read 0 with every self-test passing.

**Five incomplete, every one filtered loudly - and four of them are news
about this machine rather than about the code.**
`TestE6_gmt/renderWithoutGmtRefuses` filters because GMT IS installed
here, which is R-080's arrangement. The other four -
`TestE1c_v1Options` twice and `TestStage03_audit` twice - filter because
**the v1 tree is no longer on the bridge**: the resolver searched 26
candidate folders under `C:\Users\matth\Documents\MATLAB` for
`geoProject.m` and `GEOMAP_V1_ROOT` is unset, so oracle O12 is
unreachable from here. R-037 recorded the opposite - "0 filtered against
CI's 16", the v1 tree among the things the bridge had and CI did not -
so the bridge has lost that advantage since, and four points that used
to RUN on this tier now only run nowhere. The filter says it in its own
words ("Filtered, not passed", "a breach of OB-7 anywhere else"). It is
machine state, not a code row: restoring the tree or setting
`GEOMAP_V1_ROOT` is Matthias's to do, and until then no tier executes
those four.

**Named and not done, PV-250.** `checkCodeAnalyzer` returns no findings
when `exist('codeIssues', 'file') ~= 2`, and the banner then prints
`codeAnalyzer ok` - a check that DID NOT RUN, reported as one that read
all 202 files and found nothing. It is the only mechanism left that
could produce the banner PV-249 described; on this platform the guard
never fires (`exist` reads 2, measured). It is not repaired here because
it cannot be proved from a tree fixture, and this project does not ship
a check it cannot prove fires. The design is the three-state row the
suite already uses for speed (F.5, A-1). The same row carries the other
half: the audit prints the scanned-file count but nothing identifying
the tree it read, so an audit run before a mutation and one run after
are indistinguishable in the log.

**One convention followed rather than corrected.** The register's `why`
strings run past the 100-column rule - four rows did before this one and
five do now, the longest at 230. One line per fixture is what keeps that
table greppable; wrapping one row among five would have been worse than
the rule it obeys. Named here rather than left for a reader to find.

**Binding for the next session.** A row filed against an instrument is a
claim about the instrument and is measurable like any other: read what it
inspects, and keep the artefact it allegedly passed. The claim that cost
this round was the one with no artefact behind it - a banner in a log -
while the claim with an artefact took one measurement to settle. No
version bump: `+geo/` is untouched, so what a user receives is
byte-identical to 2.3.0.

---

## R-082 - Stage N, PV-248: GMT draws the oblique Mercator, from its corners, 06-Nov-2026, **tier A (the bridge, GMT 6.7.0, R2026a Update 4)**

**What the row was.** `geo.gmtScript` compiled every projection in the GMT
table but refused `obliquemercator` by name, although O24 certified its
flag: GMT reads a lon/lat `-R` in the ROTATED system for `-JO`, and the
rendered proof in R-080 was a strip over Europe arriving as a box over
North America.

**The translation is three lines.** Walk the extent's perimeter, take the
projected bounding box, unproject its lower-left and upper-right, and
write GMT's corner form `-R<ll>/<ur>+r`. That rectangle is not an
approximation of what geoMap draws: it IS what geoMap draws, because
geoMap frames an oblique map on the same projected box.

**Measured against GMT itself** - Europe strip, centre 10E/48N, azimuth
30, 16 cm wide:

```
                         geoMap                GMT 6.7.0
page height              16.5162322295 cm      16.5162322295 cm
10E 48N                   8.2980930142 9.3344972939    identical
 0E 50N                   7.7803294923 12.4855279164   identical
25E 45N                   9.9684044563 4.6049205769    identical
10W 35N                   0.0000000000 13.3199976193   identical
30E 60N                  16.0000000000 8.4567593947    identical
 5W 58N                  10.8487655504 15.0773577403   identical
28E 38N                   8.1923286182 1.5735463043    identical
```

Every digit, on both sides, to 1e-10 cm - the printing precision, not a
tolerance. Two of the seven sit exactly on the edges whose extremum they
attain, which checks the box construction from the other side. **The
oblique translation O24 records cancels**: the corner form is stated
GEOGRAPHICALLY and GMT re-derives its own projected frame, so the fact
that GMT puts the centre at its origin and geoMap does not never enters.

**The negative control, in numbers rather than in a raster.** The same
map with the lon/lat form, `-R-10/30/35/60`, gives a 16 x 15.2205394242 cm
page and puts 10E/48N at **y = -14.96 cm** - fifteen centimetres below
the page. That is R-080's "box over North America", measured.

**The antimeridian needs no special code**, and that was measured rather
than assumed: a strip at 170-210E agrees with GMT to the same precision
(page 16 x 16.81189891 cm, five control points identical), the
perimeter's largest step in projected x is 0.0027 - no wrap - and the
lower-left longitude leaves as 200.25, which GMT takes without complaint.

**The dense walk earns its place, and only a measurement shows it.** The
perimeter is walked at 200 points an edge rather than through the four
vertices. On the Europe strip the two give the IDENTICAL rectangle, so
the fixture the row was written around cannot justify the walk:

```
extent                                   dense vs four vertices
Europe   -10..30E   35..60N   az 30      identical
cut      170..210E  15..45N   az 30      identical
equator  -40..40E  -30..30N   az 45      identical
tall      -5..5E   -80..80N   az 45      identical
wide    -120..120E  20..40N   az 15      dense 74% wider, 40% taller
polar   -180..180E  60..85N   az  0      dense 59% wider, 99.6% taller
straddle -60..60E  -70..70N   az 60      dense 14% taller
```

A rotated extent's extremes fall BETWEEN its vertices once it is wide
enough, and on a polar band the four-vertex rectangle is essentially
degenerate.

**Where the inverse lives, and the alternative is named.**
`geo.region(Corners = true)` already reads this correspondence in the
other direction (PV-186b, and its help cites GMT's `-R...+r` by name).
R1 allows a second statement of one convention only with a mechanical
comparison between them, and `theCornerFormIsGeoRegionsCornerForm` is
that comparison: the region `geo.region` reads back from the script's
corners is the rectangle the script stated, to 1e-12 Earth radii. The
rejected alternative was a shared `geo.internal` - which would owe all
seven test categories, a speed ratio among them, for four lines of
geometry.

**Fault injection, three, each applied alone.**

```
A  the corner branch disabled, the lon/lat form restored
     all FOUR new points red, each naming the region it found
B  the two corners swapped
     hostileObliqueExtentsStillStateTwoCorners  RED, all three cases
     theCornerFormIsGeoRegionsCornerForm        RED
     theObliqueRegionPutsThePageWhereGeoMapPutsIt  GREEN
C  four vertices instead of the walk
     hostileObliqueExtentsStillStateTwoCorners  RED, ALONE, case 2:
       1.4 of the span outside, against a bound of 2e-4
     everything else                            GREEN
```

**B is the one worth reading.** The reference point - GMT against geoMap
- stayed GREEN on a swapped rectangle, because both sides read the
corners the script wrote: a WRONG rectangle read alike still agrees.
What that point asserts is that GMT and geoMap mean the same thing by
the flag; what the rectangle IS gets asserted by the robustness point,
which walks the extent independently. The two looked like one claim
until an injection separated them, and the containment check was added
because of it.

**B also moved a diagnostic.** Swapped corners made the metamorphic
point ERROR on `geo:region:InvalidBoundingBox` - geo.region refusing,
correctly - and an errored point prints that message instead of its own,
which is R-081's finding one row old. The order is now a premise
asserted first, so the injection fails with a diagnostic naming both
rectangles.

**The bound of 2e-4 is a sampling difference, not a margin for error.**
The script walks 200 points an edge and the point walks 97; neither set
of parameter values contains the other, so each finds extremes the other
misses - 4.9e-5 of the span on the polar band, the worst of the three
cases. What the bound exists to catch is four vertices instead of a
walk, which leaves 1.4 of the span outside: four decades above it.

**Two audit findings, both mine, and the second is the audit doing its
job.** `documentationSync` fired because `geo.gmtScript`'s help changed
and its page had not been rebuilt - expected, and the reason the
generated documents are in this round. `projectionCount` fired on my own
ACCURACY prose: "the oblique translation O24 records between the two
projections" reads as a claim that there are two projections, where
there are 19. The repair is to name the things rather than count them.

**A method note, because it cost two runs.** Twice in this round
`run(testsuite(...))` through the MATLAB MCP bridge returned NO output
at all and left the session's working directory in a temp folder - the
symptom a crashed or hung interpreter leaves, and indistinguishable from
a gate that passed quietly. The same suite run from `matlab -batch` with
a log finished all 29 points, twice, exit 0. A driver in a file and a
log is not only for long runs.

**The version.** 2.3.0 -> **2.4.0**, MINOR by the semantic rule: a
capability added, nothing broken. `+geo/` changed, so a user receiving
2.3.0 and a user receiving this tree would otherwise get different code
under one number. `docs/html/geo_gmtScript.html` regenerated - it was
the only page that moved, because the generated pages carry no version
stamp - and the PDF manual rebuilt, its title page having read 2.3.0 and
its `geo.gmtScript` page having carried the refusal this row removes.

**The gate.** Full gate on the bridge, R2026a Update 4, GMT 6.7.0:
**GREEN GATE: PASS**, `passed + failed + incomplete = 847 + 0 + 5 =
852`, suite size 852, per-class sum 852, against a prediction of **852**
made before the run - 848 + 4, one point per category the claim touches.
All seven conditions, 32 of 32 speed-tagged points ran, figure census 0
leaking methods, static audit 0 findings, 726.6 s, version 2.4.0
reported. The five Python gates read 0 with every self-test passing.
Five incomplete, every one filtered loudly and all of them pre-existing:
four on the v1 tree this machine no longer carries (R-081) and one
because GMT IS installed here, which is R-080's arrangement.

**Binding for the next session.** A point that compares two readers of
the same artefact cannot tell you the artefact is right. `geo.gmtScript`
now states one thing GMT's way and one thing geoMap's way for the same
map; if a third form is ever added, the comparison that keeps them
honest is the one that walks the extent independently, not the one that
re-reads the flag.

---

## R-083 - Stage O, PV-240: the mask that stayed put while its field moved, 06-Nov-2026, **tier A (the bridge, R2026a Update 4)**

**What the row was.** `geo.basemap` permutes a grid's columns when the
projection's centre requires it - `rollToCentre` - and an explicit
`Mask` was not permuted with them. `resolveMask` took `options.Mask` as
given and checked it against the ROLLED `Z`: the same SIZE, different
CELLS. Filed 27-Oct-2026 while deciding how PV-231's opacity should
travel, and not started until now.

**Reproduced both ways the row asked for**, on a grid stored 0..360 with
`CenterLongitude = 0`, a band planted on 20 columns at 100.5..119.5E and
`MaskColor` pure red:

```
                     before the repair              after
CData   red columns  indices 101..120               281..300
        which is     lon -79.5 .. -60.5             lon 100.5 .. 119.5
RASTER  red pixels   34.7% .. 38.7% across          73.6% .. 77.6%
```

Half a world away, and every pixel a plausible colour - which is the
whole reason an option this old had never been caught.

**The repair is the machinery the file already had.** `rollToCentre`
takes an `extras` struct and gives every grid in it the same permutation
AND the same rim-duplicate column drop as `Z`; PV-231 put the opacity
and the underlay index map there for exactly this reason, and its own
comment says a duplicated node "breaks the step, the midpoints and the
mask". The mask now rides with them. **It was the only grid-shaped
option left out** - read, not assumed: `Opacity` and `Underlay` both
ride, and no other option is compared against `size(Z)`.

**The size check moved whole, and that is PV-245's lesson applied
rather than quoted.** `geo:basemap:MaskSizeMismatch` now fires before
the roll, against the grid the caller gave the mask for. Behind the
roll it cannot fire at all: a wrong-sized mask dies inside the
permutation with MATLAB's own `MATLAB:badsubscript`, which is measured
below, not predicted.

**Threshold and polygon masks were never affected** and are not
touched: both are DERIVED inside the draw from the rolled `Z` and the
rolled `LON`/`LAT`, so they are rolled by construction. That asymmetry
is now stated in `resolveMask`'s own help, because the next reader will
wonder why one branch takes a grid and two compute one.

**Three points, and one case added to an existing one.**

```
theMaskedCellsAreTheLongitudesItWasPlantedAt    precision
theMaskIsDrawnInOnePlaceHoweverTheGridIsStored  metamorphic, off the raster
aMaskLosesTheSameRimColumnItsFieldDoes          robustness
theMaskMethodsNeedTheirOwnInputs                contract, + a rolling grid
```

The metamorphic point is the row's own condition - "read off the RASTER
rather than off another conversion" - and it converts nothing: the same
field and the same physical band are stored 0..360 and -180..180, one
storage the roll must permute and one it leaves alone, and the two
pages' mask pixels must be the same pixels. `nnz(xor(redA, redB))` is
asserted at 0, which it is, so the claim needs no tolerance at all.

**Fault injection, three, each applied alone.**

```
A  resolveMask takes options.Mask again, unrolled
     theMaskedCellsAreTheLongitudesItWasPlantedAt    RED
     theMaskIsDrawnInOnePlaceHoweverTheGridIsStored  RED
     aMaskLosesTheSameRimColumnItsFieldDoes          GREEN
B  the size check left behind the roll
     theMaskMethodsNeedTheirOwnInputs   RED, ALONE, and the actual
       exception is MATLAB:badsubscript where the documented
       geo:basemap:MaskSizeMismatch belongs
C  the mask rides the roll but skips the duplicate-column drop
     aMaskLosesTheSameRimColumnItsFieldDoes  RED, ALONE
```

**A leaves the rim point green, and that is worth knowing rather than
tidying away.** On a grid written -180:20:180 the roll's net effect on
the kept columns is the identity - both rims wrap to -180, the stable
sort keeps the first, and the drop removes the second - so a mask that
is not rolled is still right there. The rim point is about the DROP, not
the permutation, which is why it needs injection C to prove it fires.
Three points, three injections, no two of them interchangeable.

**The first full gate was RED, and the finding was mine.** Inline, the
mask block put `geo.basemap`'s main function at **412 lines** against
D-003's 400, and `functionLength` said so - with two points red behind
that one finding: `TestStage03_audit/theRealTreeIsClean`, and
`TestF2_docbuild/theSyncGateCatchesAStalePage`, whose premise is "the
tree must be clean before it is broken". One audit finding, two red
points, one cause. The repair is a local function,
`withExplicitMask` - which is what R-076 did at 393 lines rather than
spend the `LENGTH-JUSTIFIED` hatch, still unused anywhere in this
project. Worth recording that in the red run the COUNT was already
right, 848 + 2 + 5 = 855 three ways: a correct prediction says nothing
about the gate's other six conditions.

**The gate.** Full gate on the bridge, R2026a Update 4: **GREEN GATE:
PASS**, `passed + failed + incomplete = 850 + 0 + 5 = 855`, suite size
855, per-class sum 855, against a prediction of **855** made before the
first run - 852 + 3. All seven conditions, 32 of 32 speed-tagged points
ran, figure census 0 leaking methods, static audit 0 findings, 809.2 s,
version 2.4.1 reported. The five Python gates read 0 with every
self-test passing. The five incomplete are the standing filters: four
on the v1 tree this machine no longer carries (R-081) and one because
GMT is installed here.

**The version.** 2.4.0 -> **2.4.1**, PATCH: a fix, nothing added. The
help text did not move - the `Mask` option's line was already true and
is now also honest - so `build_help` changed no page; the PDF manual is
rebuilt for its stamp alone, which is the cost of a version being a
promise about the whole tree.

**Binding for the next session.** `extras` is not a convenience, it is
the list of things that move with the field. Anything added to
`geo.basemap` that is the size of `Z` belongs in it, and the test that
catches a new omission is the metamorphic one: draw the same thing from
two storages and require one picture.

---

## R-084 - Stage P, PV-241: a documented input, accepted at the gate and refused downstream, 06-Nov-2026, **tier A (the bridge, R2026a Update 4)**

**What the row was, and what it asked for.** `geo.track`'s help says
`Time` may be "Datetime, duration or numeric" and the gate accepts all
three. `geo.series` and `geo.splitTracks` then do `double(T.Time)` and
MATLAB raises `MATLAB:datetime:InvalidNumericConversion`. The row
offered TWO honest answers - refuse the type, or accept it by
converting through `geo.internal.timeScale` - and asked for the choice
to be made by measurement rather than by taste.

**The measurement, and it chose.**

```
path                      numeric   datetime                 duration
geo.track                 builds    builds                   builds
geo.overlayTrack (a map)  works     WORKS                    WORKS
geo.series                works     MATLAB:datetime:Invalid… MATLAB:duration:…
geo.splitTracks           works     same                     same
geo.timeseries            works     same                     same
```

A map never reads `Time`. A datetime track draws there exactly as a
numeric one does, which makes refusing the type at `geo.track` a
removal of a documented capability that WORKS - so the refusal belongs
in the three consumers that need numbers, and `geo.track` keeps taking
all three.

**The row named two consumers and there are three.** `geo.timeseries`
does `double(T(k).Time(:))` in `timeSpan` and was not in the row.
Reading the tree for the shape rather than for the named instances is
the only reason it is in this round.

**Each refusal gives its OWN reason, which is why they are not one
shared helper.** `geo.series`: the axis stays numeric because a
datetime ruler loses the uncertainty band - `patch` refuses a datetime
in the name-value form the band uses, which `geo.internal.timeScale`
measured on R2026a Update 4 - so the caller picks between 736696,
1483228800 and 2017.0 rather than this function guessing.
`geo.splitTracks`: the gap rule works in Time's own units, and the same
gap is 1 in days and 86400 in seconds. `geo.timeseries`: a stack shares
ONE axis, so the refusal names which record is wrong instead of which
line of its own source reached `double()` first.

**What is NOT done, and it is the row's other answer.** Accepting a
datetime by converting it through `timeScale` would pick a convention
on the caller's behalf, register it on the axes, and change what
`geo.splitTracks`' thresholds mean. That is the D-063/D-065 pattern
exactly: measurement can argue for making a path AVAILABLE, and making
it automatic is a separate decision because a default reaches every
stored figure. Filed for the owner rather than taken in passing - which
is also what PV-232 declined to do, and said so.

**Three points, and the third is the decision itself.**

```
aDatetimeOrDurationTimeIsRefusedByName    TestE3_series
aDatetimeTimeHasNoUnitsForTheGapRule      TestA3_region
aTrackWhoseTimeIsADatetimeStillDrawsHere  TestD3b_dataOverlays
```

**Fault injection, four, each applied alone.**

```
A  the geo.series refusal removed
     aDatetimeOrDurationTimeIsRefusedByName    RED (44 + 1 + 0)
B  the geo.splitTracks refusal removed
     aDatetimeTimeHasNoUnitsForTheGapRule      RED, alone (29 + 1 + 0)
C  the geo.timeseries refusal removed
     aDatetimeOrDurationTimeIsRefusedByName    RED - so the stack
       assertion inside that point is live and not decoration
D  the ALTERNATIVE DESIGN: geo.track refuses a non-numeric Time
     all THREE points RED, the map one among them
```

**D is the record of the decision.** Had the refusal gone at the gate -
the row's first option, and the smaller change - the point that says a
datetime track still draws on a map goes red with the others. That is
the cost of the alternative, in the gate's own terms rather than in an
argument.

**The gate.** Full gate on the bridge, R2026a Update 4: **GREEN GATE:
PASS**, `passed + failed + incomplete = 853 + 0 + 5 = 858`, suite size
858, per-class sum 858, against a prediction of **858** made before the
run - 855 + 3, one point per suite that owns a consumer. All seven
conditions, 32 of 32 speed-tagged points ran, figure census 0 leaking
methods, static audit 0 findings, 674.0 s, version 2.4.2 reported. The
five Python gates read 0 with every self-test passing, and `build_help`
rewrote exactly the four pages whose help blocks moved.

**The version.** 2.4.1 -> **2.4.2**, PATCH: a crash with a foreign
identifier becomes a refusal with this toolbox's own. Four public help
blocks moved (`geo.series`, `geo.splitTracks`, `geo.timeseries`,
`geo.track`), so `docs/html` and the PDF manual are regenerated after
the bump, in that order.

**Binding for the next session.** "Accepted at the gate and refused
downstream" is a shape, not an incident: a type a constructor documents
is a promise the whole system makes. Where a consumer cannot keep it,
the consumer says so in geoMap's terms - and where a consumer never
reads the field at all, the constructor must not refuse on its behalf.

---

## R-085 - Stage Q, PV-251: the repository owns its test-data list, 09-Nov-2026, **tier A (local `matlab -batch`, R2026a, in a worktree of `origin/main`)**

**What the row was.** The full published products the reference points
prefer from the data pool - ETOPO 2022 60" surface and bed, the Natural
Earth 1:10m coastline - were listed only in toolboxInstaller's registry
(`registry/geoMap.json`, `tests.data.sources`). Nothing tied that list
to the names the suite opens. Matthias, 09-Nov-2026: the repository owns
the list, and the installer reads it from here.

**Where it lives, and why there.** `dev/tests/data/SOURCES.json`. The
suite's folder is `dev/tests` (D-070), and `dev/tests/data` already
means "the data the tests need" - the shipped oracle subsets and the GMT
fixture, each with its `PROVENANCE.md`. The list sits beside them as the
third kind: what must be FETCHED. Content: `{"schema": 1, "sources":
[...]}`, the registry's array copied by `json.load` / `json.dump(
ensure_ascii=False, indent=2)` and compared equal after a read-back -
three sources, five files, not retyped.

**Three points, in `TestC1_io`, the suite that owns both doors.**

```
theTestDataListIsWellFormed           schema 1; id url files MB licence
                                      licenceText description; unique ids,
                                      unique file names, bare names
theListCoversEveryFileTheSuiteOpens   every literal tc.dataFile name listed
                                      or shipped in data/oracle; every
                                      literal tc.poolFile name listed, but
                                      for PoolFilesNotListed (exact set)
everyListedFileIsReadBySomePoint      every listed name in the suite's code
                                      lines; .shx/.dbf/.prj by their .shp
```

The names are READ from the code - comment lines dropped, the receiver
`tc.` part of the pattern, because `geo.internal.dataFile` is the
toolbox's own shipped-data lookup under the same name and the first
draft would have demanded `coast_110m.mat` be listed.

**Found on the way, and it is the owner's call.**
`theCacheIsWorthHaving` reads `gshhs_i.b` through `poolFile`, which
refuses the 535 212-byte shipped prefix by design (PV-134): the budget
is pinned to the 5 516 184-byte published file. No list - the registry's
or now this one - carries a GSHHG source, so on an installed machine
that point filters. It is the one entry of
`TestC1_io.PoolFilesNotListed`, asserted as an exact set: listing a
GSHHG source turns the point red until the entry goes, and a second
unlisted pool name turns it red at once. The list itself was not
extended, because the instruction was to copy it verbatim.

**Fault injection, six, each applied alone to the committed list.**

```
A  schema 2                          wellFormed RED,   others pass
B  source 2 takes source 1's id      wellFormed RED,   others pass
C  licenceText removed from one      wellFormed RED,   others pass
D  the coastline source dropped      covers RED,       others pass
E  an unread file name added         read RED,         others pass
F  gshhs_i.b added to a source       covers RED (the exact set), others pass
G  control, the list as committed    all three pass
```

**The gate.** Full `preflight()` in a worktree of `origin/main` at
`a7c2fe5`, R2026a: **GREEN GATE: PASS**, `passed + failed + incomplete =
856 + 0 + 5 = 861`, suite size 861, per-class sum 861, against a
prediction of **861 = 858 + 3** made before the run (and `count_tests`
declared 861). All seven conditions; 32 of 32 speed-tagged points ran -
this machine's pool holds the published `gshhs_i.b`, so
`theCacheIsWorthHaving` ran rather than filtered; static audit 0
findings; 979.1 s. The five filters are the usual four `v1TreeAbsent`
and one `gmtPresent`.

**No version bump, deliberately.** `+geo/` is untouched; what a user
receives is byte-identical to 2.4.2 (R-078's and R-081's rule). No
generated document moves.

**Binding for the next session.** A point that reads a new pool file
adds its source to `dev/tests/data/SOURCES.json` in the same change,
or `theListCoversEveryFileTheSuiteOpens` is red. The installer's copy
of the list is no longer the authority.

---

## R-086 - Stage Q, PV-251 follow-up: a GSHHG source joins the test-data list, 09-Nov-2026, **tier A (local `matlab -batch`, R2026a, in a worktree of `origin/main`)**

**What was open.** R-085 left one name the suite asks for and the list
did not carry: the published `gshhs_i.b` (5 516 184 bytes) that
`theCacheIsWorthHaving` times against a warm cache (PV-134). The shipped
`data/oracle/gshhs_i.b` is a 535 212-byte prefix and is refused there,
so on an installed machine that point filtered. Matthias, 09-Nov-2026:
fix it.

**The source.** `gshhg-bin-2.3.7`, the archive `data/oracle/PROVENANCE.md`
already names: `https://www.soest.hawaii.edu/pwessel/gshhg/gshhg-bin-2.3.7.zip`,
LGPL v3 (licence class `open`). Measured 2026-11-09 without downloading
the archive: a HEAD request answers 200, `application/zip`,
118 617 033 bytes, `Accept-Ranges: bytes`; the last 64 KiB hold its
central directory, 18 entries, the five resolutions at the TOP LEVEL
(`gshhs_c.b` 182 724, `gshhs_l.b` 1 212 340, `gshhs_i.b` 5 516 184,
`gshhs_h.b` 22 540 096, `gshhs_f.b` 95 809 336 bytes) beside `LICENSE.TXT`
and `COPYING.LESSERv3`. `gshhs_i.b` is exactly the size PV-134 pins. The
installer unzips into the test-data folder, so the files land where
`tc.dataFile` / `tc.poolFile` look.

**File listed: `gshhs_i.b` alone**, the one a point names and the list
lacked. `everyListedFileIsReadBySomePoint` refuses a listed file no point
names LITERALLY, and `allFiveGshhgResolutionsParse` builds `gshhs_l.b`
in a loop (`"gshhs_" + r + ".b"`), so listing `l` was red on the first
run; `gshhs_c.b` ships complete already. The archive unzips all five
resolutions anyway, and the pool's copy wins over a shipped prefix
(`dataFile`'s order), so the bridge measures the real files.

**`PoolFilesNotListed` is now empty**, as its own comment required: the
exact-set assertion would otherwise have gone red the day the source
joined the list. The installer's registry copy (`registry/geoMap.json`)
gets the same source in toolboxInstaller 2.4.0, so the two stay equal
(`tbi.lintDescriptor`).

**Evidence.** `TestC1_io` in full, local R2026a in the worktree: **67 tests, 67
passed, 0 failed, 0 incomplete**; the first run, with `gshhs_l.b` also
listed, was 66/67 (`everyListedFileIsReadBySomePoint` red, as above).
The archive itself was not downloaded here; the installer fetches it on
"Get test data". No version bump (as R-085).


## R-088 - Stage R, PV-253: the user provides the data, the tests are lean, 29-Nov-2026, **tier A (local `matlab -batch`, R2026a, in a worktree of `origin/main`)**

**The brief.** toolboxInstaller `PLAN_USER_DATA_LEAN_CI.md` sections 1, 3-5 and geoMap's row of
section 6, approved by Matthias. #161 (PV-252, D-073, `geo.fetchData`) is closed unmerged (D9);
this round starts from `main` 2.4.2.

**Inventory, measured before any change.** No network call anywhere in shipped code, tests,
tools, docbuild or workflows. Pool readers: `TestC1_io` alone (9 ETOPO, 4 Natural Earth and
about 8 GSHHG points through `dataFile`, one speed point through `poolFile`). **The plan's
premise did not hold here:** the `speed` tier has been out of the PR job since 2026-11-15, so
the 16.3 min of run 46245187760 were all correctness points: start 21 s, `geoMapAudit` 49 s,
suite 846 s (829 points), `build_help` 52 s. A timed local run of the same 829 points took
628 s, spread flat (four points above 19 s, then hundreds of one to eight seconds). Matthias
chose option A (move the slow points by a measured threshold) over parallel execution.

**What changed.** Catalogue `geo.internal.dataProducts`, pool resolution
`geo.internal.dataPool`, the setup block `geo.internal.dataReport`, `docs/DATA_POOL.md`;
excerpts by `dev/tests/data/make_excerpts.m`: an ETOPO tile 120 x 120 cells round the West
Antarctic box (surface 63 769 B, bed 71 175 B) and 69 whole Natural Earth records meeting
[-11 2 49 61] (.shp 314 028 B, 19 379 points); 456 454 bytes new. Read through `geo.readGrid`,
the tile's 62 x 62 test window is `isequal` to the same window of the full product. Seven
`realdata` points, five fast twins, five catalogue/digest/setup points replacing PV-251's three.
`EXTENDED.md`: 118 points at 1.5 s or more (`drawingNeedsNothingButBaseMatlab` kept fast).

**Counts.** Declared 868 = 861 - 3 + 5 + 5. Predicted fast tier 711; measured **710**. The
difference is `TestB2_fields/halvingTheStepShowsRk4UntilTheBilinearFloor`, which carries no
category tag and no `speed` tag, so neither `default` nor any tier but `all` selects it - as
before this round (a pre-existing gap, not repaired here). Fast tier, local: **704 passed, 0
failed, 5 filtered (v1 tree x4, GMT x1), suite 135 s, call 167 s** after the one red point of
the first run was repaired (a `containers.Map` Count is `uint64`; `verifyEqual(9, 9)` failed on
class). `TestC1_io` by name, with the old flat folder as the pool fallback: 74 points, the
seven realdata points passing against the full products.

**Fault injection, each red in the point it targets (`inject.m`, tree restored after each):**
a size changed in `DATA_POOL.md` (catalogue agreement); one hex digit of a recorded digest;
`gshhs_i.b` dropped from the catalogue (the suite opens an uncatalogued name); the setup
block's `to` word changed; a committed excerpt moved away (FAILS, not skips); a stale
`EXTENDED.md` row (`geo:runner:StaleExtendedList`); no pool and no old folder (the realdata
point SKIPS as `fullProductAbsent`).

**Not done here.** The A8 job time is measured on the PR's CI run and reported in the PR.


## R-089 - Stage R, PV-253 follow-up: the PR job under 5 minutes, 29-Nov-2026, **tier A (local `matlab -batch`, R2026a, in a worktree of `origin/main` 89bf1c8)**

**What was open.** R-088 left the A8 job time to the PR's run. Measured on #162 (`1b56d5b`,
705 + 0 + 5 = 710): **5 min 43 s**, against the 5-minute budget of plan D6. From the job log:
checkout and MATLAB start 15 s; `geoMapAudit()` called by `ci.yml` 47 s (self-test 9 s, scan
38 s); fast-tier suite 224 s wall (205.6 s of points); the runner's own audit of the same tree
38 s; upload 8 s. A8 ran the points 1.52 times slower than the bridge's unloaded run (135 s).

**Repair.** (1) `ci.yml` no longer calls `geoMapAudit()`: the runner's audit (`SelfTest =
false`) already gates `suiteOk` as "static audit", so the second scan bought nothing. The
self-test it added is `TestStage03_audit/everyCheckFiresOnItsOwnDefect`, moved back to the fast
tier. (2) `EXTENDED.md`: threshold 1.5 s -> 1.2 s from the same timed run (R-088), 151 points.
Two exceptions besides 2.5.0's: the audit self-test above, and
`TestG6_gallery/theSeriesFigureStillRenders` (1.3 s), without which the gallery class had no
fast point at all - found by comparing the classes of the fast run with the 29 test files,
not by reading the list.

**Counts.** Predicted 676 for the first cut (710 - 35 + 1); measured **671 + 0 + 5 = 676**,
all seven gate conditions ok, 139 s wall. With the gallery point kept: predicted 677, measured
672 + 0 + 5 = **677**, all 29 classes loaded, 129 s wall. Projected A8 job: about 3.5 min (start 15 s, suite about 140 s at the measured 1.52 ratio, runner audit 38 s, upload 8 s).


## R-090 - Stage R, PV-253 follow-up: the one point no tier selected, 29-Nov-2026, **tier A (local `matlab -batch`, R2026a)**

**Found in R-088's count reconciliation.** `TestB2_fields/halvingTheStepShowsRk4UntilTheBilinearFloor`
(oracle O19, D-039's convergence point) carried the single tag `convergence`, which is not one
of the seven categories the runner's tiers select by. Since the PR tier became "default" on
2026-11-15 it ran only under `rungeoMapTests("all")`, and it is not a `speed` point either.
It now carries `{'precision', 'convergence'}`: it asserts the integrator's order of accuracy,
a precision claim, and the old label is kept. It took 0.05 s in R-088's timed run, so it is a
fast-tier point. No version bump: `+geo` is untouched (as R-085).

**Counts.** Fast tier predicted 678 (677 + 1); measured **673 + 0 + 5 = 678**, TestB2_fields 49 -> 50 points, all seven gate conditions ok.

## R-091 - Stage R, PV-254: the cleanup after the rollout, 30-Nov-2026, **tier A (local `matlab -batch`, R2026a) and tier B (CI)**

**What changed.** `geo.dataFolder` is removed (MAJOR, 3.0.0), and with it the last reader of the
preference `geoMap/DataFolder`: `geo.internal.dataPool` lost its third output, `geo.internal.dataReport`
its `legacy` input and its `[old]` state, `TestC1_io.poolFile` its second place to look, and the
runner's header its "old folder" note. `docs/DATA_POOL.md` sections 1 to 5 are the convention of
2026-11-30 word for word (compared by `diff`, identical); geoMap's differences head section 6. The three
workflows use ci-actions 1.6.0 (`matlab-release` is unchanged between 1.3.1 and 1.6.0); `ci.yml` no
longer copies `READING_DATA_POOL` into `DATAPOOL`, because 1.6.0 exports `DATAPOOL` itself, and every
tier but `realdata` and `all` still clears it. The stale `SOURCES.json` half of `dev/tests/README.md`
went. `docs/html/geo_dataFolder.html` was deleted by hand: `build_help` regenerated the index and the
TOC without it but does not delete a page.

**Counts.** `TestC1_io` loses six points (two `contract`, two `metamorphic`, two `robustness`), none
listed in `EXTENDED.md`, so the fast tier is predicted at 678 - 6 = **672**; `extended` 151 and
`realdata` 7 unchanged.

**Local subset run (tier A).** `preflight(Suites=["TestC1_io" "TestStage03_audit"])`, all tags: 82 passed,
2 failed, 2 filtered (the v1 tree, O12, as always on this machine). The two failures: the audit's
`versionAgreement` read "ci-actions v1.6.0" in the new CHANGELOG entry as a version declaration (the
prose now says "release 1.6.0"; the check stands as written), and the `speed` point
`readingAWindowBeatsReadingTheWholeFile` measured a ratio of 4.573 against its budget of 5 while nine other
sessions were running MATLAB on this machine. That point is not in the fast tier, its code is untouched
here and the budget is not moved.

**Finding.** A word such as "v1.6.0" for ANOTHER repository's release in `CHANGELOG.md` reads as a
second version of this one. Name a dependency's release without the `v` prefix.

**Rerun (tier A), after the CHANGELOG wording.** Same subset: **84 passed, 0 failed, 2 filtered** (O12's
v1 tree), audit PASS (all 19 checks and the self-test). The `speed` point passed this time. Static
gates: `mcheck`, `provenance_audit`, `ledger_sync`, `oracle_sync`, `version_sync`, `check_reference_sync`
all 0. The fast tier's count and job time are CI's to report (PR).

## R-092 - Stage R, PV-258: every correctness point on every pull request, 10-Dec-2026, **tier A (local `matlab -batch`, R2026a) and tier B (CI)**

**What changed.** D-077 (ci-admin CI_GUIDE D-27, approved by Matthias 10-Dec-2026). The `extended`
tier and `dev/tests/EXTENDED.md` are removed; `geoMapTier` (moved out of the runner) selects every
correctness point but `realdata`. `rungeoMapTests` runs `default` and `realdata` on a pool of worker
processes (`geoMapRunOnPool`): chunks by the last run's per-point durations (tempdir,
`geoMapTestDurations.mat`), the longest first, one class per chunk; each worker runs its chunk with
its own warning inventory, figure census and record store, and the runner merges the three before
it judges. Points that write the tree, the preferences or the saved path (`geoMapRunsInSession`) run in
the runner's session after the pool. Two contract points in `TestStage0_instruments`.

**Counts.** Predicted: the fast tier grows by the 151 listed points plus the two new contract
points. The run's own reconciliation is the authority; this entry records it below.

**Workers against the runner's session (tier A, the owner's host, 16 workers, 8f4b7e8).** The
fast tier, 837 points, once on the pool and once serially in one session: same names in the same
order; outcomes differ in two points, values in one. Of 182 value records, 180 are equal to the
bit; the two that differ are one point's, `TestE4_panel/theSharedBarSitsUnderTheLabelsAndOnThePageMargin`
(the bar's bottom above the margin 1.104 serially, 0 on a worker; its gap under the label row off by
0.0095 serially, 1.114 on a worker, bound 0.75). A8's first run failed another point of the same
class on a worker, `theSeriesBoxMatchesTheMapItSharesARowWith` (6.4e-8, bound 1e-12). A worker has
no display (`feature('ShowFigureWindows')` 0 on the worker, 1 in the session; same 2560 x 1440 at
96 ppi), and this class's geometry reads differently there. `TestIntegration/serialEqualsParallel`
passed serially and filtered on a worker, which cannot open a pool of its own. Owner's choice
(10-Dec-2026, "A"): `TestE4_panel` declares `RunInSession`, and `geoMapRunsInSession` sends a point
that starts or probes a pool to the session too. Wall: 162 s on the pool, 589 s serially.

**First A8 run (8f4b7e8): red, 4 failed of 837.** The two `TestE4_panel`/`serialEqualsParallel`
findings above; `TestStage03_audit/theRealTreeIsClean` (`rungeoMapTests` 403 lines, over D-003's
400), and with it `TestF2_docbuild/theSyncGateCatchesAStalePage`, which first asserts a clean tree;
and the new `pointsThatWriteTheTreeRunSerially`, which caught its own rule: `fopen(..., 'w')` into
the tree was not read (the mode pattern required a parenthesis after it). Job 6 min 47 s, 216
chunks with no durations known yet, 1491 s of test time on 8 workers against about 925 s serially.

**After the fixes (6ce3589).** A8: 832 passed, 0 failed, 5 filtered (four `v1TreeAbsent`, one
`gmtPresent`, the same five as on `main`) of 837; every gate condition ok. Job 7 min 38 s: 157 s on
the pool (40 chunks, durations now known), then 49 in-session points one after another, 199 s, and the
runner's audit, 36 s.

**The declared points during the pool (6a55132).** The 35 points of `TestE4_panel` write nothing the
workers read, so they run in the session while the workers run; the 14 writers and pool probes run
after. A8: 832 passed, 0 failed, 5 filtered of 837, every condition ok; job **6 min 40 s** (pool and
`TestE4_panel` together 211 s, the 14 after 88 s, audit 36 s; wall of the run 312 s, test time 1589 s).
Owner's host (tier A, 16 workers, manifest regenerated): the same 832 / 0 / 5, every condition ok,
wall 179 s. Before this round the PR job ran 684 points in 4 min 26 s and left 151 correctness
points to a tier that ran on request.

**Over the aim, reported, not cut (D-27).** 6 min 40 s is over the 5-minute aim and under the 8-minute
stop. Where the rest is: the runner's own audit (36 s) scans the tree that
`TestStage03_audit/theRealTreeIsClean`, now in the fast tier again, scans too; the pool uses 8 of
A8's 16 logical processors. Neither is changed here.

## R-093 - Stage R, PV-259: one setup, one test entry point, absolute paths, 11-Dec-2026, **tier A (local `matlab -batch`, R2026a) and tier B (CI)**

**What changed.** D-078 (the owner's ruling for every astrobayer toolbox, 11-Dec-2026; ci-admin
`docs/SETUP_TEST_DATA.md`). `geoMapSetup.m` is `setup_geoMap.m` (`git mv`): `Save` is on unless
`Save = false` (an empty default, so Check still refuses an explicit `Save = true`); the install
first checks the release `info.xml` names (`geo:setup:MatlabTooOld`) and an empty dependency table
(`geo:setup:MissingDependency`); `DataPool` is the absolute path of an existing folder
(`geo:setup:PathNotAbsolute`, `geo:setup:PoolNotAFolder`), inspected only. `runTest_geoMap.m` (new,
root): `runTest_geoMap(tier, DataPool = , Exit = )`, tiers `fast` (the engine's `default`, `DATAPOOL`
cleared for the run) and `deep` (the engine's `all`); it calls `setup_geoMap(Save = false)`, writes the
manifest, and restores the path and `DATAPOOL`. CI, `gates.sh`, `buildfile.m` and `preflight`'s full run
call it; the CI tier input is `fast`, `deep`, `mirror`. `geo.internal.isAbsolutePath` (new) is the one
authority for "absolute"; `geo.readGrid` and `geo.readCoastline` refuse a relative file name
(`...:PathNotAbsolute`), `geo.internal.archiveMembers` too and no longer searches the MATLAB path;
`geo.readCoastline` takes `DataPool` for the archive cache; `geo.internal.dataPool` is the argument,
else `DATAPOOL`, and reads no preference; `geo.internal.dataReport` looks nothing up and lists
`[product]` without a folder. Help examples that read `"data/etopo_10min_surface.mat"` ask for
`"builtin"`, the same file.

**Not changed, and why.** The functions that write a figure, a film or a GMT script keep relative
output names: they read no data (docs/DATA_POOL.md section 6 says so). `pool-sync.yml` reads `DATAPOOL`
on the runner: a workflow the owner starts, not a function. `rungeoMapTests` keeps its four selectors
as the engine.

**New points.** `TestC1_io`: aRelativePathIsRefusedAlthoughTheFileIsThere,
aFileOnTheMatlabPathIsNotSearchedFor, builtinIsANameNotAPath, aRelativeDataPoolIsRefused,
noReaderLooksTheDataFolderUp, onlyOneFunctionOfThePackageReadsTheEnvironment,
theHelperTakesTheArgumentThenTheVariable, absolutePathsAreToldByFormOnEveryPlatform (8).
`TestStage0_instruments`: theDefaultSavesOnceAndSaveFalseNever (a stub SAVEPATH first on the path, a
fatal assertion that it is the one resolved), theDataFolderIsNamedInspectedAndNeverStored,
theTestEntryPointRefusesBeforeItRuns, theTwoEntryPointsAreInTheRootAndNowhereElse (4);
theSaveOptionIsOffByDefault is saveFalseLeavesTheSavedPathAlone.

**Counts.** Predicted: the fast tier grows by the twelve new points, 837 + 12 = 849; the deep tier is
the engine's `all`. The run's own reconciliation is the authority; this entry records it below.

**Static gates (container).** mcheck 0 problems (self-test PASS), provenance_audit 0, oracle_sync 0,
ledger_sync 0, version_sync 0 (4.0.0 in Contents.m, CITATION.cff and the CHANGELOG).

**Tier A (the owner's host, R2026a Update 4, a copy of the branch in a scratch folder beside an
installed 3.1.4 on the saved path; `geoMapAudit` PASS, 0 findings, after `build_help`).**
First fast run: 842 passed, 2 failed, 5 filtered of 849, the count as predicted. The two failures
were this round's: `TestA3_region/fileInputReachesTheReader` named its missing files by bare names,
which the reader now refuses ahead of looking (the point now asserts both: an absolute missing file
is `FileNotFound`, a bare name `PathNotAbsolute`); and the new
`theDataFolderIsNamedInspectedAndNeverStored` counted `.` and `..` as files written to the data
folder. A third, `TestC1_io/aMissingImageFileSaysFileNotFoundLikeEveryOtherFormat`, had shown in a
single-class run before it and was fixed the same way.
`runTest_geoMap("fast")` after the fixes: **844 passed, 0 failed, 5 filtered of 849**, every condition
ok; the path and `DATAPOOL` (set to `E:\DATAPOOL` on that host) were as found after the run.
`runTest_geoMap("deep", DataPool = "E:\DATAPOOL")` with `DATAPOOL` cleared beforehand:
**883 passed, 0 failed, 5 filtered of 888, GREEN GATE: PASS**; 32 of 32 speed points ran and the 7
`realdata` points read the folder given as `DataPool`; the path and the (empty) variable were as found.
The five filtered points are the five of `main` (four `v1TreeAbsent`, one `gmtPresent`).

**Documents.** `docs/html` regenerated by `build_help` on the host (12 pages differ: the readers, the
eight examples that now ask for `"builtin"`, `geo_sample`, `grace_workflow`); `docs/geoMap-manual.pdf`
rebuilt (`build_manual` on the host for the 19 projection and 6 walkthrough figures, `build_manual.py`
in the container, reportlab 5.0.1). Seen while rebuilding, not changed: the manual's section 1.4 and
chapter 7 still say the patch component is the number of verified test points (D-058, superseded
21-Sep-2026), and the committed PDF had last been built at 2.4.2.

**Tier B (CI on A8, run 48835898356 on cf60651).** The five Python gates clean in front of MATLAB;
`runTest_geoMap("fast")`: **844 passed, 0 failed, 5 filtered of 849**, every condition ok, `DATAPOOL`
cleared for the run by the entry point. Job 7 min 0 s: over the 5-minute aim, under the 8-minute stop
(6 min 40 s before this round, R-092; reported, not cut). The deep tier was not dispatched on A8.

## R-094 - Stage R, PV-260: a bare file name on the MATLAB path, 11-Dec-2026, **tier A (local `matlab -batch`, R2026a) and tier B (CI)**

**What the owner decided.** `docs/DATA_POOL.md` section 1 amended for every astrobayer toolbox
(11-Dec-2026): a function that reads a file takes its absolute path or a bare file name that `which`
finds on the MATLAB path, the current folder included; folders stay absolute. The common text of
sections 1-5 is byte for byte the one in the other repositories.

**What changed.** `geo.internal.resolveFilePath` is the one authority: an absolute path as written, a
bare name (no `/`, `\`, `:`, `~`, `*`, `?`) as the full path `which` names, anything else refused by
the caller with its own `PathNotAbsolute`. `geo.readGrid` and `geo.readCoastline` call it;
`DataPool` keeps `geo.internal.isAbsolutePath`, and so does the internal archive reader, which
`geo.readCoastline` now hands a resolved path. Tests: `aRelativePathIsRefusedAlthoughTheFileIsThere`
became `aBareNameIsReadAndAFolderPartIsRefused` (bare names read the same as the absolute paths;
`./` names and a bare name found nowhere refused), and `aFileOnTheMatlabPathIsNotSearchedFor` became
`aFileOnTheMatlabPathIsReadByItsName`. No point was added or removed.

**Tier A (the owner's host, R2026a Update 4, a copy of the branch in a scratch folder, `matlab -batch`).**
`runTest_geoMap("fast")`: **844 passed, 0 failed, 5 filtered of 849**, as predicted (no point added or
removed), every condition ok, audit 0 findings; the path was the path before the run and `pathdef.m`
was not written. The five filtered points are the five of `main`.

**Documents.** `build_help` on the host: two pages differ, `geo_readGrid` and `geo_readCoastline`, and
no other. `docs/geoMap-manual.pdf` rebuilt (`build_manual` on the host, `build_manual.py` in the
container, reportlab 5.0.1), version 4.1.0. Python gates (`ledger_sync`, `oracle_sync`,
`provenance_audit`, `version_sync`, `mcheck`) clean.

**Tier B (CI on A8).** This pull request's run.


## R-095 - Stage R, PV-261: the common repository layout, 12-Dec-2026, **tier B (Python gates in the session; CI on A8)**

**Scope.** ci-admin `docs/REPO_LAYOUT.md` (the owner, 12-Dec-2026: "Consolidate the file
structure of each repo. They should be similar for easy orientation"), D-079. Moves only,
by `git mv`: `dev/` dissolved into `HANDOVER.md`, `tests/`, `tools/` (with `mirror/` and
`docbuild/`), `examples/gallery/`, `docs/dev/` and `docs/WORKFLOW.md`; `buildfile.m` at the
root; `docs/html` -> `html`; `GettingStarted.m` -> `examples/`; `CONTRIBUTING.md` -> `docs/`.

**What had to change beyond the moves.** `geoMapRoot` climbs two folders, not three;
`geoMapDevRoot` returns the root; `setup_geoMap`'s developer folders are `tests`, `tools`,
`tools/docbuild`, `docs/dev/records`; `buildfile.m` resolves the root from itself; the audit
fixtures build `tests/` and `HANDOVER.md` at their root; `make_gmt_fixture.py` climbs one
more folder; `gates.sh` one fewer; `oracle_sync.py` searches `tests`, `+geo`, `tools`.

**Measured.** The five Python gates: 0 problems, 0 disagreements. The help hash of every
page, recomputed in Python by the audit's own rule (`currentHelpHash`: the first comment
block, `%` stripped, whitespace collapsed, SHA-256 of the saturated bytes): 50 of 54 pages
matched their help before the edit; the four whose help named `dev/` (`crs`, `greatCircle`,
`project`, `version`) were rewritten the same way and re-hashed, 54 of 54 after. No MATLAB
ran in the session; A8 runs the fast tier on the pull request.


## R-096 - Stage R, PV-262: every option through the common options engine, 18-Dec-2026, **tier A pending (the owner's host), tier B (Python gates; CI on A8)**

**Scope.** ci-admin `docs/OPTIONS_STANDARD.md` (draft PR ci-admin #67), D-080. The 44 functions
with name-value options generated by ci-admin `options/tools/convertToEngine.py` from `main`
with `--types tools/optionsTypes.json` (the decisions by hand: 50 rows where a block declared
no class, each read against the function's help); `geo.optionSet`, the schema file, the four
carried files, `tests/TestOptionSet.m` (6 points) and four `EXEMPTIONS.md` rows.

**What had to change beyond the generator.** `geoMapTier` runs `tOptionsEngine` and
`tOptionsConformance` in the default tier (they carry no tag); `reportCategoryCoverage` passes
them over as carried; `mcheck.py`, `provenance_audit.py` and `geoMapAudit` skip the four
carried files. The front's ERRORS write `geo:options:<kind>`, because the engine builds the
identifier and `identifierAgreement` would otherwise call each kind documented and never
raised.

**Prediction.** `main` 849 points, 844 passed, 5 filtered (R-094); the branch adds the carried
47 (41 + 6) and `TestOptionSet`'s 6: **902 points, 897 passed, 0 failed, the same 5
filtered**. Tests that asserted `MATLAB:validators:*` or `MATLAB:validation:*` for an option
are expected to fail until they assert `geo:options:*` (TestC1_io, TestD1_elements,
TestD2b_colorbarInset, TestD4_textStyle, TestG2_axesRect, TestStage0_instruments name such
identifiers); each is a finding to be read, not a tolerance.

**Measured.** Python gates: `mcheck` 0 problems, `provenance_audit` 0, `ledger_sync` 0,
`oracle_sync` 0, `version_sync` 0; the mirror not run (no pyproj, no GDAL in the session).
Tier A: pending.


**Tier A, first serial run** (`b72a83d`, matthiaspc, scratch clone, `build_help()` then
`rungeoMapTests("default", Parallel = "off")`; the pool run before it stopped making progress after
`TestG2_axesRect` and was ended): **903 points, 898 passed, 0 failed, the same 5 filtered**, the
count three ways equal. The prediction said 902; the engine's carried test gained one point since
(1.3.3), so 903 is the prediction kept. Two conditions red, neither a defect of the code:
- *manifest verified*: the scratch clone held the `MANIFEST.txt` of an earlier checkout (untracked,
  written by the run before); the altered files are exactly those changed since.
- *warning inventory*: `geo:options:deprecatedName` three times, from `tOptionsEngine`, which
  provokes it on purpose and, being carried, cannot call `tc.suppressWarning`.
  `WarningInventoryPlugin` now skips the two carried suites (judged in ci-admin, as the coverage
  report already says); registering the identifier was rejected because it would excuse the same
  warning leaking from geoMap's own code.
`build_help()` changed one page, `html/geo_optionSet.html` (its See-also line apart from the footer),
committed with this record. Second run predicted 903 / 898 / 0 / 5, with a fresh manifest.

**Tier A, second serial run** (`b3420bc`, matthiaspc, scratch clone, a fresh `makeManifest` first):
**903 points, 898 passed, 0 failed, 5 filtered, every condition ok** (manifest verified, warning
inventory, speed budgets not selected, category coverage, figure census, static audit) - the
prediction. Since then only the common files (engine 1.3.4, optionsEntry 1.2.0, the carried tests
re-pinned) and the schema file's unused helper removed; no geoMap function changed.

**CI on A8, `87441b2`** (job 155684002823, attempt 2): stopped by the job's 8 minutes in the static
audit after the suite. Per class against the last green PR job (49347545745): 1597.5 s -> 2201.3 s
of class time, TestE5_animate 396.6 -> 640.1 s, TestE4_panel 206.6 -> 325.5, TestD1_elements
179.1 -> 247.2, TestE1_map 58.2 -> 106.7, TestE2_dataMaps 42.7 -> 100.0. Profiled on matthiaspc
(six points of TestE5_animate, 92.4 s): 32.2 s in `optionsEntry`, 62840 calls, of them 33797 from
`geo.wrapLongitude` and 27565 from `geo.project` - the per-element kernels every grid, track and
graticule calls. **Both keep their arguments blocks** (the owner's ruling on kernels, 18-Dec-2026:
"Exempt kernels"), with rows in `tests/optionsExempt.txt`; their targets left the schema. Their
one option, `Window`, is unchanged; the count is unchanged (903).

## R-097 - Stage R, PV-263: the common entry helper with a memo, 19-Dec-2026, **tier B (Python gates in the session; CI on A8), tier A owed**

The owner, 19-Dec-2026: "Yes go ahead" (the fast path for options already checked, in ci-admin)
and "Both yes" (the kernels). `+geo/+internal/optionsEntry.m` and `tests/tOptionsConformance.m`
are ci-admin's 1.3.0 word for word (ci-admin #69): a call of small name-value pairs alone, or
of a stamped struct alone, is answered from a memo of the struct the engine returned for the
same input; a derived default, a former name and a failed call are never memoised. Measured
there on matthiaspc: 84 us a memoised call, 130 us a stamped struct, against 1.28 ms through
the engine. `wrapLongitude` and `project` stay exempt as per-element kernels (R-096, the
owner's ruling). PATCH 5.0.1; the count is unchanged (903, 898 passed and 5 filtered predicted).

**Tier A, matthiaspc, `38da169`** (1.3.0 as merged in ci-admin #69; scratch clone, setup
`Save = false`, serial run, `pathdef.m` unchanged): 903 = 898 + 0 + 5 filtered, every condition
ok, the prediction met (726 s serial). **CI on A8**: green at `8f2454a` and at `38da169`
(job 7 min 00 s).

## R-098 - Stage R, PV-264: the reproducible manual, 19-Dec-2026, **tier B (Python gates in the session; CI on A8), tier A for the manual**

The owner, 19-Dec-2026: "Do 1 to 5" (item 5 of the suggestions after the 1.3.0 round: builds
that give the same bytes from the same inputs, so a byte comparison can prove a document in
sync). Found while checking: `docs/geoMap-manual.pdf` still carried `geoMap 4.1.0` in its title
while the sources were at 5.0.1 - the manual "is built when it is built" (its requirements
file) and no gate reads it, so 4.1.1, 5.0.0 and 5.0.1 left it behind. reportlab takes the
PDF's `/CreationDate`, `/ModDate` and `/ID` from `SOURCE_DATE_EPOCH`; `build_manual.py` sets it
to the version's date from the manifest (`geo.version`, from `Contents.m`; a caller's value
wins) and `requirements.txt` pins reportlab 5.0.1 (it read `>=4.0`). PATCH 5.0.2; the count
is unchanged (903).

**Tier A (the manual), matthiaspc, scratch clone at `d3e82cf`, `setup_geoMap(Save = false)`,
`pathdef.m` unchanged:** `build_manual` (MATLAB half: 55 functions, 19 projections, 6 walkthrough
steps, 27 files) and then `tools/docbuild/build_manual.py` twice with Python 3.13 and reportlab
5.0.1: the two PDFs byte-identical (`isequal` of the files), 4.2 MB, title `geoMap 5.0.2 -
Reference Manual`, `/CreationDate` 19-Dec-2026 00:00 UTC. Committed as built there (`515989a`).

## R-099 - Stage R, PV-265: records-only commits skip MATLAB, 21-Dec-2026, **tier B (static gates in the session; CI on A8)**

CI only, no version change: the pull-request job `local` runs on ci-actions v3.1.0 with `records-only: HANDOVER.md, CHANGELOG.md, docs/dev/RECORDS.md, docs/dev/records/**` and `actions: read` (the owner, 2026-12-19: "Do 1 to 5", item 2; the runner group admits v3.1.0 since 2026-12-21). A commit that changes only these files since MATLAB last ran green on the pull request runs the static script and skips MATLAB; the job still reports. No MATLAB test reads them. Piloted in gracefoReading #11: its HANDOVER-only commit ran in 45 s, both MATLAB steps skipped.

## R-100 - Stage R, PV-266: every message through the carried logbook, 21-Dec-2026, **tier B (Python gates in the session); tier A and A8 owed**

The owner, 21-Dec-2026: "Adopt for all messaging in all repos the attached function for
messaging. fileID and showOnScreen become Options in every function that prints messages on the
screen" (ci-admin `docs/OPTIONS_STANDARD.md` R8, ci-admin #72). `+geo/+internal/logbook.m` and
`tests/tLogbook.m` are carried word for word (in the carried lists of `mcheck.py`,
`provenance_audit.py` and `geoMapAudit`, and beside the other two carried classes in
`geoMapTier`, `rungeoMapTests`' category coverage, `WarningInventoryPlugin` and
`TestStage0_instruments`). `+geo` prints nothing, as before; `geo.optionSet` returns its table.
The two root files that print take `FileID` and `ShowOnScreen`: `runTest_geoMap`'s one line, and
`setup_geoMap`'s data block and `Check` report, the latter called from the file's own folder so
that the package answers also when `+geo` is not on the path or is shadowed (the case the check
reports). Out of scope, as in every repository: `buildfile.m`, `tools/`, `examples/`, and the
error report of `runTest_geoMap(Exit = true)` on stderr. MINOR 5.1.0; predicted 913 points
(903 + 3 + 7). The manual is not rebuilt in this round (its MATLAB half needs the owner's host).

**Verdict (R-100).** A8 at `c7bde9f`, the pull request's run: 913 points, 908 passed, 0 failed, 5
incomplete (the realdata points the fast tier filters), as predicted; `tLogbook` 7 points, judged
in ci-admin. Merged by the owner as #190. Tier A, matthiaspc (scratch clone, `Save = false`,
`pathdef.m` unchanged): `build_help` ran, and no page differs from the commit but in line endings.
The manual's MATLAB half was not run: the manual still carries 5.0.2.

## R-101 - Stage S, PV-267 to PV-274: a colour means the value the bar gives it, 26-Dec-2026, **tier B (Python gates in the session; CI on A8), tier A owed**

The owner, 26-Dec-2026, asked for a review of the toolbox for gravity-field maps and
along-track data, and answered its two questions "Yes to both, start with the correctness fixes
and do everything else as suggested" (D-081). One commit per row; one more for a mistake of
PV-270 and PV-271 found while re-reading the diff (an array of tracks became one struct per track
on its way to `geo.map`).

**How it was measured.** No MATLAB in the session: the arithmetic of the shipped code was
ported to Python and run there. No MATLAB point has been seen to fail on the old code; what
follows is the ports' answer.

| row | shipped | repaired |
|---|---|---|
| PV-267 | length of a full parallel 0 | 6.2832, 5.1747, 5.0634, 2.2157 R in four projections |
| PV-268 | longest segment of a three-revolution orbit 100% of the map's width | 18%; wrapped and unwrapped longitudes draw the same vertices, difference 0.0 |
| PV-272 | value read back through the bar wrong by 5 to 7% of the range on average, up to 46% (synthetic global field) | 0: `CData` is the unshaded table, asserted bit for bit |

PV-273 and PV-274 were found while reading the code for PV-272: `[2 98]` divided by 100, and one
row per slice.

**Found, not repaired here.** `docs/geoMap-manual.pdf` still carries 5.0.2; its MATLAB half
needs the owner's host, and its figures change with D-081.

**The help pages.** `html/geo_*.html` were written by a Python port of `build_help`'s function
pages, not by MATLAB. The port reproduced all 55 committed pages byte for byte before the first
change. `build_help` on the owner's host is the check still owed.

**Prediction.** 929 points (913 + 16): 924 passed, 0 failed, 5 filtered.

**First run on A8, `c17062a`: 929 points, 3 failed.** (1) The 30N parallel on Lambert conformal:
drawn 5.4769 against an arc of 5.4776 in closed form, so the line is right; the point's own sum
of 8.0135 had counted the chord across the seam, 2.5364, as line. (2) A point asked for more
than 40 colours of a sine that takes 29 values at whole degrees. (3) A defect older than this
round: `geo.trackmap(T, Name = ...)` without a CRS took the first option name for the CRS, and so
did `geo.pointmap`; the call is the one their help shows. Repaired, with one more point:
predicted 930 = 925 + 0 + 5.

**Verdict (R-101).** A8 at `ff9d76e`, the fast tier of the pull request's run: 930 points, 925
passed, 0 failed, 5 filtered, as predicted. Merged as #192.

## R-102 - Stage S, PV-275 to PV-277: the layout is made for the page, 27-Dec-2026, **tier B (Python gates in the session; CI on A8), tier A owed**

Second step of the review of 26-Dec-2026: no text may run into another at one column (8.5 cm)
and at two (17 cm), checked on the exported file. The three rows are one commit: they meet in
the title, the frame and the layout manager.

**PV-275, the rectangle.** The axes' limits span the box the axes draws in (PV-215, by the
raster). `dataRect` and seven other sites divided by the axes' own rectangle. Two tests had the
same conversion on both sides of their comparison and so agreed with it; both are corrected. The
note in `scalebar` and `northarrow` that a corner lay "in the band outside the map" (99.8 against
123.5 pt) measured that conversion and is withdrawn.

**PV-277, the export.** R-050 had recorded that no resize event fires when `print` renders at the
page's geometry, and that the colour bar shares the inset's anchor in points. What follows from
the two was not drawn then: on every page that is not the window's size the layout is
made for another one (what that does to the bar: see the A8 paragraph below).
PV-156 records that `geo.export` resizes the figure; it did not. Now it does, with three guards:
the reaction to resize events is off meanwhile, so none that is delivered late lays the figure
out at another size; `print` gets the page explicitly, so the layout holds even where the window
does not keep its size (R-062); and a window that does not take the size is put back and the file
written as before, said in `AtPageSize`.

**Objects are moved, not drawn again**, because an export must not cost the caller the handles:
the graticule's labels, the title and the frame. A paper-unit track (`Scale = "500cm"`) is still
drawn again.

**The room.** Where the height of the page is open it grows by what the title, the labels and the
bar need, and the map keeps its size. Where it is given, the map gives up room, to half its size
at most; that loop was run as a port (four passes) for a global map, a polar map, a tall and a
wide region.

**A8 refuted the first version** (`bcf5dc5`: 928 + 5 + 5 = 938, audit red; `6fa9267`: 940 passed,
3 failed, 5 filtered of 948). It shrank the map before it let the page grow, and no point saw it:
in the raster the text spans 0.37 of an 8.5 cm page, a map of about 3 cm. Found by logging the
ink's rectangles. The point now bounds that share. The overlap it had reported, "120 W" over the
title, was the point's own: MIN passes over the NaN of a hidden text. And the premise that `print`
leaves the bar where the window had it did NOT hold on A8. Measured on `67f2849`, the same page
without the new layout: no layout update ran while `print` did, which is R-050's reading; the bar
stands centred under the map all the same, but its caption's ink ends on the page's last row
(605 of 605 px): it is cut off. With the layout it ends 16 px above the edge. One export in two runs did not take its size at the first
request; it is asked again, at most five times.

**Not done.** The gap between the tiles of a `geo.panel` is not checked for labels of two tiles
that meet; the text's size is not scaled with the page.

**Prediction.** 938 points (930 + 8): 933 passed, 0 failed, 5 filtered.

**The third run (`67f2849`): 943 + 0 + 5 = 948 as predicted, every condition ok, and the JOB was
cancelled by its 8-minute stop**, so it is no green verdict. The suite took 364 s (331 s on
`ff9d76e`). The pool was not what took them: TestE4_panel's 35 points ran one after another in the
runner's session, 255 s, because the class declares RunInSession. Its reason is geometry; 19 of
the 35 measure none. The class names them in `OnThePool` and `geoMapRunsInSession` sends them to
the workers. The stop, the points and the geometry's place are unchanged. Fourth run (`b35db8f`):
942 + 1 + 5, 329 s, the job 7 min 19 s; the failure was the new check's own fixture, which looked
for LF where Windows writes CRLF.

**Verdict.** `f02fe89`, A8, fast tier: 943 + 0 + 5 = 948 as predicted, every condition ok, the suite
327 s, the job 7 min 18 s (under the 8-minute stop, over the 5-minute aim). In the exported file at
8.5 and at 17 cm: no overlap of two texts, the bar's caption within 1 px of the title's centre.
Merged as `ed13276` (#193, both batches in one pull request).

## R-103 - Stage S, PV-278 to PV-281: an orbit's data against the orbit, 27-Dec-2026, **tier B (Python gates in the session; CI on A8), tier A owed**

Third step of the review of 26-Dec-2026.

**The angle is a coordinate to draw at**, not an analysis of the observation, so it stays inside
D-028; it is internal for the same reason. It comes from the latitude and the direction of travel.
A port over one day of an 89 degree orbit of 94 minutes:

| sampling | inclination | largest error | RMS |
|---|---|---|---|
| 60 s | given | 7.1e-13 deg | 4.7e-14 deg |
| 60 s | highest latitude | 0.23 deg | 0.034 deg |
| 5 s | given | 0.17 deg | 0.0072 deg |
| 5 s | highest latitude | 0.085 deg | 0.0037 deg |

The 0.17 degree is one sample next to a turn, counted as ascending although it lies behind the
turn: the first draft of the help called that case exact, the port refuted it. A step of 5 s is
0.32 degree.

**A piece that never turns is refused** where the inclination would be read from it: its highest
latitude is not the inclination.

**The reference gallery (PV-281)** takes a grid and tracks and reads nothing itself. On A8 it draws
synthetic data and its images go into the run's artefact, below `test-results/reference-gallery`.
What it is for, looking at real GRACE-FO fields and residuals, needs the owner's data and eyes.

**Prediction.** 948 points (938 + 10): 943 passed, 0 failed, 5 filtered.

**Verdict.** On A8 with R-102's batch: 943 + 0 + 5 = 948 on `f02fe89`, merged as `ed13276`. The first
run there (`6fa9267`) found two faults of this batch: `geo.splitTracks` compared a column with a row,
and the ERRORS of the two orbit figures had a heading the pages dropped. Tier A and the owner's look
at the gallery with real data are owed.

## R-104 - Stage S, PV-282: an anomaly in vik about zero, 27-Dec-2026, **tier B (Python gates in the session; CI on A8), tier A owed**

The owner's answer to the question R-101 had left open (D-083).

**The colour map follows the limits.** The neutral colour of `vik` means zero, so the name is given
only where the limits are symmetric about zero, by exact comparison: `geo.symmetricLimits` returns
`[-a a]` and a caller who writes it does too.

**Two places would have disagreed with themselves** if only `geo.basemap` had changed. A panel draws
its maps under one bar on shared limits, and those came from the 2nd and 98th percentile, so they
are not symmetric: every anomaly tile would have stayed viridis. And a panel or a film with one grid
that does not state its kind would have shown two colour maps under one bar.

**Not covered.** `geo.readGrid` and `geo.grid` do not know the kind and leave it empty. A film of a
panel whose rows state different kinds in different frames is decided frame by frame.

**Prediction.** 952 points (948 + 4): 947 passed, 0 failed, 5 filtered.

**Verdict.** `ea31b9c`, A8, fast tier: 947 + 0 + 5 = 952 as predicted, every condition ok, the suite
328 s, the job 7 min 17 s (#195).
