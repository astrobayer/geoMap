# geoMap v2 — HANDOVER

**Revision 4.0 · 22-Aug-2026 · supersedes revision 1.1 (23-Jul-2026) in full. Revision 2.0 amended by Stage 0 pre-validation (13-Aug); revision 2.2 amended by the first EXECUTED run of the harness (14/15-Aug); revision 3.1 re-synchronises Parts 0 and 1 with the evidence in `RECORDS.md` (PV-130).**

**What revision 3.1 changes, and why it had to.** Between 16-Aug and 20-Aug, Stages D, E and F.1–F.3 were built, executed and merged. Fourteen records entries (R-012 … R-025) and seventy change-log rows (C-100 … C-169) were written. **Part 1 — the one place a status is allowed to live — was not touched.** A session opening this file on the morning of 21-Aug read that Stage 0 was in progress and that Stages D, E and F had not started. Nothing was red: every gate looks at code, and no gate looked at the document set. This is BEST_PRACTICE §6.1 inverted — the evidence file grew a status and the status file kept none. The drift is now a check (`tools/ledger_sync.py`), so the next occurrence is a red static gate rather than a reader's surprise.

**What revision 4.0 changes.** v2.0 shipped, and a three-reviewer examination — geodesist, software reviewer, cartographer — then read the tree against the four guides that became binding on 21-Aug. It closed three defects in a release-complete, all-green tree (PV-149/150/151), **corrected three rows of the oracle register that no instrument was watching**, and set the scope of Stage G in Part 10. The scope of Stage G is the first in this project decided against the field rather than against `geoImagescToolbox`: v2.0 discharged the obligation to replace v1, and what comes next is measured against GMT and against what a GRACE workflow actually needs.

**What this file is.** The single source of truth for the revision of `geoImagescToolbox` v1.1/1.2 → `geoMap` v2.0. It holds the rules, the design and the ledger. **It is the only place a status lives.** Per BEST_PRACTICE §6.1 it holds no round-by-round narrative evidence; that goes to `RECORDS.md`.

**Binding documents, in precedence order.**

| # | Document | Authority |
|---|---|---|
| 1 | `BEST_PRACTICE_v4.md` (Weigelt, 06-Aug-2026) | Cross-project rules. Binding without exception. Where this handover appears to relax a rule in it, this handover is wrong. |
| 2 | This file (`HANDOVER.md`) | Project rules, design, ledger, stage prompts. |
| 3 | `RECORDS.md` | Archived evidence. Read when you need the evidence behind a decision, **not** as background. |

**Adoption note.** Revision 2.0 adopts BEST_PRACTICE_v4 unanimously. Six of its rules contradicted revision 1.1 outright; each contradiction and its repair is recorded in the Change Log (Part 10) rather than silently absorbed. Two of them changed the *architecture*, not merely the prose: the test harness moved ahead of the first function (§3.4.2, one shared timing helper before the first budget), and a Python mirror became a shipped deliverable rather than an ad-hoc fallback (§2.3).

**Target platform.** MATLAB R2026a, base MATLAB only. Parallel Computing Toolbox is optional and never required.

---

## Part 0 — Verification debt

*Per BEST_PRACTICE §6.13, this table opens the document, before any statement of design or progress. A handover that lists only what works is an advertisement, not an instrument. Every row is a claim currently unverified; each names what would discharge it.*

| # | Debt | Why it is unverified | Discharged by | Severity |
|---|---|---|---|---|
| V1 | ~~Every number in this document is model-derived.~~ **PARTIALLY DISCHARGED 13-Aug-2026.** 37 values measured by the mirror; 4 handover claims refuted, 33 confirmed. Corrections applied to Part 7.4. **Remaining:** the speed ratios (see V5) and the tolerances for Stages C–F, which no mirror can reach. | Mirror run, `mirror/geomap_mirror/out/reference_values.json`. | V5 for speed; Stage C–F numbers measured at their own stages. **Standing rule survives: no stage asserts a number this document supplies until it has been measured.** | Medium |
| V2 | ~~v1's 16 projections were never checked against an independent implementation.~~ **DISCHARGED for the mathematics 13-Aug-2026.** All 16 spherical kernels now agree with PROJ 9.5.1 to ≤ 6e-13 (Robinson ≤ 8.9e-4, see L5), and all 16 round-trip to ≤ 4.6e-9. ~~**Remaining:** the MATLAB implementations are still unwritten and unchecked; the oracle now exists to check them.~~ **FULLY DISCHARGED 15-Aug-2026.** All sixteen are written and checked. Published point values reproduce to **0** (LCC Snyder p.296, polar stereographic ρ(70), Robinson table nodes) and 1.1e-16 (Mercator y(35)); round trips measure ≤ 4.5e-12° for thirteen of sixteen, 1.63e-11° for orthographic and 2.07e-09° for Lambert azimuthal — the last inside its own 1e-8 exception and better than the mirror's 4.6e-9. The analytic invariants hold at 5.0e-9 … 3.9e-8 against 1e-6 tolerances. R-007. | Mirror vs oracle O4; MATLAB vs mirror. | — closed | — |
| V3 | ~~The GSHHG reader has never seen a real GSHHG file.~~ **DISCHARGED 15-Aug-2026, and it was the oldest debt in the project.** Real GSHHG binaries and Natural Earth shapefiles arrived at `E:\DATAPOOL\Borders`. Measured: `gshhs_c.b` L1 gives 7 286 pts / 746 parts, `gshhs_i.b` L1 gives 340 364 pts / 32 835 parts, and the L5/6 Antarctic pole closure lands at **exactly −90** (defect F17). `ne_10m_coastline.shp` gives 410 957 pts / 4 133 parts with coordinates exact as IEEE doubles. **Oracles O5 and O6 both filled.** `Provenance` now reads `"verified"` per format. R-008. | Real files, checked. | — closed | — |
| V4 | ~~The v1 defect list F1–F18 is a reading, not a measurement.~~ **DISCHARGED 15-Aug-2026.** `records/v1_defect_probes.m` was run against the installed v1: **17 of 18 reproduced, 0 refuted, 1 blocked.** F17 is blocked on oracle O6 and is reported as `blocked`, never as a pass. Two illustrations in Part 5 were corrected against their own measurement — F1 is **32** `range()` call sites, not the ~15 claimed; F16's worst case is **10** lines, not "3 or 11". | v1 was never run during the review; then it was. | Probes executed, R-005; **re-run against the real tree 22-Aug, same verdicts (PV-148)**. | — closed |
| V5 | ~~No baseline machine is recorded, and the entire MATLAB harness is unexecuted.~~ **DISCHARGED 15-Aug-2026.** Baseline machine: `win64 | R2026a | 16 threads`. The harness ran: 20 points, 18 pass, 2 filtered loudly, green gate on all five conditions. Every `PROVISIONAL` stamp in the eleven shipped files is now false and must be removed in the next commit. **Remaining:** the Stage A–F speed budgets in §2.4.3 are still predictions; only the three harness self-test ratios are measured. Every speed budget in Part 7 is a predicted ratio with no measurement behind it. | Nothing has run. | Stage 0's first green run records the machine and the baseline operation timings in `RECORDS.md`; Stage B onward asserts against them. Until then every speed budget is marked *predicted* in its own test. | **Medium** |
| V6 | ~~Execution tier is undeclared.~~ **DISCHARGED 14-Aug-2026.** Tier A confirmed by use: live R2026a via MCP, filesystem access, working `git` with credential manager. `gh` absent, so PR creation stays manual. | Bridge exercised end to end. | — closed | — |
| V7 | ~~The conservative-regrid mass-closure guarantee (≤1e-12 relative) is an assertion about an algorithm not yet written.~~ **DISCHARGED 15-Aug-2026, and the measurement made the tolerance *tighter* than the guess.** Worst of three summation orders over 2161×4321 → 181×361 is **2.150e-14**; `TolMass` is set to **1e-13**, one decade above the measured floor. PV-057 records that the first bound-setting formula returned 1e-12 — the handover's guess — and was caught by reading the bound printed beside the measurement in a **green** run. | Measured, not assumed. | Mirror `regrid.py`; R-005, R-007. | — closed |
| V8 | ~~`geo.scalebar`'s 5% scale-variation gate is an invented threshold.~~ **DISCHARGED 13-Aug-2026.** Measured across 14 projections × 4 extents. At a 1.05 threshold a *refusing* gate would refuse on 6 of 14 projections even for a 10°×10° regional map, and 12 of 14 at continental scale — confirming D-006's draw-and-report decision on evidence rather than judgement. Threshold retained as a **warning** trigger only. Two method corrections: the gate must read **linear** scale (h, k), not area scale (PV-009), and must sample strictly inside the extent (PV-008/L7). | Mirror `check_scale_variation`. | — closed | — |
| V9 | ~~Whether the v1 option surface can be preserved 1:1 is untested.~~ **DISCHARGED 16-Aug-2026 at checkpoint E.1c.** **177 options: 159 carried, 15 renamed, 3 dropped, 0 unmapped**, each checked against the real `arguments` block rather than asserted. Of v1's 120 `geoImagesc` options, 92 translate and 28 raise with the replacement named. | Enumerated mechanically, then checked. | `records/v1_option_inventory.md`, `records/v1_option_resolution.m`; R-019; **re-run 22-Aug, 177 options, 0 unmapped (PV-148)**. | — closed |

| V10 | The mass-closure claim has no genuinely conservative second toolkit behind it. Part 3's O7 named `gdalwarp -r average`, which is not conservative on a geographic grid. Present evidence is an analytic invariant and a metamorphic split/merge property — both real, both **narrower** than the register implied. | The register row was never re-read against the module that implements it. | `cdo remapcon` or ESMF in the mirror, package G.0. | **Medium** |
| V11 | Every speed ratio in the 518-point run still carries the **PREDICTED** stamp. V5 discharged the machine *baseline*; the budgets were never rebaselined against it, so each is ~3× wider than the measurement now supports. | Predictions transferred from the mirror were never replaced once the measurements existed. | One round reading the recorded per-repeat bands and rewriting each budget from them. **PARTIALLY DISCHARGED 23-Aug-2026 (R-040):** the one row that had begun to flicker — `geo.grid / one pass over Z`, failures at 0.1051 and 0.1159 against a budget of 0.1 — is rebaselined from five measured trials (0.0858–0.0967) to expected 0.090 / budget 0.27, and the new `TestG2` budget was born measured (expected 3.9 / budget 12, four trials). The remaining rows still carry predictions. | Low — the budgets are not wrong, they merely detect less than they could. |
| ~~V12~~ | ~~The oracle register has no instrument~~ **DISCHARGED 22-Aug-2026 by G.0a.** `tools/oracle_sync.py` runs in CI and in `gates.sh`; it found four wrong rows on its first clean run (O2, O7, O8, O12) and its own self-test was rebuilt on an inline fixture after V15. | — | R-033. | — |

| ~~V16~~ | ~~The MATLAB MCP bridge is gone; every verdict CI-only~~ **DISCHARGED 23-Aug-2026.** The bridge returned and one `rungeoMapTests("all")` on the target machine read **541 + 0 + 0**, green gate on all seven, warning inventory empty, census clean, audit 0 findings. **It clears revisions 2.0.535 through 2.0.541** — every row landed between the bridge's withdrawal and its return, which is what O37 requires a discharge to name. What the run adds over CI, measured: **25 of 25** speed points against CI's 24, and **0** filtered against CI's 16 — the oracle data, the v1 tree, the full ETOPO product and a 16-worker pool. | — | R-037. | — |
| V17 | ~~#68 merged with CI RED on one point, on the MCP verdict.~~ **DISCHARGED 28-Aug-2026, on the condition this row itself named.** `TestE4_panel/noLabelCollidesAcrossTiles` reads **0 on BOTH tiers** at `f84cf28`: bridge green gate 621 + 0 + 4 = 625, all seven conditions; hosted CI run 33200613189 green gate 609 + 0 + 16 = 625, all seven, with the point absent from the skip list and zero failures, so it RAN there. The mechanism was neither the page (PV-195) nor timing but the seam overhang (PV-198), and the repair is the inward justification plus the alignment-aware support. **It clears the D-049 deviation taken at #68**; no later row may cite D-049 for this point. The ORIGINAL reading, kept because it was sound when made:  `TestE4_panel/noLabelCollidesAcrossTiles` reports **2 colliding label pairs on hosted CI and 0 on the bridge**, on identical sources, over five consecutive runs. Everything else is green on BOTH tiers: audit PASS both sides, and `TestE4_panel` 19/19 with `TestD2_annotations` 24/24 on the bridge at 6ac2d6e. **This is NOT O37.** O37 excuses a tier that could not RUN; this tier ran and disagreed, which is a different and larger claim, so it is recorded here as its own deviation under D-049 rather than folded into an existing exception. **The debt, named:** the cross-tile label-collision point is unverified on hosted Linux until PV-195 lands. **Discharge condition, named:** the point must read 0 on BOTH tiers; a discharge naming anything less does not clear this row. **MECHANISM CORRECTED 28-Aug (the outcome condition above is UNCHANGED).** This row first named PV-195, a deterministic page, because that was the diagnosis at the time. PV-171 is the better candidate and is now the one to try first: a deterministic page makes the collision REPRODUCIBLE on both tiers, whereas per-side WSEN edges make it IMPOSSIBLE at any figure size, and the measured pair (`15W` against `60N` - one tile's bottom longitude label against its neighbour's left latitude label) is exactly the shared-edge case. Either may discharge this row; neither is presumed to until the point is measured at 0 on both. | — | R-059, PV-198; superseded diagnoses R-058, PV-194, PV-195. | — |

**Standing rule.** A debt is discharged only when a number exists end to end (BEST_PRACTICE §F5). "The mirror now computes it" is not discharge; "the mirror computes it, MATLAB reproduces it, and both are in `RECORDS.md`" is.

---

## Part 1 — Ledger

*The only place a status lives. `RECORDS.md` holds the evidence; it holds no status.*

### 1.1 Stage ledger

| Stage | Deliverable | Depends on | Tier | Status | Green gate date | Records entry |
|---|---|---|---|---|---|---|
| **0** | Harness, mirror, audit, runner, oracle register seeding, v1 probes | — | **A** (bridge) | **☑ done** — three checkpoints: 0.1 mirror, 0.2 harness (executed and green on the target machine), 0.3 audit + v1 probes. **36 points predicted, 36 run, 36 passed**, static audit 0 findings | **15-Aug-2026** | R-002, R-003, R-004, R-005 |
| **A** | L0 data model + longitude topology (14 files) | 0 | **A** (bridge) | **☑ done** — three checkpoints, each with its own confirming run (63 → 88 → 113 points, every count predicted correctly before its run) | **15-Aug-2026** | R-006 |
| **B** | L1 core math (12 files) | 0, A | **A** (bridge) | **☑ done** — three checkpoints, each with its own confirming run (138 → 164 → 182 points, every count predicted correctly before its run) | **15-Aug-2026** | R-007 |
| **C** | L2 I/O and caching (4 files + edit) | 0, A, B | **A** (bridge) | **☑ done** — 205 points predicted, 205 run, 205 passed. **V3 discharged**, O5 and O6 filled against real data. GeoTIFF/worldfile deferred with its identifier and contract test in place | **15-Aug-2026** | R-008 |
| **D** | L3 cartographic elements (14 files) | 0, A–C | **A** (bridge) | **☑ done** — seven checkpoints. **347 points predicted, 347 run, 347 passed, 0 failed.** Fourteen L3 elements and five internals replace v1's 3413-line plotting function, its two near-clones and its five plumbing functions | **16-Aug-2026** | R-009 … R-015 |
| **E** | L4 fronts (6 files) | 0, A–D | **A** (bridge) | **☑ done** — seven checkpoints. **468 points predicted, 468 run, 468 passed, 0 failed.** `geo.map` is 128 lines against `geoImagesc`'s 3413. V9 discharged at E.1c | **20-Aug-2026** | R-016 … R-022 |
| **F** | Docs, packaging, release, independent audit | 0, A–E | **A** (bridge) + CI | **☑ done** — deliverables 1–7, 9, 10, 11, 12 executed; **8 withdrawn (D-020)**. Release checklist complete, every item verified including the two with no automated oracle: **a fresh clone with only the root on the path runs `GettingStarted` and resolves `doc geoMap`**, and **the rendered manual read by a human**. Bridge: **516 + 0 + 0, nothing filtered** | **22-Aug-2026** | R-023 … R-030 |

| **G** | Post-2.0: oracle gate, image backdrop + data cache, sampling, animation and vectors, colour interchange | F | **A** (bridge) + CI | **◐ in progress.** G.0 closed (register gate, PV-152); G.1–G.5 open. Scope set by the three-reviewer examination of 22-Aug (R-032), **corrected the same day by D-025** once the division of labour with `shAnalysis` was stated, and specified in **Part 10**. Six packages G.0 … G.5; G.0 first because it is the instrument the rest are judged by | 22-Aug | R-032, R-033 |

Status values, and nothing else: `☐ not started` · `◐ in progress` · `◐ provisional (code shipped, not executed)` · `☑ done`.

**`☑ done` means a green gate on the real runner, with its date and its counts** (BEST_PRACTICE §6.2). Not a green subset. Not the stage's own suite passing while the gate is red. A stage whose code shipped but was never executed is **provisional**, and provisional is not done.

### 1.2 Checkpoint ledger

Stages B and D are delivered in checkpoints — consecutive turns within one chat, each with its own confirming run.

| Stage | Checkpoint | Contents | Status |
|---|---|---|---|
| 0 | 0.1 | mirror | ☑ R-002 |
| 0 | 0.2 | MATLAB harness, executed | ☑ R-003, R-004 |
| 0 | 0.3 | audit, v1 probes, option inventory | ☑ 36 points, R-005 |
| B | B.1 | `project`, `unproject`, `scaleFactors` | ☑ 138 points |
| B | B.2 | `quantile`, `symmetricLimits`, `niceTicks`, `regrid`, `hillshade` | ☑ 164 points |
| B | B.3 | `colormaps` | ☑ 182 points |
| D | D.0 | `internal.layout` groundwork | ☑ R-009 |
| D | D.1 | `basemap`, `graticule`, `frame` | ☑ R-010 |
| D | D.1b | frame/graticule repairs | ☑ R-011 |
| D | D.2a | `coastline`, `scalebar`, `northarrow` | ☑ R-012, 90 points |
| D | D.2b | `colorbar`, `inset` | ☑ R-013 |
| D | D.3a | `overlayContours`, `overlayPolygons`, `stipple` | ☑ R-014 |
| D | D.3b | `overlayTrack`, `overlayPoints`, `internal.colourScale` | ☑ 347 points, R-015 |
| E | E.0 | `geo.export` | ☑ R-016 |
| E | E.1a | `geo.map` | ☑ R-017 |
| E | E.1b | v1 option instrument | ☑ R-018 |
| E | E.1c | v1 option resolution, **V9 discharged** | ☑ R-019 |
| E | E.2 | `geo.pointmap`, `geo.trackmap` | ☑ R-020 |
| E | E.3 | `geo.series`, `geo.timeseries` | ☑ 450 points, R-021 |
| E | E.4 | `geo.panel` | ☑ 468 points, R-022 |
| F | F.1 | integration scenarios, version chain | ☑ 477 points, R-023 |
| F | F.2 | `docbuild/build_help.m`, the manual | ☑ 487 points, R-024 |
| F | F.3 | sync gate, `GettingStarted`, README, `.prj`, changelog | ☑ 489 points, R-025 |
| F | F.4 | package closure (PV-127/128/129); ledger re-sync (PV-130) | ◐ 491 points on the bridge; ledger gate green in the sandbox, MATLAB leg on CI |
| F | F.5 | PV-135 pole frame, PV-136 coastline clip | ☑ 504 points, R-027 |
| F | F.5a | A-6 oracle fixtures; A-1 filter registry | ☑ 509 points, R-028 |
| F | F.5b | A-2, A-3, A-4, A-5 | ☑ 514 points, R-028 |
| F | F.6 | git distribution, D-020 | ☑ 515 points, R-029 |
| F | F.7 | PV-145 … PV-148, **on the bridge** | ☑ **516 points, 0 filtered**, R-030 |
| F | F.8 | `RECORDS.md` final state, deliverable 11 | ☑ this round |
| F | F.9 | release checklist verified; version chain to **2.0.516** | ☑ **2.0.516**, R-031 |
| F | F.5a | shipped GSHHG fixture subset; `serialEqualsParallel` filters only without PCT | ◐ pushed, CI leg pending |
| F | — | **deliverable 12: the independent audit** | ☐ its own session, findings only |
| F | F.5 | audit finding A-1: filter registry, three-state speed, partial-run banner | ◐ pushed; CI is the confirming run |
| F | — | **deliverable 12: the independent audit** | ☑ delivered 21-Aug, five findings, R-026 |
| F | F.10 | PV-149 figure discard + census, PV-150 CI twin run, PV-151 stale prose count | ☑ **518 points, 0 failed, 0 filtered, census clean, audit 0 findings**, bridge 22-Aug; R-032 |
| G | G.0a | `tools/oracle_sync.py`; O7 **split** (it bundled two claims); O2/O8/O11/O12 corrected; O13–O20 seeded for Stage G | ☑ four disagreements found and closed, gate in CI and `gates.sh` |
| G | G.0b | PV-152 repaired at both causes; `verifyNoTextOverlap`; `geo.internal.textRects`, `labelOverhang` | ☑ **521 + 0 + 0**, worst overlap now **0 pt** against a 0.5 bound, bridge 22-Aug; R-033 |
| G | G.1a | `geo.imageGrid` — the RGB kind, all seven categories | ☑ **532 + 0 + 0**, bridge 22-Aug; R-034 |
| G | G.1b | `geo.basemap` draws an image via one kind branch and an index-map carrier | ☑ **535 + 0 + 0**, bridge 22-Aug; R-034 |
| G | G.6 | Borders element; land/ocean fill; cylindrical equal-area; general legend | ◐ **built + CI green 25-Aug** (D-046/D-047, R-056, #66): 14 families, runner, rot guard; 622 = 606+0+16 run 32928418716. ACCEPTANCE = bridge day (MCP down): g6_all(), read every PNG, wishlist triage **ACCEPTANCE DISCHARGED 28-Aug on the bridge** (tier A, `E:\DATAPOOL\Borders` confirmed): audit PASS 15/15 with its 17 self-test fixtures, `TestE4_panel` 19/19, `TestD2_annotations` 24/24, `TestD2b_colorbarInset` and `TestE1_map` clean — **90 passed, 0 failed, 0 incomplete** at 6ac2d6e. **Stays ◐, not ☑:** one point, `noLabelCollidesAcrossTiles`, is red on hosted CI and green here, merged under D-049 with the debt registered as V17 and its discharge named (PV-195). |
| G | G.1c(ii) | Data-flow sweep; `DataRoot` via `geo.dataFolder`; runner reports the folder | ◐ PV-155 fixed. **PV-157 is PRE-EXISTING on `main`**, so it does not belong to this branch. The conclusion stands; the evidence originally cited for it does not — "6 of 6 in a warm session" was a run of an intermittent symptom, not a demonstration (R-039). What supports it now is that `main` and this branch show the same ~40% rate; R-038, corrected by R-039; closed by the PV-157 row below (R-040) |
| G | PV-153 | `geo.colorbar`'s clamp silently overrode its own clearance | ☑ **535 + 0 + 0** bridge; five rounds, see R-035 |
| G | PV-154 | `MATLAB:graphics:HardwareUnavailable` failed the warning gate | ☑ **541 + 0 + 0 on the bridge, 23-Aug** (was ◐ under V16). D-029 reports the renderer; the identifier survived because `lastwarn` records a DISABLED warning, so the plugin now asks the warning state. Green on CI is the verdict; the MATLAB tier is owed |
| G | PV-157 | **Intermittent at a rate that FOLLOWS SESSION STATE** (1/12 cold, 9/40 warm, 10/12 observed earlier; the ~40% of main's R-039 sits inside that range), and three points failed because of it: `geo.panel`'s first tile at 62.21 vs 52.68 (bound 0.02), and two export points whose axes Position is not restored. All three fail identically on `main` | ◐ **ROOT CAUSE FOUND AND REPAIRED, 23-Aug-2026 (R-040), and it was never the layout: it was the READ.** Eight copies of the Units-toggle idiom — seven in the toolbox, one in a test helper — each flushed a pending relayout when they set Units on a layout-managed axes, and the first axes READ kept the stale rectangle. One authority now: `geo.internal.axesRectPoints`, non-mutating. The export half was the same defect on the FIGURE, plus MATLAB's own write path moving figures (Position now saved and restored). Bridge, 23-Aug before the machine went down: **557 + 0 + 0, GREEN GATE on all seven**, panel failure rate 9/40 → 0/40 warm, worst spread 0.153 → 3.5e-16. Owed: the CI leg on this push, and the regenerated `docs/html/geo_export.html` — built and verified green on the machine, stranded there by the outage; CI's audit will name exactly that one page |
| G | PV-158 | **Contour FILL fringes across the branch cut** — sawtooth triangles near 30N/30S in a transverse frame; the cut test asserts lines break, nothing asserts fills do. Repro: `figure_review/.../TestD1_elements__aBranchCutIsBrokenRatherThanDrawnAcross__f1.png` | ☑ **REPAIRED 25-Aug-2026 (D-042, R-051, via #61).** The per-face drawable mask refuses cut-spanning faces (D-040's jump detector, third application); the regression recomputes the threshold independently and sits beside the line test it escaped |
| G | PV-159 | **The inset overflows the figure** and collides with the map ellipse; the north arrow grazes the ellipse edge (same placement pass). Repro: `...TestE1_map__everyElementAtOnceStillDraws__f1.png` | ☑ **REPAIRED 25-Aug-2026 (D-041, R-050, via #60).** The anchor, not the arithmetic: points-pinned, the inset did not rescale on the print render route; it anchors NORMALIZED now, exact because figurePage preserves aspect. REMAINDER, deliberately open: the north arrow draws in data coordinates and rescales — its cosmetic grazing of the ellipse edge is a placement nicety for the G.6 survey, not an overflow |
| G | PV-160 | **A wrapped band polygon self-crosses into a bow-tie** over the map interior — the wrap discipline PV-D's clip shares. Repro: same E1 image, teal band | ☑ **REPAIRED 25-Aug-2026 (D-040, R-049, merged via #59).** One root in the ribbon: one-sided normals at jump ends + bridging faces deleted + amp = 0 at the clip's invented vertices (fractional SourceIndex). The review image is now a regression criterion in TestE2 |
| G | PV-161 | **The track/swath band is not clipped to the map extent** — it crosses the frame and continues outside it. The clip-with-wrap discipline `overlayVectors` got at birth; the older band element predates it. Repro: `...TestE2_dataMaps__aFrontIsItsBackdropPlusGeoMapAndNothingElse__f1.png` | ☑ **REPAIRED 25-Aug-2026 (D-040, R-049, merged via #59).** One root in the ribbon: one-sided normals at jump ends + bridging faces deleted + amp = 0 at the clip's invented vertices (fractional SourceIndex). The review image is now a regression criterion in TestE2 |
| G | PV-162 | **The profile/strip panel tile collapses to ~15 px**: a fixed data-aspect forced onto a 45-deg-wide, sub-degree-tall strip. Repro: `...TestE4_panel__allFourTileTypesDispatch__f1.png`, top right | ☑ **REPAIRED 25-Aug-2026 (D-043, R-052, via #62).** The legibility floor at the one box authority (mapBackdrop): the shorter automatic side rises to an eighth of the longer; explicit limits stay literal; the regression reads the floor through H.Region and asserts containment |
| G | PV-163 | **Serial ≠ parallel export Height, deterministically, bridge-only**: each worker derived the page height from ITS OWN default figure proportion (headless 703×423) while the serial path used the desktop session's (1394×840) — Expected 3.615495 vs Actual 3.610242, 6/6, hook-independent, measured to six decimals against groot defaults in both worlds. CI is structurally blind (headless = headless): the second tier's textbook catch | ☑ **REPAIRED 25-Aug-2026 (D-044, R-053, via #63).** The main process's DefaultFigurePosition travels into each worker with cleanup restore; the test forces distinct defaults so it bites on CI too — its power proven on the live defect (6/6 red on the bridge before the fix) The main process's DefaultFigurePosition travels INTO each worker (set with cleanup restore before the builder runs), so the worker figure inherits the same context — serial ≡ parallel by construction, for builders with and without their own Position. The test now forces distinct defaults so it bites on CI too |
| G | PV-164 | **Graticule label density, size and overhang: five findings, each measured before and after.** (1) The label gap was a fraction of the map DIAGONAL while the font is in points, so a 523 pt axes got 1.90x text height and a 151 pt axes got 0.05x; the floor is now derived in points. (2) That floor delivered 2.60 pt of the 6.75 asked, because the map is fitted by aspect ratio and the scale must come from the BINDING direction. (3) `drawLabel` centres text on its anchor, so half the rectangle extends back over the boundary and on a slanted edge a corner enters the frame — 9 of 10 labels overlapped on a polar tile; the correction is the rectangle's support along the normal. (4) **The root:** `geo.niceTicks`' `TargetCount` was FIXED at 6, so a 151 pt map got as many labels as a 523 pt one; the budget is now measured from axes width and a rendered probe — the same [1 3] polar panel went from **33 labels and 2 cross-tile collisions to 18 and none**. (5) Font was fixed at 9 pt — 2.6% of map height full-size, 9.1% in a tile — and is now derived at 2.6% with a 6 pt floor and 9 pt cap, R5 empty default so an explicit 9 is obeyed, and ONE text scale per tile handed to every front on it | ☑ **REPAIRED, TESTED and MERGED (#68, 28-Aug; branch deleted): 156 lines in `geo.graticule`, 119 in `geo.panel`, and 112 lines of new regression points in `TestD2_annotations` and `TestE4_panel`.** **NOT obsolete and NOT superseded** — PV-173 GENERALISES this repair to the rest of the API rather than replacing it, and is blocked on it. The salvage warning this row carried is DISCHARGED - the commits are on `main` and the branch is gone. Two passes were written and correctly REMOVED as unshipped: a delete-the-loser collision sweep (the survivor depended on drawing order) and a shared-outer-labels pass that never fired (the tile list is a cell and the check read it as a struct array) |
| G | PV-165 | **No authority over the longitude range — two symptoms, one root.** A dateline window (`lon 160..200`) is silently wrapped into [-180, 180] and drawn as a whole world rather than the 40-degree strip asked for; and `geo.grid` accepts a year axis (`2003..2025`) as a longitude vector without refusing it or reporting anything. Both are the same missing thing: nothing owns the question *is this vector a longitude range, and which convention is it in?* R4's forbidden fourth outcome in the first case and R3 in the second — the property is inferred from the name of the argument rather than measured from the values | ☑ **REPAIRED 29-Aug-2026, both symptoms, and the root was where the row said it was.** **(1) The dateline window.** `rollToCentre` wraps about the CRS centre AND SORTS, so 160..200 has its eastern half land at -175..-160, move to the far left, and the axis comes out spanning 355 degrees - the whole world with a hole in it - in silence. The test is EXACT and needs no threshold: compare the window's own span with the rolled one, since a global grid is unchanged at 360 either way and a regional grid inside one window has permutation 1:n. It now WARNS (`geo:basemap:WindowSplit`) rather than refusing, because the world view is legitimate to want, and names the `CenterLongitude` that draws the strip - which the toolbox could already do and nothing said so. **(2) The year axis.** The bound is DERIVED, not chosen: a window may start anywhere in [-360, 360] and span at most one turn, so nothing legally written leaves [-360, 720]. `grid.m`'s own trap 1 forbids a ±180 bound and the shifted window -276..84 it names is asserted still to pass. **The advice is asserted to WORK**, not merely to be printed: following the named centre draws the 40-degree strip and is silent. **PV-186 is now unblocked** - the range has an authority to acquire more spellings safely |
| G | PV-166 | **A colour bar that belongs to the panel, not to a tile.** `"last"` never meant one bar for the panel — the last map TILE drew its own, which is why it crossed the fifth map. `"shared"` anchors one bar and spans the panel, and refuses to draw when tiles carry different colour limits, which is the honest behaviour | ◐ **PARTIAL, and the shipped half is now ON MAIN (#68). The open half is SUPERSEDED by PV-168.** Its own binding item reads: *"`geo.colorbar` needs to be TOLD where to live (explicit position or layout anchor). Drawing at one anchor and then MOVING the axes destroys its own geometry — caps, subticks, label."* That is precisely the reference-point-plus-justification-plus-offset grammar PV-168 specifies for every embellishment, so the remaining work should be done ONCE there rather than a second time inside `geo.panel`. **This row therefore closes at the shipped half and hands its remainder to PV-168** — and PV-173, which was blocked on this row, is unblocked by that handover |
| G | PV-167 | **`geo.overlayVectors` does not scale with latitude**, so arrows across the high latitudes are drawn about 2.2x too long. Observed in the G.6 gallery and pinned in `gallery/g6_vectors.m` beside the `Stride`/`Scale` call that shows it. Same class as `geo.hillshade`'s cos(lat) metric, which is the one place in the toolbox that gets this right and is worth reading first: east-west ground distance is `R*cos(lat)*dlon` and a vector tip mapped through `geo.project` without that factor over-reaches poleward | ☑ **REPAIRED 29-Aug-2026, and THE ROW'S OWN MECHANISM WAS WRONG — measured before anything was written.** This row said the function *does not scale with latitude* and that a tip is mapped *without that factor*. It has divided by `cos(lat)` since its first commit, and that factor is what makes a diagonal arrow's ground bearing right; removing it — the repair this wording implies — would have been a REGRESSION. On equirectangular the drawn length already matched the projection's own parallel scale `k` to four decimals at every latitude from 0 to 80. **The real defect is at the SEAM.** `dLon = s/cos(lat)` reaches 34.6 deg at 80N for the gallery's own settings, `geo.project` wraps its input, so a tip past 180 returns at -178 and the arrow is drawn straight across the map. Measured on Robinson: at 60N, **34 of 35 arrows were exactly right at 0.14195 and ONE, based at lon 170, read 4.11661 — twenty-nine times too long**. The wrapped count follows dLon and therefore latitude (0 at 40N, 1 at 60N and 70N, 3 at 80N), which is what made an inflated MEAN read as *the high latitudes are stretched*. The base longitude was already wrapped before the extent test; the tip never was. **Repair (Matthias, option (a)):** the tip is built from a SHORT step along the same offset and scaled back up, so the probe cannot cross the seam and the result is the projection's own tangent rather than a chord. Bit-identical wherever the projection is locally linear — secant over tangent measured 1.000 at every latitude — so every arrow that was right stays right. Two points guard the two halves and they fail differently, which is the evidence they are not one test: on the old code `noArrowWrapsAroundTheMap` reads 29.000000000000014 and `anArrowIsDrawnAtTheProjectionsOwnScale` PASSES |
| G | PV-168 | **Five embellishments, three placement vocabularies, and no offset anywhere.** `geo.colorbar` takes `Location` from {southoutside, northoutside, eastoutside, westoutside} — outside only, four values (`colorbar.m:134`); `geo.scalebar`, `geo.northarrow` and `geo.inset` take the eight compass points — inside only; `geo.title` has no `Location` at all. No `Offset`, `Anchor` or `Justify` option exists on any of them. `Thickness` means POINTS in `colorbar` and a figure FRACTION in `scalebar` and `frame` — one name, two units, which is R1 read as a naming collision. Two consequences, both cartographic: a bar cannot be placed INSIDE the map, which is exactly where an azimuthal or polar frame leaves the corners empty and where GMT routinely puts it; and nothing can be nudged off its anchor at all, so a clash has no remedy but a different corner. Adopt the grammar GMT shares across `-D` (colorbar), `-L` (scale) and `-T` (roses): **reference point + justification + offset**, with inside/outside a case distinction rather than a separate vocabulary, offsets in points, and length expressible as a fraction OR an absolute. One internal — `geo.internal.anchorRect` — and every embellishment a consumer of it | ◐ **THE AUTHORITY IS BUILT, 30-Aug-2026; NO CALLER IS CONVERTED YET — the scope this row prescribed for itself.** PV-166's remainder handed over first, as its own status directed, so nothing was pre-empted. `geo.internal.anchorRect(box, itemSize, Reference, Justify, Offset, Outside)` places one rectangle against another in FIGURE POINTS, the frame `plottedBox` and `axesRectPoints` already report in. **INSIDE AND OUTSIDE ARE ONE LINE, NOT A SECOND VOCABULARY**: `Outside` changes exactly one thing, the DEFAULT justification becomes the opposite code, and nothing else in the arithmetic knows which case it is in — which is what stops the two growing apart the way the three vocabularies did. The offset is a plain translation, positive right and up: GMT's own offset direction depends on the reference code, which reads well in a command line and badly in a function. Seven points: the nine codes against a HAND-COMPUTED table inside and outside, translation equivariance, offset additivity at corners whose GMT sense would point opposite ways, a zero-sized item (allowed on purpose — a text-bearing item must ask where it goes before it has a size), and an oversized item that overhangs rather than being silently clamped. **Fault-injected by making `Outside` a no-op**: 8 of the 9 outside cases fail and `MC` does not, which is right because its opposite is itself, and the metamorphic and robustness points stay SILENT — they discriminate rather than all firing at once. **Still open: the five callers**, one at a time, each with its own docs cycle, and `Thickness` meaning points in `colorbar` and a figure fraction in `scalebar` and `frame` is part of the caller work, not of this authority |
| G | PV-169 | **`avoidRectCollisions`'s own help names three uses the tree does not have.** Its DESCRIPTION reads: *"Used to keep a scale bar off a north arrow, a north arrow off the frame, and both off a colorbar."* Every caller in the tree is `+geo/overlayPoints.m:355` and `+geo/inset.m:254`. `geo.scalebar` and `geo.northarrow` contain no obstacle pass whatever, so `geo.scalebar(ax, Location="southwest")` followed by `geo.northarrow(ax, Location="southwest")` draws them through each other, silently and by design-as-built. Two defects in one row, and they are different kinds: a help block asserting behaviour the code does not have (the documented-equals-actual contract, C.11 — and the instrument that should catch this reads identifiers, not prose claims), and the missing pass itself. GMT's discipline is that embellishments are placed against a running obstacle list, not independently | ☐ **OPEN.** Split deliberately: the CHEAP half is correcting the help to what is true, which is a docs cycle and can go alone at any time. The obstacle register depends on PV-168's rect authority — do not build a second one beside it |
| G | PV-170 | **`geo.niceTicks` has no sexagesimal ladder, and `geo.graticule` has no label format at all.** The candidate steps are `[1 2 5 10] * dec` (`niceTicks.m:98`), decimal throughout; `Mode="graticule"` only removes 2.5 and 7.5, on the sound reasoning that they do not divide a right angle. So a 2-degree window — a Greenland drainage basin or an Amazon sub-basin, which IS the regional GRACE case — gets 0.5-degree steps labelled `0.5`, where GMT's ladder steps into minutes (1, 2, 3, 5, 10, 15, 20, 30, 45) and `FORMAT_GEO_MAP` prints `30'`. Separately, `geo.graticule` exposes no format choice: no decimal / degree-minute / degree-minute-second selection, and no control over hemisphere suffix versus signed value | ☐ **OPEN, and the most self-contained row here.** The ladder is a change to a pure function with a testable contract and NO figure — take it first and alone; its `reference` oracle is GMT's documented ladder, not a computation. The `LabelFormat` option is a second, separable step and is a help edit, so it PULLS A DOCS CYCLE |
| G | PV-171 | **One label edge per axis, where `-B` annotates any subset of WSEN.** `LonLabelEdge` is bottom-or-top and `LatLabelEdge` is left-or-right — exactly one each, never both, never suppressed per side independently. This is precisely the shape `geo.panel` needed and did not have: the G.6 verdict round recorded a shared-outer-labels pass for exactly this purpose that **shipped and never fired** (the tile list is a cell and the check read it as a struct array), then removed on the rule that a guard not shown to fire is worse than none. Until an edge is selectable per side, a panel cannot label only its outer tiles, so every interior tile repeats the labels its neighbour already carries — which is the visual density PV-164 spent five findings reducing from the other direction | ☑ **SHIPPED 29-Aug-2026 in #71, green on BOTH tiers** — bridge 623 + 0 + 4 = 627, hosted CI run 33239827540 611 + 0 + 16 = 627, all seven conditions each side; version 2.0.623. `LonLabelEdge` and `LatLabelEdge` each take bottom/top/both/none and left/right/both/none, reaching all sixteen combinations GMT's `-B` spells, and they stay TWO options rather than one WSEN string. `geo.internal.outerTileLabels` derives which edges a tile annotates from its place in the layout. **Its headline number was re-measured on merge rather than inherited** — the original 27-to-17 reading predates PV-198: on the [1 3] polar panel this tree goes from 33 text objects and 42.044 pt minimum cross-tile separation to 23 and 49.953 pt, and the CLASS changes, which matters more than the number. Before, the binding pair is a meridian label against its neighbour's PARALLEL label — the class this row deletes; after, it is meridian against meridian, which PV-198 governs. **This row read ☐ OPEN on `main` for a full day after it shipped**, which no gate can see: `ledger_sync` reads stages, checkpoints and debts, never PV rows |
| G | PV-172 | **Contour labelling ships one placement algorithm and no collision test.** `geo.overlayContours` exposes `Labels` (logical) and `LabelSpacing` (0.35) — that is GMT's `-Gd`, equidistant along the projected line, and nothing else. Absent: `-Gn`, a fixed COUNT per contour, which is what stops a short closed mascon contour from getting no label at all while a long one gets a crowd — and closed short contours are the normal shape of a mascon field; and `-Gl`, labels along a chosen line, which is how a contoured field gets labels that read in a row instead of scattered. Further, `overlayContours` calls neither `geo.internal.textRects` nor `geo.internal.avoidRectCollisions`, so a contour label can be placed straight on top of a graticule label that PV-152 and PV-164 exist to keep clear | ☐ **OPEN.** `-Gn` is the smallest useful first cut, needs no new internal, and is measurable (labels per contour, against contour length). The collision half should WAIT for PV-169's obstacle register rather than growing a private one |
| G | PV-173 | **Two font policies now coexist, and neither is the authority.** `"Helvetica"` is a literal default in eleven files (`colorbar` three occurrences; two each in `graticule`, `map`, `northarrow`, `overlayContours`, `overlayPoints`, `panel`, `scalebar`, `series`, `timeseries`, `title`), and `FontSize` defaults are hardcoded at 8, 9 (eight files), 11 and 13. Against that, PV-164's repair DERIVED the graticule label size from measured axes height — 2.6%, floor 6 pt, cap 9 pt, with an R5 empty default so an explicit value is still obeyed — and gave a tile ONE text scale handed to every front on it. Both rules are individually right, so one tile can now carry 6 pt graticule labels beside a 9 pt colorbar label and a 13 pt title, each correct by its own authority and wrong together. R1: one authority per fact, and this fact currently has twelve. Adopt one text-scale internal returning a size per ROLE from the basis PV-164 established, every public default empty per R5 | ☐ **OPEN, and deliberately BLOCKED — by choice, not by difficulty.** Do not start before PV-166 lands: it is actively changing how a tile's text scale is derived and handed down, and this row generalises whatever it settles. Starting now would fork the very fact it exists to unify |
| G | PV-174 | **`Style` selects GEOMETRY, not frame type: there is no `plain` and no `inside`.** `geo.frame`'s `Style` is `auto` / `graticule` / `rectangle` / `fixed` — four ways to COMPUTE the band, and all four draw the checkerboard. GMT's `MAP_FRAME_TYPE` is a different axis entirely: `fancy`, `fancy+` (or `-rounded`), `plain`, `inside`, `graph`. Two of those are missing here and both earn their place. **`plain`** — a neatline with ticks and no checker — is what a twelve-tile panel needs, where twelve checkerboards are noise rather than a scale. **`inside`** puts every boundary tick and annotation INSIDE the map, and GMT documents its purpose exactly: preparing georeferenced output, where the drawn extent must equal the data extent and nothing may hang outside it. That is the GeoTIFF/export case and it is a GRACE-workflow need, not a decoration. Adopt a `Type` option orthogonal to `Style`, since a curved boundary can be plain and a rectangle can be fancy | ☐ **OPEN, and the parent of PV-178.** Take `plain` first — it is a subtraction, needs no new geometry, and unblocks the panel case immediately. `inside` is a second step and touches `geo.graticule` too, because the annotations move with the ticks |
| G | PV-175 | **One interval where `-B` carries three, and one level where GMT carries two.** `StepLon`/`StepLat` is a single number, shared by `geo.frame` and `geo.graticule` through `geo.niceTicks` — which is right as an authority (they cannot disagree) and wrong as an expressive range. GMT's `-B` separates **a**nnotation, **f**rame and **g**rid intervals: `-Ba10f5g5` annotates every 10 degrees while the band alternates and the ticks fall every 5, and gridlines every 5. The canonical fancy frame is therefore FINER than its labels. geoMap cannot express that at all: a finer band forces more labels, which is exactly the density PV-164 spent five findings reducing from the other side. GMT further carries a whole SECONDARY level (`axis2`, `FONT_ANNOT_SECONDARY`) for the coarse/fine pair on one axis. Adopt the a/f/g split, keeping one ladder authority underneath so f remains a subdivision of a by construction rather than by the caller's arithmetic | ☐ **OPEN.** This is the INTERVAL half of `-B`. Its siblings are already on the board and the three must not be taken as one round: PV-170 is the LADDER (what steps exist), PV-171 the EDGES (which sides annotate), this row the LEVELS. Order: PV-170, then this, then PV-171 |
| G | PV-176 | **The frame's width cannot be asked for in points, though points is the invariant it preserves.** `Thickness = 0.012` is a fraction of the projected diagonal. The band then maintains a constant on-screen thickness in POINTS across resizes — `frame.m:137` says it outright, *"points is whatever the first draw produced; everything after is"* held to it — and `H.ThicknessPt` reports the value. So the quantity the code guarantees is not the quantity the caller can set, and the guaranteed value is a side effect of the figure size at first draw. A journal specification says "0.8 pt neatline"; there is no way to say it. GMT's `MAP_FRAME_WIDTH` is `5p`, stated directly in the unit it means. Adopt: accept a width WITH its unit — points or fraction — and keep the fraction as the default so nothing changes for callers who never cared | ☐ **OPEN, and small.** Pure option-surface work in one file; the resize machinery already carries points internally, so this exposes what exists rather than building anything. A help edit, so a docs cycle rides with it |
| G | PV-177 | **The band's outline pen is a hardcoded literal that does not scale with the band.** `frame.m:482` draws every patch with `'EdgeColor', [0 0 0], 'LineWidth', 0.5` — not an option, not derived from anything. A 0.5 pt edge is right at the default thickness and wrong at both ends: a hairline band gets an outline as heavy as itself, and a deliberately heavy band gets an outline that vanishes. GMT ties the two by rule — for fancy frames `MAP_FRAME_PEN` is set automatically to **0.1 times** `MAP_FRAME_WIDTH` — and additionally exposes `MAP_FRAME_PERCENT` to scale the fancy band against that width. Adopt the derived pen (R1: the outline is not an independent fact) with an override, defaulted empty per R5 so an explicit pen is obeyed and an absent one is derived | ☐ **OPEN.** Depends on PV-176 landing first, since the derivation needs a width in points to be 0.1 of. Trivial afterwards |
| G | PV-178 | **Nothing in the toolbox draws a tick mark on a map, and it is stated as design.** `basemap.m:687`: *"A map has no tick marks and no box."* That is defensible exactly while the fancy band IS the tick indicator — the alternation marks the interval, so a separate tick would be redundant. It stops being defensible the moment PV-174 lands, because `plain` and `inside` have no band at all, and it is already weak for the graticule, whose labels sit at an edge with nothing pointing at them (`geo.colorbar` draws ticks; the map does not). GMT carries `MAP_TICK_LENGTH_PRIMARY` with a SIGN convention — positive outside, negative inside — and long ticks at annotations against short ticks at the frame interval, which is the same a/f distinction as PV-175 | ☐ **OPEN, and deliberately SEQUENCED after PV-174.** Building ticks while the checkerboard is the only frame type would add a redundant element and invite the obvious "fix" of deleting it again. The design statement in `basemap.m` is then amended rather than contradicted — it was right for what shipped |
| G | PV-179 | **Gridlines are continuous only; there is no grid-cross mode.** `geo.graticule` draws whole meridians and parallels across the map. GMT exposes `MAP_GRID_CROSS_SIZE_PRIMARY` and documents the trade in one line: *"Size of grid cross at lon-lat intersections. 0 means draw continuous gridlines instead."* On a filled equivalent-water-height field the continuous graticule crosses the data everywhere and competes with it; crosses at the intersections give the same positional reference while covering a few dozen pixels. For a mass-anomaly map that is the difference between a figure a reader can read the field from and one they read the grid from. Cheap to build: `geo.graticule` already computes the intersections it would draw through, and `H.LonTicks`/`H.LatTicks` already report them | ☐ **OPEN, and the most self-contained row of this group.** One option on one function, no dependency on PV-174..178, and its regression is a figure-census criterion rather than a numeric one |
| G | PV-180 | **geoMap draws a fancy band where GMT REFUSES to, and its own recorded limitation is the symptom — with a justification that has since expired.** GMT: *"For some map projections (e.g., Oblique Mercator), plain is the only option even if fancy is set as default. In general, fancy only applies to situations where the projected x and y directions parallel the longitude and latitude directions (e.g., rectangular projections, polar projections)."* geoMap instead builds a curved ribbon with mitred outward normals for EVERY non-rectangular projection, and `frame.m`'s own LIMITATIONS records the price: *"The ribbon variant drops any segment whose sub-samples do not all project, rather than drawing a partial one… that shows as a gap in the band"*, justified by *"drawing half a ribbon would need a clip this toolbox does not have."* **That justification is now false.** `geo.internal.clipToBoundary` was added at PV-136 — after `frame.m` landed at Stage D.1 — and its help describes the identical symptom it was built to remove: *"the line stops short of the frame, leaving a gap."* Two separate things to settle: whether the ribbon is kept at all against GMT's documented refusal (geoMap has a real argument — indexing by graticule interval means the band still reads as a scale along a meridian boundary), and the stale limitation regardless | ☐ **OPEN, and now DECIDED (D-055): KEEP THE RIBBON AND FINISH IT.** Matthias, 29-Aug-2026. GMT's refusal is an argument and not a proof, and the argument geoMap has against it is real — the band indexes by graticule interval, so it reads as a SCALE along a meridian boundary, which a plain frame does not give. What made the refusal look right was a missing capability, and that capability now exists. Two halves, still separable and still in that order. **(a) The stale LIMITATIONS text does not wait** — `frame.m` still tells the reader the ribbon drops any segment whose sub-samples do not all project because *drawing half a ribbon would need a clip this toolbox does not have*, and `geo.internal.clipToBoundary` arrived at PV-136 with help describing the identical symptom. A limitation whose reason expired is documentation rot; Tier 1c, ships with any docs cycle. **(b) Then draw the partial segment** through `clipToBoundary` instead of dropping it, and the gaps go. Its regression point is the gap itself: a non-rectangular projection whose band today shows a break must show none |
| G | PV-181 | **A map cannot be asked for at a stated scale, only at a stated extent.** Every GMT projection takes its size two ways and the case of the letter chooses: *"If the character is upper case then the argument(s) supplied as scale(s) is interpreted to be the map width (or axis lengths), else the scale argument(s) is the map scale"* — so `-Jm1:10000000` is a true-scale map and `-JM12c` a width-driven one. geoMap has neither. Extent comes from `LonLimit`/`LatLimit`/`Region`, the drawn size falls out of the figure and the layout, and `H.ThicknessPt`-style reporting is the only place a physical quantity surfaces. `geo.scalebar` MEASURES the resulting scale and even warns above a stated variation (D-006) — so the toolbox can tell you the scale but cannot be told it. Two things this blocks, both ordinary in a paper: a figure specified at 1:10 000 000, and **two regional maps guaranteed to share one scale so their mass anomalies are visually comparable**. Adopt the pair: a `Scale` (1:N) and a `Width` (physical), mutually exclusive, either one fixing what the other currently leaves to the figure | ☐ **OPEN, and the projection-side twin of PV-176** — same defect shape, different surface: the physical quantity is preserved internally and cannot be requested. Take the two together or the toolbox will grow two unit conventions. Depends on `geo.internal.figurePage`, which is already the one page-size authority |
| G | PV-182 | **The azimuthal horizon is a hardcoded constant, not a caller option.** `crs.m` fixes `maxDist` per projection — stereographic 154, gnomonic 84, azimuthal equidistant 178, orthographic 90 — and nothing in the `arguments` block can move it. GMT makes the horizon a projection PARAMETER: `-JF-120/35/60/12c` is a gnomonic centred at 120W/35N **with a 60-degree horizon**, and the cookbook uses exactly that form. Two consequences. A regional azimuthal map must be framed by a lon/lat rectangle through `LonLimit`/`LatLimit`, which is a different shape from the circular horizon the projection actually has — so the natural frame for the projection is unreachable. And the toolbox's own CONDITIONING choice becomes a hard domain: 84 degrees for gnomonic is a sound default near a 90-degree singularity, but it is a default, and here it is a wall | ☐ **OPEN.** Small and well-bounded: `maxDist` becomes an option defaulting EMPTY per R5, the table supplies the value when it is empty, and a caller-supplied horizon beyond the singularity is refused with a documented identifier rather than clamped. Interacts with `geo.frame` Style = "graticule" (the boundary ring changes), so the figure census is the regression |
| G | PV-183 | **There is no oblique projection at all — and it is the one case this toolbox already serves everywhere else.** The sixteen include `transversemercator` but no oblique Mercator. GMT offers three definition forms for it, and the choice among them is the useful part: centre plus **azimuth** of the oblique equator, centre plus a **second point** on it, or centre plus the **projection pole** — with `+v` to align the oblique equator with the y-axis rather than the x. GMT's own description names the use: *"particularly useful when mapping regions of large lateral extent in an oblique direction."* That is a satellite ground track, a swath, a profile corridor. geoMap ships `geo.track`, `geo.trackmap`, `geo.overlayTrack`, `geo.splitTracks` and a whole G.4b vector/particle stage — it can draw a track through anything and cannot orient a map to one. PV-162 is the same absence seen from the other end: the strip tile collapsed because a 45-degree-wide sub-degree-tall corridor was forced into a lon/lat box, which is exactly the box an oblique frame would not need | ☐ **OPEN, and the largest of this group** — a new projection with forward, inverse, domain, and `geo.scaleFactors` certification, plus the three definition forms resolving to one internal parameterisation (the pole). Do NOT bundle it with the other rows here. Its `reference` oracle is unusually good: PROJ's `omerc` through the mirror, and the three forms must agree with each other, which is a `metamorphic` test needing no oracle at all |
| G | PV-184 | **The equal-area family has a hole exactly where a mass field needs it.** Present and equal-area: `lambert` (azimuthal), `albers` (conic), `mollweide` / `hammer` / `sinusoidal` (pseudocylindrical) — a respectable set. Absent: the **cylindrical equal-area** family, which GMT lists among its cylindricals and which is one formula whose standard parallel selects Lambert / Behrmann / Gall–Peters; and **Equal Earth** (Šavrič, Patterson & Jenny, 2018), the equal-area projection designed as the honest replacement for Robinson and now MATLAB's own `MapAxes` default (EPSG 8857). The consequence is specific rather than aesthetic: **`robinson` IS present and is NOT equal-area**, so the most attractive global option in the toolbox is the one that misrepresents the area of the thing being plotted, and a reader comparing Greenland's loss against the Amazon's is comparing inflated against deflated. For an equivalent-water-height or mascon field, area fidelity is the claim of the figure | ☐ **OPEN.** Equal Earth first — one polynomial, closed-form forward, Newton inverse, and it directly substitutes for the projection users will otherwise reach for. Cylindrical equal-area second, and it is nearly free once `StandardParallel` reaches the cylindricals (PV-185). **Note for whoever takes it:** the equal-area certification `geo.scaleFactors` provides is a SPHERICAL certificate (D-001, authalic radius); say so in the new functions' ACCURACY rather than letting "equal-area" read as unqualified |
| G | PV-185 | **`equirectangular` is hardwired to standard parallel 0, and `StandardParallel` is accepted for it and silently ignored.** `project.m:112` is `x = lam; y = phi` — Plate Carrée, no scale factor — and `basemap.m:692` applies `axis equal` to that, so one degree of longitude is drawn as one degree of latitude everywhere. GMT's cylindrical equidistant takes the parallel as a parameter (`-Jq[lon0/[lat0/]]`) and documents the useful values, including 61.7 for Grafarend and Niermann's minimum linear distortion. Without it a high-latitude regional map is stretched by 1/cos(phi) — **about 2.9x at 70N, which is the Greenland window** — and the only remedy in the toolbox is to leave equirectangular for another projection. **The second half is the sharper defect:** `geo.crs` validates `StandardParallel`, stores it in the struct (`crs.m:229`), and only three sites in `project.m` ever read it — the conics and the polar case. `geo.crs("equirectangular", StandardParallel = 45)` is therefore accepted, recorded, and has no effect, and none of the five `geo:crs:*` identifiers refuses it. That is R4's fourth outcome — degrading silently — and R5's exact failure mode: an omission is not distinguishable from a choice | ☐ **OPEN.** The two halves are separable and the SECOND should go first, because it is a correctness bug with a one-line symptom: either honour the parallel where it is meaningful or refuse it where it is not. Refusing is the cheaper and more honest of the two and needs no new mathematics |
| G | PV-186 | **The region can only be a longitude/latitude rectangle; there is no corner form and no shorthand.** `geo.region` takes a spec and a padding; `LonLimit`/`LatLimit` are a lon/lat box. GMT carries three more forms and each earns itself: `-R<xll>/<yll>/<xur>/<yur>+r` gives the **lower-left and upper-right geographic corners** and is documented as *"useful for map projections that are oblique, making meridians and parallels poor choices for map boundaries. This form guarantees a rectangular map even though lines of equal longitude and latitude are not straight lines"*; `-Rg` and `-Rd` are the global domain in the two longitude conventions, which is the wrap question PV-165 opened from the other side; and `-R<gridfile>` takes the domain FROM a grid, which is the commonest thing a user of this toolbox actually wants and currently writes out by hand from `G.lon`/`G.lat`. The corner form is the one that matters most here, because on every non-cylindrical projection a lon/lat box does not produce a rectangular map — which is why `geo.frame` needs a "graticule" ribbon variant at all | ☐ **OPEN.** The grid shorthand is the cheapest and most used — take it alone first, as `geo.region(G)`. The corner form is genuinely harder (it is an inverse problem: find the lon/lat box whose projection contains the two corners) and should wait for PV-183, since oblique is the case that motivates it |
| G | PV-187 | **The shade is applied as `rgb .* Shade` in sRGB; GMT illuminates in HSV and never touches hue.** `colormaps.m:294` is exactly that product, and the comment states the principle deliberately: *"No gamma, no blend curve, no clamp: any of those would make the shade unrecoverable from the output."* Recoverability is a real virtue and it is bought at a price nobody priced. GMT converts the CPT colour to HSV and moves the (s, v) pair toward `(COLOR_HSV_MIN_S, COLOR_HSV_MIN_V)` = **[1, 0.3]** for negative intensity or `(COLOR_HSV_MAX_S, COLOR_HSV_MAX_V)` = **[0.1, 1]** for positive — **hue is never altered.** Two consequences here. A scalar multiply preserves hue only in LINEAR light; `geo.colormaps` holds gamma-encoded sRGB, so the product crushes shadows non-perceptually. Worse for this toolbox: **the colour-to-value correspondence is destroyed**, because one equivalent-water-height value now appears at every brightness between `Ambient` and 1, and a reader cannot invert the colour bar over shaded terrain. Note also why GMT floors at v = 0.3 rather than 0 — *"printers are not good at yielding near-black or near-white colors"* — a print decision this toolbox has not had to make yet | ☐ **OPEN, and the ROOT of the G.6 reading's "hillshade default overrides colour".** Adopt the HSV path with both limit pairs as options defaulting to GMT's values. Recoverability survives: the transform is still invertible given the shade, and that should be asserted as a `metamorphic` point rather than assumed. Take with PV-188 — they are one repair to one line |
| G | PV-188 | **The shade can only darken; there is no highlight, and `Ambient = 0.85` is the symptom of it.** `geo.hillshade` returns, by its own OUTPUTS block, a shade *"in [Ambient, 1]"* — Lambertian cosine over an ambient floor, so a slope square to the light gets 1 (unchanged) and everything else is multiplied down. GMT's intensity runs **±1**: a slope facing the light is *lightened* toward [0.1, 1] and one facing away is *darkened* toward [1, 0.3], so the relief is carried symmetrically about the unshaded colour. A one-sided shade must spend roughly twice the dynamic range to read as the same relief, which is precisely why the default swamps the colour — and why the G.6 reading found that raising `Ambient` to 0.85 helps. **That workaround is the diagnosis:** raising the floor is compensating for the missing positive half by throwing away most of the negative one. Adopt a signed intensity centred on zero | ☐ **OPEN. Do not "fix" this by changing the `Ambient` default** — that treats the symptom and permanently halves the shading's usable range. One repair with PV-187, since the signed intensity and the HSV move are the same change seen from the two ends |
| G | PV-189 | **No normalisation: the gradient's tail sets the contrast.** The Lambertian cosine is used raw. GMT gives the gradient two cumulative-distribution normalisations before it becomes an intensity — `-Ne`, Laplace, `g_n = a(1 - exp(sqrt(2)(g - o)/sigma))` with sigma from the **L1** norm, and `-Nt`, Cauchy, `g_n = (2a/pi) atan((g - o)/sigma)` with sigma from the **L2** norm — and the documentation's own advice when you do not know what to pick is verbatim *"a good first try is -Ne0.6"*. The reason is the shape of real relief: gradient magnitude has a heavy tail, so without normalisation most of a low-relief field sits at one tone while a handful of steep cells carry all the contrast. That is the normal shape of the topography backdrop under a regional GRACE field, where the interesting terrain is subdued and a coastal escarpment is not | ☐ **OPEN, and the most self-contained of this group** — a pure transform on the computed gradient, testable in the mirror with no figure, and `-Ne0.6` is a named default with a published formula rather than a taste. Its `reference` oracle is O8's own route: `grdgradient -Ne0.6` against the mirror, which already reproduces the unnormalised kernel to 0 DN |
| G | PV-190 | **`ZFactor` is unreachable from every consumer, so the LIMITATIONS block prescribes a remedy the API does not offer.** `hillshade.m` documents the hazard honestly — *"a grid of a different resolution or a different region gets a different factor, by design, and two grids shaded side by side will not share one unless ZFactor is given explicitly"* — and then `basemap.m:663` calls `geo.hillshade` forwarding `Azimuth`, `Elevation`, `Ambient` and `Multi` **and not `ZFactor`**. Neither `geo.panel` nor `geo.animate` mentions it, or `Ambient`, or `Shade` at all. So through the public map path the factor is always `"auto"` and the documented escape cannot be taken. Adjacent tiles of one `geo.panel` therefore shade the same terrain differently, with nothing warning. GMT met this exact problem and solved it structurally rather than by advice: `-Q` writes the offset and sigma to a statistics file (`-Qc`) for later runs to read back (`-Qr`), because *"different tiles of the same large grid will compute different offset and sigma values… This inconsistency can lead to visible changes in image appearance across tile seams."* | ☐ **OPEN. Two separate defects and the FIRST is a five-minute fix**: forward `ZFactor` (and `Ambient`) through `geo.basemap`, `geo.map` and `geo.panel`, which makes the documented remedy true. The second is the shared-statistics design — one resolved shading context computed once for a panel or an animation and handed to every tile or frame — and it should be built on PV-189's normalisation, since offset and sigma are the quantities worth sharing |
| G | PV-191 | **One illumination model, and no way to ask for another.** `geo.hillshade` offers `Azimuth`, `Elevation` and `Ambient` — GMT's `-Es` (simple Lambertian) plus an ambient term. GMT's `-E` carries the full form, `-E[m/s/p]azim/elev[+aambient][+ddiffuse][+pspecular][+sshine]`, so diffuse, specular and shine are separable, and `-Ep` offers Peucker's piecewise-linear approximation as a distinct look. **Credit where it is due first:** `Multi` blends four USGS azimuths, and GMT's `-A azim1/azim2` only takes two orthogonal directions and keeps the larger magnitude — so on multi-directional shading, which is the one most cartographers actually want for subdued terrain, **this toolbox is ahead**. The gap is the specular/diffuse split and Peucker, and neither is urgent | ☐ **PARKED, and DELIBERATELY NOT CLOSED (D-056).** Matthias, 29-Aug-2026, on a proposal to close it that was withdrawn. Lowest priority on this board and correctly so — a specular highlight on a scientific backdrop invents a light source the reader will read as data, and PV-187 through PV-190 are worth more than all of it. **But parked and closed are different dispositions and only one of them is honest here.** The row's own job is to stop the gap being REDISCOVERED, and a closed row stops being read, so closing it guarantees the next session re-derives the same GMT comparison from scratch. It also carries a CREDIT that lives nowhere else — `Multi` blends four USGS azimuths where GMT's `-A` takes two orthogonal ones and keeps the larger, so on multi-directional shading this toolbox is AHEAD — and deleting the row deletes that evidence too. Take only if a real figure asks |
| G | PV-192 | **The help generator silently DROPS `ERRORS` group headers, so `DOCUMENTATION_GUIDE` Part 1's "group by cause" is asked for and not delivered.** Two behaviours, both wrong and neither reported. Where a header is the FIRST line after `ERRORS` it vanishes: `geo.hillshade`'s source carries `Input geometry:` above `geo:hillshade:SizeMismatch`, and `docs/html/geo_hillshade.html` renders the identifier under a bare `<dl class="errors">` with **no trace of the header at all**. Where a header FOLLOWS an entry it is absorbed into the preceding `<dd>`, which produced, in a page briefly built during this session, the sentence *"a Layout with fewer cells than tiles Colour scale:"* — a corrupted line in the shipped manual. Nothing catches either: `documentationSync` compares a **hash**, so it confirms the page matches the help block it was built from and says nothing about whether the rendering is right, and no gate compares rendered prose to anything | ☑ **REPAIRED 29-Aug-2026, and the blast radius was far wider than this row knew.** The renderer had ONE bucket for any line that was not an identifier: append it to the entry above, or drop it when there was none. Fault injection against the old generator measured the real scope — **52 of 52 group headings across the package failed to reach their page**, so `DOCUMENTATION_GUIDE` Part 1's *group by cause* was asked for everywhere and delivered nowhere — and **FOUR corrupted sentences were already shipped**, not the one this row named: `geo_basemap`, `geo_readCoastline`, `geo_scalebar` and `geo_splitTracks` all ended a description with the word WARNINGS. **The root was that `WARNINGS` was not a section the splitter knew**, so the whole block was captured as part of ERRORS and its heading swallowed by the entry above. Three kinds are now separated by INDENT measured from the block itself: an entry carries an identifier and a dash, anything at least as deep continues the entry above, anything shallower is heading or prose. A heading is a shallow run ending in a colon with an entry under it — both halves needed, because `geo.wrapLongitude`'s heading WRAPS across two lines and `geo.region` runs a paragraph straight into `Identity:` with no blank line, so the run is split after the last line closing with a full stop. **Two points, and they fail differently**: the round trip reads headings from the SOURCE and requires each in the BUILT page (52 on the old generator), and the absorption guard needs no rule shared with the generator at all — a description may not end in a section name (4 on the old one) |
| G | PV-193 | **PV-157's idiom has an eighth copy, and it now sits in `geo.internal.tileTextScale`.** The four lines PV-157 removed from seven sites — save `Units`, set `'points'`, read `Position`, put `Units` back — survive verbatim in the per-tile text-scale rule, which is the one place PV-157 measured as WORST: a tile of a `tiledlayout`, where the toggle flushes a pending relayout so the first axes READ keeps the stale rectangle (62.214 pt against 52.679, on a 0.02 relative bound) while its siblings get the new one. `geo.internal.axesRectPoints` is the one authority, returns the same quantity, and is non-mutating. **The swap is NOT a pure substitution and that is why this is its own row:** the toggle's relayout flush is a side effect, and label placement downstream may be depending on it, so removing it is a behaviour change that needs its own verdict rather than a free repair | ☑ **DONE, merged in #68 (e3a15d1).** `geo.internal.tileTextScale` reads through `geo.internal.axesRectPoints` and `geo.panel` settles the grid before filling, so the flush the toggle provided is no longer needed. Verified on `main`. Original note kept: ** Deliberately NOT taken inside the round that extracted the function — WORKFLOW_GUIDE Part 6b, a substantial change is not mixed with an unrelated repair, and that rule was learned again the hard way here: the first version of the extraction DID make this swap, and when a panel test came back red there was no way to tell which half caused it. The extraction was reverted to byte-for-byte and the test still failed, which is what proved the failure pre-existing. Take this alone, with PV-194's test as the instrument that judges it |
| G | PV-194 | **PV-164's cross-tile acceptance does not reproduce on CI: the bridge measured NONE, CI measures TWO.** `TestE4_panel/noLabelCollidesAcrossTiles` builds a [1 3] polar-stereographic panel and asserts zero overlapping label rectangles across tiles. The G.6 verdict round recorded the repair as taking that panel from *33 labels and 2 cross-tile collisions to 18 and none*, measured on the Windows bridge. On hosted Linux runners the same sources report **2 label pair(s) collide across tiles** — verified over four consecutive runs, and with the extraction that round also carried proven byte-for-byte behaviour-preserving, so the disagreement is between MACHINES and not between revisions. The mechanism is the obvious one and is worth stating rather than assuming: the test compares `geo.internal.textRects`, which are RENDERED text extents, and CI runs Software OpenGL headless while the bridge runs Windows — the same class as the `pull_request`-versus-`push` nondeterminism already recorded | ☑ **ANSWERED and CLOSED 29-Aug-2026 — by PV-198, which is the third reading this row asked someone to separate.** The disagreement was neither instrument error nor a tolerance: CI's text metrics make the end labels wide enough to overhang their own tile, the bridge's do not, and a label centred on its tick hangs half its width into the seam. The exact-zero criterion this row defended was right and was never loosened. Both tiers now read 0 on the same sources, which is also what discharged V17. Evidence R-059; the mechanism, its measurement and the reverted first attempt are recorded there and in PV-198 |
| G | PV-195 | **`geo.panel` never sets a page, so every tile dimension inherits MATLAB's DEFAULT figure size — and that is the root of the PV-194 tier split.** `panel.m:162` is `figH = figure('Color', 'w');` and nothing sizes it. `geo.export` and `geo.animate` both go through `geo.internal.figurePage`, the one page authority; `geo.panel` goes through nothing, so the tile rectangle every front derives from — the text scale, and `niceTicks`' `TargetCount` beside it — is a function of the host's default figure, which is not the same on Windows and on a headless Linux runner. **Measured, and the measurement is what proves it is the page and not the settle:** building the grid fully and calling `drawnow` before filling took the bridge from 29 labels to 27 and the minimum cross-tile margin from 22.695 pt to 33.177 pt, and left hosted CI at **exactly 2 colliding pairs, unchanged**. A settle fixes WHEN the rectangle is read; it cannot fix that the rectangle is a different size on the two machines. Adopt the page authority: `geo.panel` sizes its figure deterministically from rows, columns and a stated tile size before the layout is created, so a panel is the same figure everywhere. **BUT ITS PREDICTION ABOUT V17 IS REFUTED, measured 28-Aug.** This row expected a deterministic page to close the cross-tile collision. It would not have: the panel was rebuilt on the bridge with the figure created at 771, 560, 480, 420 and 360 px and every one gave **17 labels and 0 collisions**. Figure size is not the discriminator, so the page is a correctness item in its own right and NOT V17's fix - PV-198 is. Recording the refutation because a wrong hypothesis left standing costs the round that acts on it | ☐ **OPEN, and it is a DESIGN CHANGE needing a D-row, not a session's patch** — it alters the default figure size of every panel, and therefore every exported panel, so it wants Matthias's decision and a rebaselined figure census in its own round. It is also the honest close of PV-194: exact-zero is the right criterion (22.7 pt of margin, not a hairline), the derivation is now read at the right moment, and what remains is that the two tiers are drawing different-sized figures. **Until it lands, `TestE4_panel/noLabelCollidesAcrossTiles` is a genuine CI/MCP disagreement of the kind VALIDATION_GUIDE Part 8 says to record and run both of — not a flaky test and not a reason to loosen the assertion** |
| G | PV-196 | **The two most recent records are INVISIBLE to `ledger_sync`, so the evidence they hold cannot legally be cited — and this row had to be written around that to exist at all.** `RE_RECORD` (`tools/ledger_sync.py:89`) requires a heading of the form `## R-nnn <dash> Stage <letter>`: the literal word **Stage** followed by the stage letter. The entries numbered **054, 055 and 056** satisfy it. The entries numbered **057** ("The instrument round") and **058** ("G.6 verdicts") do not, so neither reaches the gate's `have` set, and Rule 5 rejects any Part 1.1 or Part 1.2 row citing them: *"cites [it], which has no entry in RECORDS.md"* — for records sitting in the file. Nothing had fired because nothing in the ledger cited either one; PV-171 cited the later of the two and the gate refused it immediately. **The demonstration is this row.** Written with the two identifiers spelled normally, it fails the gate itself, because a PV row lives in Part 1.2 and Rule 5 does not care that the citation appears inside a finding ABOUT the defect. They are therefore named by number here and not by identifier. Two consequences and the second is worse: a status row may not cite the evidence for the two most recent rounds, and Rule 2 — *a stage marked done that cites no records entry is a status with no evidence behind it* — **is unsatisfiable by either**, so the gate's strongest rule fails for exactly the rounds that most need it | ☑ **REPAIRED 29-Aug-2026.** R-057 and R-058 now carry `Stage G` in their headings, the form Appendix D's template already prescribes, so `RE_RECORD` sees them and the evidence they hold can be cited. No evidence text was changed. **Verified against the gate's own expression, not against a paraphrase of it**: both headings are invisible before and visible after, R-059 and R-006 stay visible, and Appendix D's own template line stays INVISIBLE, which is deliberate — a template is not evidence. **A second trap surfaced in the repair and belongs here**: rule 5 scans this section for the pattern `R-` followed by digits, so writing an EXAMPLE heading inside a ledger row coins a phantom citation — a placeholder of that shape reads as a citation of a record numbered zero, and CI refused this very row TWICE — first for the placeholders, then for the sentence explaining the placeholders, which quoted one. Spell the shape in prose; never write it as a literal here. The round that met this row from the other side is R-059: CI refused its first heading for the original reason |
| G | PV-197 | **`main` IS RED at the #68 merge commit, on a speed row that is new there.** `TestE1_map/theFrontCostsNoMoreThanTheElementsItCalls` — `geo.map` against the same four elements called by hand, N = 1 map — read **ratio 1.438 against a budget of 1.3 (expected 1)** on run 33167504252, with a per-repeat band of **1.265 .. 1.716 over 6 repeats, inner batch 1**, absolutes A 0.7084 s and B 0.4815 s, machine `glnxa64` / R2026a / **1 thread**. The row was GREEN on `main` at 4e25fa8 and is red at 7404aee, so it arrived with the merge. **Measured on the bridge at 7404aee: 3 runs, 3 passes.** Two readings and they are not yet separated. The row's own failure text argues for the machine — *"a spread this wide usually means the machine, not the code; a tight band means a real change"* — and a band of 1.265..1.716 on a **single-threaded** runner is exactly that shape. Against that, it is new, and #68 rewrote `geo.colorbar` substantially (291 lines: `Anchor`, `Reserved`, `Clearance`, `Deficit`, cap reservation), which `geo.map` calls as a front; if the front now does work its hand-built comparison does not, the ratio moves for a real reason and 1.438 is a 10.6% regression against the budget | **BASE RATE MEASURED 28-Aug, and it changes the reading: 1 red in 3 runs on identical `TestE1_map` sources.** Run 33167504252 red at 1.438; run 33168233247 green; run 33170551096 green — the last two on branches whose entire diff is `HANDOVER.md` and `tools/`, so `geo.map`, `geo.colorbar` and the test are byte-identical across all three. **The row is INTERMITTENT, not a step change**, which is what the wide band (1.265 .. 1.716 over 6 repeats) predicted and what the failure text itself said: *"a spread this wide usually means the machine, not the code"*. The #68-rewrote-`geo.colorbar` suspicion is not refuted, but it is no longer the leading reading: a real regression does not pass twice. **This is the PV-157 lesson arriving on time for once** — at this intermittency a single run is a coin toss dressed as evidence, and the base rate was measured before anything was diagnosed rather than after four wrong diagnoses. **It no longer blocks #69** — that PR changes one markdown file and cannot be judged green while the base it sits on is red. **Do not touch the budget:** §4.6, budgets are never raised, the code is fixed. **Establish the base rate first** — PV-157 was mis-diagnosed four consecutive times before anyone measured how often the symptom appears on its own, and one CI run against three bridge runs is not a measurement. Re-run the workflow on 7404aee unchanged, three times, and only then read the number; if it is intermittent the finding is the runner, and if it is steady the suspect is named above and is testable by timing `geo.colorbar` on both sides of the merge |
| G | PV-198 | **A tile's END longitude labels overhang into the seam and land on its neighbour's, and this is what V17 actually is.** A label is CENTRED on its tick, so at a tile's extreme edge half of it hangs past the axes, and two adjacent tiles point half-labels at each other across a compact tile gap. Hosted CI named the pairs: `'15W'`(tile 1) against `'75W'`(tile 2) by **1.22 pt** and the next by **0.48 pt**, both HORIZONTAL - the 39 pt in the same message is VERTICAL and means only that both sit on the bottom row. **This row is written from the repair.** The finding was first raised on the unmerged #71, which carries its own copy of it; the two must be reconciled when that branch rebases | ☑ **REPAIRED, and green on BOTH tiers at `f84cf28`** - bridge 621 + 0 + 4 = 625, hosted CI run 33200613189 609 + 0 + 16 = 625, all seven conditions each side. **This discharges V17.** `geo.graticule` justifies an end label inward instead of centring it AND re-reads the glyph block's support along the outward normal for the alignment it chose. The second half is the entire difference between this round and the reverted attempt: justifying ALONE halves the frame clearance on a slanted edge - measured on the polar tile, 0.0259729 centred against 0.0129272 justified, 3.94 pt of a 7.84 pt gap given away - which is how one red point became two. On a straight edge the correction is identically ZERO, so the V17 geometry is bit-identical to the version CI passed. The invariant is ANCHOR-RELATIVE and not XLim-relative, because the westernmost anchor sits 0.030047 data units OUTSIDE XLim and the obvious form is unachievable. `noMeridianLabelReachesPastItsOwnAnchor` (TestD2) asserts it, fault-injected in the same round: it reports `75W by 0.02531` on the centred tree and is silent on this one. The point that had never once passed on hosted CI now does, and `noMeridianLabelReachesPastItsOwnAnchor` ran on CI too - which is the separate confirmation that its premise builds on text metrics other than this machine's. R-059 |
| G | PV-199 | **A wiggle is a quantitative display and ships no key to read it by.** `geo.overlayTrack`'s own DESCRIPTION says it outright - *"a wiggle is a QUANTITATIVE display whose whole content is the amplitude"* - and then draws a ribbon whose height the reader has no way to convert into a number. GMT's `wiggle` has carried the answer since it was `pswiggle`: `-D<refpoint>+w<length>+l<label>`, a vertical bar of stated amplitude with its unit beside it, as in `-DjRM+w1000+lnT` for a 1000 nT reference. Without one a wiggle map is a picture of a shape; with one it is a measurement. Nothing else on the figure supplies it - `geo.colorbar` reads the COLOUR axis, which for the `"gradient"` style is the same quantity but for `"bicolor"` and `"line"` is not, and for amplitude it is never the right axis, because the ribbon's HEIGHT is the datum and not its hue | ☐ **OPEN, and the highest-value row of this group.** Note where it lands: GMT places this bar with the SAME reference-point-plus-justification-plus-offset grammar as its colour bar and its roses, so this is a CONSUMER of PV-168's anchor authority and not a fifth private placement rule. Built after PV-168 it is a short function; built before it, it is a sixth vocabulary |
| G | PV-200 | **The normal is left-handed, so a track that reverses direction flips the side the positive anomaly stands on.** `unitNormals` takes a LEFT-HAND normal from centred differences of the projected coordinates. Sound for one run - but it makes the positive side a function of the DIRECTION OF TRAVEL, and for this toolbox's own subject that is the wrong invariant: the ascending and descending arcs of one orbit run opposite ways, so an identical positive anomaly points east on one and west on the other, and a reader comparing two crossing arcs sees an asymmetry that is not in the data. GMT fixes the frame rather than the traverse. `-A<azimuth>` sets a **preferred positive azimuth** and the track-normal azimuths are *"flipped into the -90/+90 degree window centered on azimuth"*, so positive gravitates one way across a whole map however the platform was heading; `-I<azimuth>` overrides the track normal outright with a fixed direction | ☑ **REPAIRED 29-Aug-2026 under D-054, DEFAULT-ON, and it is a BREAKING change.** `unitNormals` now flips its normals into the -90/+90 degree window centred on `PositiveAzimuth`, GMT's `-A` rule, which is one dot product once the normal exists. Default **90 (east)**, because a near-polar ground track runs roughly north-south so its normal is roughly east-west and east is the side a reader expects positive on. **EMPTY restores the traverse-relative normal**, so a caller who wants the old behaviour can ask for it — and that escape hatch is also what makes the invariant falsifiable without editing the library: with EMPTY the two ribbons MUST disagree, so the metamorphic point cannot pass vacuously on a build where the flip did nothing. Measured: forward against reversed, 236 vertices each, **max difference exactly 0** with the flip and **1.115 without it**. The premise is built explicitly because it silently failed to build first time — drawn into ONE axes the second overlay replaces the first and the comparison is an object against itself, which passes whatever the code does. `-I` (override the normal outright) is NOT done and remains the row's second half |
| G | PV-201 | **Amplitude is tied to map units, not to paper length, so "1000 nT to the centimetre" cannot be asked for.** `Scale` is documented as *"Map units per observation unit"*, and `"auto"` makes the largest observation reach `ScaleFraction` (0.06) of the map DIAGONAL. GMT's `-Z` is data-units per **paper** unit - `-Z500` with `c`, `i` or `p` appended, 500 nT to the centimetre - so the ribbon has a physical height a reader can measure with a ruler, and two figures printed at different sizes or over different extents show the same anomaly at the same height. Here they do not: the same data at the same `Scale` draws a different physical amplitude whenever the map's extent changes, and under `"auto"` whenever the data's maximum does. **GMT's `-C` is NOT a gap and is recorded so it is not mistaken for one** - subtracting a centre value before plotting is calculation, D-034 gives calculation to shAnalysis, and its absence here is correct | ☐ **OPEN. Twin of PV-176 and PV-181**, the same defect in a third place: a physical quantity the code expresses internally and the caller cannot request in the unit that means anything. Take the three together or the toolbox grows three unit conventions; the shared repair is a length that carries its unit |
| G | PV-202 | **The jittery-normal failure is real here and nothing measures it.** GMT documents the trap in its own manual - *"Sometimes the (x, y) coordinates are not printed with enough significant digits, so the local perpendicular to the track swings around a lot"* - and its remedy is ADVICE, a suggestion that the reader filter their coordinates before plotting. `geo.overlayTrack` computes its normal from centred differences of projected coordinates and has the identical exposure. It guards the ANTIMERIDIAN case, where a jump longer than the run's median segment ends the run, but nothing looks at the angular scatter of consecutive normals, which is the observable that says a ribbon is standing on noise rather than on a heading. The quantity is one line, and the toolbox's own rules already say what to do with it: R3, measure the property from the data instead of assuming it; R4, report | ☐ **OPEN, and the one row here where this toolbox can end up AHEAD of GMT rather than level.** GMT names the trap and leaves it with the user; a measured angular scatter behind a documented warning identifier makes the figure say so itself. Cheap, self-contained, and its fault-injection fixture is a track with deliberately rounded coordinates |
| G | PV-203 | **The layout stopped following the page, and three reported symptoms were that one fact.** Reported from `g6_greenland`: the overall title gone, too large a gap under the bottom tiles, and the colour bar's label clipped. `makeRoomBelow` set `tl.Units` to `'points'`, shifted the layout, grew the figure - and left the units in points, so from that moment the layout was an ABSOLUTE rectangle that no longer followed the page. Measured on the five-tile panel: figure **1045.5 x 630 pt** with the layout still **771 x 454.5**, a fraction of `[0 0.08 0.74 0.72]` - 26% of the width dead on the right, 20% dead at the top. The title had not gone anywhere; it sits at the top of a layout that had stopped reaching the top of the page | ☑ **FIXED and MEASURED on the bridge.** The layout is put back on a FRACTION of the page it ends up on, scaled from the box it actually had rather than an assumed `[0 0 1 1]`; the figure resize stays last, for the `getpixelposition` reason the original comment measures. **RE-MEASURED 29-Aug against `main` AFTER #71 and #72**, because the original figures were taken on a base neither had landed on and no longer describe the tree: the width half of the report is already gone on `main` (`OuterPosition` width reads 1.0000 there), and what survives is the HEIGHT. `main` puts the layout's top edge at **1.0863** - **54.4 pt above a 630 pt page** - and the overall title sits at the top of that layout, which is why it read as GONE rather than as clipped. After: **[0 0.0795 1 0.9205], top edge exactly 1.0000**. `TestE4_panel/theSharedBarLeavesTheLayoutOnThePage` asserts the PAGE and not the numbers, because the box a correct layout takes moves with the tiles, the bar and the fonts while "a layout may not extend past its figure" does not; fault-injected, it reads 1.086258085279643 against `main` and is silent here. Superseded original reading, sound when made: `[0 0.08 0.74 0.72]` -> `[0 0.1053 1 0.8947]` |
| G | PV-204 | **The shared bar is anchored to the PAGE, not to the content, and its label axes is wider than the page.** What PV-203 did not fix, measured on the same panel afterwards. (1) The bar's rectangle is `[50 2 948 36.5]` - 2 pt off the bottom of the sheet, inside a strip reserved from 0 to 66.3 pt - so it sits on the page edge with nothing beneath it, which is why the label clips. (2) The label's parent axes measures **1264 pt wide in a 1045.5 pt page**: it overflows the sheet, so the text is cut whatever the bar does. (3) The visible gap has a third cause that is neither: a map tile's RECTANGLE reaches to 30.2 pt, but the plotted map ends far above that because tiles are letterboxed by aspect, so a strip measured from the layout box is measured from the wrong bottom - the reader sees the distance to the PLOTTED map | ◐ **(2) IS CLOSED — resolved by PV-203, not by a round of its own. Re-measured 29-Aug-2026 on `main` after #73.** The claim was that the label's parent axes measures 1264 pt wide in a 1045.5 pt page, so the text is cut whatever the bar does. It now measures **948 pt**, the label's box lands at x 506.7 .. 541.2 and y 2.9 .. 9.7, and **nothing is clipped on any side**. PV-203 put the layout back as a FRACTION of the page it ends up on, and the label axes followed it. The original figure was taken before that repair existed, which is why it no longer describes the tree — the third row this session whose numbers went stale under a repair to something else. **(1) AND (3) REMAIN, unchanged in substance.** (1) the bar's rectangle is still `[50 2 948 36.5]`, 2 pt off the bottom of the sheet with 2.91 pt of clearance under the label — cramped rather than clipped, and it wants the bar placed inside its strip, which is a PV-168 consumer. (3) the lowest tile's RECTANGLE bottom reads 31.1 pt while the bar's top reads 38.5 pt, so a strip measured from the layout box is measured from the wrong bottom. **One caution for whoever takes (3):** `geo.internal.plottedBox` is the right authority and already exists, but on this tile it returns the same width and height as the axes rectangle with the y shifted 12.6 pt, which is a pure translation and not the shrink letterboxing should give. Understand that before using its number — do not repeat this row's own mistake of carrying a measurement whose meaning was not checked |
| G | PV-205 | **A panel can only be a full rectangular grid, so the pyramid layout is unreachable.** `Layout` is `[rows cols]` and tiles are filled by `nexttile` in row-major order, so five tiles in `[2 3]` leave the hole at the END of the second row. The figure this replaced put TWO tiles on the top row CENTRED over THREE below - which is what says the top row is a different kind of thing. MATLAB can express it already: `nexttile(index, [rowspan colspan])` on a `[2 6]` grid seats the top pair at tiles 2 and 4 spanning two columns each and the bottom three at 1, 3 and 5, centring them exactly. What is missing is a way to SAY it - a per-tile seat, not a new layout engine | ☐ **OPEN.** Smallest sufficient shape: an optional `Tile` field on a spec element carrying an index and an optional span, defaulting to the current row-major fill so nothing existing moves. It INTERACTS with PV-171's shared-edge rule, which derives Row and Col from the fill order - a seated tile must report its real seat or interior tiles will suppress the wrong labels |
| G | PV-206 | **Every points-derived distance computed before `geo.frame` is delivered 3 to 7.5 percent short, because the frame changes the scale underneath it.** `geo.frame` widens `XLim` by a constant **8.16%** to seat its band, and `geo.map` draws Graticule before Frame (`map.m:286` before `map.m:293`), so this is the NORMAL path and not a hand-assembled edge case. `geo.graticule` has already converted its gap from points into data units against the OLD scale; the data coordinates do not move, the scale under them does. Measured on the polar tile: the code computes **8.09 pt** and the reader gets **7.48 pt**. Across figure widths 771, 560, 420, 330 and 240 px the widening is a constant 8.16% while the delivered fraction swings 92.45 to 96.93 percent — PV-164's finding 2 resurfacing, that the map is fitted by ASPECT RATIO so which direction binds decides how much scale survives. **What this erodes is PV-164's own invariant**: that floor was derived in POINTS because points is what the reader sees, and its band-clearance term is the part that keeps labels off the frame. No collision results — measured clearance stays positive everywhere — which is exactly why nothing caught it: it is a promise-versus-delivery defect, and every instrument on this board checks delivery against zero rather than against the promise | ☐ **OPEN, found 29-Aug-2026 while measuring PV-198 and recorded rather than folded into it.** PV-198's own decision is UNAFFECTED and safe in the right direction: it reads pre-frame `XLim`, post-frame is wider, so it justifies at least as often as needed and never less. **The repair is neither reordering nor a second pass** — those trade one order-dependence for another. The extent authority should set the final `XLim` ONCE, band included, before any element converts points to data, so the scale never moves under a consumer (R1: one authority for the fact *what is the axes scale*). Its regression point is the promise itself: the delivered gap in points equals the computed one, which no test asserts today |
| G | PV-207 | **An identical figure does not build to identical geometry within one session.** Found while proving the PV-168 colorbar conversion bit-identical. The SAME script - basemap, graticule, `geo.internal.plottedBox` - run three times in one MATLAB session returned plotted widths **406.8750, 406.8750 and 416.1750**: a **9.3 pt jump, 2.3% of the map**, with no input changed and no figure reused. It is not a first-call effect, which is what makes it hard: the change came between the SECOND and THIRD build. Every downstream length inherits it - the colour bar's own length is `Length * box(3)`, so the drawn bar moved 5.58 pt between runs of identical code | ☐ **OPEN, and it is a REPRODUCIBILITY row rather than a wrong-answer one.** Nothing on screen is incorrect; the same script simply does not draw the same figure twice, which quietly undermines any numeric expectation taken from a rendered geometry. It is also why the PV-168 colorbar point asserts the SIDE the bar lands on rather than its rectangle. **It nearly caused a false diagnosis in the round that found it**: the first A/B of the conversion measured the new code cold and the old code warm, showed differences up to 26.7 pt, and looked exactly like a regression. Three runs of unchanged code gave the base rate and the difference vanished - `VALIDATION_GUIDE` Part 4's rule, paid for again. Suspect the axes settling its aspect before a `drawnow` the first builds do not reach; measure before believing that |
| G | PV-208 | **`geo.internal.textRects` raises `MATLAB:gui:array:InvalidArrayShape` from a Surface it cannot build.** At `textRects.m:85`, reached through `geo.graticule > placeLabels > resolveCollisions`, when a graticule is drawn on a 700x460 figure inside the test harness: *Error creating or updating Surface - Error in value of property CData - Array is wrong shape or size*. The labels still place correctly, so nothing is visibly wrong | ☐ **OPEN.** It does not fire anywhere in the current suite, which is why the gate is green and why it went unseen; it surfaced only when a new point drew a graticule in that configuration. **The warning inventory would fail the gate on it**, so it is not cosmetic - it is a live identifier waiting for the first test that happens to reach it, and that test would look like it broke something itself. Whoever takes it should start at what CDATA is being handed and why the shape depends on the figure size |

#### Work order for the open PV rows

*Rewritten 29-Aug-2026, after #71 through #74 and decisions D-050 to
D-058. The previous version was stale in three ways at once, and this
is the section the board is navigated by, so it is replaced rather than
amended: it named PV-171 as "the one that unblocks V17" (V17 is
discharged and PV-171 shipped), it predated PV-192 through PV-206, and
it listed as Tier 3 seven rows whose decisions have since been taken.*

**Where the tree stands.** `main` is GREEN on both tiers at 2.0.624.
V17 is discharged. PV-171, PV-194, PV-196, PV-198 and PV-203 are
closed. **No row now blocks CI**, so the order below is about value and
not about unblocking.

**The dependencies. Everything not named here is independent.**

| This | needs | because |
|---|---|---|
| PV-177 | PV-176 | a derived pen is 0.1 x a width that must first be settable in points |
| PV-178 | PV-174 | ticks are redundant while the checkerboard is the only frame type |
| PV-169b | PV-168 | the obstacle register consumes the anchor rect authority |
| PV-172b | PV-169b | contour labels join the same register rather than a second one |
| PV-199 | PV-168 | the amplitude key is a CONSUMER of the grammar; built first it is a sixth vocabulary |
| PV-205 | PV-168 | free tile placement needs a way to SAY a position, which is the same grammar |
| PV-190b | PV-189 | the shared statistics ARE normalisation's offset and sigma |
| PV-186b | PV-165, PV-183 | the corner form needs a range authority, and oblique is what motivates it |
| PV-181, PV-201 | PV-176 | D-051 makes these one convention; taken apart they grow three |
| PV-188 | PV-187 | one repair to one line, seen from its two ends |
| PV-206 | PV-176 | the band's width in points is what the extent authority must reserve |

**1. Correctness first — these are wrong answers on screen today.**
PV-185b (`StandardParallel` accepted and silently ignored: a live R4
defect with a one-line symptom), PV-167 (`overlayVectors` ignores
cos(lat), high-latitude arrows about 2.2x too long), PV-165 (a dateline
window silently wrapped to the whole world, and a year axis accepted as
longitude - R3 and R4 together), PV-200 (sign convention, D-054
default-on, and it is a BREAKING change), PV-204(2) (the label axes
wider than the page - the cheapest of that row's three causes, and the
row says explicitly not to repair them as one).

**2. Tier 1c - no code, ride with any docs cycle already open.**
PV-169a (correct `avoidRectCollisions`' help to what is true),
PV-180a (the expired LIMITATIONS in `frame.m`; its reason died when
`clipToBoundary` arrived at PV-136).

**3. Tier 1 - independent, no decision needed, cheapest first.**
PV-192 (the generator drops `ERRORS` group headers - it has already
shipped one corrupted sentence into the manual), PV-176 (frame width in
points), PV-174 (plain / inside frame types), PV-170 (the ladder),
PV-175 (a/f/g levels), PV-179 (grid crosses), PV-182 (azimuthal
horizon), PV-173 (font authority), PV-189 (hillshade normalisation),
PV-190a (forward `ZFactor`), PV-187 + PV-188 together (HSV and signed
intensity), PV-186a.

**4. Unlocked by exactly one Tier 1 row.**
PV-177 (after PV-176), PV-178 (after PV-174), PV-190b (after PV-189),
PV-206 (after PV-176), PV-180b (after its own (a) half).

**5. Decided, and no longer waiting - these WERE Tier 3.**
D-050 releases PV-168, and then PV-169b, PV-172b, PV-199 and PV-205
behind it. D-051 releases PV-181 and PV-201, both riding on PV-176.
D-052 releases PV-195. D-053 releases PV-184 first, PV-183 only when a
figure asks, PV-186b after. D-055 releases PV-180b. **PV-168 is the
single highest-leverage row on the board**: four rows wait on it and
every future embellishment either consumes it or adds a vocabulary.

**6. Parked and watched, deliberately not closed.**
PV-191 (D-056 - parked at lowest priority; the row's job is to stop the
gap being rediscovered, and it carries the credit that geoMap is AHEAD
of GMT on multi-directional shading). PV-197 (intermittent: 1 red in 3
on identical sources, five consecutive green CI runs since - it needs a
RATE, not a fix, and treating one red run as a regression is what
mis-diagnosed it four times). PV-157 and PV-166 remain the two partials.

**7. Owed by this round's own decisions.**
D-058 wants its own round: `geo.version` as the single point of access,
the runner asserting patch equals suite size, and the one-time rebase
2.0.624 to 2.0.628. D-057 wants the `savepath` route in `geoMapSetup`.
Both are code, neither is a PV row, and neither blocks anything above.

### 1.3 Obligations register

*Standing rules with an owner and a closing condition (BEST_PRACTICE §6.4). Kept here because this is the file a later reader will actually open.*

| # | Obligation | Owner | Closes when |
|---|---|---|---|
| OB-1 | Every stage declares its execution tier in its first line. | implementing chat | never — standing |
| OB-2 | No number from this document is asserted in a test until the mirror has reproduced it. | implementing chat | never — standing |
| OB-3 | ~~The GSHHG reader carries `provenance = "unverified"`.~~ **CLOSED 15-Aug-2026** with V3. Real GSHHG binaries and Natural Earth shapefiles were read; `Provenance` now reads `"verified"` per format. | Stage C | — closed |
| OB-4 | Every speed budget carries the tag *predicted* until measured on the recorded baseline machine. | all stages | V5 discharged |
| OB-5 | Exemption register (Part 2.3.2) is re-read at each stage boundary; an exemption that has become false is a finding. | implementing chat | release |
| OB-6 | Decision log re-read triggers (Part 4) checked at each stage boundary. | implementing chat | release |
| OB-7 | v1 remains installed and runnable until Stage F, so defect probes stay reproducible. | Matthias | Stage F green |
| ~~**OB-7 is BROKEN**~~ | **MET, and it never was broken (PV-148, 22-Aug).** The v1 tree was not gone from the target machine; the test held a stale absolute path and looked one folder too deep. PV-129's diagnosis is **withdrawn**. Against the real tree: **17 of 18 probes reproduced, 0 refuted, 1 blocked** (F17, on O6), and **177 options, 0 unmapped** — V4 and V9 discharged by a run rather than by a record. Suite on the bridge: **516 + 0 + 0, nothing filtered.** | — | — closed |

---

## Part 2 — Binding rules

BEST_PRACTICE_v4 applies in full and is not restated here. This part records only the **geoMap-specific instantiation**: where the general rule needs a project-specific number, name or mechanism to be actionable.

### 2.1 Execution tier (BEST_PRACTICE §2.0)

**Declared in the first line of every session, never assumed.**

- **Tier A** — a live MATLAB session is reachable from the authoring chat (MCP), **and it runs over the very folder the deliverable is built from**. If the run is over a copy, it is Tier B with extra steps (§2.0). Under Tier A the in-session run is ground truth.
- **Tier B** — no interpreter in the authoring sandbox. Development is mirrored in Python, every asserted number pre-validated there, and **Matthias's run is the gate**.

**Tier A is available and was used on 14/15-Aug-2026.** The MATLAB MCP bridge reaches a live R2026a Update 4 session on the target machine (win64, Windows 11, 16 threads), and a Filesystem connector reaches `C:\Users\matth\Documents\MATLAB`. Together with `git` 2.55 and Git Credential Manager at system scope, that is the full loop: place, branch, commit, push. Debt **V6 discharged**.

**What Tier A does NOT give**, measured rather than assumed: `gh` is not installed, so a pull request cannot be opened through the API from here. A push prints the create-PR URL and a human clicks it. Extracting the credential-manager token to do it unattended is not an option — a credential is not Claude's to handle. The gap is one click per round.

**The mirror survives promotion to Tier A** (§2.3). It found four wrong numbers in this document before any MATLAB existed; it keeps that job.

**The mirror survives promotion to Tier A** (§2.3). It is the pre-validation instrument, not a fallback. Under Tier A it keeps that role and loses only its role as the last word.

### 2.2 The mirror (BEST_PRACTICE §2.2, §2.3)

The mirror is a **shipped deliverable**, not a scratch pad. It lives at `mirror/geomap_mirror/` as a Python package, with the same documentation discipline as MATLAB code.

| Rule | geoMap form |
|---|---|
| One owner per kernel | Exactly one Python implementation of each kernel. `mirror/geomap_mirror/projections.py` owns all 16 forward and inverse; nothing else re-derives them. A stage that needs a projection **imports** it. |
| Import, never re-derive | Stage prompts say "import from the mirror"; a stage that re-derives a mirrored kernel has introduced drift and the review rejects it. |
| Arithmetic changes in the same round | A change to shipped MATLAB arithmetic or operation order changes the mirror in the same round. A standing mirror test checks the mirror still reproduces the properties its originating work measured. |
| Target is right by definition | Where MATLAB and the mirror disagree, MATLAB is right. The mirror's job is to find the disagreement, not to win it. |
| Record what the mirror cannot see | `mirror/LIMITS.md`, maintained per stage. Known entries seeded in Stage 0: MATLAB drops trailing singleton dimensions where NumPy does not; graphics behaviour is entirely invisible to the mirror; `griddedInterpolant` extrapolation semantics differ from `scipy`'s; speed ratios transfer only when both sides scale alike (§3.4.8). |
| Target-only measurements documented at the site | Where a number can only be measured in MATLAB (graphics timings, `timeit` overhead, renderer behaviour), say so **in the help text of the thing it justifies**, with the numbers, the bands and the approaches that failed — plus the procedure for re-deriving it. |
| Scratch probes are not kept | A probe duplicating a shipped fixture is deleted the day it is written. What gets kept is the procedure. |
| Superseded scripts are frozen, not rewritten | A superseded verification script stays as the record of its own round. |

**Transfer manifest (§2.2.3).** Every Tier-B round ships the whole tree as one artefact with `MANIFEST.txt`: every path, its line count, its SHA-256. `rungeoMapTests` verifies the tree against the manifest **before running anything** and reports missing, truncated or altered files in its own words at the top of the log. Under Tier A the manifest is still generated; it then guards only the download.

### 2.3 Test categories (BEST_PRACTICE §3.3)

Revision 1.1's three tiers (`contract` / `numeric` / `speed`) are **withdrawn**. They collapsed four distinct categories into `numeric` and had no category at all for vectorisation or metamorphic properties — the two cheapest reference tests in an array language, and the two most often assumed.

#### 2.3.1 The seven categories

| Tag | Asserts | geoMap examples |
|---|---|---|
| `contract` | The promises in the help text: output shapes and types, argument rejection with the **documented** identifier and only that one, determinism where promised, error messages naming the offending field. | Every documented `geo:*:*` identifier fires; NaN-as-gap propagates; row/column orientation preserved. |
| `reference` | Agreement with an outside authority — see the oracle register (Part 3). | `geo.project` against `pyproj`; the shapefile reader against a real Natural Earth file; conservative regrid against `cdo remapcon`. |
| `precision` | The numerical claim, with an explicit tolerance **and a comment saying where the tolerance came from**. | Round-trip ≤ 1e-9°; equal-area integral ≤ 1e-3 relative; mass closure at the floor V7 measures. |
| `speed` | A **relative** budget against a recorded baseline on the same machine (§2.4). | `cost(mollweide)/cost(equirectangular)`; `cost(unproject)/cost(project)`; `cost(geo.map)/cost(geo.basemap)`. |
| `robustness` | Behaviour at and beyond the edge of validity: degeneracy **constructed from the algebra**, conditioning, boundary and empty inputs, non-finite propagation, reproducibility under worker count. | Conic with `p1 = -p2` (cone constant exactly 0); azimuthal at the exact antipode; single-row grid; all-NaN source; regrid identical under 1, 2, 4 workers. |
| `vectorisation` | A batched call equals the same inputs one at a time. | `geo.project` on a 1000-element array equals 1000 scalar calls, bitwise. Same for `hillshade` rows, `quantile`, `colormaps("truecolor")`. |
| `metamorphic` | Invariance and equivariance **through the public API**, each stating whether the expectation is bitwise or eps-level and why. | `project(lon+Δ, lat, crs(lon0+Δ)) == project(lon, lat, crs(lon0))`; regrid split/merge; `quantile` permutation invariance; `hillshade` E–W mirror symmetry; `splitAntimeridian` idempotence. |

Two **cross-cutting tags**, not categories: `diagnostics` (does every measured number reach the report — §5.3) and `provenance` (does every result carry the metadata saying where it came from — §4.2).

#### 2.3.2 Counting and exemptions

**Count them mechanically, per unit.** The Stage 0 audit reports, for every public function, which of the seven categories its suite ships. An audit that asked this question for the first time in one source project found 46 of 81 functions short of at least one category **after nine green runs** — the count is not optional bookkeeping.

**An exemption is a claim that the test is impossible, not that it is inconvenient.** Exemptions live in `tests/EXEMPTIONS.md`, one row per function per category, each with a reason. Mechanically enforced: **`contract` may not be exempted for any function that validates its arguments** — argument validation runs before the body, so a rejected call is refutable in microseconds no matter how expensive a successful one is.

Exemptions expected to be legitimate, seeded in Stage 0 and re-read at every stage boundary (OB-5):

| Function class | Category | Reason |
|---|---|---|
| L3 graphics elements | `vectorisation` | There is no batched form; each call draws into one axes. |
| L3/L4 graphics | `precision` | The claim is geometric, asserted under `contract` with `TolGeom`; there is no numerical claim of its own. |
| `geo.cache` | `metamorphic` | Its observable is a hit/miss, which has no invariance to state. |
| `geo.export` | `reference` | No external authority certifies a PDF's byte content; the page-box measurement is the contract. |

Anything not in that table and not shipped is a gap, not an exemption.

### 2.4 Speed doctrine (BEST_PRACTICE §3.4) — geoMap instantiation

Revision 1.1's 19 absolute budgets (`≤ 150 ms`, `≤ 3 s`, …) are **withdrawn in full**. §3.4.1: an absolute figure with no baseline cannot detect the change it was written for; one source project shipped a **1.30× regression** behind an absolute benchmark, and a sub-millisecond absolute row swung **6.8× across three runs on untouched code**.

#### 2.4.1 The shared timing helper — before the first budget

`GeoMapTestCase.assertRatioBudget(fcnA, fcnB, budget, expected, label)` is **the only** timing instrument in the project. Eleven near-copies of a local median helper in one source project meant thirteen places for the next repair to be applied twelve times. This is why the harness is Stage 0 and not Stage F: **no budget may be written before its instrument exists.**

It does all of this, and nothing in a test does any of it by hand:

1. One untimed warm-up call per point.
2. **Both points timed inside one repeat**, never point A to completion then point B — that puts them in different windows and everything that drifts across a window lands entirely on the later one. Measured in a source project: a ratio read **8.298 inside the full runner against 4.81 / 5.11 / 5.34 / 5.43 / 5.54 for the same binary run alone, five times out of five**, against a budget of 8.
3. **Rotation** of which point is timed first, because a fixed order leaves a small, always-identically-signed bias. Repeat count is a multiple of the number of points.
4. **15 repeats** (measured spread over 10 trials: 5 → 31.2%, 9 → 14.0%, 15 → 10.2%, 21 → 4.4%).
5. The statistic formed **per repeat**, then the **median of those** — never a ratio of medians.
6. Failure message quotes the per-repeat `min .. max` band, so the next reader can tell a regression from a machine having a bad minute.
7. Returns a report record (§2.6.3) carrying the ratio, the band, both absolutes, and the machine tag — **so an assertion cannot exist without something to log.**

**A threshold does not move as part of an instrument repair.** If the honest instrument reads differently, that difference is a finding recorded with its measurement, never absorbed by widening the budget.

#### 2.4.2 Choosing the pair

The stable shape is **two sides doing the same work on the same arrays** (§3.4.3) — a dispatch layer against the kernel it dispatches to. Those sit in one memory regime by construction. Checks before any budget is written:

- **Same memory regime.** One source budget moved 6.751 → 9.380 between two runs of byte-identical code because its points were 3.1 MiB and 12.5 MiB, straddling L3. Check the footprint first.
- **Fixed cost must not dominate a growth budget.** Solve `f + v` and `f + 4v` from two points; if `f` is larger, the ratio is measuring call overhead. One ladder *passed* at 0.95× and 1.08× where linear predicts 2.00×, because 99% of the small point was the call.
- **Below ~1 ms you are timing the timer** — inner batch, not more repeats.
- **The measurement point is part of the budget** (§3.4.9). State N beside the budget, with the expected value, so the margin is visible without re-derivation.
- **Cross-language ratios transfer only when both sides scale alike** (§3.4.8), and the direction is not predictable. Mirror-measured ratios set MATLAB budgets **several times away in whichever direction failure would hurt**, and the mirror figure is quoted in the test as prediction, not as authority.

#### 2.4.3 The geoMap budget table

Every budget is a ratio. `N` is stated; `expected` is the mirror's prediction (or, after V5 is discharged, the recorded baseline); `budget` sits several times clear of it in the direction failure would hurt.

| Stage | Ratio asserted | N | Expected | Budget | Note |
|---|---|---|---|---|---|
| A | `wrapLongitude` / `mod(x,360)` | 1e7 | ~2 | 5 | Same array, same regime; it *is* a mod plus an offset. |
| A | `splitAntimeridian` / `diff`+`find` scan | 1e6 | ~6 | 15 | |
| A | `geo.grid` at 4× elements / at 1× | 4321×2161 | ~1.0 | 1.5 | The claim is that validation cost does **not** depend on `numel(Z)`; fixed-cost dominance is the assertion, not a flaw. Inner batch. |
| A | `splitTracks` / `diff`+`find` scan | 1e6 | ~8 | 20 | |
| B | `project(P)` / `project(equirectangular)` | 1e6 | mercator ~3, mollweide ~30, winkeltripel ~15, conic ~6 | 3× expected, per projection | One table row per projection, each written out in the test. |
| B | `unproject(P)` / `project(P)` | 1e6 | closed forms ~2 | 6 | Same arrays both sides — the stable shape. |
| B | `unproject(winkeltripel)` / `project(winkeltripel)` | 1e6 | ~8 (2-D Newton) | 25 | Separate row: different algorithm class. |
| B | `unproject(robinson)` / `project(robinson)` | 1e6 | ~1.5 | 5 | Both are table interpolations. |
| B | `regrid` conservative / bilinear | 2161×4321 → 181×361 | ~20 | 60 | |
| B | `regrid` bilinear at 4× target / at 1× | ditto | ~4 | 6 | Growth budget: measure and subtract the fixed term first. |
| B | `hillshade` / one `conv2` 3×3 on the same array | 2161×4321 | ~8 | 20 | |
| B | `hillshade` multi / single | ditto | ~4 | 6 | Guards the 4-azimuth blend, not the kernel. |
| B | `quantile` / `sort` on the same array | 1e7 | ~1.3 | 2.5 | It *is* a sort plus indexing; a ratio far above 2.5 means a copy was introduced. |
| B | `colormaps("truecolor")` with `Shade` / without | 2161×4321 | ~1.4 | 2.5 | §5.5: the claim is that shading is marginal — assert against what it is marginal to. |
| C | reader / bare `fread` of the same byte count | fixture | ~4 | 12 | |
| C | cache cold / warm | fixture | ≥ 50 | **≥ 10** | Direction reversed: this budget asserts a *speedup*. |
| D | `basemap` / bare `surf` of the same grid | 181×361 | ~4 | 12 | Graphics — weaker evidence, see below. |
| D | each element / `basemap` | ditto | ≤ 0.15 | 0.4 | Marginal cost of an element against the map it decorates. |
| E | `geo.map` / `geo.basemap` | ditto | ~2.5 | 5 | §5.5 again: the front's orchestration overhead against the engine. |

**Graphics budgets are weaker evidence and are marked so in their own tests.** Rendering timings depend on renderer, display, and figure visibility. They are tagged `speed` and additionally `weak`; the runner reports them separately; a red graphics budget opens an investigation, it does not block a release on its own.

**Do not compare per-suite seconds across rounds of different colour** (§3.4 closing note). A failing verification makes the framework build a diagnostic, resolve a stack and format links, which is not free.

### 2.5 Warnings are a gate (BEST_PRACTICE §4.8)

**Exactly one warning identifier may appear in a clean run's inventory: `geo:internal:testProbe`.** Any other identifier is new and fails the gate. This needs no allow-list to maintain, which is the point.

Consequences for geoMap, all of which bite immediately because v1 warned liberally:

- Tests that provoke `geo:basemap:MaskCoversEverythingOrNothing`, `geo:basemap:MaskThresholdOutOfRange`, `geo:scalebar:ScaleVaries`, `geo:splitTracks:TracksDropped` or `geo:readCoastline:TruncatedFile` **turn that identifier off for the duration with a cleanup-based restore**, so a failing assertion cannot leave warning state altered for later suites.
- Do **not** silence an identifier where it cannot fire; an unnecessary suppression teaches the next reader that the identifier is unavoidable.
- Reuse a documented identifier rather than coining a test-only one. `geo:internal:testProbe` is the single exception and exists precisely so the gate has something to see.
- **A warning-free assertion is about all warnings, not the one you mean.** Silence the neighbours explicitly, then assert.
- **State-changing REPL experiments carry the same cleanup obligation as tests.** A snippet that disables warnings and crashes before its restore leaves the interpreter's warning state off globally; in one source project six unrelated suites then failed their warning assertions at once. Diagnostic rule earned there: *a cluster of unrelated failures sharing one symptom is session state, not code* — check the state before reading a single diff.

### 2.6 The green gate

#### 2.6.1 Definition

**A green gate means: zero failures AND every suite loaded AND no new warning identifier AND no speed budget exceeded AND the manifest verified AND the static audit exited zero.** Not "the number went up."

#### 2.6.2 The runner

One project runner, `tests/rungeoMapTests.m`, and **its count is authoritative**. Never MATLAB's directory-discovery entry point directly. Its log records: manifest verification result; which files loaded; pass / fail / incomplete per suite; per-suite seconds; the warning inventory by identifier; every speed record with its ratio and band; the category-coverage table.

**Read the log, not the pass count.**

#### 2.6.3 A passing test must leave the number it checked (§5.3)

An assertion that passes leaves no trace, so a report goes silent about exactly the measurements that went well. `GeoMapTestCase` provides `verifyAndRecord(actual, bound, label, units)`, which **qualifies the bound and returns the report record**, so an assertion cannot exist without something to log. A new record type is not a diagnostic until the report has a **section** for it.

#### 2.6.4 Predicted test count (§5.2)

Every round states its predicted point count **before** the run, reconciled three ways: tag sums, per-class sums, and pass-plus-skip. Per suite, **declared vs executed**: a grep for the test-function pattern minus the entry point must equal the executed count exactly.

The prediction exists because **a suite that silently fails to load is indistinguishable from a green run by the pass count alone.**

> **The prediction is a disposable per-round instrument. It is never written into this document and no test asserts a hardcoded total.**

### 2.7 Code rules

BEST_PRACTICE Part 4 applies in full. geoMap-specific instantiation:

| Rule | geoMap form |
|---|---|
| One authority per fact | Version string: `Contents.m` only; `README`, `geoMap.prj`, `CHANGELOG`, the HTML landing page and `info.xml` are **checked against it** by the audit, never independently maintained. The z-stack: `geo.internal.zstack` only. Projection domains: `crs.Domain` only. Colormap tables: `geo.colormaps` only. |
| One name per thing, no aliases | A renamed function has one name; the old one is deleted and the rename declared breaking. **Error identifiers are names and are not exempt** — no identifier may have a deprecated twin. |
| Consumers read fields | Nothing recovers a fact by taking a substring of a composed value. Cache keys are structs, not concatenated strings parsed back apart. |
| Metadata travels with the data | `geo.grid` carries its source and units; `geo.readCoastline` returns `meta` with source, format and **`provenance`** (`verified` \| `unverified`); `crs` carries `Radius` and model. Test for this: *if two objects from different sources were combined by mistake, would anything notice?* |
| Measured, never declared | `IsGlobalLon` is measured from the coordinate vector, never inferred from a name. A diagnostic message is a claim about the world too: derive skip and warning text from what the run actually holds. |
| Refuse / report / proceed — never degrade silently | See D-006 for the scalebar case, which this rule changed. |
| Argument validation | MATLAB `arguments` blocks only, never an ad-hoc parser object. Public name/value options resolve case-insensitively with **partial matching off**; internal struct field access is case-sensitive. |
| No printing from library code | All diagnostics through `geo.internal.log`; verbosity through `geo.internal.verbosity`. No bare `disp`/`fprintf` in `+geo`. |
| Function length | No function over ~400 lines without a written justification **in this handover**. See D-003. |
| Error identifiers | `geo:<function>:<Reason>`. **The documented identifier must equal the raised one, enforced statically by the audit**, not only by tests. |
| Validated defaults | A default changes only the allowed way: measured, then decided, then frozen — with the old behaviour left reachable and every acceptance criterion rebaselined **in the same change**. |
| Guards | A guard is not a fix (§F4). Where a cycle or a defect can be removed, remove it; a guard that hides it is worse than the failure it replaces because it looks like progress. |

### 2.8 Documentation (BEST_PRACTICE §6.8)

**Documentation is a deliverable and is verified like one. Write it in the same prompt as the code.**

#### 2.8.1 Help-text template — binding, and machine-parsed

Revision 1.1's template is superseded: it lacked the ACCURACY block and did not group identifiers by cause.

```matlab
function [out1, out2] = name(in1, in2, options)
%GEO.NAME  One-sentence purpose line, ending in a period.
%
%   SYNTAX
%     OUT1 = GEO.NAME(IN1, IN2)
%     [OUT1, OUT2] = GEO.NAME(..., Name, Value)
%
%   DESCRIPTION
%     Motivated: why this exists and why it works this way, with the
%     measured numbers backing any claim it makes. Not a restatement of
%     the syntax.
%
%   INPUTS
%     in1   (1,:) double   Degrees East. Description.
%     in2   (1,1) struct   geo.crs struct (see GEO.CRS).
%
%   OUTPUTS
%     out1  (M,N) double   Earth radii. Description.
%     out2  (1,1) struct   Fields: Alpha (1,1) double, ...; every field
%                          named, typed, dimensioned, described.
%
%   OPTIONS
%     Option1   (1,1) double   [default]   Description.
%
%   ACCURACY
%     What this function's numerical claim is, what it was measured
%     against, and the tolerance achieved. Name the oracle by its
%     register id (Part 3 of the handover). Where a measurement could
%     only be taken in MATLAB, say so and give the procedure for
%     re-deriving it.
%
%   ERRORS
%     Grouped by cause, not listed flat:
%     Input geometry:
%       geo:name:SizeMismatch      - when ...
%       geo:name:NonMonotonic      - when ...
%     Projection domain:
%       geo:name:OutOfDomain       - when ...
%
%   EXAMPLE
%     crs = geo.crs("mollweide");
%     ...runnable lines, which the doc build extracts and lints...
%
%   LIMITATIONS
%     Model assumptions, known quirks, what this function cannot do.
%
%   See also GEO.CRS, GEO.PROJECT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | <dd-Mmm-yyyy HH:MM local> | <model name/version>
%   Reviewed by a human before release. Updates append below this line.
```

The section headers are fixed because the Stage F doc builder parses them. The audit reads **the whole block**, not the first line — one source project's two gates shared a blind spot for different reasons, one because its pattern disallowed a dot and one because it read only the first line.

#### 2.8.2 Documentation sync gate

**Every change ships its documentation in the same change — all surfaces, every time.** The audit cross-reads help text, the generated HTML, the guide, `README`, `CHANGELOG` and `Contents.m`, and fails on any disagreement. It runs on a **fresh mirror after the documentation rebuild**, never before it: a gate that reads yesterday's build approves yesterday's docs.

**Count completeness in the built artefact, not in the pipeline that feeds it** (§F1). One source project parsed input descriptions into its data model for years while the renderer never read the field, and every audit stayed green because there was no text to disagree with. The Stage F builder therefore reports *arguments documented / arguments rendered*, counted in the emitted HTML.

**Every example in the help and the guide is code**: extracted and linted at build time. An example that stops running fails the build, not the reader.

**A generated manual is verified by rasterising it and looking**, never by the absence of an exception.

### 2.9 Instruments (BEST_PRACTICE §F3, §5.8)

- **No count, structure or coverage claim from an instrument written in the same session as the change it checks** — unless the instrument has been shown to fail on a known defect. Otherwise mark the claim provisional **in writing**.
- **Every audit check ships a fault-injection self-test in the same round**: it fires on a broken tree and is silent on a healthy one. A check without a fixture proving it fires is not a check.
- **The second gate must read something the first does not.**
- **Prove a mutator on a scratch copy and read the applied diff before pointing it at the tree.** A help-text migration over 94 files in one source project produced three defects, every one found by reading the diff and none by any check. One case form is not enough: a lowercase-only rename pass left the old name in every uppercase header and in one camel-case hook.
- **A one-shot mutator is not shipped.**
- **An "independent" check copied from the code under test is not independent.**

### 2.10 Diagnosis order (BEST_PRACTICE §5.45)

When a number is wrong: **configuration, then criterion, then code** — cheapest repair first.

1. **Configuration**: replay the exact frozen script, never a recollection of it. In one source project a paraphrased mask halved a validated trend (+0.71 against +1.41) and an hour went into hunting a code regression that did not exist.
2. **Criterion**: re-derive it against an external authority. A criterion is *corrected*, never widened until it passes — a criterion loosened until green is an instrument destroyed in place.
3. **Code**: last.

And **never loosen a tolerance to make a test pass — that is a finding** (§4.6). Decompose the residual into its physical contributors first.

### 2.11 Data-derived numbers carry their span (BEST_PRACTICE §3.05)

Any number derived from a dataset is written **with the span of the data it came from**, and the derivation is re-run when the span grows. For geoMap this binds: colormap percentile defaults derived from example fields; the hillshade `ZFactor="auto"` median-slope rule; any acceptance figure in the Stage F GRACE scenario.

---

## Part 3 — Oracle register (BEST_PRACTICE §3.2)

> **If you cannot name what this will be checked against that was not built here, the prompt is not ready.**

Gaps show as empty rows rather than as an absence nobody notices. **A stage may not begin with an unfilled oracle row in its scope.**

| id | Oracle | Type | Certifies | Consumed by | Status |
|---|---|---|---|---|---|
| **O1** | Snyder (1987), *Map Projections — A Working Manual*, USGS PP1395, numerical examples appendix | Published worked examples | Forward projection point values for mercator, polar stereographic, LCC, albers, azimuthal family | Stage B `reference` | ☑ **13-Aug-2026**: LCC point (0.2966785 / 0.2462112) and Mercator y(35°) confirmed exactly; polar stereographic and the LCC cone constant refuted (C-017, C-019) |
| **O2** | Snyder (1993), *Flattening the Earth* | Published table / formula | The Robinson table itself; the Hammer equal-area modification | Stage B `reference` | ☑ **FILLED for the Robinson half — found 22-Aug-2026 by `oracle_sync.py` on its first run, and it had been filled since Stage B.** `mirror/acceptance.json` carries two frozen criteria whose `source` is this row: the X entries at lat 35 and lat 85. Both refuted the handover's quoted values (PV-005) and the corrected nodes are what the PCHIP reproduces — measured at exactly **0** against a 1e-12 bound. **The Hammer half is NOT filled**, and the row stays narrow about that: the equal-area property is certified by the analytic invariant O3, not by this text. |
| **O3** | Analytic limits and invariants | Mathematics | Equal-area: projected area integral = 4π. Conformal: h = k, ω = 0. Conic: k = 1 on both standard parallels. Mercator: k = sec φ. | Stage B `precision`, `metamorphic` | ☑ **13-Aug-2026**: all confirmed at 5e-9 … 9.4e-8 against the handover's 1e-6 tolerances — safe, with ~10× headroom |
| **O4** | `pyproj` **3.7.2** / PROJ **9.5.1** (independent implementation, in the mirror) | Second toolkit | **All 16 projections, forward and inverse**, over dense in-domain samples | Stage 0 pre-validation, Stage B `reference` | ☑ **13-Aug-2026, live.** 15 of 16 agree to ≤ 6e-13; Robinson to 8.9e-4 only (limit L5). Configured on an authalic-radius sphere with a same-sphere geographic source CRS — **not** EPSG:4326, which would insert an ellipsoid→sphere datum shift (PV-002 method note) |
| **O5** | Natural Earth `.shp` (real third-party file) | Real data file | Shapefile reader against a file this project did not write | Stage C `reference` | ☑ **15-Aug-2026.** `ne_10m_coastline.shp` 410 957 pts / 4 133 parts; `ne_10m_ocean.shp` 446 789 / 6 822. Coordinates exact as IEEE doubles (ISEQUAL, not a tolerance) |
| **O6** | GSHHG binary `.b`, any resolution (real file) | Real data file | GSHHG reader — **the only thing that can discharge V3** | Stage C `reference` | ☑ **15-Aug-2026, V3 DISCHARGED.** Five resolutions available; crude and intermediate checked. F17 pole closure exact at −90. Microdegree residual 2.98e-8 |
| **O7** | `gdalwarp -r average` / `gdaldem`, through `mirror/geomap_mirror/gdal_oracle.py` | Second toolkit | **Bilinear and nearest resampling only.** Not mass closure — see O13 | Stage 0 mirror, Stage B `reference` | ☑ **22-Aug-2026, and the row was wrong until this date.** It also named `gdalwarp -r average`, which cannot certify this claim: it takes an unweighted mean of the source centres in a target cell, and on a geographic grid the cell area goes as cos φ, so that is not the cell integral and does not conserve mass away from the equator. `gdal_oracle.py` said so in its header and Part 3 never absorbed it. **The repair is a SPLIT, not a rewording.** This row bundled two claims with different evidence, which is the one-fact-two-definitions shape inside a single table cell: what `gdalwarp` certifies is now this row, and mass closure is O13. A row whose `Certifies` column carries two claims can be half true, and a half-true row reads as a whole-true one. |
| **O8** | `gdaldem hillshade` (Horn) | Second toolkit | Horn gradient hillshade on a known DEM tile | Stage 0 mirror, Stage B `reference` | ☑ **FILLED — and it had been filled for days while this row said otherwise (22-Aug-2026).** `mirror/geomap_mirror/gdal_oracle.py` exists to fill it and CI proves the route against an analytically known plane before anything cites it. Caveat, from the module rather than invented here: `gdaldem hillshade` emits **uint8**, so it certifies to ~1/254 and no finer; `slope` and `aspect` are Float32 and carry the precision |
| **O9** | ETOPO 2022, 60 and 30 arc-second, BOTH the ice-surface and bedrock variants | Real data | `geo.readGrid` NetCDF path, window and stride selection; regrid at production size | Stage C `reference`, Stage D.0 | ☑ **16-Aug-2026, FILLED.** Dimension order (lon,lat) read from the file; cell-centred origin and span exact to **0**; EGM2008 vertical datum recorded. `.nc` and `.tif` of one tile disagree on row order — NCO flipped latitude |
| **O10** | MATLAB built-in `topo.mat` (`coast.mat` **absent from R2026a**) | Shipped reference data | Builtin grid path; the 0–359 longitude convention case | Stage C `reference`, Stage D.0 | ☑ **16-Aug-2026, FILLED for `topo.mat`.** Axes derived from `topolatlim`/`topolonlim` and the array size, not the legend's corner; four named places land correctly. `coast.mat` does not ship with R2026a, so that half stays open rather than pretended |
| **O13** | `cdo remapcon`, or ESMF / `xESMF` | Second toolkit | **Conservative regrid weights and mass closure.** Split out of O7 on 22-Aug-2026, because `gdalwarp -r average` takes an *unweighted* mean of the source centres in a target cell and on a geographic grid cell area goes as cos(phi) — so it is not the cell integral and does not conserve mass away from the equator | Stage B `reference`, `precision` | ☐ Debt **V10**. Until it is filled, mass closure rests on the analytic invariant (O3-class) and on the split/merge metamorphic property — both real, both **narrower** than O7 used to imply. Measured today: 2.60e-14 relative against a 1e-13 bound |
| **O14** | NASA Blue Marble Next Generation, one monthly tile | Real third-party file | The RGB backdrop path: an image read, reprojected and drawn without consuming the data's colour scale | Stage G.1 `reference` | ☑ **Confirmed 24-Aug-2026** (bridge, main `9f00621`): the real-product points ran against `E:\DATAPOOL\Borders` and passed inside the 598 + 0 + 0 all-green run — zero filters, inventory empty |
| **O15** | A GeoTIFF with a known geotransform | Real third-party file | `geo.readGrid`'s deferred `.tif` branch: origin, step and row order read from the file rather than assumed | Stage G.1 `reference` | ☑ **Confirmed 24-Aug-2026** (bridge, main `9f00621`): the real-product points ran against `E:\DATAPOOL\Borders` and passed inside the 598 + 0 + 0 all-green run — zero filters, inventory empty |
| **O16** | An `shAnalysis` synthesis, evaluated independently at a handful of points | Prior implementation + analytic | That a field crossing the toolbox boundary lands where it claims: latitude convention, longitude registration and units survive the trip | Stage G.2 `reference` | ☐ Package G.2, debt **V13**. Data is present at `E:\DATAPOOL\GravityField\series\itsg\monthly`. **CITED-NOT-CONSUMED** in `tests/TestA2_structs.m` (the `bridgePayload` helper's comment): the citation explains why that fixture is LITERAL — only `shAnalysis` may author an `shAnalysis` fixture — and consumes nothing; the oracle itself remains the machine fill |
| **O17** | `grdtrack` on an analytically known surface | Second toolkit | `geo.sample`: the value read under a track equals the surface's own value there | Stage G.3 `reference` | ☑ **Confirmed 24-Aug-2026** (R-043): `grdtrack -nl` vs the mirror's own bilinear agrees at 3.7e-8 — the float32 level GMT stores grids at — after the first run caught grdtrack's BICUBIC default sitting closer to the closed form than the bilinear expectation. `-nl` is the recorded oracle configuration. MATLAB side consumes the mirror keys (TestB2); the verify runs wherever GMT lives |
| **O18** | The written animation file, read back | Analytic invariant | Frame count, duration and pixel dimensions equal what was asked for | Stage G.4a `contract` | ☑ **Confirmed 24-Aug-2026** (R-044): TestE5 reads every container back with MATLAB's own readers — GIF frame count, dimensions and centisecond delay; AVI frames, size and rate; MP4 on the measured-profile arm — and the page route makes the dimensions equal the ask by construction (D-036) |
| **O19** | Solid-body rotation | Analytic invariant | `geo.particles`: every tracer returns to its start after exactly one period, and the closure error is the integrator's order, not the projection's | Stage G.4b `precision` | ☑ **Confirmed 25-Aug-2026** (R-047, D-039): closure 5.3e-3 deg over one period on the 1-degree grid — the bilinear floor, MEASURED constant from 50 to 400 steps (run 32812893377); the RK4 slope asserted at 10 vs 20 steps per period where it towers over the floor; time-reversal and batch-equals-single ride the same field |
| **O20** | A published GMT `.cpt` | Real third-party file | Colour-palette import: parsed and re-emitted unchanged | Stage G.5 `reference` | ☑ **Confirmed 25-Aug-2026** (R-055, D-045): fixture = cmocean thermal.cpt (Thyng 2016), vendored unmodified; control rows read back verbatim; slices re-emitted and re-read BITWISE |
| **O11** | A published GRACE mascon EWH trend map (e.g. JPL RL06 mascon, any release) | Real scientific product | End-to-end figure sanity: sign, magnitude and pattern of a known signal (Greenland, West Antarctica, north India) | Stage F acceptance | ☐ Matthias to name the release. **CITED-NOT-CONSUMED**: `TestIntegration.m` names this id only in a comment explaining which scenario it cannot yet assert. A citation that says "this oracle is missing" is not consumption, and the gate is told so here rather than in an allow-list of its own — an allow-list would be a second authority and would rot exactly like the register it guarded. |
| **O12** | v1 `geoImagescToolbox` itself, as installed | Prior implementation | **Only** the F1–F18 defect probes (V4). Not an authority on correctness — it is the thing being replaced. | Stage 0 probes | ☑ **FILLED, twice: 15-Aug-2026 and 22-Aug-2026.** 17 of 18 reproduced, 0 refuted, 1 blocked (F17, on O6). The row's own wording stands unchanged and is the reason this ☑ is narrow: v1 is an authority on its own defects and on nothing else |
| **O21** | MATLAB's own graphics units conversion (`set(ax,'Units','points')`), on an axes with **no layout manager** | Prior implementation | The axes-rectangle reader `geo.internal.axesRectPoints`, **only** where no layout can be perturbed. It is the mechanism being replaced, and it is not an authority on the tiled case, which is precisely where it is wrong (PV-157) | TestG2 `reference` | ☑ **23-Aug-2026.** Agreement measured at ≤ half a device pixel, and the residual is understood: MATLAB rounds the figure's pixel size to an integer for child unit conversions, established on four figure heights (337.4462→337, 300.6→301, 300.4→300, 401.5→401). A sweep of 46 sizes then refuted round-to-nearest ([640.5 480.5]→[641 480]), so the rule is BOUNDED rather than reproduced. R-040 |
| **O22** | Analytic invariant: an axes at normalized [x y w h] of a container of W×H points occupies [xW yH wW hH], composed through nested containers | Mathematics | The closed-form rectangle and the uipanel composition of `geo.internal.axesRectPoints` — exactly the case where naive figure-size arithmetic is wrong. Costs nothing and needs no file | TestG2 `precision`, `robustness` | ☑ **23-Aug-2026.** Closed form exact at TolGeom against the figure's own points conversion (a figure is not a child, so the child rounding does not apply); uipanel composition within two half-pixels because the panel is a child too. R-040 |

**THREE ROWS OF THIS TABLE WERE WRONG AT 2.0.516, AND NOTHING COULD SEE IT.** `tools/ledger_sync.py` compares the stage ledger against `RECORDS.md`; it reads nothing here. The oracle register was the one status surface in this project with no instrument watching it, which is why two rows read ☐ while the module filling them ran on every push, and one named an oracle that cannot certify its own claim. Package **G.0** gives it a gate. Until that gate exists, this table is **provisional in writing** (`VALIDATION_GUIDE` Part 3: no coverage claim from an instrument that does not exist).

**O11 carries a span (§2.11).** When the release is named, the span of the data behind it is written next to the expected numbers, and the expectation is re-derived when a newer release supersedes it.

---

## Part 4 — Decision log (BEST_PRACTICE §6.4)

*What was chosen, what was rejected, the number or reason that decided it — **and the condition whose change invalidates it**. The trigger field is what makes this a log rather than a memoir: in one source project three decisions were reversed, all three correct when taken and wrong later, and nothing prompted the re-read.*

**Checked at every stage boundary (OB-6).**

| id | Date | Decision | Rejected alternative | Deciding reason | **Re-read trigger** |
|---|---|---|---|---|---|
| D-001 | 23-Jul-2026 | Spherical Earth throughout, authalic radius 6371.0072 km | Ellipsoidal projections | ≤0.3% geometric error, invisible at figure scale; ellipsoidal geodesy already lives in `geodesyToolbox` | A user needs survey-accurate output, **or** any consumer starts using projected coordinates for computation rather than display |
| D-002 | 23-Jul-2026 | Value structs (`geo.crs`, `geo.grid`, …), not classdef | Handle or value classes | Save/load simplicity, array-idiomatic, no copy-semantics surprises for numerical users | The structs acquire behaviour (methods, validation on assignment) rather than just fields, **or** struct-field typos become a recurring defect class |
| D-003 | 13-Aug-2026 | `geo.project` / `geo.unproject` stay monolithic **if under 400 lines each**; otherwise split to `+geo/+internal/+proj/<name>.m`, forward and inverse together per projection | Per-projection files from the start | §4.7's 400-line rule; a single dispatch keeps the domain logic in one place while it fits | Either file crosses 400 lines at any checkpoint — the split then happens in that same round, not later |
| D-004 | 13-Aug-2026 | Test harness, mirror and audit ship **before** the first function (Stage 0) | Harness last, as revision 1.1 had it | §3.4.2: one shared timing helper for the whole project, and no budget may be written before its instrument exists. §5.8: every instrument ships its fault-injection self-test in the same round | Never — this is a consequence of a paid-for rule |
| D-005 | 13-Aug-2026 | Python mirror is a **shipped deliverable** with one owner per kernel | Ad-hoc per-stage verification scripts | §2.3: four scripts re-deriving the same three kernels gave four chances to drift, and a drifted mirror makes evidence quietly wrong rather than merely repetitive | Tier A becomes permanent **and** the mirror stops producing findings for three consecutive stages — then it is re-read, not automatically dropped |
| D-006 | 13-Aug-2026 | `geo.scalebar` **draws and reports**: it warns, records the measured scale variation in returned metadata, and draws anyway. **Confirmed on measurement 13-Aug-2026** | Revision 1.1's refusal-unless-`Force` | §4.5, now with a number: at the 1.05 trigger a refusing gate would refuse on **6 of 14 projections for a 10°×10° regional map and 12 of 14 at continental scale**. A gate that refuses the majority of realistic maps is not protecting anyone. The threshold survives as a *warning* trigger | The gate is reported as noise by a user, **or** a projection class is found where the variation figure is meaningless rather than merely large |
| D-007 | 13-Aug-2026 | Three-file split: `HANDOVER.md` / `RECORDS.md` / `BEST_PRACTICE_v4.md` | Single handover, as revision 1.1 | §6.1, measured: narrative records reached 50% of one source handover, growing ~4600 tokens per package, projecting ~190k tokens that every fresh session pays in full | `RECORDS.md` starts carrying status, **or** the handover starts carrying narrative — either means the split has failed and needs re-taking, not patching |
| D-008 | 13-Aug-2026 | One package per confirming run under Tier A; two or three independent leaves under Tier B | Uniform batching | §2.4: batching was justified by the cost of a human round-trip. Tier A removes that cost. Marked **(proposed)** in BEST_PRACTICE — treat as hypothesis | Tier is established (V6). If one-per-round under Tier A has not caught anything a batch would have missed within three stages, that is a finding about the rule |
| D-009 | 13-Aug-2026 | Analytic Horn hillshade replaces MATLAB `light`/`gouraud` | Keeping OpenGL lighting | F9: renderer-dependent output and the `FaceAlpha` × `shading interp` interaction. Deterministic, testable against O8, export-identical | A MATLAB release makes lighting deterministic and export-stable **and** a measured comparison shows the analytic path is materially worse |
| D-010 | 13-Aug-2026 | The mirror keeps **two separate modules**: `kernels.py` (Snyder formulas, mirroring the MATLAB) and `oracle.py` (pyproj/PROJ, independent) | Revision 2.0 §2.2's "thin wrappers over pyproj" | PV-001. Wrapping PROJ collapses two jobs: a MATLAB disagreement could not then distinguish "MATLAB's iteration is wrong" from "the algorithms differ", and the round-trip suite would check PROJ against itself | PROJ gains a documented spherical Snyder-equivalent mode, **or** maintaining two kernels produces a drift defect — either forces a re-read |
| D-011 | 13-Aug-2026 | Every parameter the oracle consumes is **written explicitly** into the PROJ string; no PROJ default is relied upon | Relying on documented defaults | PV-003: `+proj=wintri` silently defaults `+lat_1` to 0, making it a different projection. The symptom was a clean `0.18·λ` offset that looked exactly like a kernel bug | Never — this is a consequence of a paid-for finding |
| D-012 | 15-Aug-2026 | **Files transfer one at a time, verified on arrival by byte count AND byte-sum.** Bulk archive transfer is banned | A base64 tarball in 60 kB chunks | A chunk arrived as 55,317 of 60,000 bytes with a PNG terminator glued on — content never in the payload. Untarred, that would have produced a corrupt tree and a round spent hunting a phantom bug. Byte count alone is insufficient: it cannot see a substitution | The transfer channel changes, **or** a `git` path between the two machines becomes available — which would make transfer verification redundant |
| D-013 | 15-Aug-2026 | **Claude pushes branches; a human opens the PR and merges.** No credential is ever handled by Claude | Extracting the token from Git Credential Manager to call the GitHub API | A credential in a keychain is not Claude's to take out, whatever the convenience. `git push` uses it without exposing it; PR creation does not | ~~`gh` is installed and authenticated by the owner~~ **TRIGGER FIRED 15-Aug-2026, same day.** `gh` 2.97.0 was installed and authenticated by the owner. **Closed, superseded by D-014.** This is the decision log working as designed: the condition was written down, it changed, and the re-read happened because it was written down |
| D-014 | 15-Aug-2026 | **Claude branches, commits, pushes and opens the PR. Only Matthias merges.** | Claude opening nothing (D-013), or Claude merging as well | D-013's own trigger fired. `gh pr create` works through the credential helper with **no token visible to Claude**, which is the thing D-013 was protecting; extracting a credential from a keychain remains out of the question. The merge stays with Matthias because that division is what makes the loop trustworthy, and it is not a consequence of tooling | Claude is ever asked to merge, **or** a change reaches `main` without a human having read it |
| D-015 | 15-Aug-2026 | **Oracle O7 is corroboration, not authority.** Conservative-regrid weights are certified against an analytic affine-field oracle, carrying a degree-weighted counterfactual that proves the check discriminates | Accepting `gdalwarp -r average` as the O7 the register named | Measured: it differs from a conservative remap by **21% of signal RMS globally**. An oracle that disagrees with the truth by a fifth of the signal certifies nothing, and adopting it would have made every later regrid agreement meaningless | `cdo remapcon` becomes installable, **or** a second independent conservative implementation appears |
| D-016 | 15-Aug-2026 | **A constructed speed fixture compares two sides doing the same work on the SAME array**, sized so one pass clears a measured floor | Two array sizes (4N against N), as the harness first had | PV-035: two sizes are two memory regimes as soon as one leaves cache. The identical commit read 5.536 and 4.885 on a 1-core runner against 3.84 on the 16-thread box, and the twin CI triggers disagreed with each other. **Modelling the confound failed** — the fixed term is a difference of two nearly equal times, so its relative size is badly conditioned and read +0.98% here and −70.3% there (PV-036). Removing the confound worked | A budget genuinely needs two different sizes — then the memory regime must be measured and stated, never assumed |
| D-017 | 15-Aug-2026 | **`crs.Domain` carries the cosmetic clip AND the mathematical singularity, with a flag saying whether they differ.** The clip values stay v1's | One number, as §7.3 listed; or dropping the clip and declaring only the singularity | PV-038: three of the four clips are 6° to 26° inside the singularity, and F12's complaint was never that v1 clipped — it was that nothing said which limits were mathematics and which were taste. One number reproduces that defect with better manners. Keeping v1's clip VALUES means a v2 figure covers the same extent as the v1 figure it replaces | A user needs the rim a cosmetic clip hides, **or** Stage B measures a distortion criterion that can replace an inherited number with a derived one |
| D-018 | 15-Aug-2026 | **`geo.greatCircle` takes Nx2 `[lon lat]` pairs**; the destination form takes `Bearing` and `Distance` by name | §7.3's `geo.greatCircle(lon1,lat1,lon2,lat2,…)` | PV-042: four positional arguments breaks the arity cap of three, written because `geoNorthArrow` took fifteen (F7). A rule with an exception written for the first function to find it inconvenient is not a rule. Pairing also makes the two arguments symmetric and unswappable-by-accident, which four loose numbers are not | The arity rule itself is revisited, **or** a caller reports the paired form as awkward in practice |
| D-019 | 15-Aug-2026 | **`geo.splitTracks`' `SpatialJumpThreshold` is in kilometres**, measured with `geo.greatCircle` | v1's `hypot(diff(lon), diff(lat))` in degrees, carried over unchanged with its option name | A degree of longitude at 70 N is a third of one at the equator, so v1's threshold needed a different value per latitude band and silently meant different things at different latitudes. **This changes the meaning of a carried-over option name**, which is exactly the kind of change §2.7 says must be declared rather than slipped in | A user's v1 script is found to depend on the degree-space figure — then the change needs a migration note in the Stage F README, not a reversal |
| D-020 | 22-Aug-2026 | **Distribution is git, not a packaged toolbox.** `geoMap.prj` withdrawn; the release checklist's install step becomes *a fresh clone with only the root on the path*. The closure rule is unchanged and its REASON is re-derived: `+geo` may not call into `tests/`, `tools/`, `records/` or `docbuild/` because the **user's path** omits them, where it used to be because the archive did. PV-127 was reproduced with `restoredefaultpath` + `addpath`, which is the user's situation and never was the archive's. | A packaged `.mltbx` | `.mltbx` is deprecated (Matthias, 22-Aug-2026) | MathWorks restores a supported packaging route, **or** a consumer needs an Add-On install rather than a clone |

---

## Part 5 — v1 defect findings, and the checks that replace them

*Per BEST_PRACTICE §6.1: **a trap that has become a check does not stay prose.** Revision 1.1 carried eighteen paragraphs of review narrative. Each is compressed here to one line and a pointer at the check whose self-test reproduces it. The full review narrative moves to `RECORDS.md` §R-001.*

**Every row is a claim, and V4 says most are unmeasured.** Stage 0's `records/v1_defect_probes.m` runs one probe per row against the installed v1 tree. **A finding that does not reproduce is deleted from the design rationale**, not quietly kept — a design justified by a defect that does not exist is a design without a reason.

| id | Defect in v1 | Sev | Probe (Stage 0) | Replaced by check |
|---|---|---|---|---|
| F1 | `range()` is a Statistics Toolbox function, called at ~15 sites; the "no toolboxes required" claim is false |  | grep + `which -all range` on a stats-free path | Stage 0 audit: forbidden-function scan over `+geo`, self-tested by planting a `range()` call |
| F2 | Robinson receives unwrapped `LON - lon0`; lon=359, lon0=0 → x ≈ +3.0 R instead of −0.008 R |  | run v1 `geoProject(359,10,"robinson",0,0)` | Stage B `contract` + `metamorphic`: longitude-shift equivariance |
| F3 | Mercator clamps to ±85° — silently relocating data — where every other projection returns NaN |  | run v1 `geoProject(0,87,"mercator",0,0)`, compare against lat 85 | Stage B `contract`: NaN outside `crs.Domain.LatLimit`, all 16 |
| F4 | `geoResampleGrid` is not longitude-periodic; seam queries hit nearest-neighbour extrapolation |  | v1 resample of a 0:359 grid queried at lon = −0.5 | Stage B `precision`: seam test against the two-column mean |
| F5 | No inverse projection anywhere |  | structural | Stage B: `geo.unproject`, and the round-trip suite that only exists because of it |
| F6 | Six local functions duplicated across the main plotters |  | text comparison of the six | Stage 0 audit: duplicate-local-function detector |
| F7 | Projection state as loose positional args; `geoNorthArrow` takes 15 |  | `nargin` inspection | Stage 0 audit: max positional arity ≤ 3 for public functions |
| F8 | `geoImagesc` is 3413 lines / ~30 locals; Track and Points ~80% identical |  | line counts | Stage 0 audit: 400-line rule (D-003); Stage E orchestration-purity test |
| F9 | Renderer-dependent OpenGL hillshading |  | render + export the same figure two ways, compare | Stage 0 audit: no `light`/`material`/`shading interp` in `+geo`; Stage B `reference` vs O8 |
| F10 | `geoPercentileRange` uses `round(p/100*n)` — biased, non-interpolated |  | v1 `geoPercentileRange([1 2],[50 50])` | Stage B `precision`: type-7 references |
| F11 | Variable `clim` shadows `clim()`, forcing deprecated `caxis` |  | grep | Stage 0 audit: shadowed-builtin scan |
| F12 | Domain clipping by magic numbers, serving as both math guard and cosmetic clip |  | grep for the literals | Stage 0 audit: no bare `cosc <` literals; domains only from `crs.Domain` |
| F13 | Coastline readers grow arrays in the record loop — O(N²) |  | timing ladder at 2 record counts | Stage 0 audit: `%#ok<AGROW>` ban in `+geo`; Stage C `speed` |
| F14 | No caching: coastlines re-read and re-projected every call |  | timing two identical v1 calls | Stage C `speed`: cold/warm ratio ≥ 10 |
| F15 | `appdata` + manual `SizeChangedFcn` chaining — global mutable state |  | structural | Stage 0 audit: no `setappdata`/`getappdata` in `+geo`; Stage D listener-based layout |
| F16 | `geoNiceGraticuleStep` snaps to nearest, overshooting the target. **Measured 15-Aug-2026: differs from the ceiling policy at 4 of 13 spans; worst is 10 lines against a target of 6, at span 45°.** The earlier wording "3 or 11 lines" was an illustration nobody had measured and is withdrawn (C-033) |  | v1 call over a span **ladder**, not one span — at span 120 the two policies happen to agree exactly, and testing only there refuted the defect (PV-030) | Stage B `contract`: ceiling policy, asserting both rejected neighbours |
| F17 | GSHHG Antarctica pole closure unhandled |  | needs O6 | Stage C `reference`, blocked on V3 |
| F18 | Tests are smoke tests: no reference values, no round-trips, no property tests, no budgets |  | read `test_geoImagesc.m` | This entire document's Part 2.3 |

**Deviations from v1 that are kept, and why** (a design rationale, not a defect list): spherical model (D-001); pure-`fread` binary parsers, which are the no-toolbox constraint's whole point; the Robinson table with PCHIP, since Robinson *is* its table; Newton–Raphson Mollweide; NaN-as-gap end to end; figures only, no GUI. **These are not re-litigated per stage.** A stage that proposes to change one raises it as a decision against Part 4.

---
## Part 6 — The v2 design

### 6.1 Design logic

1. **One CRS, defined once.** All projection state in a single validated struct; forward, inverse, scale factors and domain all read from it.
2. **Layers with strictly downward dependencies.** L0 data model → L1 math → L2 I/O → L3 cartographic elements → L4 fronts. No layer calls upward; L1 never touches graphics.
3. **Composability over configuration.** The fronts are conveniences, not the API. Every visual element is a public function `(ax, crs, …) → handles`, safe to call on an existing map, draw-order-independent (z-levels fixed by `geo.internal.zstack`), and removable via its returned handles.
4. **Determinism.** No renderer-dependent appearance (D-009); no unseeded randomness; parallel results equal serial bitwise where floating-point order permits and to 1e-12 otherwise, asserted rather than assumed.
5. **The math is the test surface.** Everything numerical lives in L1 as pure array functions, checked against the oracle register. Graphics tests check object existence, properties and geometry — never pixels.
6. **GRACE-first defaults**: symmetric diverging limits for signed fields, equal-area default for global thematic maps, conservative regridding available, stippling and polygon fields first-class.

### 6.2 The z-stack

Fixed, and defined in exactly one place — `geo.internal.zstack` (§2.7, one authority per fact). No element hard-codes a level.

```
z = 0      raster surface (truecolor, hillshaded)
z = 1      contours
z = 2      polygon fields (mascons/basins), stipple
z = 3      graticule
z = 4      coastline, rivers, AOI outline
z = 5      tracks, points, labels
z = 6      frame (neatline)
z = 7+     scale bar, north arrow, insets, colorbars (separate axes)
```

### 6.3 Function set

30 public functions plus internals, replacing v1's 33.

**L0 — data model**

| Function | Replaces | Contract |
|---|---|---|
| `geo.crs` | the six loose args threaded everywhere | Validated projection spec: name, centre, hemisphere, parallels, radius, cone constant, **queryable domain**. |
| `geo.grid` | loose `(lon,lat,Z[,topo])` | Validated grid struct; monotonicity, size consistency, lat range, wrap convention, provenance. |
| `geo.track` | loose `(t,lon,lat,obs)` | Validated track struct; NaN gaps normalised; optional time. |
| `geo.points` | loose `(lon,lat,obs)` | Validated point set; optional size and label data. |

**L1 — core math (pure, no graphics)**

| Function | Replaces / status | Contract |
|---|---|---|
| `geo.project` | `geoProject`, fixing F2, F3, F12 | NaN outside the declared domain, all projections including Mercator. Robinson wrap fixed. Adds `"hammer"` as the 16th. |
| `geo.unproject` | **new**, F5 | Inverse for all 16. Closed forms where they exist; Robinson by monotone table inversion; Winkel Tripel by 2-D Newton. |
| `geo.scaleFactors` | **new** | Point scale factors h, k, area scale, max angular deformation ω. Powers distortion diagnostics and the scalebar's reported variation (D-006). |
| `geo.wrapLongitude` | `geoUnwrapAntimeridian` (part) | The only wrap in the toolbox. |
| `geo.splitAntimeridian` | `geoUnwrapAntimeridian` + `geoInsertNaNBreaks` + 3 ad-hoc copies | The only split in the toolbox; adds edge-touching interpolation. |
| `geo.regrid` | `geoResampleGrid`, fixing F4 | Periodic bilinear, **conservative** (area-weighted, mass-closing), nearest. Optional thread-parallel tiles. |
| `geo.hillshade` | OpenGL lighting, D-009 | Horn gradients with the spherical `cos(lat)` metric; single or multidirectional; returns shade ∈ [0,1]. |
| `geo.quantile` | `geoPercentileRange`, fixing F10 | Type-7 interpolated quantiles. |
| `geo.symmetricLimits` | **new** | Symmetric-about-zero limits for signed anomaly fields. |
| `geo.niceTicks` | `geoNiceTicks` + `geoNiceGraticuleStep`, fixing F16 | Merged; ceiling-snap policy. |
| `geo.greatCircle` | scattered scale-bar math | Haversine distance, bearing, destination; radius from `crs`. |
| `geo.colormaps` | `geoColormapPreset` + `geoDiscretizeColormap` + `geoMapToTruecolor` | Presets, discretisation, truecolor mapping, shade composition. |

**L2 — I/O and caching**

| Function | Replaces | Contract |
|---|---|---|
| `geo.readCoastline` | the four `geoCoastlineFrom*` | One dispatcher; format auto-detect with override; cell-accumulate (F13); GSHHG Antarctica pole closure (F17); returns NaN-separated Nx2 plus metadata **including provenance**. |
| `geo.readGrid` | topography-reading locals buried in `geoImagesc` | GeoTIFF-worldfile, NetCDF, `.mat`, raw arrays → `geo.grid`. |
| `geo.cache` | **new**, F14 | Session cache of parsed and per-CRS-projected coastlines; LRU-bounded; `geo.cache("clear")`. |

**L3 — cartographic elements**, all `(ax, crs, …) → handles`

| Function | Replaces |
|---|---|
| `geo.basemap` | the raster core of `geoImagesc`/`Track`/`Points` — the shared engine that removes F8's duplication |
| `geo.graticule` | `localAddGraticule` + label module, now inverse-projection based |
| `geo.frame` | `geoSegmentedFrame` + `geoAttachFrameResize` |
| `geo.coastline` | `localAddCoastline` ×3, plus the river and AOI paths, via a `Kind` option |
| `geo.scalebar` | `geoScaleBar` — now draws and reports (D-006) |
| `geo.northarrow` | `geoNorthArrow` (15 positional args → 2) |
| `geo.colorbar` | `geoGmtColorbar` + two half-colorbar clones + the dual-scale variant |
| `geo.inset` | `localAddMapInset` + the registry plumbing |
| `geo.overlayTrack` | track foreground of `geoImagescTrack` |
| `geo.overlayPoints` | point foreground of `geoImagescPoints` |
| `geo.overlayContours` | `localAddContours` |
| `geo.overlayPolygons` | **new** — mascon/basin polygon fields |
| `geo.stipple` | **new** — significance masking |

**L4 — fronts and support**

| Function | Replaces |
|---|---|
| `geo.map` | `geoImagesc` |
| `geo.trackmap` / `geo.pointmap` | `geoImagescTrack` / `geoImagescPoints` |
| `geo.timeseries` | `geoImagescTimeSeries` |
| `geo.panel` | `geoImagescMulti` |
| `geo.splitTracks` | `geoSplitTracks` |
| `geo.region` | `geoAreaOfInterest` |
| `geo.export` | the three export tails, plus batch mode |

**Internals** (`+geo/+internal`, not public API): `layout` (resize and collision manager, replacing five v1 plumbing functions), `zstack`, `log`, `verbosity`, `mustBeCrs`, and — under D-003 if triggered — `+proj/<name>.m`.

### 6.4 Workflow

```matlab
% One call — the common case
crs = geo.crs("mollweide", CenterLongitude=0);
G   = geo.readGrid("ewh_trend.nc");
[fig, ax, H] = geo.map(G, crs, Divergent=true, ...
        Coastline="builtin", Stipple=sigMask, Export="fig3.pdf");

% Composed — the power case, identical machinery (asserted by the
% "composed equals front" integration test)
[fig, ax] = geo.basemap(G, crs, Hillshade="multi");
geo.coastline(ax, crs);
geo.overlayPolygons(ax, crs, masconPolys, masconVals);
geo.graticule(ax, crs); geo.frame(ax, crs);
geo.colorbar(ax, Style="gmt", Label="EWH trend (cm/yr)");
geo.export(fig, "fig4.pdf", Width=17.0, Units="centimeters");
```

Data flow: files → L2 readers → L0 structs (validated once) → L1 math (pure arrays) → L3 elements (graphics) → L4 fronts → `geo.export`. **No function re-validates what a struct already guarantees**, and each documents that it trusts its inputs.

### 6.5 Performance strategy

1. **Algorithmic first**: cell-accumulate readers (F13), cached parsed and projected coastlines (F14), analytic hillshade instead of per-frame lighting, `griddedInterpolant` reuse.
2. **Vectorisation**: all L1 kernels elementwise or array-wide; the `vectorisation` test category exists to keep it true.
3. **Optional parallelism**, never a dependency: tile-parallel conservative regrid; `parfeval` batch export; optional background coastline parsing. `UseParallel="auto"` uses an existing pool and never starts one. **Serial and parallel results are asserted equal** — MATLAB graphics is serial, so the Parallel Computing Toolbox buys nothing for a single figure, and the design says so rather than implying otherwise.
4. **Budgets are ratios** (§2.4), and they are regression tripwires, not benchmarks. A red budget opens an investigation; a threshold is re-baselined only with a Change Log entry and a measurement.

---
## Part 7 — Session tasks

### 7.0 The standing preamble

**Paste this once at the top of every session, with `HANDOVER.md`, `BEST_PRACTICE_v4.md` and the current tree attached.** Then paste the stage task from §7.2 onward.

> **Note on a reversal.** Revision 1.1 made every stage prompt self-contained, restating the conventions in each. BEST_PRACTICE §7.1 forbids exactly that — *"one authority, so a rule is never restated in a prompt where it can drift"* — and §4.1 forbids the duplication it creates. The prompts below therefore **name the binding sections instead of copying them**. This is a deliberate reversal, recorded as Change Log entry C-006.

```
You are an expert MATLAB programmer and a specialist in cartographic
visualisation and GRACE-like satellite gravimetry, working on geoMap v2 —
a pure-MATLAB (R2026a, base MATLAB only) toolbox succeeding
geoImagescToolbox v1. Think step by step and motivate every answer: why,
not just what.

READ HANDOVER.md FIRST. Its rules, ledger, design, oracle register and
decision log are binding. The task below names the sections that matter.
BEST_PRACTICE_v4.md sits above it and is binding without exception; where
the handover appears to relax one of its rules, the handover is wrong.
Do NOT read RECORDS.md up front — it is evidence for when you need it,
not background.

EXECUTION TIER FOR THIS SESSION: <A: a live MATLAB session is reachable
over the very folder the deliverable is built from — its run is ground
truth> / <B: no interpreter here — pre-validate every asserted number in
the Python mirror, Matthias's run is the gate>. Declare it in your first
line; do not assume it.
  Under A: static-check every changed file (codeIssues), then run the one
  project runner over that same folder, long suites through a background
  call with a status file, and read the log rather than the pass count.
  Under B: pre-validate in mirror/geomap_mirror/ against exact or
  independent formulae, validate structurally and with the static audit,
  and ship the whole tree as one artefact with a regenerated MANIFEST.txt.

REUSE THE MIRROR rather than re-deriving anything a previous stage already
mirrored; add to it what yours mirrors; record in mirror/LIMITS.md what it
cannot see. Where the two disagree, MATLAB is right by definition.

VALIDATE THE SPECIFICATION BEFORE IMPLEMENTING IT. If this task's
mathematics, tolerance, reference value or acceptance test is wrong, that
is a finding: report it with its measurement BEFORE writing code. Handover
debt V1 says every number in that document is model-derived and unmeasured
— treat them all as claims to check, not values to trust.

DELIVER TOGETHER: the code, its tests, and its documentation. Tests cover
contract, reference, precision, speed, robustness, vectorisation and
metamorphic properties as applicable (HANDOVER §2.3); name any category you
do not ship and why it is impossible rather than inconvenient. Speed
budgets are relative, paired inside each repeat, rotated, and reported as
a median of per-repeat ratios with the measured band (HANDOVER §2.4) —
through the one shared helper, never by hand.

BINDING ON EVERY TASK: one authority per fact, one name per thing, no
aliases (error identifiers included); full help text to the HANDOVER §2.8.1
template, with the ACCURACY block and errors grouped by cause; identifiers
geo:<function>:<Reason>, documented equal to raised; arguments declared in
MATLAB arguments blocks, never an ad-hoc parser; full vectorisation; no
printing from library code; nothing degrades silently.

STATE EVERY ASSUMPTION YOU HAD TO MAKE. Where a deliverable says "port
from v1", START FROM THAT FILE and adapt it to the new contract — do not
rewrite verified code from scratch.

SATISFY THE DEFINITION OF DONE written at the head of the task before
declaring it complete. A task is done on a green gate, not a green subset.

END WITH A WRAP: what changed and what it was measured against; the
predicted test-point count FOR THIS ROUND (per-round instrument, never
written into the handover); every pre-validation finding with its
measurement; every assumption; and anything not done, with the reason.
Give me the ledger row and any decision-log or debt-table edits as text I
can paste into HANDOVER.md.
```

### 7.1 Running a session

1. Paste the preamble, then the stage task. Attach `HANDOVER.md`, `BEST_PRACTICE_v4.md`, the current tree, and the v1 reference files the task names.
2. **Pre-validation comes back before code.** Expect findings; a stage that reports none has probably not looked.
3. Run locally; paste the log back **as an uploaded file** for long output (large pastes are lost in transit).
4. Iterate on failures without re-explaining the design.
5. Update the ledger, debt table and decision log from the wrap. **This document is the only place status lives.**

**Batching (D-008):** one stage per session. Stages B and D use their internal checkpoints — consecutive turns in one chat, each with its own confirming run, so a red run points at one checkpoint rather than nine functions.

**Do not mix a substantial change with unrelated repairs** (§6.6). A stretch of one source project reads: real work, fix what the real work broke, fix the fix, fix the instrument added to check the fix. Give a substantial change its own session.

---

### 7.2 STAGE 0 — Harness, mirror, audit, runner

*New in revision 2.0. Revision 1.1 put this last; §3.4.2 and §5.8 require it first — no speed budget may be written before its shared timing helper exists, and no audit check may ship without a fault-injection self-test in the same round. Recorded as D-004.*

**1. What is being built.** The instruments: the test base class with the project's single timing helper, the project runner, the static audit with its self-tests, the Python mirror skeleton, the manifest generator, and the probes that measure whether the v1 defects this whole design rests on are real.

**2. Depends on.** Nothing. It depends on *this document* and BEST_PRACTICE_v4.

**3. Deliverables.**

1. `tests/GeoMapTestCase.m` — base class providing:
   - figure factory (`'Visible','off'`) with teardown-based close;
   - tolerance constants as properties: `TolRoundTrip = 1e-9`, `TolArea = 1e-3`, `TolMass` (**set from the mirror measurement in deliverable 6, not from this document — see V7**), `TolGeom = 1e-6`, `TolRef` (per-oracle, table-driven);
   - `rng(42,'twister')` fixture before every test;
   - shared CRS fixtures: `crsEq`, `crsMercator`, `crsMollweide`, `crsLcc3345`, `crsPolarNorth`, `crsRobinson`, `crsHammer`;
   - `canUseParallelPool()` — true only if a pool **already exists**; it must never start one;
   - `assumeSpeedTestsEnabled()` reading `GEOMAP_SKIP_SPEED`;
   - `suppressWarning(id)` — disables an identifier with a cleanup-based restore, for §2.5;
   - `verifyAndRecord(actual, bound, label, units)` — qualifies the bound **and returns the report record**, so an assertion cannot exist without something to log (§2.6.3).
2. **`GeoMapTestCase.assertRatioBudget(fcnA, fcnB, budget, expected, label, opts)`** — the project's only timing instrument, implementing §2.4.1 exactly: untimed warm-up per point; both points timed inside one repeat; **rotation** of which is timed first; repeat count a multiple of the number of points, default 15; statistic formed per repeat, median of those; failure message quoting the per-repeat `min .. max` band; returns a record carrying ratio, band, both absolute times and a machine tag. Options: `Repeats`, `InnerBatch` (for points under ~1 ms), `Weak` (tags a budget as weak evidence — graphics).
3. `tests/rungeoMapTests.m` — the one runner. `rungeoMapTests()` = contract + reference + precision + robustness + vectorisation + metamorphic; `("all")` adds speed; `("speed")` speed only; `("StageB")` name filter. **Verifies `MANIFEST.txt` before running anything** and reports missing, truncated or altered files at the top of the log. Log records: manifest result, which files loaded, pass/fail/incomplete per suite, per-suite seconds, warning inventory by identifier, every speed record with ratio and band, and the per-function category-coverage table. Returns a logical pass flag.
4. `tools/geoMapAudit.m` — the static audit. Exits zero before any ship; it is a gate, not a report. Checks, each shipping a fault-injection fixture that proves it fires on a broken tree and is silent on a healthy one:
   - forbidden functions in `+geo`: `range`, `prctile`, `caxis`, `eval`, `evalin`, `assignin`, `setappdata`, `getappdata`, `findobj`, `light`, `material`, `shading` (F1, F9, F11, F15);
   - shadowed builtins as variable names, `clim` specifically (F11);
   - `%#ok<AGROW>` and array growth in loops (F13);
   - bare `disp`/`fprintf`/`warning`/`error` outside `geo.internal.log` and the documented identifier scheme;
   - **documented identifier equals raised identifier**, parsed from the ERRORS block of the help and from the `error(...)` calls (§2.7);
   - help block completeness against the §2.8.1 template, **reading the whole block, not the first line**;
   - function length > 400 lines without a handover justification (D-003);
   - public positional arity ≤ 3 (F7);
   - duplicate local functions across files (F6);
   - version-string agreement between `Contents.m` (the authority) and every file repeating it;
   - per-function test-category coverage against `tests/EXEMPTIONS.md`, enforcing that `contract` is never exempted for a function with an `arguments` block.
5. `tools/makeManifest.m` — regenerates `MANIFEST.txt` (path, line count, SHA-256) over the whole tree.
6. `mirror/geomap_mirror/` — the Python mirror package, with `README.md` stating the one-owner rule, and `LIMITS.md` seeded with the four known blind spots in §2.2. Stage 0 populates:
   - `projections.py` — **owner of all 16 forward and inverse**, thin wrappers over `pyproj` where PROJ has the projection, plus own implementations where it does not (Robinson's table, Hammer, Winkel Tripel), with the two cross-checked against each other;
   - `references.py` — **computes every reference value this handover asserts** (O1, O2, O3) and writes `mirror/out/reference_values.json`. This discharges V1. Any disagreement with the handover's quoted value is a finding reported before any MATLAB is written;
   - `regrid.py` — conservative weights, and the **measurement of the achievable mass-closure floor** at 2161×4321 → 181×361 in double precision, which sets `TolMass` (V7);
   - `hillshade.py` — Horn reference against O8;
   - `scale.py` — measures scale variation across representative extents for all 16 projections, producing the table that settles D-006 / V8.
7. `records/v1_defect_probes.m` — one runnable probe per row of Part 5, run against the installed v1 tree, writing `records/v1_probe_results.md` (V4).
8. `records/v1_option_inventory.md` — mechanical extraction of every `options.` field from v1's five front functions, mapped to a v2 destination or marked dropped with a reason (V9).
9. `buildfile.m` — `buildtool` tasks: `test`, `testall`, `check` (audit), `mirror` (runs the Python pre-validation and diffs its JSON against the last recorded values), `doc`, `package`; `package` requires `testall`, `check` and `doc`.
10. `tests/EXEMPTIONS.md` seeded with the four rows in §2.3.2.
11. `tests/TestStage0_instruments.m` — the self-tests for deliverables 1–5.

**4. Accuracy requirement.** `assertRatioBudget` must reproduce a known ratio on a synthetic pair whose true ratio is constructed (e.g. a loop of exactly 4× the work) to within **10%** across 15 repeats, and its median-of-per-repeat-ratios must differ from a deliberately wrong ratio-of-medians implementation on a drifting fixture by a **measurable, reported margin** — the instrument must be shown to detect the thing it exists for. 10% is chosen because §3.4.6 measured 10.2% spread at 15 repeats; a tighter figure would be asserting below the instrument's own noise.

**5. The oracle.** O4 (`pyproj`) for the mirror's projections; O7 and O8 for regrid and hillshade; O12 (v1 itself) for the defect probes only. `assertRatioBudget` is checked against a **constructed** ratio — the oracle is arithmetic, not another timer.

**6. Test categories shipped.** `contract` and `robustness` for the harness functions; `precision` for `assertRatioBudget`'s known-ratio recovery; `reference` for the mirror's agreement with O4/O7/O8. Exempt: `speed` for the harness itself (timing the timer — §3.4.5, and it would be circular); `metamorphic` and `vectorisation` for tooling (no batched form, no invariance to state) — recorded in `EXEMPTIONS.md` with these reasons.

**7. Definition of done.**
- `geoMapAudit` exits zero on the tree and **each of its checks has been shown to fire** on its own broken fixture.
- `rungeoMapTests` runs, reports a manifest verification, and its log carries every section listed in deliverable 3.
- `mirror/out/reference_values.json` exists and **every value this handover quotes is either confirmed or reported as a finding.**
- `records/v1_probe_results.md` exists; any Part 5 row that failed to reproduce is reported for deletion.
- `TolMass` and the scale-variation table are **measured**, not assumed.
- Ledger row, debt rows V1/V4/V5/V7/V8/V9 and the decision log updated in the wrap.

---

### 7.3 STAGE A — L0 data model and longitude topology

**1. What is being built.** The validated value structs every later layer trusts, plus the two functions that are the toolbox's only authority on longitude wrapping and antimeridian splitting.

**2. Depends on.** Stage 0 green. `geo.wrapLongitude` and `geo.splitAntimeridian` are nominally L1 but have zero dependencies and are required by the L0 constructors — **this is the only deliberate layer-boundary crossing in the staging**, and it is recorded here rather than discovered later.

**3. Deliverables.**

1. **`geo.crs(name, options)`** — `name` one of the 16: `equirectangular`, `mercator`, `transversemercator`, `robinson`, `mollweide`, `hammer`, `winkeltripel`, `sinusoidal`, `lambert`, `stereographic`, `orthographic`, `azimuthalequidistant`, `gnomonic`, `polarstereographic`, `lambertconformal`, `albers`. Options: `CenterLongitude` `[0]`, `CenterLatitude` `[NaN]` (resolved per projection class), `Hemisphere` `["north"]`, `StandardParallel` `[NaN]`, `StandardParallel2` `[NaN]`, `Radius` `[6371.0072]` km (authalic).
   Output fields: `Identity="geo.crs"`, the resolved parameters, `ConeConstant`, `Class` (`cylindrical`|`pseudocylindrical`|`azimuthal`|`conic`), `IsWholeWorld`, and **`Domain`** — `MaxAngularDistanceDeg` (NaN unlimited; stereographic 154, gnomonic 84, azimuthalequidistant 178, orthographic 90) and `LatLimit` (mercator `[-85 85]`; transversemercator its own great-circle guard at 89.5° from the central meridian's great circle; others `[-90 90]`).
   **`Domain` is the single authority for every projection limit in the toolbox** and replaces v1's scattered magic thresholds (F12). Cone constant computed once here: LCC `n = sin(p1)` if `|p1-p2|<1e-9` else `log(cos p1/cos p2)/log(tan(π/4+p2/2)/tan(π/4+p1/2))`; Albers `n = (sin p1 + sin p2)/2`; `|n|<1e-12` → `geo:crs:DegenerateConic`.
   Value struct, not a class — D-002, and the help says why.
2. **`geo.internal.mustBeCrs`** — the validator every downstream `arguments` block uses.
3. **`geo.wrapLongitude(lon, lon0)`** — elementwise into `[lon0-180, lon0+180)`. NaN and Inf propagate.
4. **`geo.splitAntimeridian(lon, lat, payload…, options)`** — orientation preserved; any number of same-length payload vectors split identically. `JumpThreshold [180]`; `Mode "break"|"interpolate" ["interpolate"]`, where interpolate additionally inserts the two crossing points at ±180 with linearly interpolated lat and payload **before** the NaN, so coastlines touch the map edge rather than stopping one sample short. Existing NaNs are existing breaks: never split across, never double-insert.
5. **`geo.grid` / `geo.track` / `geo.points`** — validated structs, **idempotent** constructors (a struct of their own kind passes through unchanged). `geo.grid`: `lon`/`lat` strictly monotone, NaN forbidden in coordinate vectors, `Z` `[numel(lat) × numel(lon)]`, optional `Topo`; derived `LonStep`, `LatStep`, `IsGlobalLon` (span ≥ 360 − 1.5·step); carries source and units metadata (§2.7). `geo.track`: equal-length vectors, optional monotone `t`, NaN allowed as gaps. `geo.points`: plus optional `SizeData`, `Labels`.
6. **`geo.region(spec, options)`** — port `geoAreaOfInterest`. Named preset, `[lonMin lonMax latMin latMax]`, Nx2 polygon, or filename. `Padding [0.05]`. **Replace `containers.Map` with a plain struct array** (discouraged in R2026a; do not substitute `dictionary` either — a struct array is sufficient and simplest). Preserve v1's honest caveat that the presets are conventional approximate boxes, not authoritative boundaries. **File input is deferred to Stage C**: raise `geo:region:FileInputNotYetAvailable` at a `% TODO(Stage C)` marker and ship the contract test for it now, so Stage C converts it rather than inventing it.
7. **`geo.greatCircle`** — one function, two forms: `out = geo.greatCircle(lon1,lat1,lon2,lat2,options)` → `DistanceKm` (haversine), `InitialBearingDeg`; and `[lon2,lat2] = geo.greatCircle("destination", lon1,lat1,bearingDeg,distanceKm,options)`. `Radius [6371.0072]`. The ACCURACY block states this is spherical and differs from a WGS84 geodesic by up to ~0.5%.
8. **`geo.splitTracks(track, options)`** — port `geoSplitTracks`: `GroupID` override; `TimeGapThreshold "auto"` using the median of strictly positive `dt` with `TimeGapFactor [5]`; `SpatialJumpThreshold [NaN]`; `MaxTrackDuration [NaN]`; `MaxTrackPoints [NaN]`; `MinTrackPoints [2]` with the dropped-sample warning; NaN-separated output; `trackID` at the **original** pre-filter length with NaN for dropped samples. v1's `AreaOfInterest` becomes `Region=`, accepting anything `geo.region` accepts. Removal of samples mid-track still forces a break there.
9. Test classes, one per group, deriving from `GeoMapTestCase`.

**4. Accuracy requirements, with reasons.**
- `wrapLongitude`: exact for representable inputs — `wrapLongitude(180,0) == -180` and `wrapLongitude(-180,0) == -180` **exactly** (bitwise), `wrapLongitude(539.5,0) == 179.5` to 1e-12. Exactness is required because every downstream seam test inherits this function's error.
- `splitAntimeridian` interpolate: inserted points at exactly ±180, lat to 1e-12. Linear interpolation of a 2-point segment has no truncation error, so anything looser would be hiding a bug.
- Cone constant LCC 33/45: **the mirror's value** (V1) — this document says 0.6304962 ± 1e-6 and that number is a claim to check.
- `greatCircle` Paris (2.3522, 48.8566) → New York (−74.0060, 40.7128): the mirror computes the spherical value at the authalic radius; the tolerance is set from the mirror, and the *reason* for any gap to the commonly quoted 5837 km is stated (spherical vs geodesic).

**5. The oracle.** O3 (analytic: haversine has a closed form; wrapping has an exact modular definition), O4 (`pyproj` for the cone constant and the great-circle comparison — `pyproj.Geod` gives the geodesic against which the spherical difference is quantified rather than hand-waved), and v1's own test file for the three `splitTracks` scenarios (O12, for behavioural continuity only, not for correctness).

**6. Test categories.** All seven ship somewhere in this stage:
- `contract` — every documented identifier fires; idempotence; orientation preservation; descending lat accepted; NaN in `Z` accepted but not in coordinate vectors; the deferred region error.
- `reference` — cone constant and great-circle against O4.
- `precision` — the exactness claims above.
- `robustness` — degeneracy **from the algebra**: LCC with `p1 = -p2` gives `n` exactly 0 (not "roughly zero"); a 2-point grid; an all-NaN track; empty region spec; `MinTrackPoints` larger than the whole track.
- `vectorisation` — `wrapLongitude` on a 1000-element array equals 1000 scalar calls **bitwise**.
- `metamorphic` — `splitAntimeridian` idempotence (`isequaln` on re-application); `wrapLongitude` idempotence; `splitTracks` invariance under adding a constant to all times; `greatCircle` destination is the exact inverse of distance+bearing to 1e-9°.
- `speed` — the four ratios in §2.4.3's Stage A rows, through `assertRatioBudget`, tagged *predicted* until V5 is discharged.

**7. Definition of done.** Green gate per §2.6.1. Every deliverable's help carries an ACCURACY block naming its oracle by register id. Category coverage table shows no gap outside `EXEMPTIONS.md`. The deferred region test exists and is documented as Stage C's obligation.

---

### 7.4 STAGE B — L1 core math

**1. What is being built.** The numerical heart: 16 projections forward and inverse, distortion diagnostics, statistics, regridding, hillshading and colour. This is the stage the whole toolbox's credibility rests on, and the one where the oracle register does most of its work.

**2. Depends on.** Stage 0 and Stage A green.

**Checkpoints** — consecutive turns in one chat, each with its own confirming run:
- **B.1** `project`, `unproject`, `scaleFactors`
- **B.2** `quantile`, `symmetricLimits`, `niceTicks`, `regrid`, `hillshade`
- **B.3** `colormaps`

**Reference files to attach:** v1 `geoProject.m`, `geoResampleGrid.m`, `geoPercentileRange.m`, `geoNiceTicks.m`, `geoNiceGraticuleStep.m`, `geoColormapPreset.m`, `geoDiscretizeColormap.m`, `geoMapToTruecolor.m`. **Start from these files where a deliverable says "port"** — do not rewrite verified code.

**3. Deliverables.**

**B.1.1 `geo.project(lon, lat, crs)`** — port v1 `geoProject` with four mandatory repairs and one addition:

- **F2 Robinson**: wrap the longitude difference with `geo.wrapLongitude` **before** the table scaling. v1 passed raw `LON - lon0` while every other case wrapped first.
- **F3 Mercator**: latitudes outside `crs.Domain.LatLimit` return **NaN**. v1 clamped to ±85°, silently drawing data at the wrong place. NaN is the toolbox-wide out-of-domain contract and Mercator is not exempt.
- **F12**: all domain clipping reads `crs.Domain`. **No literal `cosc` threshold may appear in this file.**
- Conics use `crs.ConeConstant` rather than recomputing `n`.
- **Add `"hammer"`**: the Aitoff kernel with the √2 equal-area modification (O2). Reuse the existing Winkel Tripel Aitoff path.

Port faithfully, because the review found them correct: polar stereographic in the Snyder 21-8/21-9 form with its hemisphere-dependent Y sign and far-pole NaN; the shared conic scaffolding and tangent-case limit; Mollweide Newton–Raphson (**add** early exit at `max|δ| < 1e-13`, cap 15 iterations, keep the exact-pole assignment); Winkel Tripel with `φ₁ = acos(2/π)` and the sinc guard near α = 0; sinusoidal, equirectangular and the azimuthal family; NaN-as-gap propagation throughout. Convenience: `lon (1,:)` with `lat (:,1)` auto-meshgrids. Output in Earth radii.

**B.1.2 `geo.unproject(x, y, crs)`** — new; the inverse for all 16. Points outside the image return NaN; `lon` wrapped to the CRS window. Closed forms (O1 inverse formulae) for equirectangular, mercator, sinusoidal, transversemercator, mollweide (`θ = asin(y/√2)`), hammer, the azimuthal family (`ρ → c`, standard oblique inverse), polarstereographic, and the conics (LCC via `tan(π/4+φ/2) = (F/ρ)^(1/n)`). Iterative: **Robinson** by **root-finding on the forward PCHIP** (bisection on [0°, 90°], which is monotone by construction and cannot fail, then Newton using the interpolant's own derivative) — **not** by PCHIP on the swapped table. Measured: swapping gives 0.30° round-trip error, root-finding gives 1.4e-13 (PV-004). Near the pole `dY/dlat ≈ 0.0048/deg`, so a 1e-3 interpolant discrepancy becomes a 0.2° latitude error; **Winkel Tripel** by 2-D Newton with an analytic Jacobian from the equidistant-cylindrical start, ≤10 iterations, convergence 1e-12, **NaN on divergence — verified by re-evaluating the forward at the solution and NaN-ing any point whose residual exceeds 1e-9, not by trusting the loop to have converged.** Without that check the mirror returned errors up to 174° near the antimeridian while looking like a successful inverse (PV-010). About 0.8% of a uniform in-domain sample falls in that region.

This function is why round-trip testing, correct graticule labels, projected-space picking and distortion diagnostics are possible at all — v1 had no inverse.

**B.1.3 `geo.scaleFactors(lon, lat, crs)`** — `h`, `k`, `AreaScale`, `OmegaDeg` (O1 ch. 4). Central differences on `geo.project`, step 1e-6°, metric-corrected by `cos(lat)`. **Document the choice**: one code path for all 16 rather than 16 analytic derivations, accuracy ~1e-8, verified against the analytic values below.

**B.2.1 `geo.quantile(Z, p)`** — type-7 (`h = (n-1)p/100 + 1`) over finite elements. No toolbox `quantile`/`prctile`. Fixes F10: `geo.quantile([1 2], 50)` **must** be 1.5.
**B.2.2 `geo.symmetricLimits(Z, p)`** — `[-a a]` with `a = geo.quantile(abs(Z), p)`, `p` default 98; degenerate → `[-0.5 0.5]`.
**B.2.3 `geo.niceTicks(lo, hi, options)`** — merges v1's two; `Mode "linear"|"graticule"`, `TargetCount [6]`; graticule set `[0.1 0.2 0.25 0.5 1 2 3 5 10 15 20 30 45 60 90]`; **ceiling policy** — smallest nice step ≥ span/TargetCount, fixing F16's nearest-snap.

**B.2.4 `geo.regrid(...)`** — port `geoResampleGrid`, two upgrades. Signatures: `geo.regrid(srcGrid, lonQ, latQ, options)` and the raw six-argument form. Options `Method "bilinear"|"conservative"|"nearest" ["bilinear"]`, `CenterLongitude [0]`, `UseParallel "auto"|"never"|"always" ["never"]`.
- **F4 periodicity**: keep v1's rewrap/sort/dedup, then — if the source spans a full circle (`last - first ≥ 360 − 1.5·median step`) — **pad one wrapped column each side** before building the `griddedInterpolant`.
- **Conservative**: first-order area-weighted remap for rectilinear grids. Weight = (longitude overlap) × (`sin latN − sin latS` overlap), i.e. true spherical cell area; interval overlap in each dimension, sparse weight assembly, no polygon clipping needed. NaN sources excluded with renormalisation; no valid overlap → NaN. Motivation in the help: **bilinear resampling of mass/EWH fields is not mass-conserving.** `UseParallel` tiles target rows when a pool exists and `numel(Zi) > 4e6`.

**B.2.5 `geo.hillshade(lon, lat, topo, options)`** — new; D-009. Horn 3×3 gradients via `conv2`. **The correctness point**: x spacing is `R·cos(lat)·dlon_rad` **per row**, y spacing `R·dlat_rad` — a naive gradient ignores the metric and mis-shades high latitudes. Lambertian `cos(incidence)` clamped at 0; `shade = Ambient + (1-Ambient)·lambert`. Options `Azimuth [315]`, `Elevation [45]`, `ZFactor ["auto"]` (relief scaled so median slope ≈ 30°; formula written out, **and its span recorded per §2.11**), `Method "horn"`, `Multi [false]` (USGS azimuths 225/270/315/360, sin² weights), `Ambient [0.35]`. NaN topo → shade 1; NaN neighbours → one-sided differences.

**B.3.1 `geo.colormaps(cmd, …)`** — merges v1's three. `"get"` (port the preset list; **add an original perceptual blue-white-red diverging ramp for signed anomalies — generate it, do not reproduce a third-party colormap's tabulated values, and say in the help that it is original**), `"discretize"`, `"truecolor"` (port `geoMapToTruecolor` with `UnderColor`/`OverColor`/`MaskColor`/`Mask`, **plus new `Shade=`** — composition `rgb .* Shade` broadcast over the third dimension, stated explicitly in the help and asserted exactly; the `Ambient` term inside `hillshade` is what prevents fully black shadows).

**4. Accuracy requirements, with reasons.**

Every figure below is **a claim from this document, and V1 says it is unmeasured.** The mirror computes each one first; a disagreement is a finding reported before any MATLAB is written.

| Claim | Value | Tolerance | Why this tolerance |
|---|---|---|---|
| Mercator `y(35°)` | `ln(tan(45+17.5°))` = 0.6528366 | 1e-6 | Closed form; 1e-6 is the printed precision of O1's table, not the achievable accuracy |
| Polar stereographic `ρ(70°)/R`, SP=71 | **0.3430474163** ~~0.6116372~~ | 1e-9 vs mirror | **CORRECTED (PV-002).** The old figure matched no evaluation of any formula, spherical or ellipsoidal. Mirror and PROJ agree to 1e-10 on 0.3430474163 = (1+sin 71°)·tan(10°) |
| LCC 33/45, lon0=−96, lat0=23, at (35°, −75°) | x = 0.2966785 R, y = 0.2462112 R | 5e-6 | O1 p.296 worked example |
| Robinson at table nodes, lat=50 | **X = 0.8679, Y = 0.6176**, giving y = **0.8351805** R ~~X 0.9427, Y 0.5722~~ | 1e-12 | **CORRECTED (PV-005).** The old values were X-table entries read as Y and taken from the wrong rows: 0.9427 is X at lat **35**, 0.5722 is X at lat **85**. PCHIP must still reproduce its own nodes exactly |
| Round-trip fwd→inv, 10⁴ in-domain points per projection | — | ≤ 1e-9°, **except Lambert azimuthal ≤ 1e-8°** | Measured: 13 of 16 at ≤ 4e-12; Robinson **1.4e-13** and Winkel Tripel **4.6e-13** once the methods below are used. **The Robinson 5e-4 exception is withdrawn (PV-004)** — it was an artefact of the prescribed inversion method, not of the projection. Lambert measures 4.6e-9, inherent to `asin` conditioning at the antipodal rim (PV-010) |
| Round-trip inv→fwd on the projected image | — | ≤ 1e-9 in x,y | same, same exceptions |
| Equal-area integral, **pseudocylindricals only** (mollweide, hammer, sinusoidal) | 4π | 1e-3 relative | Measured 2.5e-5 … 9.8e-5 at 1° quads — confirmed with 10× headroom. **Lambert and Albers removed (PV-007)**: the azimuthal rim and conic apex are singular, so a global quad integral there measures discretisation, not the projection. `AreaScale` is the right instrument for those and passes at 2.4e-8 |
| `AreaScale` for equal-area projections | 1 | 1e-6 | Central differences at step 1e-6° |
| `h == k`, `ω ≤ 1e-4` for conformal projections | — | 1e-6 | same |
| LCC `k == 1` on both standard parallels | 1 | 1e-6 | same |
| Mercator `k == sec φ` at 0°, 30°, 60° | — | 1e-6 | same |
| Conservative regrid mass closure | — | **`TolMass` as measured in Stage 0** | V7: 1e-12 is a guess; the achievable double-precision floor at production size is what the tolerance must be |
| Seam test: 0:359 source, query at −0.5 | `mean(Z(:,1), Z(:,360))` | 1e-12 | Exact bilinear midpoint; **v1 fails this** — record that in the comment |
| Hillshade of flat terrain | `Ambient + (1-Ambient)·sin(Elevation)` | 1e-12 | Analytically exact |
| Hillshade metric: same ramp at lat 0 vs 60 | slope ratio `cos(60°)` | 1e-6 | **The test that catches a missing `cos(lat)`** |
| `truecolor` with `Shade = 0.5` | every channel halved | 1e-12 | Exact by the documented formula |
| Robinson fix (F2) | `project(359, 10, robinson)` has x < 0, \|x\| < 0.02 | — | v1 returned +3.0 |
| Mercator fix (F3) | `project(0, 87, mercator)` is NaN | — | v1 returned the value for 85° |

**5. The oracle.** **O4 is the primary oracle for this stage and discharges V2**: all 16 projections, forward and inverse, cross-checked against `pyproj` over dense in-domain samples. O1/O2 supply the published point values; O3 the analytic invariants; O7 the conservative weights; O8 the Horn hillshade. Where PROJ lacks a projection (Robinson's exact table variant, the Winkel Tripel inverse), say so and fall back to O1/O2 plus the round-trip — **and record the gap in `mirror/LIMITS.md`**.

**6. Test categories.**
- `contract` — meshgrid expansion; size-mismatch identifiers; NaN propagation; **every projection NaN outside its domain**; out-of-image NaN for `unproject`; `p` outside [0,100] rejected; all-NaN inputs behave as documented.
- `reference` — the table above against O1/O2/O4/O7/O8.
- `precision` — the round-trip suites and the analytic invariants, each with the stated tolerance and a comment naming its source.
- `robustness` — degeneracy **from the algebra**: exact antipode for the azimuthal family; `cosc` exactly 0 for gnomonic; Mollweide exactly at the poles; conic apex; a source grid with one row; an all-NaN source; a query grid entirely outside the source; `Elevation = 90°` (light straight down) in hillshade; a constant field for both regrid methods.
- `vectorisation` — `project`/`unproject`/`quantile`/`hillshade`/`truecolor`: batched equals per-element, **bitwise** for `project` (elementwise arithmetic — §4.6 permits bit-identity only here); eps-level for `regrid` (matrix product, may block differently) with the reason stated.
- `metamorphic` — **longitude-shift equivariance**: `project(lon+Δ, lat, crs(lon0+Δ)) == project(lon, lat, crs(lon0))` to 1e-12 (this is the property F2 violated); regrid **split/merge** (regridding in two steps equals one, eps-level); regrid invariance under source row permutation; `quantile` permutation invariance (bitwise); hillshade E–W mirror symmetry under azimuth reflection; `niceTicks` scale equivariance.
- `speed` — the eleven Stage B ratios in §2.4.3, through `assertRatioBudget`, each stating N and its expected value beside the budget.

**7. Definition of done.** Green gate. Every value in the accuracy table either confirmed by the mirror or reported as a finding with its measurement. The three pinned regression tests (Robinson wrap, Mercator NaN, regrid seam) exist and pass. `mirror/LIMITS.md` updated with everything O4 could not certify. V1 and V2 discharged in the debt table, or explicitly not, with the reason.

---
### 7.5 STAGE C — L2 I/O and caching

**1. What is being built.** One coastline reader replacing four, the topography reader extracted from where v1 buried it, and the cache that stops both being re-run on every plot.

**2. Depends on.** Stages 0, A, B green.

**Reference files to attach:** v1 `geoCoastlineFromShapefile.m`, `geoCoastlineFromGSHHG.m`, `geoCoastlineFromNetCDF.m`, `geoCoastlineFromText.m`, and from `geoImagesc.m` the locals `localReadTopographyFile`, `localReadWorldFile`, `localParseWorldFileContents`, `localReadEmbeddedGeoTIFFTags`, `localReadNetCDFTopography`, `localFindNcVar`, `localLoadBuiltinCoastline`, `localLoadBuiltinRivers`. **Start from these files.**

**3. Deliverables.**

1. **`geo.readCoastline(source, options)`** → `[xy, meta]`. `source`: `"builtin"`, a filename (`.shp`/`.b`/`.nc`/`.nc4`/`.cdf`/`.txt`/`.dat`/`.mat`), or a validated Nx2 array. Options `Format ["auto"]`, `Levels [1:6]` (GSHHG), `Split "break"|"interpolate" ["interpolate"]`. `meta` carries `Source`, `Format`, `NumParts`, `NumPoints` and **`Provenance`** (`"verified"` | `"unverified"`) — §2.7's metadata rule, and the mechanism behind OB-3.
   Port the parsers faithfully. Preserve v1's deliberate absence of an `isfile` pre-check (`fopen` searches the MATLAB path, `isfile` does not) **and its comment saying why**. Preserve the shapefile's record traversal by declared content length, and the GSHHG microdegree scaling with 0–360 → ±180 rewrap. **Preserve v1's CONFIDENCE NOTE verbatim** until O6 discharges V3.
   Three changes: **(a)** cell-accumulate and `vertcat` once (F13 — full-resolution GSHHG is ~180 MB and v1's growth is O(N²)); **(b)** delete each reader's private jump code and call `geo.splitAntimeridian` (§2.7, one authority); **(c)** GSHHG level 5/6 polygons spanning ≥ 359° are closed via the South Pole — append `(lonEnd,-90)`, `(lonStart,-90)` **before** splitting (F17).
2. **`geo.readGrid(source, options)`** → `geo.grid`. NetCDF via `ncread` with variable auto-detection (port `localFindNcVar`'s candidate list), image + worldfile or embedded GeoTIFF tags, `.mat`, or raw arrays. Options `Variable [""]`, `WorldFile [""]`, `Lon`, `Lat`. Port v1's honest warnings about misread pixel ranges (signed ocean depths read as unsigned).
3. **`geo.cache(cmd, …)`** — `"getCoastline"` (key: resolved absolute path + mtime + options hash, **as a struct, never a concatenated string parsed back apart** — §2.7), `"getProjected"` (plus CRS hash), `"clear"`, `"stats"` (entries, approximate bytes, hits, misses). Persistent within session, LRU-bounded at 20 entries, bound documented.
   **F4-class hazard**: a cache is a preserving mechanism, and §F4 says these are exactly the mechanisms that destroy. State explicitly what happens on eviction, on a changed mtime, and on an error mid-parse — and **test that a failed parse leaves no poisoned entry**.
4. **Close the `geo.region` file hook** left by Stage A: route filename specs to `geo.readCoastline`, apply `Padding` to the derived box as the polygon path does, delete the TODO marker, and **convert** Stage A's deferred-error test into a success test rather than deleting it.
5. **`tests/data/makeFixtures.m`** — pure MATLAB generating the binary fixtures, so nothing third-party is shipped and no network is needed: a 2-record shapefile (one PolyLine crossing the antimeridian, one Polygon) written by hand with `fwrite`, big-endian header and little-endian record content with correct content lengths; a deliberately truncated shapefile; a Point-type shapefile for the unsupported-geometry path; a 3-polygon GSHHG file with levels 1, 2 and 5, the level-5 polygon spanning 0–359.9° to exercise pole closure; a text file with a blank-line separated part; a small NetCDF grid via `nccreate`/`ncwrite`.
   **§3.15 applies**: the fixture must share the target's failure surface. One source project validated a reader against a synthetic dimension order no real product file uses, and it failed on first contact with a real file. **Where a fixture's arrangement is a guess, say so in `mirror/LIMITS.md`.**
6. Test class deriving from `GeoMapTestCase`.

**4. Accuracy requirements.** Shapefile coordinates round-trip **exactly** (doubles written equal doubles read — `isequal`, not a tolerance, because the format stores IEEE doubles and anything less would hide an endianness bug). GSHHG to 1e-6° (microdegree quantisation is the format's own floor). The antimeridian polyline returns split with Stage A's interpolated ±180 points. The level-5 polygon returns with two vertices at lat exactly −90.

**5. The oracle.** **O5 (a real Natural Earth `.shp`) and O6 (a real GSHHG `.b`) are the oracles that matter**, and both are currently unfilled. The generated fixtures are a *contract* instrument, not a reference one: a reader validated only against files it wrote itself is checked against a copy of its own assumptions (§F3's corollary). **If O5 and O6 remain unfilled at this stage, the reference tests are deferred with an explicit re-entry criterion, the debt rows stay open, and the shipped `Provenance` field reads `"unverified"`.** That is an acceptable outcome; pretending otherwise is not. O9 (ETOPO) and O10 (`topo.mat`) certify `readGrid`.

**6. Test categories.** `contract` (unsupported extension, truncated file warning, no matching level, no geometry, unrecognisable NetCDF variable naming the candidates it tried); `reference` (O5/O6/O9/O10, deferred if unfilled); `precision` (the round-trip exactness above); `robustness` (**failed parse leaves no cache entry**; zero-length file; a file that is a directory; cache eviction at the LRU bound; mtime change invalidating); `metamorphic` (reading the same file twice through the cache is `isequaln` to reading it twice with the cache cleared between — the cache is *transparent*, which is the property that matters); `speed` (the two Stage C ratios). `vectorisation` exempt with reason.

**7. Definition of done.** Green gate. Stage A's deferred test converted, not deleted. Every cache-hazard case tested. V3 discharged or explicitly still open with the `Provenance` mechanism shipped and OB-3 still standing.

---

### 7.6 STAGE D — L3 cartographic elements

**1. What is being built.** The graphics layer: one shared basemap engine plus twelve composable elements, replacing v1's one 3413-line function and its two near-clones (F8), and one internal layout manager replacing five plumbing functions (F15).

**2. Depends on.** Stages 0, A, B, C green.

**Checkpoints:** **D.2 is split into D.2a** (`coastline`, `scalebar`, `northarrow`, delivered 16-Aug-2026, R-012) **and D.2b** (`colorbar`, `inset`) - five elements in one checkpoint was too much to review at once, and the three delivered share a shared polyline projector that the other two do not need. **D.0** `geo.readGrid` window and stride selection, and the shipped topography sample — *added 16-Aug-2026, see below* · **D.1** `internal.layout`, `basemap`, `graticule`, `frame` · **D.2** `coastline`, `scalebar`, `northarrow`, `colorbar`, `inset` · **D.3a** `overlayPolygons`, `stipple`, `overlayContours` - the field overlays, under the graticule (delivered 16-Aug-2026, R-014) - and **D.3b** `overlayTrack`, `overlayPoints`, over it at z = 5 (delivered 16-Aug-2026, R-015). **STAGE D IS COMPLETE.**

**D.1 delivered 16-Aug-2026, R-010.** `geo.internal.layout`,
`geo.internal.avoidRectCollisions`, `geo.internal.elementExtent`,
`geo.basemap`, `geo.graticule`, `geo.frame`. Four items bind D.2 and D.3:
nothing rediscovers a handle (an element's objects live in the layout
registry under its kind); `H.DataLimits` is pristine and every resize
recomputes from it, never from the current limits; the z-ladder is a
contract and is asserted; and `geo.internal.elementExtent` is where an
element gets its projection and extent, so D.2 must call it rather than
grow a fourth copy of the same twelve lines.

**D.0 — why a Stage C reader is amended in Stage D's branch.** ETOPO 2022 arrived after Stage C merged. `ncread` returns double, so the 60-arc-second global field is 1.74 GB resident and the 30-arc-second one 6.95 GB, and `geo.readGrid` had no way to ask for less. D.1's basemap cannot use the data without it. Put in its own checkpoint rather than folded into D.1, because a graphics checkpoint quietly containing a reader change is exactly what stage attribution exists to prevent. **Delivered 16-Aug-2026, R-009**; oracles O9 and O10 filled in the same round. Three consequences bind D.1 onward: a window COVERS its region and may exceed it by one cell per edge; a seam-crossing window returns longitude continuing past 180 rather than wrapped; and `Stride` subsamples, at 184x the per-cell cost of a contiguous read on a compressed file, so a decimated global overview belongs in `geo.cache` and not in a re-read.

**Reference files to attach:** v1 `geoImagesc.m` (whole), `geoSegmentedFrame.m`, `geoAttachFrameResize.m`, `geoChainCallback.m`, `geoAttachResizeCallback.m`, `geoRegisterInsetRect.m`, `geoGetOtherInsetRects.m`, `geoAvoidRectCollisions.m`, `geoScaleBar.m`, `geoNorthArrow.m`, `geoCompassAnchor.m`, `geoGmtColorbar.m`, `geoImagescTrack.m`, `geoImagescPoints.m`.

**3. Deliverables.**

**D.1.1 `geo.internal.layout`** — one manager per figure, replacing `geoChainCallback`, `geoAttachResizeCallback`, `geoRegisterInsetRect`, `geoGetOtherInsetRects` and the per-element resize callbacks. Stored in **one reserved field**, `fig.UserData.geoMapLayout`, documented as reserved — not `appdata`, and not manual `SizeChangedFcn` chaining, which broke in v1 if any other toolbox touched the property. Mechanism: one `addlistener(fig,'SizeChanged',…)`. API used only by L3: `layout.register(ax, kind, updateFcn)`, `layout.rects(ax)`. **Port `geoAvoidRectCollisions` verbatim** — its geometry was reviewed and is correct.

**D.1.2 `geo.basemap(G, crs, options)`** → `[figH, axH, H]`. Pipeline: wrap → project → `geo.hillshade` on `Topo` (else `Z`, unless `Hillshade="off"`) → `geo.colormaps("truecolor", …, Shade=…)` → **one** `surf` at z=0, `FaceColor` flat truecolor. **No `light`, no `material`, no `shading interp`** — D-009, and the Stage 0 audit enforces it. NaN cells keep flat `FaceAlpha` transparency over the `NaNColor` background (safe now that interp is gone). Use `clim()`; **never `caxis`, and never name a variable `clim`** (F11). Options carry over v1's raster surface: `Colormap`, `ColormapName`, `CLim`, `CLimMode`, `CLimPercentile`, `DiscreteLevels`, **`Divergent [false]`** → `geo.symmetricLimits`, `Hillshade "single"|"multi"|"off"`, `Azimuth`, `Elevation`, `Ambient`, `NaNColor`, `Mask`, `MaskMethod`, `MaskThreshold`, `MaskPolygon`, `MaskPolygonSide`, `MaskColor` (port both of v1's helpful warnings), `Parent`. Registers with the layout manager; returns a named handle struct — **nothing downstream may rediscover handles with `findobj`** (§2.7, audited).

**D.1.3 `geo.graticule(ax, crs, options)`** — port v1's construction; densify so no projected segment exceeds 1/200 of the map diagonal; clip to `crs.Domain`; z=3. **Labels placed via `geo.unproject`** plus the true local meridian/parallel direction from finite differences of `geo.project`, replacing v1's tangent heuristics — record in a comment that those heuristics were the source of several compounding azimuthal label bugs. Label gap maintained by the layout manager.

**D.1.4 `geo.frame(ax, crs, options)`** — port `geoSegmentedFrame` in full: graticule-aligned fishnet, exact-rectangle and fixed-count variants; `Thickness`, `Colors`, `Style`; z=6; resize via the layout manager.

**D.2.1 `geo.coastline(ax, crs, options)`** — `Source` (anything `geo.readCoastline` takes) `["builtin"]`, **`Kind "coastline"|"river"|"outline"`** collapsing v1's three near-identical paths into one, `Color`, `LineWidth`, `LineStyle`. Through `geo.cache("getProjected")`. Clip via `crs.Domain` — **delete `localVisibleRadiusDeg`**; the domain is declared now (F12). z=4.

**D.2.2 `geo.scalebar(ax, crs, options)`** — port the bar construction (alternating segments, km/mi, label placement, thickness, location presets including `"auto"`), calibrated at the map centre via `geo.greatCircle`.
**Behaviour changed by D-006**: evaluate `geo.scaleFactors` at the axes extent corners and centre; **draw the bar, and additionally** warn `geo:scalebar:ScaleVaries` naming the measured percentage, and **record the measured variation in the returned handle struct's metadata**. Do not refuse. §4.5: a library that will not let you do the thing you came to do is not protecting you; scale variation is suspicious, not provably meaningless, and a caller may legitimately want a bar on a regional inset of a global CRS. The threshold above which the warning fires comes from **Stage 0's measured table** (V8), not from a guess.

**D.2.3 `geo.northarrow(ax, crs, options)`** — port the geometry and anchor logic (`geoCompassAnchor` folds in as an internal helper). Orientation from projecting a short northward step at the anchor. **Two positional arguments, not fifteen** (F7).

**D.2.4 `geo.colorbar(ax, options)`** — merge v1's four implementations (native path, `geoGmtColorbar`, two copies of `localAddHalfColorbar`, `localAddDualScaleColorbar`) into `Style "native"|"gmt"|"half"|"dual" ["gmt"]`, preserving discrete level ticks, under/over triangular end caps, the dual topography+data scale, side selection, and resize-aware positioning via the layout manager.

**D.2.5 `geo.inset(ax, crs, options)`** — port `localAddMapInset`: locator globe with the extent rectangle, own axes, content drawn once and only repositioned on resize; collision via `layout.rects`.

**D.3 Overlays** — `geo.overlayTrack` (port v1's line-gradient, wiggle, bicolor wiggle and marker styles on a `geo.track`; runs split by the NaN convention **and** `geo.splitAntimeridian`; per-run truecolor; z=5); `geo.overlayPoints` (scatter/bubble, nice size-legend values, legend registered with the layout manager; z=5); `geo.overlayContours` (port `localAddContours`; **add** `LabelSpacing` and dashed negatives for anomaly maps; z=1); **`geo.overlayPolygons`** (new — mascon and basin fields, which a regular-grid `surf` cannot represent at all: cell array of Nx2 outlines or one NaN-separated array, one value per polygon, projected, split at the antimeridian into patches **sharing one value**, truecolor `FaceColor`, `Colormap`/`CLim` identical in meaning to `basemap`'s so a mascon layer can sit on a hillshaded background, domain-boundary clipping into visible parts; z=2); **`geo.stipple`** (new — significance masking: logical mask on a lon/lat grid, `Style "dots"|"hatch"`, `Density [2000]`, dots subsampled by a **regular stride, never random**, so output is deterministic and testable; hatch as one NaN-separated line object clipped to the mask; z=2).

**4. Accuracy requirements.** Geometric, at `TolGeom` unless stated: mollweide global surface XData spans ±2√2 to 0.1%; equirectangular's 0° meridian label at x = 0 ± 1e-9; frame patch count equals the computed segment count for a known extent and step; north arrow on polarstereographic at anchor longitude 90° rotated 90° ± 0.5°; the resize test — halve the figure width, `drawnow`, frame on-screen thickness in points changed by **< 5%** (this is the layout manager's entire job, and the figure is the tolerance the eye can see at print size).

**5. The oracle.** Weakest stage for oracles, and that is stated rather than glossed: geometry is checked against **closed-form projected coordinates computed by Stage B** (which is itself certified against O4) — an internal reference, but one certified externally one layer down. Nothing outside the project certifies a MATLAB frame's appearance. `geo.scalebar`'s distance calibration is checked against O4's geodesic with the spherical difference quantified.

**6. Test categories.** `contract` (basemap rejects a bare matrix; `Divergent` on all-positive data still gives symmetric `clim`; `Hillshade="off"` yields CData identical to `truecolor` without `Shade`; **idempotence — a second call replaces rather than duplicates**, via tag + delete, asserted by constant handle count); `precision` exempt for graphics per §2.3.2, **except** the geometric assertions above which run under `contract`; `robustness` (zero-span extent; a single-cell grid; an all-NaN grid; an extent entirely outside the projection domain; a figure resized to near-zero; **a mask that is all true and all false**, which is exactly the case v1 warned about); `metamorphic` (**draw-order independence** — elements applied in two different orders produce the same object set and the same z-levels; this is what "composable" means and it is otherwise only an intention); `speed` (the Stage D ratios, tagged **weak**). `vectorisation` exempt with reason.

**7. Definition of done.** Green gate. No `light`/`material`/`shading interp` anywhere in the stage (audited). No `findobj` rediscovery (audited). The five v1 plumbing functions fully absorbed. `geo.scalebar` draws and reports rather than refusing (D-006), with the threshold from Stage 0's table.

---

**RESOLVED 16-Aug-2026 — the transverse Mercator question was the wrong
question.** D.1 raised the 0.5°-versus-5° clip margin as an open
question, on the evidence that transverse Mercator was the one projection
whose graticule could not meet the smoothness criterion. It was not the
clip. The offending segment measures exactly 2π and sits on the meridians
120° from the central meridian, where the `atan2` giving y flips branch:
a **branch cut**, which no amount of sampling resolves and which was
being drawn straight across the map. `geo.graticule` now breaks any
segment that will not shrink under bisection, all sixteen projections
meet the criterion, and **no change to any clip is needed**. The margin
inconsistency is real, much smaller than it looked, and no longer blocks
anything. R-011, PV-080.

---

### 7.7 STAGE E — L4 fronts

**1. What is being built.** Six thin orchestration functions that make the common cases one call, and the export path.

**2. Depends on.** Stages 0, A–D green.

**HARD RULE.** Each front is at most ~200 lines of orchestration calling **only public `geo.*` functions** in the documented z-order. **Zero drawing primitives**: no `surf`, `patch`, `line`, `text`, `scatter`, `colorbar` or `annotation`. If one is needed, the missing capability belongs in an L3 element — **stop and flag it as an open question rather than inlining it**. This is what stops F8's monolith regrowing, and §7.4 of BEST_PRACTICE names "make it robust" as unfalsifiable; this rule is falsifiable, and Stage E ships the test that falsifies it.

**Reference files to attach:** v1 `geoImagesc.m` (for its **option surface and orchestration order only**), `geoImagescTrack.m`, `geoImagescPoints.m`, `geoImagescTimeSeries.m`, `geoImagescMulti.m`; plus `records/v1_option_inventory.md` from Stage 0.

**3. Deliverables.**

1. **`geo.map(G, crs, options)`** — order: `basemap` → `overlayContours` → `overlayPolygons`/`stipple` → `graticule` → `coastline` (coastline, rivers, region outline) → `overlayPoints` → `frame` → `colorbar` → `scalebar` → `northarrow` → `inset` → `export`. Also accepts the raw `(lon, lat, Z, crs)` triplet. **Option names carry over from v1 1:1 wherever the feature survived** — use Stage 0's inventory, not recollection. Three deliberate differences, documented: the projection options are gone (the `crs` argument replaces them) and passing `'Projection'` raises `geo:map:ProjectionOption` telling the user to construct a `geo.crs`; `Divergent`, `Stipple`, `Polygons`, `Region` are new; `Export` delegates.
2. **`geo.trackmap` / `geo.pointmap`** — extent resolution (explicit limits > `Region` > data bbox with `Pad`), then the **background as orchestration, not engine**: `geo.readGrid` builtin topography → `geo.regrid` at `BackgroundResolution` → `geo.basemap` → elements → overlay → colorbars (shared or the two half-bars) → size legend → scalebar, north arrow, export.
3. **`geo.timeseries(T, options)`** — port v1's multi-station series: vertical offsets, gap detection and breaking, uncertainty bands, style presets. Standalone or inside a `geo.panel` tile. **Uses `geo.splitTracks`' gap logic rather than duplicating it** (§4.1).
4. **`geo.panel(spec, options)`** — port `geoImagescMulti` on `tiledlayout`: mixed map and time-series panels, x-limit linking, map-point ↔ series linking. **Preserve the v1-proven equal-height mechanism**: match time-series heights to map plotted height via `PlotBoxAspectRatio`, and **document the constraint that forced it** — under `tiledlayout`, `set(ax,'Position',…)` is blocked. Do not attempt to "fix" this with `Position`.
5. **`geo.export(figs, files, options)`** — `Width`, `Height`, `Units ["centimeters"]`, `Resolution [300]`, `UseParallel ["never"]`. Port v1's proven export tail (`exportgraphics` with `print` fallback, exact centimetre sizing). **Batch mode**: arrays of figures and files; with a pool and more than one figure, dispatch via `parfeval`. **Critical design point, with a worked example in the help**: graphics handles cannot cross worker boundaries, so the parallel path takes a cell array of **builder function handles** (each creating its figure `'Visible','off'` on the worker), not live handles. Show both forms.
6. Test class.

**4. Accuracy requirements.** Panel map plotted heights equal within **2%** (v1's accepted criterion, carried forward deliberately — it is a visual-equality threshold, not a numerical one). Trackmap auto-extent contains every finite track point with the documented pad, asserted on the limits. A 17.0 cm PDF's page width 17.0 ± 0.05 cm; **if reading the produced PDF's page box in pure MATLAB proves impractical, assert `PaperPosition` instead and document the substitution at the assertion** — a substituted measurement that is labelled is evidence; one that is not is a claim.

**5. The oracle.** The composition guarantee is checked against **`geo.basemap` plus manual elements** — an internal reference, but the strongest available and the one that matters: it certifies that the fronts add no hidden behaviour. Export sizing is checked against the file the OS wrote.

**6. Test categories.** `contract` (raw-triplet equals `geo.grid` path — same `clim`, same surface size, `isequal` CData; `'Projection'` raises; malformed panel spec rejected); **the orchestration-purity test**, which `fileread`s the five front files and asserts zero matches for the forbidden primitives outside comments and help — written as a real test so the rule cannot silently erode; `robustness` (a track with one point; a panel with one tile; export to an unwritable path; a figure closed before export); `metamorphic` (calling `geo.map` twice on the same data yields identical CData — determinism through the whole stack); `speed` (the Stage E ratio, tagged weak). `reference` exempt for export with reason; `vectorisation` exempt.

**7. Definition of done.** Green gate. Orchestration-purity test passes. Every surviving v1 option name spelled identically **against the Stage 0 inventory**; every dropped one either mapped or raising a helpful error. V9 discharged.

---

### 7.8 STAGE F — Documentation, packaging, release, independent audit

**1. What is being built.** The release: the doc build and its sync gate, the packaging, the integration scenarios, and — as its own phase — the audit that assumes none of it.

**2. Depends on.** Stages 0, A–E green.

**3. Deliverables.**

1. **`tests/TestIntegration.m`** — three scenarios:
   - **GRACE-style figure**: a synthetic EWH anomaly grid → `geo.map` on mollweide with `Divergent`, a significance `Stipple`, coastline and GMT colorbar, exported to a PDF in `tempdir`. Assert the file exists, exceeds 10 kB, and every expected handle kind is present.
   - **Composed equals front**: the same map built once via `geo.map` and once by hand from `geo.basemap` plus elements in z-order. Assert identical surface CData (`isequal`) and identical `clim`. **This is the test that enforces the architecture's central guarantee.**
   - **Serial equals parallel**: `geo.regrid` conservative under `UseParallel="never"` and `"always"`, `isequal`, skipped via `assumeTrue(canUseParallelPool)`.
2. **`docbuild/build_help.m`** — pure MATLAB. Parses each public function's help into structured HTML, relying on §2.8.1's fixed headers. Emits per-function pages with typed/dimensioned I/O tables, the OPTIONS table, the **ACCURACY block**, the ERRORS block grouped by cause, syntax-highlighted examples, and resolved See-also links; one index grouped by layer; a **"choosing a projection"** guide; a **"GRACE workflow"** tutorial.
   **The builder reports completeness counted in the built artefact**: arguments documented / arguments **rendered** (§F1 — one source project parsed descriptions into its model for years while the renderer never read the field, and every audit stayed green because there was no text to disagree with).
   **Every example is extracted and linted at build time.** The builder verifies and reports zero broken See-also links.
   Projection guide content, written out in full: global anomaly/mass fields → mollweide or hammer (equal-area); global compromise → robinson or winkeltripel; regional mid-latitude → lambertconformal (conformal) or albers (equal-area); polar → polarstereographic; narrow N–S strips and tracks → transversemercator, navigation and small equatorial areas → mercator; hemisphere views → orthographic or lambert. **State prominently that the model is spherical, the resulting geometric error at most ~0.3%, and that this is a visualisation tool, not a survey tool.**
3. **`info.xml` / `helptoc.xml`** — registration under Supplemental Software so `doc geoMap` and the Help browser tree work; toc mirrors the layer grouping.
4. **Documentation sync gate** — added to `geoMapAudit`: cross-reads help, generated HTML, guide, README, CHANGELOG and `Contents.m`; fails on disagreement; **runs on a fresh mirror after the doc rebuild**. Version string authority is `Contents.m`; every other file repeating it is checked against that, never independently maintained.
5. **`GettingStarted.m`** — `%%`-sectioned script that publishes cleanly (quick start, composed workflow, GRACE example, projection-guide link); Matthias converts to `.mlx`.
6. **`Contents.m`** — version line, layer-grouped list whose one-line summaries **exactly match each function's H1**, verified by `TestContentsConsistency`. **The patch component is the test-point count** (§6.7): it moves when the evidence moves, and a pure rename correctly bumps nothing. The document revision is recorded alongside, in the same edit.
7. **`README.md`** — v1's structure updated, plus a **migration table**: old call → new call for the six main functions, and the `Projection` → `geo.crs` change.
8. ~~**`geoMap.prj`** — `matlab.addons.toolbox` spec.~~ **WITHDRAWN at F.6 (D-020).** `.mltbx` is deprecated; distribution is via git. The file that decides what a user receives is now `geoMapSetup`, which a developer runs and a user does not.
9. **`CHANGELOG.md`** — v2.0.0 entry referencing the F-numbers fixed **and the probe result for each** (a defect claimed fixed that never reproduced is not a fix).
10. ~~**Release checklist**~~ **COMPLETE, 22-Aug-2026.** `rungeoMapTests("all")` green on the bridge — **516 + 0 + 0, nothing filtered**; `buildtool check` clean; docs build with zero broken links, **43 functions, 398 arguments documented and 398 rendered**, and the pages **rasterised and read**; **a fresh clone with only the root on the path resolves `geo.map`, does NOT resolve `sha256OfText`, runs `GettingStarted` end to end and points `doc geoMap` at a `docs/html` that exists** — the closure rule verified from the user's side rather than the archive's; every debt row in Part 0 discharged; the ledger fully ticked.
11. **`RECORDS.md` final state** — one entry per stage, per Appendix D's template.

**4. Accuracy requirements.** Doc completeness counted in the artefact, target 100% of public arguments rendered; zero broken links; the version chain agreeing across all six files that name it.

**5. The oracle.** O11 (a published GRACE mascon EWH product) for the integration scenario's sign, magnitude and pattern over Greenland, West Antarctica and north India — **with the product's span written next to the expected numbers** (§2.11), and the expectation re-derived when a newer release supersedes it. The rendered manual is checked by rasterising and looking; there is no automated oracle for "the figure is right", and pretending otherwise would be worse than saying so.

**6. Test categories.** `contract` (Contents consistency; version chain; link integrity); `reference` (O11); `robustness` (doc build on a function with a deliberately malformed help block — it must fail loudly, not skip); `diagnostics` and `provenance` cross-cutting sweeps across the whole tree.

**7. Definition of done.** Release checklist complete, every item verified. **Then, and separately, deliverable 12:**

12. **The independent audit (BEST_PRACTICE §6.11).** Its own session, whose **only deliverable is findings**. Protocol: scope declared up front (suite integrity, documentation truth, numerical foundations, error handling, science reproduction); **no deference to green CI or a green gate**; every claim backed by an executed command; findings ranked by severity with evidence attached; **fix nothing until agreed**. One such audit of a fully green suite in a source project produced eleven findings, including a reader returning plausibly-shaped wrong values through a silent fallback and twenty-odd tests a single file rename would silently filter out. None is visible from inside the fix-as-you-go loop, because that loop only looks where it is currently working. **An auditor who fixes as they go stops finding.**

---

## Part 8 — Workflow measurement (BEST_PRACTICE §6.9)

*One row per stage, filled from each wrap. Cheap, and the only way to know whether pre-validation is still paying. Marked **(proposed)** in BEST_PRACTICE — if it has not told us anything by Stage C, that is a finding about the rule and it should be dropped rather than kept out of politeness.*

| Stage | Rounds | Findings from pre-validation | Findings from the run | Defects found later in shipped code |
|---|---|---|---|---|
| 0 | 4 | 15 | 21 | 3 (PV-035/036/037 — all in Stage 0.2 code, found at 0.3) |
| A | 3 | 6 | 10 | 1 (PV-043, in the Stage 0.2 harness, found the first time any code raised a warning) |
| B | 3 | 0 | 12 | 1 (PV-057, a documentation/code disagreement in the Stage 0.3 mirror) |
| C | 2 | 3 | 8 | 1 (PV-104, an export nondeterminism found at E.0) |
| D | 7 | 9 | 21 | 2 (PV-135 and PV-145, both in frame.m, both reported from a FIGURE rather than by the suite) |
| E | 7 | 4 | 16 | 1 (PV-136, the coastline clip, reported from a figure) |
| F | 12 | 11 | 34 | 4 (PV-129's misdiagnosis, the stale manual, PV-146, PV-147 — none visible from CI) |

**Reading at Stage F, offered rather than asserted.** The table has told us something and it is not what it was built to test. Pre-validation kept paying — 11 findings at F, against 34 from the run — but the column that matters is the last one. **Seven of the nine defects that reached shipped code were found by a human running the toolbox or by a run on the target machine, and none by CI.** PV-135, PV-136 and PV-145 arrived through `GettingStarted`; the stale manual, PV-146, PV-147 and PV-148 arrived through a bridge run. A suite of 516 points did not see any of them, because each was either a property of a FIGURE or a property of a HOST. That is an argument for the two instruments the checklist keeps and CI cannot replace: somebody looking at the output, and a second machine. Keep the row.

**Reading after Stage 0, offered rather than asserted.** Pre-validation is still paying, but the split has moved. At checkpoint 0.1 every finding came from pre-validation; at 0.3 **thirteen of sixteen came from execution**, and three of those came only from CI running on a machine unlike the author's. The instrument that earned its place this round is not the mirror but the **second machine**: a 1-core Linux runner disagreed with a 16-thread Windows box about a constructed ratio, and the twin triggers disagreed with each other on the same commit. If that holds at Stage A, it is an argument for treating CI as a measuring instrument rather than as a gate — and the row above is what will say so.

---

## Part 9 — Change log

*Append-only. Every deviation from this document lands here, including deviations this document made from itself.*

| id | Date | Change | Rationale |
|---|---|---|---|
| C-001 | 23-Jul-2026 | Handover revision 1.0 created: v1 review, v2 design, 19 work-package prompts | Initial review and redesign |
| C-002 | 23-Jul-2026 | Revision 1.1: 19 work packages restructured into six self-contained layer prompts | Reduce handoff friction; 19 chats was too many |
| C-003 | 13-Aug-2026 | **Revision 2.0: `BEST_PRACTICE_v4.md` adopted unanimously.** Document restructured: verification debt first, ledger second, binding rules third | Rules and workflows adopted as instructed |
| C-004 | 13-Aug-2026 | **Test taxonomy replaced.** Three tiers (`contract`/`numeric`/`speed`) → seven categories (§2.3) with an exemption register | §3.3. The old `numeric` tier collapsed `reference`, `precision` and `robustness`, and there was no category at all for `vectorisation` or `metamorphic` |
| C-005 | 13-Aug-2026 | **All 19 absolute speed budgets withdrawn and replaced by ratios** (§2.4.3), with one shared timing helper doing pairing, rotation and median-of-per-repeat-ratios | §3.4.1–3.4.9. An absolute figure cannot detect the change it was written for; one source project shipped a 1.30× regression behind one |
| C-006 | 13-Aug-2026 | **Self-contained stage prompts withdrawn.** Prompts now name binding handover sections instead of restating them | §7.1 and §4.1 — one authority per fact; a rule restated in a prompt drifts. This reverses C-002's central mechanism while keeping its six-stage structure |
| C-007 | 13-Aug-2026 | **Stage 0 created; harness moved from last to first** | §3.4.2 (one shared timing helper, before the first budget) and §5.8 (every instrument ships its fault-injection self-test in the same round). Recorded as D-004 |
| C-008 | 13-Aug-2026 | **Python mirror promoted to a shipped deliverable** with one owner per kernel, `LIMITS.md`, and import-never-re-derive | §2.2, §2.3. Recorded as D-005 |
| C-009 | 13-Aug-2026 | **Verification-debt table added as Part 0**, nine rows | §6.13. A handover that lists only what works is an advertisement |
| C-010 | 13-Aug-2026 | **Oracle register added as Part 3**, twelve rows, three unfilled | §3.2. "If you cannot name what this will be checked against that was not built here, the prompt is not ready" |
| C-011 | 13-Aug-2026 | **`geo.scalebar` changed from refusing to drawing-and-reporting** | §4.5. Recorded as D-006 — the one place adopting the best practices changed a *function's behaviour*, not just its evidence |
| C-012 | 13-Aug-2026 | **F1–F18 compressed from eighteen paragraphs to a table of one-liners**, each pointing at the check that replaces it; narrative moved to `RECORDS.md` | §6.1 — a trap that has become a check does not stay prose |
| C-013 | 13-Aug-2026 | **Every quoted number marked unverified (V1)**; no stage may assert one until the mirror reproduces it | §F2 — seven of ten consecutive failures in one source project were a value recalled rather than read |
| C-014 | 13-Aug-2026 | **Warning gate adopted**: exactly one identifier (`geo:internal:testProbe`) permitted in a clean run | §4.8 |
| C-015 | 13-Aug-2026 | Three-file split adopted: `HANDOVER` / `RECORDS` / `BEST_PRACTICE` | §6.1. Recorded as D-007 |
| C-016 | 13-Aug-2026 | **Revision 2.1: Stage 0 checkpoint 0.1 (mirror) delivered and executed.** 37 values measured; **4 handover claims refuted and corrected**, 33 confirmed | §3.1 — validate the specification before implementing it. Evidence in `RECORDS.md` R-002 |
| C-017 | 13-Aug-2026 | **Polar stereographic reference value corrected**, 0.6116372 → 0.3430474163 | PV-002. The old figure matched no evaluation of any formula in either model; it was invented in revision 1.0 with a note asking for confirmation, and the confirmation refutes it |
| C-018 | 13-Aug-2026 | **Robinson node values corrected**, X 0.9427 → 0.8679 and Y 0.5722 → 0.6176 at lat 50 | PV-005. The old values were X-table entries used as Y, from latitudes 35 and 85 |
| C-019 | 13-Aug-2026 | **LCC cone-constant claim annotated**, not corrected: 0.6304962 is the *ellipsoidal* Clarke-1866 value; the spherical value geoMap needs is 0.6304776973 | PV-011. A real number from a model geoMap does not use — BEST_PRACTICE F1's plausible wrong answer in its purest form |
| C-020 | 13-Aug-2026 | **Robinson round-trip exception (5e-4°) withdrawn**; inversion method changed from swapped-table PCHIP to root-finding on the forward PCHIP | PV-004. The exception was an artefact of the prescribed method, not of the projection: measured 0.30° → 1.4e-13 |
| C-021 | 13-Aug-2026 | **Equal-area global-integral test restricted to the pseudocylindricals**; Lambert and Albers moved to the `AreaScale` instrument | PV-007. The azimuthal rim and conic apex are singular; a global quad integral there measures discretisation |
| C-022 | 13-Aug-2026 | **Scalebar gate must read linear scale (h, k), not area scale**, and must sample strictly inside the extent | PV-009, PV-008. An area-based gate passes every equal-area projection — including global Mollweide, the exact case the gate exists to catch |
| C-023 | 13-Aug-2026 | **Default speed repeat count set to 16, not 15** | PV-012. "Use 15" and "use a multiple of the number of points" conflict for a two-point budget; balanced rotation wins, since an unbalanced order reintroduces the bias rotation exists to remove |
| C-024 | 13-Aug-2026 | Warning-inventory instrument documented as **under-reporting** (last identifier per test method only) | PV-013. Adequate for an emptiness gate, inadequate for counting; no count from it may be quoted |
| C-025 | 15-Aug-2026 | **Revision 2.2: the harness was EXECUTED.** Tier A established; V5 and V6 discharged; six defects found by running code that static analysis had already passed | R-004. The decisive lesson: two of the six passed the *green gate* as well, and only reading the log caught them |
| C-026 | 15-Aug-2026 | **Speed-fixture sizes must be measured, not chosen** | PV-016. A constructed 4× workload read **1.434** at N=2e5 with fixed cost at 85% of the small point and the two arrays straddling L3. The measured ladder (2e5→1.434, 1e6→3.491, 4e6→4.111, 1.6e7→3.942) is now a comment in the test |
| C-027 | 15-Aug-2026 | **No test may reset the record store**; the one test that proves `reset` works saves and restores | PV-020, PV-021. The report read "0 ratio records" while three speed tests passed — the exact silence §5.3 exists to prevent |
| C-028 | 15-Aug-2026 | Three stale `%#ok<AGROW>` pragmas removed | Found by MATLAB's Code Analyzer; the project's own static checker was blind to them. An unnecessary suppression teaches the next reader the pattern is dangerous when it is not |
| C-029 | 15-Aug-2026 | **`mlint_lite.py` from shAnalysis is to be adopted**, not re-derived | It catches `(expression).method` parse errors and package-function-dot runtime errors that `tools/mcheck.py` cannot see. Deferred to its own round rather than mixed into unrelated work (§6.6). **Still open after Stage 0.3** |
| C-030 | 15-Aug-2026 | **Revision 2.3: Stage 0.3 delivered and executed. Stage 0 is DONE.** Static audit with 13 fault-injection fixtures, oracle rows O7/O8, v1 probes, option inventory. Debts V4, V7 and V9 discharged | R-005. Green on the target machine and on CI, both twin triggers |
| C-031 | 15-Aug-2026 | **`TolMass` set to 1e-13 from measurement**, replacing the 1e-12 guess | V7. The measured floor is 2.15e-14, so the new tolerance is *tighter* than the one it replaces — the only direction a measurement is allowed to move a guess |
| C-032 | 15-Aug-2026 | **Oracle O7 demoted from authority to corroboration**; conservative regrid certified analytically instead | D-015, limit L11. Measured 21% of signal RMS globally |
| C-033 | 15-Aug-2026 | **Part 5's F16 illustration corrected**: measured worst is 10 lines at span 45°, not "3 or 11" | PV-030. The defect reproduces; the illustration did not. A rationale carrying a number nobody measured is exactly what V1 exists to prevent, and this one survived three revisions |
| C-034 | 15-Aug-2026 | **Constructed speed fixtures must use one array** (D-016, OB-9); the harness's own accuracy fixture rebuilt on that shape | PV-035, PV-036. **The tolerance never moved** — only the fixture did |
| C-035 | 15-Aug-2026 | **Eleven `PROVISIONAL` stamps removed** | R-004 binding item 1. A debt marker that outlives its debt teaches the next reader to ignore markers |
| C-036 | 15-Aug-2026 | **`.gitattributes` added**; `tools/gates.sh` had never been runnable from a Windows working copy | PV-029. Git for Windows checks an LF script out as CRLF and bash dies on the shebang line. The local gate WORKFLOW.md tells every contributor to run before pushing had never once run locally, and it passed in CI, so the failure was invisible from the side that matters least |
| C-037 | 15-Aug-2026 | **`tools/mcheck.py` transpose rule corrected**: a quote preceded by whitespace is a string, not a transpose | PV-037. It reported "unmatched `end`" **228 lines from the cause**, in a function that was correct. Two fixtures added, and the pre-fix parser was shown to fire on one of them |
| C-038 | 15-Aug-2026 | **`WORKFLOW.md` loop rewritten**: Claude branches, pushes and opens the PR; Matthias merges. Three of the four rows in its capability table had become false | D-014 |
| C-039 | 15-Aug-2026 | **`Contents.m` created as the single version authority** (`2.0.0-alpha.0`), audited against README, CHANGELOG, CITATION.cff, `geoMap.prj` and `info.xml` | §2.7, one authority per fact. Until it existed the audit had to report its own version check as *deferred* — a gate with no subject |
| C-040 | 15-Aug-2026 | **Stage A delivered and executed, in three checkpoints.** 113 points predicted, 113 run, 113 passed; green gate on all six conditions | R-006. `+geo` exists |
| C-041 | 15-Aug-2026 | **`crs.Domain` gains `SingularityDeg` and `ClipIsCosmetic`**, a deviation from §7.3's field list | D-017, PV-038. Declaring v1's rounded literals in a tidier struct would have reproduced F12 rather than fixed it |
| C-042 | 15-Aug-2026 | **`geo.greatCircle` signature changed to Nx2 pairs** | D-018, PV-042. §7.3's four positional arguments break the arity cap the same document sets |
| C-043 | 15-Aug-2026 | **`SpatialJumpThreshold` changed from degrees to kilometres** | D-019. v1's degree-space measure meant different distances at different latitudes |
| C-044 | 15-Aug-2026 | **The `geo.grid` speed budget row in §2.4.3 is refuted and replaced** | PV-053. Quadrupling `numel(Z)` requires doubling both axes, and validation is O(nLon + nLat), so the specified comparison must read ~2. The replacement asserts the actual claim: `geo.grid` against one pass over Z, 0.071 against 0.1 |
| C-045 | 15-Aug-2026 | **`suppressWarning` now restores `lastwarn` as well as the enable flags** | PV-043. A disabled warning still sets `lastwarn`, so §2.5's prescribed mechanism failed the warning gate the first time any code raised a warning |
| C-046 | 15-Aug-2026 | **Error identifiers are passed to shared validators in full, never composed from a prefix** | PV-049. A composed identifier exists nowhere in the source as a literal, so no static reader can find it, and the audit correctly read the help as lying. Generalises D-011 |
| C-047 | 15-Aug-2026 | **`identifierAgreement` is package-wide**; the superseded per-file form is frozen in place | PV-050, PV-051. Per-file precision is unachievable once a shared validator legitimately raises on a caller's behalf |
| C-048 | 15-Aug-2026 | **Frozen acceptance criteria whose keys contain dots use LIST paths** | PV-048. A dotted path split a key in the middle of a number and reported seven present criteria as absent — §2.7 inside the instrument that enforces §2.7 |
| C-049 | 15-Aug-2026 | **Stage B delivered and executed, in three checkpoints.** 182 points predicted, 182 run, 182 passed. **V2 discharged**: all sixteen projections now exist in MATLAB and agree with the mirror and its oracles | R-007 |
| C-050 | 15-Aug-2026 | **`TolMass` corrected from 1e-12 to 1e-13**, the value four documents already claimed | PV-057. The mirror computed `10^ceil(log10(worst)+1)`, which returns a whole decade higher than `10^(floor(log10(worst))+1)`. No check could see it: every check compared the measurement against the wrong tolerance and passed. Debt V1's failure mode, inside the instrument built to prevent it |
| C-051 | 15-Aug-2026 | **The Mollweide early exit in §7.4 is reversed** | PV-055. A break on the array maximum makes each element's iteration count depend on its neighbours, so a batched result differs from a scalar one and the `vectorisation` contract fails. Fifteen unconditional iterations instead |
| C-052 | 15-Aug-2026 | **`crs.Domain` is consumed by `geo.project` exactly as declared**, and no bare `cosc` literal appears in the file | F12 closed in code, and enforced statically by the audit |
| C-053 | 15-Aug-2026 | **Three v1 colormap presets dropped**: `viridis`, `magma`, `cividis` | PV-060. They exist only as third-party tabulated data, and this toolbox generates rather than copies. `parula`, `jet`, `turbo` and `gray` are delegated to base MATLAB. An Nx3 array is accepted anywhere a name is, which is the migration path |
| C-054 | 15-Aug-2026 | **The diverging colormap is ORIGINAL**, generated lightness-monotone on each limb | §7.4 B.3.1 asked for exactly this, and the help says it is original rather than implying provenance it does not have |
| C-055 | 15-Aug-2026 | **C-053 REVERSED: viridis, magma and cividis reinstated** as CC0 tables, attributed in LICENSE | PV-063. All three are CC0 public-domain dedications, so nothing was ever restricted. And a generated substitute would have been a lie: these encode a MEASURED perceptual property this project has no instrument to reproduce |
| C-056 | 15-Aug-2026 | **Stage C delivered and executed.** 205 points, 205 passed. **V3 discharged; O5 and O6 filled** | R-008 |
| C-057 | 15-Aug-2026 | **The `geo.region` file hook is closed**, converting Stage A's deferred contract test into a success test | The pattern worked exactly as designed: the identifier and its test existed before the capability, so Stage C converted rather than invented |
| C-058 | 15-Aug-2026 | **GeoTIFF and worldfile input deferred** to its own round, with a named identifier and contract test shipped now | §6.6. A binary TIFF tag parser does not belong rushed in beside three other readers |
| C-059 | 16-Aug-2026 | **`geo.readGrid` gains `Region` and `Stride`**, turned into NCREAD start/count bounds rather than applied after a full read | A global 60-arc-second field is 1.74 GB resident and the 30-arc-second one 6.95 GB, because NCREAD returns double. A regional basemap needs a few thousand cells of it |
| C-060 | 16-Aug-2026 | **Region selection grows outwards in INDEX space, never by an epsilon** | PV-068. Comparing `centre >= lo - h` decides an exact cell-edge boundary by the last bit, and did: latitude 30–72 came back starting at 30.008. Coverage is now guaranteed by construction, at a cost of at most one surplus cell per edge |
| C-061 | 16-Aug-2026 | **A seam-crossing window is read as two blocks and returned as ONE monotone axis** continuing past 180 | `geo.grid` requires strict monotonicity, and a seam in the middle of an axis is not something a downstream consumer should have to rediscover |
| C-062 | 16-Aug-2026 | **NetCDF orientation is READ from the variable's dimension names**, not inferred by comparing sizes | ETOPO stores z as (lon,lat). Subsetting forces the question anyway — start/count must be in the file's order — and the answer also makes a square grid readable, which the size heuristic could never resolve |
| C-063 | 16-Aug-2026 | **`readGrid(G, Region=…)` now applies the selection to a grid in memory** instead of ignoring it | PV-072. The same two arguments meant something on a filename and nothing on the grid that filename produced |
| C-064 | 16-Aug-2026 | **A 10-arc-minute topography sample ships in `data/`**, block-averaged from ETOPO 2022 ice surface, int16, 4.0 MB | Doc examples and graphics tests need a real basemap without the 478 MB original. Averaged, not subsampled: measured 91.95 m vs 124.55 m mean |∂z/∂λ|, i.e. subsampling is 35% rougher, and hillshade is a derivative |
| C-065 | 16-Aug-2026 | **Ice surface is the basemap default; bedrock is supported, not default** | Coastlines trace the ice front. At 80°S 100°W the surface is +2 080 m and the bed −1 158 m, so a bedrock basemap paints the inside of the coastline as ocean — two layers of one map contradicting each other |
| C-066 | 16-Aug-2026 | **The windowed-read speed fixture is deflate-compressed and chunked like a real product** | PV-069. Uncompressed, fixed cost exceeded data cost and the budget of 5 was unreachable by ANY implementation. The budget did not move; the fixture became able to see the property it asserts |
| C-067 | 16-Aug-2026 | **Stage D checkpoint D.0 delivered and executed.** 227 points, 227 passed. **O9 and O10 filled** | R-009 |
| C-068 | 16-Aug-2026 | **`geo.crs`'s domain table now takes the hemisphere and the cone constant**, not just the name | PV-073. Polar stereographic and Lambert conformal diverge at a pole that DEPENDS on those parameters, and a name-keyed table returned [-90 90] for both. `geo.project(0, -90, polarstereographic north)` returned 3.266e+16 |
| C-069 | 16-Aug-2026 | **v1's five plumbing functions replaced by one listener and one registry**, `fig.UserData.geoMapLayout` | F15. `SizeChangedFcn` chaining could not be enumerated, detached or de-duplicated, swallowed exceptions silently, and left the newest link unprotected. Listeners compose by construction |
| C-070 | 16-Aug-2026 | **The basemap's shading is COMPUTED, not lit.** No `light`, no `material`, no `shading interp` | F9, D-009. v1's output depended on renderer, driver and view. An intensity array can be asserted; an OpenGL frame cannot |
| C-071 | 16-Aug-2026 | **Graticule densification is measured on the drawn result**, not fixed at v1's 200 points per line | The criterion is that no projected segment exceeds 1/200 of the map diagonal. v1's fixed count was far too many for a regional map and too few at an azimuthal rim |
| C-072 | 16-Aug-2026 | **Graticule labels are placed analytically**, replacing v1's tangent heuristics, edge bias, farthest-point search, frame-circle cap and 1.05 snap tolerance | Those five interacted; the azimuthal label defects were not one bug but several, each repaired by adding another case. A label now sits at the last finite projected point of the line it names |
| C-073 | 16-Aug-2026 | **`geo.unproject` is used to CHECK label placement, not to perform it** | Deviation from the handover's D.1.3, argued rather than silent: a placement computed with the inverse and then checked with the inverse would be checked against itself |
| C-074 | 16-Aug-2026 | **The frame's resize is solved in closed form**, not iterated, and the axis limits are SET from pristine data limits | PV-075. v1 unioned them and ratcheted the map smaller over repeated resizes. Drift is now exactly 0 over ten cycles and the thickness change on halving the width is 0.00% |
| C-075 | 16-Aug-2026 | **`geo.internal.layout` uses command dispatch, not the handover's `layout.register(...)` struct-of-handles notation** | Deviation, recorded. `geo.cache` already established command dispatch in this package; identifiers stay statically visible to the audit; and closures over a figure handle are the very failure mode v1's chaining suffered from |
| C-076 | 16-Aug-2026 | **Stage D checkpoint D.1 delivered and executed.** 262 points, 262 passed | R-010 |
| C-077 | 16-Aug-2026 | **`geo.graticule` samples ADAPTIVELY**, bisecting only segments longer than the target, instead of resampling the whole line uniformly in degrees | R-011. Uniform sampling wasted a factor of 436 on transverse Mercator and still could not meet the criterion. A whole graticule now costs about 1 800 points where one line used to cost 4 096 |
| C-078 | 16-Aug-2026 | **A segment that will not shrink under bisection is broken with a NaN**, not drawn | PV-080. It is a branch cut, not a curve, and the test needs no table and no per-projection case. Caught a 2*pi jump on transverse Mercator's back meridians that would otherwise have drawn a straight line across every such map - F2's cousin |
| C-079 | 16-Aug-2026 | **C-071's 8192-point cap, its refinement guard and the transverse Mercator test exclusion all removed** | All three were scar tissue around a mis-diagnosis. Bisection can only shorten a segment, so the guard is unnecessary by construction |
| C-080 | 16-Aug-2026 | **Graticule lines now reach the map edge**, by bisecting the segment that straddles the domain boundary | Measured on orthographic, whose horizon is at radius 1 exactly: shortfall 1.5e-9. Previously a line stopped at whichever sample was last inside |
| C-081 | 16-Aug-2026 | **Stage D checkpoint D.1b delivered and executed.** 263 points, 263 passed | R-011 |
| C-082 | 16-Aug-2026 | **`geo.scalebar` chooses the ground distance FIRST and draws the bar that long** | PV-082. v1 drew a fixed 90-point bar and labelled it with the nearest ladder entry to whatever that spanned - errors near 50% on the one element of a map meant to be measured. Asserted by walking the drawn bar: agreement 7.75e-10 |
| C-083 | 16-Aug-2026 | **The bar is calibrated at its own position and along its own direction** | v1 measured along a meridian at the projection's reference point and applied it to a horizontal bar in the corner. Two separate errors, worth 59% and 9.3% when measured |
| C-084 | 16-Aug-2026 | **The nice-length ladder is generated, not tabulated, and chosen in LOG space** | v1's table clamped at 1 km and 5000 km and picked nearest in linear space, biasing to the smaller neighbour across every decade |
| C-085 | 16-Aug-2026 | **North is measured AT the arrow, not once for the map** | v1 used one bearing from the projection's reference point. On a Lambert conformal conic the two upper corners differ by 205.7 degrees of convergence |
| C-086 | 16-Aug-2026 | **`geo.readCoastline("builtin")` now reads a shipped Natural Earth coastline** | PV-081. It loaded MATLAB's coastlines.mat, which does not ship with R2026a. A path with no caller is a path with no test, whatever the coverage table says |
| C-087 | 16-Aug-2026 | **The branch-cut rule is promoted to `geo.internal.projectPolyline`** | R-011 left this as the condition for promotion: the moment a second caller needs it. `geo.coastline` was that caller |
| C-088 | 16-Aug-2026 | **Stage D checkpoint D.2a delivered and executed.** 285 points, 285 passed. **D.2 split; colorbar and inset are D.2b** | R-012 |
| C-089 | 16-Aug-2026 | **v1's four colorbar implementations become one `geo.colorbar`** with Style native/gmt/half/dual | R-013. Two of the four were byte-identical copies in different files. A continuous bar is 9 objects where v1's was about 283 |
| C-090 | 16-Aug-2026 | **An end cap is drawn only where the data continues** | PV-087. v1 drew both triangles whenever Arrows was on and varied only their colour |
| C-091 | 16-Aug-2026 | **Colorbar and inset handles survive a resize** | PV-086. All three of v1's custom bars returned handles invalid after the first window drag |
| C-092 | 16-Aug-2026 | **`geo.internal.plottedBox` promoted** - the map's rectangle in figure points, in one place | PV-089. v1 had five copies |
| C-093 | 16-Aug-2026 | **Stage D checkpoint D.2b delivered and executed.** 305 points, 305 passed | R-013, written one PR late - PV-094 |
| C-094 | 16-Aug-2026 | **`geo.overlayPolygons` is new**: a value per irregular polygon, for mascon and basin fields | R-014. A regular grid cannot represent a mascon solution; v1 forced one onto a raster |
| C-095 | 16-Aug-2026 | **A seam-crossing ring is CLIPPED, not broken** | PV-090. Breaking leaves open fragments and a patch closes them across the map. No split gave one patch spanning 94% of the map; breaking discarded the polygon entirely |
| C-096 | 16-Aug-2026 | **`geo.stipple` is new**: significance masking, subsampled by a regular stride and never randomly | v1 could not draw a mask at all. Determinism asserted as bit-identical output |
| C-097 | 16-Aug-2026 | **`geo.overlayContours` drops v1's two jump heuristics and their three constants** | PV-092 |
| C-098 | 16-Aug-2026 | **Stage D checkpoint D.3a delivered and executed.** 327 points, 327 passed | R-014 |
| C-099 | 16-Aug-2026 | **The wiggle scale is computed ONCE for the whole track** | PV-095. v1 computed it per run, so a track broken by one missing sample drew two ribbons at two scales - and a wiggle's entire content is its amplitude |
| C-100 | 16-Aug-2026 | **The size legend uses the marker's own radius rule** | PV-096. v1 drew sqrt(area/pi) where scatter uses sqrt(area)/2, so its legend was 11% small and decoded its own markers wrongly |
| C-101 | 16-Aug-2026 | **Every high-level plotting call is guarded by the hold state** | PV-097. scatter3 clears the axes: a map of fifty objects came back with five. v1 never met it because it drew in one fixed order |
| C-102 | 16-Aug-2026 | **`geo.internal.colourScale` promoted** - one colour scale rule for every overlay | F6 for the fifth time, rejected within the round again |
| C-103 | 16-Aug-2026 | **Stage D checkpoint D.3b delivered and executed. STAGE D COMPLETE.** 347 points, 347 passed | R-015. Thirteen elements and six internals replace v1's monolith, its two clones, its five plumbing functions and its four colorbars |
| C-104 | 16-Aug-2026 | **`print` is the primary export route, not `exportgraphics`** — §7.7 deliverable 5 said "exportgraphics with print fallback" | PV-100. Measured: `exportgraphics` ignores `PaperPosition` and crops to content, giving 12.58 cm and 27.7 cm for a page asked for at 17.0 cm in two configurations. `print` gives 17.004 cm. The instrument that keeps the contract leads |
| C-105 | 16-Aug-2026 | **Audit check 13: `orchestrationPurity`** — a file declaring `L4-FRONT` may call no drawing primitive and may not exceed 200 executable lines | §7.7's hard rule. It belongs in the audit, not in a test class: it must apply from the moment the first front is written, and the audit already ships fault injection. Two fixtures added, one per shape of the defect |
| C-106 | 16-Aug-2026 | **The purity marker must be a whole help line, not a substring** | PV-102. Written as a `contains` it fired on the file that only *explains* the rule. Third occurrence of "prose about a token is not the token" in this project |
| C-107 | 16-Aug-2026 | **`geo.export` is an L4 utility, not an L4 front**, and declares no marker | It draws nothing and orchestrates nothing. Marking it would have meant a false pass or a raised 200-line limit, and §4.6 forbids the second |
| C-108 | 16-Aug-2026 | **`geo.internal.writeFigureFile` split out** — one decision on which route writes which extension | D-003: `export.m` reached 441 lines. The audit's answer was a justification line; the right answer was a split |
| C-109 | 16-Aug-2026 | **`geo:export:WorkerFailed` wraps a builder's failure on a worker** | Measured: a builder reaching a local function of the calling script fails with "Unrecognized function or variable", which names the symbol and not the cause |
| C-110 | 16-Aug-2026 | **Exemption withdrawn: `geo.export \| reference`** | Nothing certifies a PDF's content, but its own MediaBox certifies its size, and the size is the claim. Second exemption withdrawn on inspection |
| C-111 | 16-Aug-2026 | **Block keywords joined the `shadowedBuiltins` watch list** — `methods`, `properties`, `events`, `enumeration`, `arguments` | PV-103. A variable named `methods` ran fine in MATLAB and made `tools/mcheck.py` report the file unbalanced by three levels. Two gates that read the source differently only pay if the disagreement is a finding |
| C-112 | 16-Aug-2026 | **A metamorphic test realises its figure before comparing** — one discarded export first | PV-104. On software OpenGL the first export differs from the second in **31.3%** of its pixels and the second and third are identical to the byte. Both tests were comparing first-render against second-render, so neither could isolate what it existed to test: the batch test called a warm-up difference an ordering effect |
| C-113 | 16-Aug-2026 | **What `geo.export` controls across a first export is asserted separately** — same dimensions, same route, same reported page | The renderer's warm-up is not geoMap's to certify; the page size is, and the builder workflow exports every figure exactly once |
| C-114 | 16-Aug-2026 | **A CI-only failure is diagnosed, never tolerated** | The instinct on a platform-specific graphics failure is to weaken the claim. §4.6 forbids it. Making the test discriminate — three exports, 1-vs-2 against 2-vs-3 — cost CI cycles and turned a red square into PV-104. A `drawnow` fix was tried, changed nothing to the digit, and was removed rather than left in looking like one |
| C-115 | 16-Aug-2026 | **Stage E checkpoint E.0 delivered and executed.** 370 points, 370 passed | R-016 |
| C-116 | 16-Aug-2026 | **`geo.title` added as an L3 element**, and `title`, `xlabel`, `ylabel`, `legend`, `sgtitle` added to the audit's banned primitives | PV-105. The Stage E rule fired on real code for the first time: `geo.map` needed a title, no element drew one, so the capability was written rather than inlined. MATLAB's `TITLE` anchors to the axes box, which under `axis equal` is 53.03 pt above the map |
| C-117 | 16-Aug-2026 | **`geo.map`'s element options take `false`, `true` or a struct** rather than restating 120 flat option names | The front stays at 128 executable lines against a 200 budget. v1's flat spellings become a separate compatibility layer (E.1b), so no option table lives in the front |
| C-118 | 16-Aug-2026 | **The raw triplet spends the three positional slots on lon, lat and Z; the projection moves to `CRS =`** | D-003 caps positional arity at 3. The projection gives way because it has a name |
| C-119 | 16-Aug-2026 | **Region outline flagged as a missing L3 capability, not improvised** | PV-106. v1's `AreaOfInterest` has no v2 element. Named in `geo.map`'s LIMITATIONS rather than bent onto `geo.coastline` |
| C-120 | 16-Aug-2026 | **A front may hand its shared typeface only to elements that draw text** | PV-107. MATLAB's `arguments` block rejects an unknown name-value pair rather than ignoring it; `geo.coastline` refused `FontSize` |
| C-121 | 16-Aug-2026 | **Stage E checkpoint E.1a delivered and executed.** 392 points, 392 passed | R-017. `geo.map` is 128 lines against `geoImagesc`'s 3413 |
| C-122 | 16-Aug-2026 | **PV-106 WITHDRAWN.** `geo.coastline` has drawn region outlines via `Kind = "outline"` since D.2; the claim that no element did was made from a bulk grep of its `arguments` block without reading its help | R-018. The false flag reached `geo.map`'s LIMITATIONS, R-017 and a merged PR |
| C-123 | 16-Aug-2026 | **`geo.region` fills `Outline` for a box** — four corners, closed | PV-109. `Outline` meant "the polygon, if this region was given as one"; it now means "the vertices of this region" for every region, so `geo.map(Region = ...)` is a pure forward with no geometry in the front |
| C-124 | 16-Aug-2026 | **A test asserted the defect.** `TestA3_region` required `isempty(named.Outline)` with the diagnostic "an empty outline is how a caller knows" | R-018. The test did not miss the gap, it specified it — a shape no single function was wrong about and nothing downstream could use |
| C-125 | 16-Aug-2026 | **Stage E checkpoint E.1b delivered and executed.** 394 points, 394 passed | R-018 |
| C-126 | 16-Aug-2026 | **V9 DISCHARGED.** All 120 `geoImagesc` options translate to an option that exists or raise with the replacement named; 92 and 28 | R-019. Both lists read from source, so neither can drift from the code |
| C-127 | 16-Aug-2026 | **The option authority is v1's source, not the Stage 0 inventory** | PV-110. The inventory's "fronts" column matched by prefix, so `geoImagescPoints` counted as `geoImagesc`; the count was 114 and is 120 |
| C-128 | 16-Aug-2026 | **`geo.map` honours `CRS =` in every call shape** | PV-111. Written narrow it worked only for the raw triplet and was silently ignored by `geo.map(G, CRS = c)` — the shape the translator produces |
| C-129 | 16-Aug-2026 | **A struct value passes through the translator untouched** | PV-112. Nine v1 names are also v2 names, so a translated list still contains names the table recognises. Translating twice now changes nothing, and that is asserted |
| C-130 | 16-Aug-2026 | **`geo.v1.imagesc`, deliberately not `geoImagesc`** | OB-7 keeps v1 installed until Stage F; a file of that name would shadow it or be shadowed by it depending on path order |
| C-131 | 16-Aug-2026 | **Stage E checkpoint E.1c delivered and executed.** 410 points, 410 passed | R-019 |
| C-132 | 20-Aug-2026 | **PV-114 closed: the cold render is the PROCESS's first rasterisation, not each figure's.** One discarded export in `TestClassSetup` | Four independent figures at three exports each came back clean in one run, which rules out per-figure. Intermittent in occurrence, exactly reproducible in magnitude — 42 176 pixels every time — and a noisy rasteriser does not repeat a number |
| C-133 | 20-Aug-2026 | **No change to `geo.export`.** Six CI cycles, one line of test setup | The `drawnow` tried at PV-104 was removed when it changed nothing and nothing replaced it. A platform-scheduling artefact is absorbed where it arises, not tolerated in an assertion (§4.6) |
| C-134 | 20-Aug-2026 | **`geo.internal.dataFile` locates shipped data from the package, not the path**; `geoMapRoot` banned inside `+geo` | PV-115. `geo.readCoastline("builtin")` failed on an installed toolbox because `geoMapRoot` lives in `tests/`. Every test passed for as long as it existed |
| C-135 | 20-Aug-2026 | **`geo.readGrid("builtin")`** added, matching `geo.readCoastline`'s idiom | A front should ask for the builtin topography, not know where it lives |
| C-136 | 20-Aug-2026 | **`geo.region` reports the padding it APPLIED, not the one it was given** | PV-116. A box and a preset are stated extents and are still not padded; the struct no longer claims otherwise, and the help states the rule |
| C-137 | 20-Aug-2026 | **The data fronts share one option list, one resolver and one merge rule** — `backdropOptions`, `mapBackdrop`, `withData` | v1's two data fronts each carried their own extent logic and the copies disagreed about the pad. `geo.trackmap` and `geo.pointmap` are 17 executable lines each |
| C-138 | 20-Aug-2026 | **Every text-level check strips comments before matching** | PV-117, the fourth occurrence of "prose about a token is not the token" — this time in the test written to catch PV-115 |
| C-139 | 20-Aug-2026 | **Stage E checkpoint E.2 delivered and executed.** 431 points, 431 passed | R-020 |
| C-140 | 20-Aug-2026 | **`geo.series` added as an L3 element**; reference lines are drawn as series | The Stage E rule fired a third time: `geo.timeseries` is a front, a front draws nothing, and nothing drew a series. A horizontal line at a constant value over the time span IS one |
| C-141 | 20-Aug-2026 | **`geo.region` carries `IsBox`** | PV-118. Filling `Outline` for boxes made `geo.splitTracks`' rectangle test unreachable. `Outline` says what to draw, `IsBox` says what to test against |
| C-142 | 20-Aug-2026 | **`geo.quantile` forces both sides to columns and restores the shape of `p`** | PV-119. It documented "Z any size" and raised on a matrix with two percentages; implicit expansion built a 2×2. Invisible because every caller passed a scalar `p` |
| C-143 | 20-Aug-2026 | **Stack spacing is the MEDIAN of the per-station 5–95 ranges, not the maximum** | v1's maximum let one noisy station flatten every other trace. Asserted by adding a station ten times noisier |
| C-144 | 20-Aug-2026 | **A front may write `axH.YLabel.String`; it may not call `ylabel()`** | Configuration of an object the axes already owns creates nothing; the function call creates a Text. The distinction is narrow enough to state rather than infer |
| C-145 | 20-Aug-2026 | **`keep` promoted to `GeoMapTestCase`, both private copies removed** | PV-120. F6 for the sixth time, and PV-099 says a base-class method colliding with a suite's private one makes the framework drop that suite |
| C-146 | 20-Aug-2026 | **Stage E checkpoint E.3 delivered and executed.** 450 points, 450 passed | R-021. Prediction counted mechanically and correct, after two misses |
| C-147 | 20-Aug-2026 | **`geo.map` forwards `Parent` to `geo.basemap`** | PV-121. The option was declared, documented and never read; `geo.map(G, crs, Parent = ax)` drew a new figure. The E.1a test passed for the wrong reason and now asserts the axes identity |
| C-148 | 20-Aug-2026 | **`GeoMapTestCase.verifyIsAPureFront`** — one banned list for every front | PV-122. Four near-copies had drifted: E1's and E2's lists were shorter, so three fronts were never checked for `ylabel`, `xlabel`, `legend`, `sgtitle` |
| C-149 | 20-Aug-2026 | **`geo.panel` uses `PlotBoxAspectRatio`, never `Position`** | `tiledlayout` ignores `Position` on its children — the assignment warns and does nothing. v1's workaround carried forward with its constraint written at the code |
| C-150 | 20-Aug-2026 | **Panel labels flagged, not improvised** | A corner annotation is not a title and no L3 element draws one. Fourth time the Stage E rule has fired; second still open |
| C-152 | 20-Aug-2026 | **PV-114's hypothesis REFUTED by its own diagnostic; the bit-identity assertion withdrawn** | Four renders came back A, A, B, B — the first two agree and the rasteriser switches once, part way through, on figure 2 of 4. Neither "cold first render" nor "process-first" survives. `geo.export`'s dimensions, route and page are asserted exactly; the pixel content is MATLAB's software rasteriser and has been measured not to be reproducible |
| C-151 | 20-Aug-2026 | **STAGE E COMPLETE.** 468 points, 468 passed | R-022. Six fronts, two elements the rule demanded, `geo.map` at 128 lines against `geoImagesc`'s 3413 |
| C-153 | 20-Aug-2026 | **`Contents.m` is the version and catalogue authority**; version `2.0.476-alpha.1`, patch = the verified test-point count | Stage F deliverable 6. All 42 public functions listed by layer, every summary its function's H1 character for character, asserted by `TestContentsConsistency` |
| C-154 | 20-Aug-2026 | **The composition guarantee is a test**: `geo.map` and the same map built by hand give identical CData, `clim` and registered elements | Stage F deliverable 1. Without it "L4 orchestrates L3" is a diagram, and no unit test can see it |
| C-155 | 20-Aug-2026 | **The parallel scenario was proved with a live pool before being left to filter** | A test never seen to pass is not evidence. 3 of 3 with 16 workers, images byte-identical to the serial path |
| C-156 | 20-Aug-2026 | **O11 carried openly.** The GRACE scenario uses a field labelled synthetic in the code | A plausible-looking invented number is indistinguishable from a real one, which is what the oracle register exists to prevent |
| C-158 | 20-Aug-2026 | **`geo.internal.hasParallelPool` replaces `exist('parfeval','file')`** as the capability test | PV-123. `exist(name,'file')` was TRUE on a machine with no Parallel Computing Toolbox — MATLAB ships stubs — so the guard passed and `gcp` then failed with an undefined-function error instead of `geo:export:NoParallel`. A capability is established by trying it |
| C-157 | 20-Aug-2026 | **Stage F checkpoint F.1 delivered and executed.** 477 points, 476 passed, 1 filtered | R-023 |
| C-159 | 20-Aug-2026 | **`docbuild/build_help.m` counts completeness in the WRITTEN HTML**, not in its parse tree | F1. 43 functions, 398 of 398 arguments rendered, 0 broken links, 0 unparseable examples. A builder reporting from its own model is reporting on its parser |
| C-160 | 20-Aug-2026 | **`geoMapSetup.m` is the one path list** | PV-126. Six copies existed across `ci.yml`, `gates.sh` and `buildfile.m`; adding `docbuild/` broke a seventh. F6 where the duplicate-local check cannot see, because two copies are not MATLAB |
| C-161 | 20-Aug-2026 | **The index, the Help TOC and `Contents.m` come from one grouping** | Read out of `Contents.m` at build time, so no two of them can disagree |
| C-162 | 20-Aug-2026 | **Stage F checkpoint F.2 delivered and executed.** 487 points, 486 passed, 1 filtered | R-024 |
| C-163 | 20-Aug-2026 | **Audit check 14: `documentationSync`**, staleness by help-block SHA-256 embedded in each page | A page does not rot loudly — it renders, reads well, and describes a function that has changed. Prose cannot be compared to prose; a hash can. Absence of `docs/html` is not a finding, only disagreement is |
| C-164 | 20-Aug-2026 | **`CHANGELOG.md` cites a probe result per F-number**, and lists F17 as `blocked` | A defect claimed fixed that never reproduced is not a fix. F16's illustration corrected to its measured value |
| C-165 | 20-Aug-2026 | **`GettingStarted.m`, README migration table, `geoMap.prj`** | 92 of 120 v1 options translate and 28 raise with the replacement named; `geo.v1.imagesc` runs a v1 script with one edit |
| C-166 | 20-Aug-2026 | **Stage F checkpoint F.3 delivered and executed.** 489 points, 488 passed, 1 filtered | R-025 |
| C-167 | 20-Aug-2026 | **PV-127 fixed: `sha256OfText` moved from `tools/` into `+geo/+internal/`,** and the harness now calls the package's copy rather than the package borrowing the harness's. Reproduced, then verified by running `GettingStarted` with only the toolbox root on the path | PV-127 |
| C-168 | 20-Aug-2026 | **Audit check 15, `packageClosure`:** +geo may not reference any `.m` the `.mltbx` does not ship. States the rule instead of enumerating names; `geoMapRoot` removed from `banned` so one defect has one authority. Fixture `escapes`; 17 fixtures | PV-128 |
| C-169 | 20-Aug-2026 | **Two integration tests read the closure a second way,** via `matlab.codetools.requiredFilesAndProducts` — which sees a dependency outside the repository that the audit's text scan cannot — and assert the product list is MATLAB plus at most the optional, guarded PCT. 491 points, 486 passed, 5 filtered | PV-127, PV-129 |
| C-170 | 21-Aug-2026 | **PV-130: `HANDOVER.md` Parts 0 and 1 re-synchronised with `RECORDS.md`.** Stage 0 read *in progress* and Stages D, E, F read *not started* while fourteen records entries and seventy change-log rows described them as finished. Debts V4, V7, V9 read open while the records declared all three discharged. **Seven disagreements, measured.** Revision 3.0 → 3.1 | R-026 |
| C-171 | 21-Aug-2026 | **`tools/ledger_sync.py`: the drift is now a gate.** Five rules stating that a status and its evidence must agree, self-tested with one fault-injection fixture per rule. Static and runtime-free — it must fire in the sessions where MATLAB is *not* reachable, which is where documents drift hardest. Added to `tools/gates.sh` and the first CI job | PV-130 |
| C-172 | 21-Aug-2026 | **Checkpoint ledger replaced by the checkpoints actually delivered.** D ran as seven where three were planned; E as seven where one was. A checkpoint was cut whenever a confirming run was owed | R-026 |
| C-173 | 21-Aug-2026 | **Tier refinement: the MATLAB leg does not require the desktop bridge.** CI provisions R2026a on a hosted runner, so an authoring session with only network access can execute the suite by pushing a branch. The bridge stays the faster loop, not the only one | R-026 |
| C-174 | 21-Aug-2026 | **PV-135: the frame band had no width at a point pole.** mollweide, hammer and sinusoidal map the pole to a POINT, so the boundary's top edge had one image, `outwardNormals` left a zero mitre and the ribbon offset by nothing. Coincident vertices are collapsed before the normals; the coincidence tolerance is now relative to the map diagonal, measured 16 orders from the nearest legitimate edge | R-027, PR #28 |
| C-175 | 21-Aug-2026 | **PV-136: the coastline was clipped to the DOMAIN, never to the EXTENT.** 91.8% of the drawn coastline lay outside the frame on the GettingStarted track map. `geo.internal.mapBoundary` promoted out of `geo.frame` as the one authority; `clipToBoundary` cuts at the frame, bisecting in lon/lat to 0.0002 px | R-027, PR #29 |
| C-176 | 21-Aug-2026 | **PV-137: membership belongs in lon/lat, not in a projected ring.** `inpolygon` has no answer where the ring does not exist — an orthographic hemisphere shows a global extent every time. `mapBoundary` reports `Complete = false` rather than throwing | R-027 |
| C-177 | 21-Aug-2026 | **PV-140: registration.** GMT's gridline/pixel, MATLAB's postings/cells, GDAL's geotransform — the concept was missing and its absence was the antimeridian wedge. `geo.grid` carries `Registration`, inferred and overridable; `LonRegion`/`LatRegion` are the area COVERED; `geo.basemap` reports them and draws the surface on cell EDGES. Measured: flat shading paints each face 100% from `CData(i,j)` and never reads the last row or column | R-027 |
| C-178 | 21-Aug-2026 | **`Window = "closed"` on `geo.wrapLongitude` and `geo.project`, for MAP EDGES only.** A global grid's eastern rim is +180 and its western −180; the half-open wrap folds one onto the other. The default is untouched — `acceptance.json` freezes `wrap(180,0) == -180` bitwise, and that is F2's fix | R-027 |
| C-179 | 21-Aug-2026 | **PV-141: defined is not drawable.** Lambert azimuthal's forward projection is defined at the antipode, which maps to the whole boundary circle — a crossing line lands a full diameter apart and densification converges on a diameter, not on zero. Worst graticule segment **0.708** against 0.005 while all fifteen others sat under it. Clipped 179.5°, the azimuthal branch cut. **Not a regression from C-177**: no graticule tick had ever landed there before the extent reached ±180 | R-027 |
| C-180 | 21-Aug-2026 | **`LonClosesTurn` withdrawn.** It was the previous day's answer to the same question; the region answers it without a flag | R-027 |
| C-181 | 21-Aug-2026 | **`mcheck` gains FVAPN**: a name=value argument must be last in its call. The same slip cost two CI round trips in one session. Written three times — 11 false positives, then 3, then none — each failure mode now a self-test fixture | R-027 |
| C-182 | 21-Aug-2026 | **A-6 acted on: a shipped GSHHG fixture subset, 908 kB.** `gshhs_c.b` complete and unmodified, `gshhs_l.b` and `gshhs_i.b` byte-exact prefixes cut at a record boundary and re-parsed to prove it. `TestC1_io.dataFile` resolves pool → fixture → filter, **pool always preferred**, because two of three are prefixes and a whole-product count asserted against a prefix measures the fixture | A-6, `tests/data/oracle/PROVENANCE.md` |
| C-183 | 21-Aug-2026 | **The "not redistributable" claim was read, not checked, and is false.** GSHHG is LGPL from v2.2.2; Natural Earth is public domain (*“No permission is needed”*). Eighteen CI points had filtered for four rounds on the strength of one unchecked sentence in a help block | A-6 |
| C-184 | 21-Aug-2026 | **`tools/makeOracleFixtures.py`** rebuilds the subset from the published archive and refuses to write a prefix that does not consume to its own last byte. A fixture nobody can rebuild is a magic file | C-174 |
| C-185 | 21-Aug-2026 | **`serialEqualsParallel` filters only when the Parallel Computing Toolbox is absent.** It asked `hasParallelPool(true)` — a pool *already open* — so it filtered on every fresh session including the bridge, where R-023 had proved the path with 16 workers. A pool is now started and torn down; a pool that will not start is a **distinct** reason, never collapsed into “no toolbox” | PV-133 |
| C-186 | 21-Aug-2026 | **PV-134: a speed budget with a hidden argument.** `theCacheIsWorthHaving` asserts cold-parse / warm-cache ≥ 10. The numerator scales with the file and the denominator does not, so against the 535 kB shipped prefix it measured **2.483** and the gate went red — correctly. **The budget is not loosened**; the test is pinned to the full product via a new `poolFile` resolver that refuses the subset. The budget was PREDICTED (V5) and had never been challenged with a second input | PV-134 |
| C-187 | 21-Aug-2026 | **Audit finding A-1 closed: the filter REASON is gated, the count is not.** `GeoMapTestCase.filterBecause` is the only door out of a test that is neither pass nor failure; it raises a registered `geo:filter:*` warning and the existing warning inventory fails the gate on any id absent from `tests/FILTERS.md`. **Nothing was added to the gate** — the alarm already there was pointed at one more thing. A count was rejected: §3.4.1 forbids an absolute figure with no baseline, and a bound permits silent drift up to itself | A-1, R-027 |
| C-188 | 21-Aug-2026 | **`speedOk` is three-state.** It was initialised `true` and ANDed over records that need not exist, so an empty set earned the tick. It now reads the SUITE: speed-tagged points selected vs speed-tagged points that ran. Five weak graphics ratios survived the probe run and would have gone on earning it | A-1 |
| C-189 | 21-Aug-2026 | **The words *green gate* are reserved for `rungeoMapTests("all")`.** A subset run prints `PARTIAL RUN` with its selector, so a screenshot of one cannot be read as the gate | A-1 |
| C-190 | 21-Aug-2026 | **Measured, and previously invisible: CI filters 24 points, the bridge filters 5.** Nineteen points run on one machine and not the other, in a tree green on both. Registered per reason in `tests/FILTERS.md` | A-1 |
| C-191 | 22-Aug-2026 | **PV-145: the frame was drawn on the west side only.** A global extent runs -180..180 since registration, and `geo.project`'s half-open default folds +180 onto -180 — so the ring's eastern side landed on its western one and PV-135's coincident-vertex collapse removed the duplicates. Fourteen boundary projections across `frame.m`, `graticule.m` and `mapBoundary.m` now take `Window = "closed"`; data keeps the half-open default, which is F2's fix | Reported from GettingStarted; measured −2.9108 … −0.0000 |
| C-192 | 22-Aug-2026 | **PV-146: under git distribution an ignored manual is an undelivered one.** `docs/html` was ignored as a build output — right while the `.mltbx` shipped it, wrong once a clone became the delivery. Tracked now, 47 pages, pinned to LF so a rebuild that changes nothing leaves the tree clean | D-020 |
| C-193 | 22-Aug-2026 | **PV-147: validation walked each axis four times, and sorted to find a constant.** Registration and the angular guard each added an O(n) pass; together they crossed a budget neither could cross alone. `mustBeAxis` returns the diff its three readers need, and `median` (16.3 µs of 59.8, and it sorts) is called only when a one-pass uniformity check says the axis is irregular. Ratio 0.108 → **0.0767** | Budget not raised (§4.6) |
| C-194 | 22-Aug-2026 | **PV-148: the v1 tree was never absent, the path was.** Two copies of one developer's absolute path, both one folder too deep. Four points filtered for four rounds and PV-129 recorded the cause as *gone from disk*. One resolver now, on the base class, searching `GEOMAP_V1_ROOT` then every sibling of the geoMap root. **OB-7 met; 516 + 0 + 0 on the bridge** | Matthias named the real location |

---

## Part 10 — Stage G: the post-2.0 plan

*Written 22-Aug-2026 after the three-reviewer examination recorded in R-032; **scope corrected the same day by D-025 after the premise was refuted**. Stage G is the first stage whose scope was set by a review rather than by a migration target: v2.0 discharged its obligation to replace v1, and what follows is decided against the field, not against `geoImagescToolbox`.*

> **READ D-025 BEFORE THE TABLES BELOW.** The first version of this Part treated geoMap as a GRACE *processing* toolbox and put spherical filtering at the head of the queue. **That is wrong.** geoMap is a visualisation toolbox; `shAnalysis` does the processing, and it already ships `gaussian`, `fan`, `destripe`, `filter`, `applyDDK` and `basinAverage` — in the spectral domain, where they are exact rather than approximated. The tables have been corrected in place rather than quietly rewritten, because a plan that changed its mind should show that it did.

**Stage G does not begin until PR for `claude/g1-figure-leak-and-ci` is merged.** That branch carries PV-149 and PV-150 and is the confirming run this plan is written on top of.

### 10.1 What the review found

Three reviewers examined the tree at 2.0.516: a geodesist (`geodesist.md`), a MATLAB software reviewer, and a cartographer. Their findings are evidence and live in `RECORDS.md` R-032. Their **consequences** are here, because a consequence is a status.

**Where they agreed the toolbox is already right, stated explicitly so that a reviewer who only reports problems cannot be mistaken for one who checked nothing:** the sixteen projections are certified against PROJ and against published point values, not against themselves; the conservative regrid closes mass at 2.6e-14 against a 1e-13 bound derived from measurement rather than guessed; the hillshade carries the spherical metric and is checked against `gdaldem`; the colour defaults are perceptually ordered and CVD-safe; and the layering rule is machine-checked rather than drawn. None of that needed changing and none of it was changed.

**The three defects the review closed immediately** are PV-149 (figures orphaned by a failing front, and no gate that could see them), PV-150 (CI ran every job twice), and PV-151 (a test-point count stale by twenty-five in prose behind a correct version stamp).

### 10.2 Oracle register corrections — read this before citing O7

Three rows of Part 3 were wrong at 2.0.516, and two were wrong in the direction that matters most.

| Row | What Part 3 said | What is true | Action |
|---|---|---|---|
| **O7** | `cdo remapcon` **or** `gdalwarp -r average`, certifying "conservative regrid weights and mass closure" | **`gdalwarp -r average` cannot certify that claim.** It averages the source pixels whose centres fall in a target cell, unweighted. On a geographic grid the cell area goes as cos φ, so an unweighted mean is not the cell integral and does not conserve mass away from the equator. The project's own `mirror/geomap_mirror/gdal_oracle.py` says so in its header; Part 3 never absorbed it | **O7 is re-specified**: the conservative oracle is `cdo remapcon` or ESMF/`xESMF`, and `gdalwarp -r average` is demoted to certifying the *bilinear and nearest* paths only. Until a genuinely conservative second toolkit runs, the mass-closure claim rests on the analytic invariant (O3-class) and on the split/merge metamorphic property — which is real evidence, and is **narrower** than the register implied |
| **O8** | ☐ open | **Filled.** `gdal_oracle.py` exists to fill it, CI proves the route against an analytically known plane before anything cites it, and the hillshade `reference` tier consumes it | Status → ☑, with the caveat already in the module: `gdaldem hillshade` emits uint8, so it certifies to ~1/254 and no finer. `slope` and `aspect` are Float32 and carry the precision |
| **O12** | ☐ open | **Filled twice.** The v1 probes ran 15-Aug and again 22-Aug against the real tree: 17 of 18 reproduced, 0 refuted, 1 blocked | Status → ☑ *for the defect list only*. The row's own wording is right and is retained: v1 is an authority on its own defects and on nothing else |

**The lesson is not that three rows were stale.** It is that `tools/ledger_sync.py` compares the *stage ledger* against `RECORDS.md` and reads nothing in Part 3, so the oracle register is the one status surface in this project with no instrument watching it. **G.0 gives it one.**

### 10.3 The gap against GMT, and which gaps this project should care about

> **THIS TABLE IS PROVISIONAL IN WRITING, AND THE FEATURE-PARITY FRAMING IS
> WITHDRAWN (23-Aug-2026).** It is a *reading*, not a measurement — the same
> weakness V4 once carried for the v1 defect list — and it has already
> misfired twice. D-025 caught the first: spherical filtering was put at the
> head of the queue as "the domain's real gap" when `shSeries` had shipped it
> in the spectral domain all along. The second was caught before it was
> written down: Lambert azimuthal equal-area was about to be named as a
> missing projection, and `lambert` is one of the sixteen.
>
> **Parity with GMT is not a goal.** GMT is a complete cartographic system
> with thirty years of accretion; geoMap is a focused visualisation layer for
> one group's work. "Which module is missing" generates a roadmap nobody
> executes. The question that earns an answer is **"which figure can I not
> make?"** — and it is answered by trying real figures, not by reading a
> feature list. Until that survey exists (10.11), no row below is scope.



The Generic Mapping Tools is the reference implementation of this domain and has been for thirty years. Comparing feature lists wholesale would produce a roadmap nobody executes, so the table below is scored by **what a GRACE-like gravimetry workflow actually needs**, which is this toolbox's stated purpose. A GMT capability that is genuinely irrelevant here is listed and dismissed, because an unstated dismissal is indistinguishable from an oversight.

| GMT capability | geoMap v2.0 | Verdict for this project |
|---|---|---|
| `grdfilter` — spatial filtering with spherical support | **absent** | ~~Critical~~ **OUT OF SCOPE (D-025).** `shAnalysis` ships `shSeries.gaussian(radiusKm)`, `.fan`, `.destripe`, `.filter`, `.applyDDK`. Those act on the coefficients, where a Gaussian is a per-degree weight and therefore **exact**; a spatial `grdfilter` is a discrete approximation of the same operator. Building it here would be a worse duplicate of a better implementation |
| `grdtrack` — sample a grid along a path | **absent** | **High.** The toolbox draws tracks and draws grids and cannot ask what the grid says under the track. **G.3** |
| `grdmath` — grid algebra | **absent** | **Low (D-025).** `shCoefficients` overloads `plus`, `minus`, `times`, `mtimes` and checks epoch and degree agreement. Differencing belongs upstream of synthesis, not downstream of it |
| `surface`, `nearneighbor`, `sphinterpolate` — scattered → grid | **absent** | **Out of scope (D-025).** Gridding is analysis. `shCoefficients.analysis(grid,…)` is the spectral route and already exists |
| `grdlandmask` | **absent** | **OUT OF SCOPE (D-025).** `shSeries.basinAverage(B)` exists and `shAnalysis/data` ships basin definitions for AIS, GIS and river basins |
| `grdvector`, `psvelo` — vector fields, error ellipses | **absent** | **Medium.** Displacement and velocity fields are adjacent to this project's users. **G.4** |
| Remote datasets (`@earth_relief`, `@earth_day`) with auto-download and cache | **partial** — one shipped 10-arcmin topography | **High**, and it is the same work package as the requested imagery backdrop. **G.1** |
| `grdview` — 3D perspective | **absent** | **Low.** Perspective relief is a presentation idiom this domain has largely abandoned for quantitative work; it hides data behind terrain |
| CPT colour-palette interchange | **absent** | **Medium.** Reading a `.cpt` is an afternoon and buys interoperability with every GMT figure a colleague has |
| Scientific Colour Maps (Crameri: `vik`, `roma`, `broc`) | **absent** — has viridis/magma/cividis | **High** and cheap. `vik` is the community default for signed GRACE fields; the toolbox ships perceptually correct *sequential* maps and no perceptually correct *diverging* one. **G.1** |
| Focal mechanisms, `x2sys` crossovers, `gravfft` | absent | **Out of scope**, stated so nobody reads the absence as an oversight. Crossover analysis belongs to an altimetry project and spectral gravity to `shAnalysis` |
| Animation of a grid sequence | **absent** | **High.** GRACE is a *monthly* product. The toolbox can draw one month beautifully and has no way to show 240 of them. **G.4** |

### 10.4 Work packages

Each is a stage in the sense Part 1 uses: it declares its tier, predicts its count, and closes on a green gate with a records entry. **No package begins with an unfilled oracle row in its scope** (Part 3).

| id | Package | Depends on | Oracles it needs | Why it is where it is in the order |
|---|---|---|---|---|
| **G.0** | Oracle-register gate; O7 re-specification; O8/O12 status; **the cross-element text-overlap check (PV-152)** | — | none new | It is the instrument that watches the others' evidence. An instrument ships before what it measures (D-004) |
| **G.1** | **Image backdrop and the data cache.** RGB grids end to end: `geo.imageGrid`, `readGrid` for `.tif`/`.png`/`.jpg`, RGB resampling in projected space, `Background` accepting an image, and a cached fetch for NASA Blue Marble | G.0 | **O14** Blue Marble BMNG tile, **O15** GeoTIFF with a known geotransform | The requested feature, and it discharges the deferred GeoTIFF debt from Stage C in the same round because they are one mechanism |
| **G.2** | **The `shAnalysis` bridge.** `geo.grid` construction from a synthesised field, carrying latitude convention, quantity→units and product type. **Owned by `shAnalysis`, not by geoMap** — see 10.8 | G.0 | **O16** a synthesised field whose geographic placement is checked against an independent evaluation | Replaces the withdrawn filtering package (D-025). It is the gap that actually exists between the two toolboxes |
| **G.3** | **`geo.sample`** — the value of a displayed grid under a track or a point set, so a map and its profile cannot disagree. **Display-side only**: it samples what is drawn, and does no analysis | G.2 | **O17** `grdtrack` on a known analytic surface | Survives D-025 because it is about the *figure*: a wiggle drawn beside a map must come from the same array the map drew |
| **G.4a** | **`geo.animate`** — a *stack* of grids to GIF/MP4 under **one colour scale fixed across every frame**, with the epoch label drawn from the data. Consumes an `shSeries` through the G.2 bridge | G.2 | **O18** frame count, duration and dimensions read back from the written file | GRACE is a monthly product; the toolbox can draw one month beautifully and has no way to show 240 |
| **G.4b** | **`geo.overlayVectors`** (static arrows) and **`geo.particles`** (advected tracer animation) | G.4a | **O19** solid-body rotation: every tracer returns to its start after one period, and the closure error is the integrator's | See 10.9. The vector field is real and already exists — `shAnalysis` ships `gradient` for it |
| **G.5** | CPT import; Crameri scientific colour maps (`vik`, `roma`, `broc`) | G.0 | **O20** a published `.cpt` parsed and re-emitted unchanged | The toolbox ships perceptually correct *sequential* ramps and no perceptually correct *diverging* one, which is the ramp a signed GRACE field actually needs. Cheap, and it is squarely visualisation |

**Scope is frozen per package before implementation, and G.0 is never mixed with anything** — it changes an instrument, and `WORKFLOW_GUIDE` Part 6b forbids mixing a change to the judging apparatus with a change it judges.


### 10.8 The `shAnalysis` interface — measured, not assumed

The two toolboxes were tested end to end on real data this session: twelve ITSG-Grace2018 monthly solutions at nmax 60, residuals against their own mean, synthesised to EWH and drawn by `geo.map`. **It works today with no changes to either side.** `shCoefficients.synthesis` returns `[grid, lat, lon]` — a plain array and two axis vectors — and `geo.grid(lon, lat, Z)` accepts exactly that. The interface is numbers, which is the right interface.

Four things about it are nonetheless wrong or fragile, and all four are measurements.

**1. The latitude convention differs silently, and nothing would notice.** `synthesis` documents its latitudes as **geocentric**. With `LatType = "geodetic"` it converts the *input* — and then returns the *converted* value as its `lat` output. Measured: an input of 89.5 … −89.5 comes back as 89.4966 … −89.4966, a maximum discrepancy of **0.1924° = 21.4 km** north–south at ±45°, and 0.124° = 13.8 km at 70° N. geoMap's coastlines are Natural Earth and GSHHG, which are **geodetic** WGS84. A user who feeds the returned `lat` into `geo.grid` therefore draws a geocentric field against a geodetic coastline.

Whether that matters is a question of scale, and the answer is measured rather than asserted: on a 17 cm global map the offset is **0.091 mm** — invisible, and D-001's spherical approximation is already larger. On a 17 cm regional map 20° tall — Greenland, West Antarctica, the Amazon, which is what these fields are actually made for — it is **1.64 mm**, a systematic shift of the whole signal relative to the coast, in the direction that would be read as a real geophysical offset.

This is exactly the test `CODING_GUIDE` R2 poses: *if two objects from different sources were combined by mistake, would anything notice?* Nothing would. **The repair belongs on the `shAnalysis` side**, because that is the side that knows which convention it used: a bridge method that returns geodetic latitudes and says so, or a `LatType` field carried in the returned metadata so geoMap can refuse a mismatch.

**2. Units and product type do not travel.** `geo.grid` carries `Source` and `Units`, and both had to be typed by hand in the test. `shSeries` knows `productType` ("GSM"), knows the quantity requested, and carries a `history`. All three should arrive as metadata rather than be retyped by a user who may get them wrong — R2 again.

**3. A full field and a residual are indistinguishable to geoMap, and one of them is unplottable.** Measured: the mean of twelve GSM solutions synthesised to EWH gives **11 637 400 … 11 777 640 m** — the static field expressed as water, which is not a mass anomaly and which `geo.symmetricLimits` would render as a single flat colour. The residuals give **−1.136 … 1.194 m**, which is right. geoMap drew the first without complaint. It is not geoMap's job to know GRACE conventions, which is precisely why the bridge must carry the product type: `Units = "m"` is true of both and distinguishes nothing.

**4. `shAnalysis` contains a second cartographic renderer.** `shLowLevel.plotSHMap` (115 lines) draws maps with its own coastlines, its own colour limits and its own colorbar, in **two** projections — "plate" and "hammer" — reached through `shCoefficients.map()`. `shLowLevel.errorMap` and `resolutionMap` sit beside it; the plotting-ish files total **693 lines**. geoMap v2.0 offers sixteen projections certified against PROJ and published point values, a graticule tested at every boundary, and a frame.

This is the F6 shape — one fact, two implementations — raised to the level of the workspace: **two map renderers in two toolboxes that will disagree, and no instrument that compares them.** It is not a defect in either file. It is a decision nobody has taken, and the decision belongs to Matthias, not to this document. The options are to route `plotSHMap` through geoMap and delete the duplicate; to keep it deliberately as a dependency-free quick-look and say so in its help text; or to keep both silently, which is the only option that is certainly wrong.

### 10.9 Particle animation — is it real, and what would make it honest

**It is real, and the vector field it needs already exists.** `shAnalysis` ships a **`gradient`** function that delivers the field directly. *(Corrected 23-Aug-2026 on Matthias's instruction: this paragraph named `shCoefficients.deformation` and its north/east components. That was **the wrong approach** — deformation is elastic loading displacement, which is a different physical quantity that happens to be vector-valued, and reaching for it was picking whatever vector output existed rather than the one the picture should show. `gradient` is the right source and G.4b is planned against it.)* A second honest field is the horizontal gradient of a scalar, which is what a "flows downhill" animation of EWH would show. A third, and the most physically interesting, is the irrotational mass-flux field recovered from continuity: solving ∇·**q** = −∂h/∂t for **q** = −∇φ gives the transport that the mass change implies, which is a published way of reading a GRACE series.

**What separates an honest particle animation from a pretty one**, and every point here is a decision the toolbox would have to get right rather than a rendering trick:

- **Advect in geographic space, project only to draw.** Stepping a particle in projected coordinates makes its speed wrong by the local scale factor, so a Mercator animation would show the high latitudes racing. geoMap already computes exactly the correction that proves this is being done right: `geo.scaleFactors` returns *h* and *k* per point.
- **Seed by area, not by coordinate.** Uniform sampling in latitude clusters particles at the poles. Sampling uniformly in sin(lat) does not. This is the same error class as a naive global mean, and it is visible in the output.
- **Trails are an accumulation buffer with decay, not a thousand line objects.** The classic look is a persistent RGB image multiplied by a decay factor each frame; base MATLAB does this with one `image` object.
- **Respawn deterministically.** Particles must die and restart or they all collect in the convergence zones. A fixed seed keeps two runs of the same data identical, which the rest of this project would demand of anything else it draws.
- **A particle animation shows direction and relative speed; it does not show magnitude.** Nothing in a flowing-tracer image carries a number. It must therefore be drawn **over** a scalar field that does carry one, and never instead of one — otherwise it is a picture that cannot be read off, which is the failure this whole toolbox exists to prevent. That constraint goes in the function's own help text, not only here.

**Verdict: schedule it, and after the movie.** G.4b, behind G.4a, because the frame writer, the fixed colour scale and the epoch labelling are shared and the movie needs them first.

### 10.10 Finding PV-152 — six pairs of overlapping labels in the flagship output

A real GRACE field drawn through `geo.map` on Robinson, with graticule, frame, colorbar and title — the toolbox's own showcase call — was measured for text-extent overlap. **Six colliding pairs**, in points:

| pair | overlap |
|---|---|
| `"90°S"` × `"180°"` | 12.4 × 9.6 |
| `"-0.5"` × `"180°"` | 15.9 × 4.3 |
| `"0.5"` × `"180°"` | 13.5 × 4.3 |
| `"-0.5"` × `"90°S"` | 9.6 × 5.2 |
| `"EWH residual [m]"` × `"0°"` | 9.0 × 2.2 |
| `"0"` × `"0°"` | 5.2 × 4.3 |

Two distinct causes. The graticule's own labels collide with each other where the ±90 parallel meets the ±180 meridian on a projection whose parallels converge; and **the colorbar and its tick labels are placed without reference to the graticule's label row at all**. `geo.internal.avoidRectCollisions` exists, is tested in every category, and is applied *within* an element — it never sees the other elements' text.

**518 green points did not see this, and the reason is instructive.** Every graphics assertion in the suite measures one element against its own claim: the tick sits at its exact fraction, the label anchor unprojects to its own longitude, the title clears the map by the fraction asked for. **Not one assertion compares two elements' output to each other**, which is the one thing a finished map is. The check that found it is fifteen lines and belongs in the suite: *no two text objects in a completed front may overlap*. That is package **G.0**'s second deliverable — it is an instrument, and instruments ship first.

### 10.11 The gaps that survive scrutiny, and the survey that should replace guessing

**The survey, and it is the actual deliverable.** Five to ten figures that
Matthias needs in practice — from a recent paper, a proposal, a thesis
chapter — attempted in geoMap. Each one either renders or names one missing
capability with a real use behind it. That is an afternoon of the only
domain expert's time, and it converts 10.3 from speculation into evidence.
**Nothing in the list below is scheduled until the survey either confirms it
or is explicitly skipped.**

**What survives scrutiny anyway**, each with the reason it is not just a
feature name:

| Gap | Why it stands | Confidence |
|---|---|---|
| **Political and administrative borders** | `+geo` has `coastline` and `rivers` and **no boundary element at all**. The tell is the data: `E:\DATAPOOL\Borders` is *named* Borders and holds shapefiles, and the Natural Earth shapefile reader already exists. GMT does it with one `pscoast` flag | **High** |
| **Filled land and ocean** | `geo.coastline` is lines only *by design* — its help says filled land is `geo.overlayPolygons`' job. So it is possible and is not a flag, where GMT has `-G`/`-S`. A usability gap, not a capability gap, and common figures need it | **High** |
| **Cylindrical equal-area** | The one projection absence worth defending: **EASE-Grid 2.0 global (EPSG:6933) is exactly this**, and NSIDC products adjacent to this domain use it. Eckert IV/VI would follow if asked; Van der Grinten and Miller would not | Medium |
| **Vector fields and error ellipses** | Already **G.4b**. `shAnalysis`'s `gradient` supplies the field, so this is drawing, not analysis | Medium |
| **A general legend** | Only a points legend exists | Medium |

**Checked and deliberately NOT scheduled**, recorded so a later session does
not re-raise them as oversights: **contour labelling already exists**
(`Labels`, `LabelSpacing` in `geo.overlayContours`); and **`grdview`-style 3D
perspective** hides data behind terrain, which is the opposite of what a
toolbox for quantitative reading is for.

### 10.5 Performance: what was measured, and what is worth doing

**Nothing here is a guess.** The ratios below are from the 518-point run of 22-Aug on `win64 | R2026a | 16 threads`, and every one of them is *inside* budget. That is the point: **there is no measured speed defect in v2.0, and no speed work is scheduled on the strength of a feeling.**

| Observed | Reading |
|---|---|
| `geo.map` vs the same four elements by hand: **1.012×** | The front costs essentially nothing over the elements it calls. Orchestration is not the bottleneck and optimising it would be optimising 1.2% |
| `geo.grid` validation vs one pass over Z (2161×4321): **0.083×** | Validation is a twelfth of a single pass. The `arguments`-block cost the coding guide warns about is real per *call* and irrelevant per *grid* |
| Coastline cold read / warm cache: **919×** | The cache is doing the work a cache exists to do |
| Conservative regrid / bilinear: **1.393×** | Conservative costs 39% more than bilinear, not the 60× the budget allowed. The expensive-looking option is affordable enough to be the default where mass matters |

**The one structural speed limit worth naming, and it is not yet a defect.** `geo.basemap` draws one `surface` sized to the data. At the shipped 10-arcmin topography this is trivial; at ETOPO 60-arcsecond global (21601×10801, ~1.9 GB as double) it is not, and the toolbox's answer today is `readGrid`'s `Stride` and `Region`, applied by the user who knows to apply them. **G.1 adds level-of-detail selection driven by the requested figure size** — a map 17 cm wide at 300 dpi has ~2000 pixels across and cannot show more than ~2000 columns, so reading more is work thrown away. This is decided by the same rule `mapBackdrop` already applies to the background and never invents cells.

### 10.6 New verification debts

| # | Debt | Why unverified | Discharged by | Severity |
|---|---|---|---|---|
| V10 | The mass-closure claim has no genuinely conservative second toolkit behind it — see O7 above. Present evidence is an analytic invariant and a metamorphic property, both real, both narrower than "checked against `cdo remapcon`" | The register named an oracle that cannot certify the claim, and nobody re-read the row against the module that implements it | `cdo remapcon` or ESMF in the mirror, in G.0 | **Medium** |
| V11 | Every speed ratio in the run is still stamped **PREDICTED**. V5 discharged the *machine baseline*; the budgets themselves were never rebaselined against it | Predictions transferred from the mirror were never replaced by measurements once the measurements existed | One round that reads the recorded bands and rewrites each budget as `3 × measured`, then removes the stamp | **Low** — the budgets are not wrong, they are merely wider than they need to be, so they detect less than they could |
| ~~V15~~ | **The `oracle_sync` self-test mutated the REAL tree, which made its injection unfalsifiable while the tree was dirty.** DISCHARGED 22-Aug-2026. | — | Rebuilt on an **inline fixture** with a silent healthy case, matching the three older gates. Falsified by reintroducing the exact original bug: the self-test now fails with a named message and exit 2, and passes at exit 0 when repaired. | — |
| V13 | The `shAnalysis` ↔ geoMap interface has no test on either side. It was exercised once, by hand, in one session. | Neither repository's suite imports the other, and CI has no gravity data. | **Dischargeable on the bridge, and the data has been named**: `E:\DATAPOOL\GravityField\series\itsg\monthly`. A committed small synthesised fixture gives geoMap a `reference` point that CI can also run; the bridge runs the full comparison against real ITSG solutions and the difference between the two is a registered filter, not a gap. Package G.2, oracle O16. | **Medium** |
| ~~V14~~ | ~~PV-152~~ **DISCHARGED 22-Aug-2026 by G.0b.** Both causes repaired and `GeoMapTestCase.verifyNoTextOverlap` now compares two elements to each other, which nothing in the suite did before. Worst overlap in the showcase front: **0 pt** against a 0.5 bound. | — | Run of 22-Aug, 521 + 0 + 0, R-033. | — |
| V12 | The oracle register has no instrument. Three rows were wrong for days across a release | Every gate reads code or the stage ledger; none reads Part 3 | G.0 | **Medium** |

### 10.7 New decisions

| id | Date | Decision | Rejected alternative | Deciding reason | **Re-read trigger** |
|---|---|---|---|---|---|
| D-021 | 22-Aug-2026 | A figure this toolbox created and did not finish is **deleted** on the way out; a figure the caller supplied is never touched. One authority: `geo.internal.discardOnFailure` | An `onCleanup` in each front; or leaving the figure so the user can inspect the failure | PV-149: four figures survived a green 516-point run. `DELETE` and not `CLOSE`, because `CloseRequestFcn` is user-replaceable and may refuse, and error unwinding must not run user code or be refusable. Leaving the figure was rejected because a half-drawn map is read as a *result*, not as wreckage — two of the four showed a bare surface and were reported as an "unfinished plot" | A user asks to inspect a partially drawn map after a failure, which would make this an option rather than a rule |
| D-022 | 22-Aug-2026 | The green gate includes a **figure census**, which reports and never closes | Closing leaked figures in the runner; or a global `close all` before the suite | `VALIDATION_GUIDE` Part 10: the instrument may not change the machine it measures. Closing them would make the gate green by destroying its own evidence, and would close figures the operator opened for their own reasons | Never — a consequence of a paid-for rule |
| D-023 | 22-Aug-2026 | CI triggers are `push` on `main` plus `pull_request`. The twin run is withdrawn | Keeping both triggers as a hang-diagnosis instrument, as the file's own comment argued | `WORKFLOW_GUIDE` Part 4 forbids the pairing by name. The defence does not survive costing: a permanent doubling of every job to make one rare diagnosis easier, when the step-level 8-minute timeout on the MATLAB setup step already turns a hang into a named failure. **The original reasoning was not wrong about the diagnosis being hard — it was wrong about this being the cheapest instrument for it** | A hang occurs that the step timeout does not localise, **and** the twin comparison would have localised it |
| D-048 | 25-Aug-2026 | **The instrument round, honestly shrunk.** Planned as three gate hardenings; reading the code first showed oracle_sync and ledger_sync ALREADY exit 1 on findings (oracle with a self-test) — the 'exit-0 debt' was a misdiagnosis, and the chains that ran past findings this session were my own grep patterns (grep FINDS the finding line, exits 0, && continues). The instruments were right; the calling hygiene was the hole — corrected in-session, recorded here per the reversal rule. What remains real is the R-049 gap: tools/version_sync.py now compares Contents.m, CITATION.cff and the CHANGELOG's top entry, with fault injection planting a walked-ahead CHANGELOG in a scratch copy and demanding fire; wired into gates.sh (4b/6) and ci.yml after ledger_sync | Hardening gates that were already hard (the misdiagnosis followed through); leaving the version chain unchecked (603 and 610 were lost exactly there) | Matthias approved 'implement everything' 25-Aug |
| D-049 | 28-Aug-2026 | **A red CI point may be merged when the disagreement is MEASURED, its mechanism NAMED, and its discharge condition STATED — and only then.** #68 merges with `noLabelCollidesAcrossTiles` red on hosted CI and green on the bridge | The plain reading of the loop, which is that both tiers are green before a PR is marked ready | The alternative is holding a branch that carries PV-164's five measured repairs, PV-166's anchor grammar and 112 lines of new regression points, against a point whose disagreement is fully explained: `geo.panel` sets no page (`panel.m:162` is a bare `figure('Color','w')` where `geo.export` and `geo.animate` both go through `geo.internal.figurePage`), so tile size follows the HOST's default figure and differs between Windows and a headless runner. Measured: settling the grid moved the bridge from 29 labels to 27 and its minimum margin from 22.695 pt to 33.177 pt and left CI at exactly 2 pairs, UNCHANGED — which is what distinguishes a page defect from a timing one. The criterion is NOT loosened: exact zero stays, and 22.7 pt of margin says it is the right criterion | PV-195 lands and the point does not go green on both tiers — which would mean the page was not the mechanism and this row's reasoning was wrong |
| D-050 | 29-Aug-2026 | **The placement grammar is adopted: ONE reference-point plus justification plus offset, shared by every embellishment** (PV-168). `geo.colorbar`, `geo.scalebar`, `geo.northarrow` and `geo.inset` speak it, and every later embellishment consumes it rather than inventing its own | Leaving five embellishments with three vocabularies and no offset; or giving `geo.colorbar` an explicit position and deferring the rest | Matthias, on the finding in PV-168 and the GMT comparison behind it. The cost of deferring is not static: PV-199's amplitude key is a CONSUMER of this grammar, so built before the decision it becomes a SIXTH private vocabulary, and PV-169b and PV-172b both wait on the same authority. One decision unblocks four rows | A placement need arises that reference-point plus justification plus offset cannot express — an embellishment anchored to DATA rather than to the axes would be the first |
| D-051 | 29-Aug-2026 | **A length carries its unit.** One convention across the frame's width (PV-176), the map's scale (PV-181) and the wiggle's amplitude (PV-201); decided once, implemented separately | Taking the three rows independently as they arise | Matthias. The three are one defect in three places — a physical quantity the code holds internally and the caller cannot ask for in the unit that means anything. Taken apart they grow three unit conventions, which is the outcome the rows themselves predict. PV-177's derived pen rides on PV-176 and inherits this | A caller needs a length that is genuinely dimensionless — a fraction of the map rather than a physical size — in which case both forms must coexist and be distinguishable |
| D-052 | 29-Aug-2026 | **`geo.panel` sizes its page deterministically** from rows, columns and a stated tile size, before the layout is created (PV-195) | Leaving every tile dimension to inherit MATLAB's default figure size | Matthias. It changes the default size of every panel and therefore every exported panel, which is why it needed a decision rather than a session's patch. **Its original argument is spent and the honest one is narrower**: this row predicted a deterministic page would close V17, and that prediction is RECORDED AS REFUTED — the panel was rebuilt at 771, 560, 480, 420 and 360 px and every one gave 17 labels and 0 collisions. It stands on reproducibility across machines alone, which is sufficient | A panel must adopt a size the caller supplies for an external template, making the deterministic page a default rather than a rule |
| D-053 | 29-Aug-2026 | **The projection set grows, Equal Earth first** (PV-184), then oblique Mercator (PV-183) only when a real figure asks, then PV-186b | Taking PV-183 first because it is the largest row; or freezing the set | Matthias. Equal Earth is small and is the right default for the global mass-trend maps this toolbox exists to draw. Oblique Mercator is the largest single row on the board and its motivation is ground tracks and swaths — real, but not yet asked for by a figure. Ordering by value rather than by size | A swath or ground-track figure is actually needed, which promotes PV-183 immediately |
| D-054 | 29-Aug-2026 | **The preferred positive azimuth is DEFAULT-ON** (PV-200): track normals are flipped into the plus-or-minus-90-degree window around a stated azimuth, GMT's `-A`, with `-I` to override outright | Opt-in, leaving the current left-hand normal as the default | Matthias, on the correctness argument. As it stands the positive side is a function of the DIRECTION OF TRAVEL, so the ascending and descending arcs of one orbit disagree about the sign convention on the same figure and a reader sees an asymmetry that is not in the data. Opt-in was rejected because it leaves a known-wrong default standing. **This changes existing output and is recorded as a breaking change**, and its regression is metamorphic and needs no oracle: the same track reversed end to end must draw the same ribbon on the same side | A caller needs the raw traverse-relative normal — a platform-frame quantity rather than a map one — which would make the flip an option again |
| D-055 | 29-Aug-2026 | **The fancy ribbon is KEPT on non-rectangular projections and finished** (PV-180b): partial segments are drawn through `geo.internal.clipToBoundary` instead of being dropped | Following GMT, which refuses the fancy frame wherever projected x and y do not parallel longitude and latitude, and falling back to plain | Matthias. GMT's refusal is an argument and not a proof, and geoMap's counter-argument is real: the band indexes by graticule interval, so it reads as a SCALE along a meridian boundary, which a plain frame does not give. What made the refusal look right here was a MISSING CAPABILITY — the recorded justification *drawing half a ribbon would need a clip this toolbox does not have* expired when `clipToBoundary` arrived at PV-136 | The clipped ribbon proves unreadable on a strongly curved boundary, which would make GMT's rule right after all |
| D-056 | 29-Aug-2026 | **PV-191 is PARKED, not closed.** The row stays open at lowest priority with its status saying so | Closing it as won't-do, which is what Claude proposed and then withdrew | Matthias, on the withdrawal. The substance is genuinely low value — a specular highlight on a scientific backdrop invents a light source the reader will read as data. But the row's OWN JOB is to stop the gap being rediscovered, and a closed row stops being read, so closing it guarantees the next session re-derives the same comparison. It also carries a credit that lives nowhere else: `Multi` blends four USGS azimuths against GMT's two, so this toolbox is AHEAD on multi-directional shading, and deleting the row deletes that evidence | A figure actually needs a specular or Peucker look, which promotes it out of the park |
| D-057 | 29-Aug-2026 | **`geoMapSetup` offers a `savepath` route** so the path survives a MATLAB restart (G.2b) | Documenting session-only as intended | Matthias. Raised by `shAnalysis`'s acceptance notes, which tracked it here. Session-only was rejected because the surprise is silent: a user who set the toolbox up once reasonably expects it to still be there, and discovers otherwise through an unrelated failure | The toolbox is installed as an `.mltbx`, which manages the path itself and makes an explicit `savepath` a second authority |
| D-058 | 29-Aug-2026 | **The version's patch component is the DECLARED point count (suite size), not the passed count**, asserted by the runner where the evidence is; `version_sync` keeps the three-literal chain. A `geo.version` accessor exposes Major, Minor, Patch and Date as FIELDS and composed, derived from `Contents.m` | Keeping *verified test-point count* as the meaning and pinning a reference configuration to make it checkable | Matthias, on the measurement. *Verified* was never verifiable: the same tree passes 624 on the bridge and 612 on CI, and even the bridge's number is configuration-dependent — set `GEOMAP_V1_ROOT` and four filtered points pass, changing the *correct* version with no code change. Suite size is IDENTICAL on both tiers (625, 627, 628 measured) and is the number the gate already reconciles three ways. This is what let 2.0.619 stand against 620 unseen. **Requires a one-time rebase 2.0.624 to 2.0.628**, and `geo.version` must DERIVE from `Contents.m`, never hold a second literal (R1) | The suite gains points that are not shipped to users — a scratch or experimental class would break the equation between what is declared and what the toolbox is |
| D-059 | 30-Aug-2026 | **One open CODE pull request at a time.** A round that bumps the version chain waits for its predecessor to merge before the next branch is cut. Findings-only rounds carry no version bump and may run off `main` in parallel | Stacking each round on its predecessor's head, which is what this session did | Matthias, on four distinct failures in one session, all from the same cause: every code round bumps `Contents.m`, `CITATION.cff` and `CHANGELOG.md`, so two `main`-based branches conflict BY CONSTRUCTION and stacking was the only way to avoid it. What stacking cost instead: **#74** was born conflicted, so GitHub never created a `pull_request` run at all and it read exactly like a stalled queue; **#77** was retargeted mid-flight when its parent merged; **#78** was refused with `422 base invalid` because the parent branch was deleted before the PR was opened; and **#81 was CLOSED AUTOMATICALLY** when its base branch was deleted on merge — a PR whose base disappears is closed, not retargeted, and its content looked deliberately rejected when nobody had touched it. That last one nearly landed a HANDOVER change through #82, which still carried the closed commit as an ancestor. The waiting costs minutes; the four modes cost more than that today | A release train or several people working at once, where serialising every code round would be the larger cost — at which point the version chain needs a merge strategy rather than a queue |
| D-047 | 25-Aug-2026 | **The gallery grows four families and a rot guard.** g6_vectors (the arrow element over a front, via basemap because map has no Vectors row — wishlist item eight), g6_animate (particles through the kernel into a GIF: G.4a and G.4b in one file), g6_hovmoller (the latitude-against-TIME staple: step one ASKS geo.grid about a year axis and prints its answer as the finding, step two ships the honest plain-axes fallback wearing the toolbox's palette and gap convention), g6_basin (outline-as-closed-track over EWH plus the basin-mean series — the where-and-what pair). TestG6_gallery renders two cheap representatives in CI and asserts files appear and are non-trivial: no pixel compare (software OpenGL brittleness), just 'the gallery still runs' as a gate | Pixel-reference tests (brittle across renderers); leaving the gallery unguarded (it would rot silently) | Matthias approved 'implement everything' 25-Aug |
| D-046 | 25-Aug-2026 | **G.6, the final test: four publication depictions from the Landerer GRACE-FO STM 2025 deck, synthetic input, real API only.** (1) Global TWS-trend map, Robinson, flipped vik (blue = wet = positive, the GRACE convention), ±3 cm/yr; (2) Greenland ice-mass map, regional, strongly asymmetric CLim [-4, 0.5] m w.e.; (3) the monthly-solutions availability MATRIX — 12×24 map thumbnails with gaps, the panel stress test; (4) the assimilation triptych (three regional maps, shared scale) over a time series. Scripts live in gallery/, export via geo.export, rendered on the bridge; findings become PV or wishlist rows — the round's PRODUCT is the judged gallery plus that list. **First finding at design time: geo.panel has no row/col span**, which figure 4's series-under-triptych wants; the workaround (two stacked exports) is itself evidence | Building span support first (cart before horse: the gallery decides whether it is needed); real GRACE data (depiction, not data, is under test — Matthias, 25-Aug) | Matthias supplied the four targets 25-Aug; scope per this row |
| D-045 | 25-Aug-2026 | **G.5: the Scientific Colour Maps ship as a SIBLING of the CVD trio, and GMT .cpt gets two verbs.** vik/roma/broc vendored as data/crameri_colormaps.txt (cmcrameri distribution, MIT, Crameri doi:10.5281/zenodo.1243862, provenance in the header) with their own small loader — two parsers over two self-describing files beat one whose name list spans two provenances. colormaps("read", path) parses a .cpt into its verbatim slice table plus a drawable colormap; ("write", S, path) re-emits the slices %.10g so file integers survive bitwise. **O20 concretised at design time:** the published fixture is cmocean thermal.cpt (Thyng 2016, vendored unmodified) — the register said 'a published GMT .cpt', not a specific one, and GMT's own repo does not carry loose .cpt files to vendor. 'Re-emitted unchanged' means VALUES: comments are not data | Generalising cvdColormap's regex to both files (one parser, two provenances); vendoring Crameri's 50 MB Zenodo release for three tables | Matthias set G.5 next 25-Aug; design per this row |
| D-044 | 25-Aug-2026 | **PV-163: export the CONTEXT, not the conclusion.** Fixing Height in the main process would misrepresent builders that set their own Position; exporting the main process's DefaultFigurePosition into the workers (with cleanup restore) makes the worker figure inherit the same context the serial path has, so serial ≡ parallel holds for both builder classes. The worker wrapper is a local function re-entering geo.export serially, preserving the no-drift design | Fixing Height once up front (wrong for self-positioning builders); widening the 1e-12 tolerance (the instrument is right, the code was wrong) | Bridge measurement 25-Aug; repair per this row |
| D-043 | 25-Aug-2026 | **PV-162: a degenerate AUTOMATIC box is widened, not obeyed.** The E4 strip tile is `geo.trackmap` on a constant-latitude track: the auto box inherits the track's ~zero height, and `axis equal` then correctly collapses the tile — right geometry, unreadable map. Repair in `geo.internal.mapBackdrop` (the ONE box authority trackmap and pointmap share): after the automatic corners are known, the shorter side is raised to at least 1/8 of the longer, symmetric about its own midpoint, BEFORE the padding rule — the point-degenerate ±0.5° case sits in the same function already, this is its strip-shaped sibling. Explicit LonLimit/LatLimit/Region stay literal per the help's own doctrine (limits mean the map shows exactly that) | Widening in trackmap only (pointmap's collinear points degenerate identically); a panel-side minimum tile aspect (wrong layer — standalone trackmap collapses the same way) | Matthias confirmed PV-162 25-Aug; repair per this row |
| D-042 | 25-Aug-2026 | **PV-158: the fill breaks where the lines break.** The basemap surface already carries a per-face drawable mask (FaceAlpha 'flat'); a face whose projected EDGE exceeds the jump detector — 8× the median finite edge, the D-040 medicine in its third application — is masked undrawable, so no filled quad spans the branch cut the graticule's NaNs already respect. Line authority and fill authority now agree by construction | Splitting cells geometrically at the cut (real geometry for pixels the mask removes cleanly); asserting only lines forever | Matthias confirmed PV-158 25-Aug; repair per this row |
| D-041 | 25-Aug-2026 | **PV-159's root is the ANCHOR, not the arithmetic: the inset was the one far-corner decoration pinned in figure POINTS, and `print` renders at page geometry without a resize event** — every normalized axes rescales, the points-pinned inset does not, so on the D-036 render route it overflowed exactly as the E1 review image shows (and only there: on screen it sat correctly). Repair: the placement arithmetic STAYS in points — box, margins, collision solver, layout registry all speak points — and only the final anchor converts to NORMALIZED, which is exact because `figurePage` preserves the aspect. The north arrow draws in DATA coordinates and rescales already; its grazing of the ellipse edge is cosmetic placement, noted on the PV row, not mixed in. Colorbar and scalebar share the points anchor but sit origin-near and inside every render seen; if a review image ever shows them drifting, that is their own PV | Re-anchoring the whole decoration family now (colorbar's geometry is point-text-measured — a real round, not a rider); calling reposition from the export path (wires export into element internals) | Matthias confirmed PV-159 25-Aug; repair per this row |
| D-040 | 25-Aug-2026 | **PV-160 + PV-161 share one root in `overlayTrack`'s ribbon, and one repair site.** Diagnosis, read from the code against the review images: the LINE is clipped (`clipToBoundary`) and wrap-cut (`projectPolyline`), but (a) `unitNormals` takes centred differences across ANY jump inside a run — and a boundary exit/re-entry pair lands in ONE run with no NaN between, so the normal flips and the ribbon faces cross into the bow-tie (PV-160, the E1 image); (b) the ribbon then offsets `x + nx·amp` in projected space, so vertices the clip pinned to the frame get pushed OVER it by `amp` (PV-161, the E2 image). Repair, both halves at the ribbon: (1) a jump mask — consecutive-vertex distance > 5× the run's median segment length — deletes the bridging faces and makes the normals one-sided at segment ends; (2) `amp = 0` at INVENTED vertices, recognised by the fractional entries `cinfo.SourceIndex` already carries, so the band tapers to nothing exactly AT the frame instead of overhanging it. The invented mask flows interpObs→alignObs→drawRun | Polygon-clipping the ribbon against the boundary polygon (real computational geometry for a display element the taper solves); axes 'Clipping' alone (rectangles only — E1's ellipse stays violated) | Matthias confirmed PV-158…162 25-Aug; repair per this row |
| D-039 | 25-Aug-2026 | **`geo.particles` (G.4b(ii)): fixed-step RK4 in lon/lat, velocities read through `geo.internal.gridInterpolant`** — the R-043 binding, so advection cannot grow a second bilinear. U/V are eastward/northward metres per second on G's own nodes; dlon = u/(R·cosφ), dlat = v/R, degrees via 180/π, Radius an option with its default written down. A particle whose velocity reads NaN — off the grid or in a gap — is DEAD from that step on: NaN positions, a gap in the trail, never a silent freeze. Drawing delegates to `geo.animate`, which gains a `FrameFcn(ax, k)` overlay hook rather than particles growing an encoder (the F6 shape). **O19 refined at design time:** closure after one solid-body period is bounded by integrator order AND the bilinear floor of the velocity grid, both derived in the tolerance comment; the convergence point asserts the RK4 slope until the floor, then the floor's existence | Euler (order too low to separate from the floor); integrating in 3-D Cartesian (hides the pole handling the display actually uses); an encoder loop inside particles | Matthias approved G.4b 24-Aug; design per this row |
| D-038 | 24-Aug-2026 | **G.4b splits: (i) `geo.overlayVectors` this round, (ii) `geo.particles` + O19 its own** — arrow drawing and tracer advection share a data source, not a failure profile. Arrow DIRECTIONS go through the projection itself: tip = `geo.project(lon + dLon, lat + dLat)` with dLon = U·s/cosd(lat), dLat = V·s — the tangent map through the one projection authority, so an eastward vector bends exactly as the parallels do, on every CRS, with no per-projection direction formula to drift. NaN components draw nothing (the gap convention); Stride decimates on the grid axes | A quiver in lon/lat axes (wrong everywhere but plate carrée); per-projection rotation formulae (16 chances to drift) | Matthias approved G.4b 24-Aug; split and mapping per this row |
| D-037 | 24-Aug-2026 | **Figure review is a harness switch, not a gallery.** With `rungeoMapTests(..., KeepFigures = true)` (or env `GEOMAP_KEEP_FIGURES`) the harness installs a default figure DeleteFcn for the run: EVERY figure is exported at the moment it closes — whoever closes it, addTeardown and per-frame closers included — into `figure_review/`, named `<Class>__<method>__fN.png`, so a degenerate graph points at its test by filename. **Mechanism corrected 25-Aug by measurement:** the hook is the default CloseRequestFcn, not the DeleteFcn first written — inside a DeleteFcn the figure no longer renders (exportgraphics throws FigureMayHaveBeenClosed, print returns 1x1), which is why the first armed run captured an empty set. CloseRequestFcn runs on a live figure; the hook then owns the closing; delete(fig) paths bypass it and are absent from the set, stated rather than hidden. Off by default; zero cost when off. The comprehensive all-options gallery is deliberately NOT this round: it is the G.6 survey's deliverable, scoped by the 5–10 figures Matthias actually needs, because PV-152 proved that gallery images without a criterion miss exactly the collisions that matter | A per-test-teardown snapshot (misses everything tests close themselves); the unbounded gallery now | Matthias asked 24-Aug; mechanism per this row |
| D-036 | 24-Aug-2026 | **`geo.animate` renders frames through the export page machinery, not through screen capture.** `pageHeight`/`applyPage` move verbatim from `geo.export`'s locals to `geo.internal.figurePage` (the D-035 extraction pattern, second use), and every frame is produced by `print -RGBImage` at the page geometry — so frame dimensions equal what was asked for BY CONSTRUCTION (O18) and the getframe transient shAnalysis measured (wrong-size captures 2-in-20, `captureFrame` recapture loop) is BYPASSED rather than fought. Their acceptance criteria are imported as tests: byte-identical re-render of a frame, every frame the same size, read-back equals the ask. Formats by extension: `.gif` (imwrite, every platform), `.avi` (Motion JPEG, every platform), `.mp4` where VideoWriter's own profile list says so — MEASURED per platform, refused elsewhere with the platform named. One colour scale across every frame, pooled from the stack, `FieldKind`-aware exactly as `writeAnimation` proved out | getframe + settle-and-pin (fighting a race the page route does not have); a second page implementation inside animate (the F6 shape) | Matthias approved (i) 24-Aug; design per this row |
| D-035 | 24-Aug-2026 | **Sampling and regridding share ONE interpolation authority.** `geo.internal.gridInterpolant` is extracted verbatim from `regrid`'s pointwise local — flip normalisation, the F4 seam pad on a MEASURED IsGlobalLon, the bilinear→linear spelling, extrapolation 'none' — and both `geo.regrid` (tensor evaluation) and the new `geo.sample` (point evaluation) call it. `geo.sample(G, lon, lat)` returns values shaped like the query, NaN outside the grid; a `geo.track` is accepted whole; `geo.imageGrid` is refused — colours are not a quantity a profile can read. Display-side per the frozen G.3 scope: it samples the array the map drew, no analysis | A second bilinear implementation inside `geo.sample`, which is the F6 shape the worked example in CODING_GUIDE Part 9 exists to forbid | Matthias approved G-order 24-Aug; interface per this row |
| D-033 | 24-Aug-2026 | **`geo.grid` accepts the `shAnalysis` bridge payload whole** — recognised by its field signature (`LatType` + `FieldKind` + `Z`), Units/Source flowing through, `FieldKind` carried on the returned grid (R2), and **`LatType = "geocentric"` refused** with an identifier that names `toGrid`'s option: the refuse-a-mismatch half of 10.8, now that v3.32.0 shipped the producing half. `geo.symmetricLimits` warns on `FieldKind = "full"` — the 1.16e7 m static-field-as-water case that today draws as one flat colour | Keeping the five-field retype line in `toGrid`'s help, which is the R2 failure 10.8 measured | Matthias, 24-Aug |
| D-034 | 24-Aug-2026 | **Animation encoding is display-side: `geo.animate` is geoMap's (G.4a); `shLowLevel.writeAnimation` becomes a thin delegator afterwards** (its own round, in that repo, only once `geo.animate` is verified). Calculation authority `shAnalysis`; every drawn or encoded pixel, geoMap. The acceptance lessons writeAnimation paid for (resize race, byte-identity criterion, 365/340/365) are imported into `geo.animate`'s test design, not re-bought | (ii): encoding staying in `shAnalysis`, flow shAnalysis→geoMap→shAnalysis — the display authority inside a sandwich | Matthias, 24-Aug |
| D-031 | 24-Aug-2026 | **JPG/PNG registration comes from the world file beside the image, never from an argument** (`.jgw`/`.jpgw`, `.pgw`/`.pngw`, `.wld`; a TIFF without geo tags falls back to `.tfw`/`.wld`). A world file references PIXEL CENTRES, so it maps to `Registration="cell"` verbatim. Rotation/shear terms are REFUSED (`geo:readGrid:RotatedRegistration`): a geoMap axes pair is axis-aligned lon/lat, and resampling a rotated raster is processing (D-025) | Registration passed as an option, which invites a guess the file already answers | Matthias, 24-Aug |
| D-032 | 24-Aug-2026 | **`geo.readGrid`'s return kind follows the file's content, losslessly.** 8-bit RGB(A), or an indexed image whose palette expands exactly → `geo.imageGrid`; a single numeric band → `geo.grid`; anything a uint8 image would truncate (16-bit RGB, extra bands) is REFUSED (`geo:readGrid:LossyImage`) with the alternative named. "As imageGrid if no information is lost" is the rule verbatim | Always-imageGrid (silently truncating 16-bit) or always-grid (losing colour) | Matthias, 24-Aug |
| D-030 | 22-Aug-2026 | **CI generates the manual and uploads it as an artefact; a session commits it. CI never commits** | Hand-writing the page; or blocking every Tier-B round that adds a public function | The bridge was withdrawn mid-package (V16) and `documentationSync` then failed on a page nobody could generate. Hand-writing is forbidden and not for tidiness: `DOCUMENTATION_GUIDE` Part 3 keeps ONE generator as the authority, because a transcription that survives becomes a second generator with no tests. The same section says the generated file is committed by whoever CAN run the generator — and CI can. **The step runs AFTER the gate, never before**: building first would make `documentationSync` read CI's own fresh output instead of the manual the repository ships, which is a gate grading its own homework | The bridge is reliably present again, at which point this is redundant rather than wrong — Matthias has confirmed it stands for Tier B, so the trigger is a decision to retire it, not a fault |
| D-029 | 22-Aug-2026 | **`MATLAB:graphics:HardwareUnavailable` is turned off by the runner, and the renderer is reported in its header instead** | Registering it in `FILTERS.md`; or letting it fail the gate | It is a property of the MACHINE, raised by MATLAB and not by geoMap, and it is **non-deterministic**: it appeared in CI run 235 and not in 234 on rendering code that had not changed. A gate that fires on it is flaky about the hardware rather than informative about the toolbox, and `VALIDATION_GUIDE` Part 5's "exactly one permitted identifier" rule exists to avoid an allow-list — so registering it would have been the worse of the two. Nothing is hidden: the fact is promoted from a once-per-session warning to a measured header line on **every** run | A second environment identifier appears, at which point one suppression has become a habit and the runner needs an explicit environment section rather than a second special case |
| D-028 | 22-Aug-2026 | **geoMap does not fetch. The user provides the file** | A cached tile/imagery fetch, as originally scoped for G.1c | Matthias's decision. It removes the network path, the provider terms-of-service question, the attribution obligation, the reproducibility problem of a figure whose backdrop comes from a live server, and a class of test that could only ever run on one machine. G.1c becomes local-file reading plus a configurable data folder | A user needs imagery geoMap could obtain and cannot, **and** the licensing of that source is unambiguous |
| D-027 | 22-Aug-2026 | **One renderer for both kinds.** `geo.basemap` accepts a `geo.grid` or a `geo.imageGrid`, branching once | A separate `geo.imagebase` element | D-024 separates the *kinds* because a field carries a colour scale and an image does not. It does **not** follow that they need separate *renderers*: the projection, seam roll, rim clamp, edge mesh and flat-shading pad are identical, and duplicating ~200 lines of that geometry to avoid one branch is F6 with extra steps. The carrier is an **index map** — the pseudo-grid's Z is `1:numel`, so `rollToCentre` permutes it and the bands are gathered through the result, applying the seam roll to the picture with the same code that applies it to a field | A third kind arrives, at which point one branch becomes three and the geometry should be extracted instead |
| D-026 | 22-Aug-2026 | **`shAnalysis` routes its visualisation through geoMap.** `shLowLevel.plotSHMap` and its siblings are retired as map renderers | Keeping `plotSHMap` as a dependency-free quick-look; or keeping both silently | Matthias's decision, taken on the finding in 10.8. Two map renderers in one workspace are one fact with two implementations, and they will disagree — `plotSHMap` offers two projections against geoMap's sixteen, its own coastlines, its own colour limits, and none of it certified against PROJ. **The direction matters and is not arbitrary:** the toolbox that draws should be the one that owns drawing, and `shAnalysis` keeps the conventions it alone knows — geocentric latitude, quantity→units, product type — and hands geoMap numbers. Neither imports the other's objects | geoMap becomes unavailable to an `shAnalysis` user — at which point the quick-look has to come back, and the row that removed it says what it was |
| D-025 | 22-Aug-2026 | **Stage G's scope is corrected: geoMap does not process, it draws.** Spherical filtering, gridding, land masking and grid algebra are withdrawn from the plan | The first version of Part 10, which put `geo.filter` at the head of the queue as "the domain's real gap" | **The premise was refuted, not merely outvoted.** `shAnalysis` already ships `gaussian`, `fan`, `destripe`, `filter`, `applyDDK`, `basinAverage` and `analysis` — and it does them on the **coefficients**, where a Gaussian is a per-degree weight and therefore exact, while a spatial `grdfilter` is a discrete approximation of the same operator. Building it here would have been a worse duplicate of a better implementation. **What the original got right and is retained:** that the plan should be set against the field rather than against v1, that the gap analysis should be scored by a real workflow, and that animation is a genuine absence — GRACE is a monthly product and the toolbox could draw one month and not two hundred. What changed it: being told the division of labour, and then reading `shSeries.m` | A capability is needed that is genuinely about *display* and happens to resemble processing — resampling for a figure's resolution is the existing example, and it stays here because a map may not show more cells than it has pixels |
| D-024 | 22-Aug-2026 | An RGB backdrop is a **separate grid kind**, not a three-band `geo.grid` | Overloading `geo.grid` with an M×N×3 `Z` | A `geo.grid` carries `CLim`, a colormap and a colorbar; an image carries none of those and must never consume the colour scale the data overlay owns. Overloading would put a `if ndims(Z)==3` branch in every consumer of every grid | The two kinds acquire more shared behaviour than distinct behaviour |

---

## Appendix A — v1 → v2 migration map

| v1 (33 functions) | v2 destination |
|---|---|
| `geoImagesc` | `geo.map` (front) + `geo.basemap`/`graticule`/`frame`/… (elements) |
| `geoImagescTrack` / `geoImagescPoints` | `geo.trackmap` / `geo.pointmap` + `geo.overlayTrack`/`overlayPoints` |
| `geoImagescTimeSeries` / `geoImagescMulti` | `geo.timeseries` / `geo.panel` |
| `geoSplitTracks` | `geo.splitTracks` |
| `geoProject` / `geoProjectionReferencePoint` | `geo.project` + `geo.unproject` + `geo.scaleFactors` (reference point becomes CRS-derived) |
| `geoAreaOfInterest` | `geo.region` |
| `geoColormapPreset` / `geoDiscretizeColormap` / `geoMapToTruecolor` / `geoPercentileRange` | `geo.colormaps` + `geo.quantile` / `geo.symmetricLimits` |
| `geoResampleGrid` | `geo.regrid` |
| `geoNiceTicks` / `geoNiceGraticuleStep` | `geo.niceTicks` |
| `geoUnwrapAntimeridian` / `geoInsertNaNBreaks` | `geo.wrapLongitude` + `geo.splitAntimeridian` |
| `geoCoastlineFrom{Shapefile,GSHHG,NetCDF,Text}` | `geo.readCoastline` (+ `geo.readGrid`, `geo.cache`) |
| `geoSegmentedFrame` / `geoAttachFrameResize` | `geo.frame` + `geo.internal.layout` |
| `geoScaleBar` / `geoNorthArrow` / `geoCompassAnchor` | `geo.scalebar` / `geo.northarrow` (anchor logic internal) |
| `geoGmtColorbar` | `geo.colorbar` (`Style="gmt"`) |
| `geoChainCallback` / `geoAttachResizeCallback` / `geoRegisterInsetRect` / `geoGetOtherInsetRects` / `geoAvoidRectCollisions` | `geo.internal.layout` |
| `demo_geoImagesc` / `test_geoImagesc` | `GettingStarted` (Stage F) / the `matlab.unittest` suite (Stages 0–F) |

## Appendix B — v1 numerical behaviours to preserve (regression anchors)

Each is ported from a verified v1 file, not rewritten, and each acquires a named regression test.

- Polar stereographic in the Snyder 21-8/21-9 form, with hemisphere-dependent Y sign and far-pole NaN.
- LCC and Albers cone-constant formulae and the tangent-case limit.
- Mollweide Newton scheme (early exit added, nothing else changed).
- Winkel Tripel `φ₁ = acos(2/π)`; Aitoff sinc handling near α = 0.
- GSHHG microdegree scaling and the 0–360 → ±180 rewrap.
- Shapefile record traversal by declared content length (robust to Z/M payloads).
- `splitTracks`: median-of-positive-`dt` auto threshold; region removal forces breaks.
- Panel equal-height via `PlotBoxAspectRatio` (`tiledlayout` forbids `Position` sets).
- `geoAvoidRectCollisions` geometry, verbatim.

## Appendix C — Test class skeleton

```matlab
classdef TestB1_projection < GeoMapTestCase
    methods (Test, TestTags = {'contract'})
        function mercatorReturnsNaNOutsideDomain(tc)
            % F3: v1 clamped to +/-85 and drew data at the wrong place.
            [x, y] = geo.project(0, 87, tc.crsMercator);
            tc.verifyTrue(isnan(x) && isnan(y));
        end
    end
    methods (Test, TestTags = {'reference'})
        function agreesWithProj(tc)
            % Oracle O4 (pyproj), values from mirror/out/reference_values.json.
            ref = tc.loadMirrorReference("project_mollweide");
            [x, y] = geo.project(ref.lon, ref.lat, tc.crsMollweide);
            tc.verifyEqual([x y], [ref.x ref.y], 'AbsTol', tc.TolRef.O4);
        end
    end
    methods (Test, TestTags = {'metamorphic'})
        function longitudeShiftEquivariance(tc)
            % The property F2 violated. Bitwise is not expected: the two
            % paths wrap at different points, so eps-level it is.
            a = geo.project(tc.lonS,      tc.latS, geo.crs("robinson"));
            b = geo.project(tc.lonS + 40, tc.latS, geo.crs("robinson", ...
                    CenterLongitude = 40));
            tc.verifyEqual(b, a, 'AbsTol', 1e-12);
        end
    end
    methods (Test, TestTags = {'speed'})
        function mollweideAgainstEquirectangular(tc)
            tc.assumeSpeedTestsEnabled();
            % N = 1e6; expected ~30 (mirror); budget 90. PREDICTED - V5.
            tc.assertRatioBudget( ...
                @() geo.project(tc.lonM, tc.latM, tc.crsMollweide), ...
                @() geo.project(tc.lonM, tc.latM, tc.crsEq), ...
                90, 30, "project mollweide / equirectangular, N=1e6");
        end
    end
end
```

## Appendix D — `RECORDS.md` template

`RECORDS.md` holds evidence and **never holds status**. One entry per stage; a stage's entry is written at its green gate, and superseded scripts are frozen inside it rather than rewritten.

```markdown
## R-00n — Stage <X>, <date>, tier <A|B>

**Confirming run.** Runner invocation, machine tag, wall time, predicted
vs executed point count reconciled three ways, warning inventory.

**Pre-validation findings.** Each with its measurement, and whether it
changed the specification, the code, or nothing.

**Findings from the run.** Each with the log excerpt that showed it.

**Numbers measured this round.** The table that later stages cite.

**Superseded scripts.** Frozen verbatim, as the record of their own round.

**Binding items a later stage could be wrong for not reading.** Short.
This is the section the next session actually reads.
```

---

*geoMap v2 HANDOVER, revision 2.3 · 15-Aug-2026 · prepared with the assistance of Claude Opus 5 (Anthropic). Many numbers in this document are now measured and carry their evidence; the rest are still model-derived — Part 0 says which is which, and debt V1 stays open until the last of them is measured at its own stage. Reviewed by a human before use.*

*Developed by Matthias Weigelt with the help of Claude.*
