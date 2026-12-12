# geoMap v2 tests

## Run

    >> cd <toolbox root>
    >> ok = runTest_geoMap("fast")      % every pull request
    >> ok = runTest_geoMap("deep")      % adds realdata and speed

`runTest_geoMap` (repository root) is the one test entry point since 4.0.0 (D-078): it
calls `setup_geoMap(Save = false)`, writes the manifest, hands the data folder to the
tests, restores the path, and drives the engine. `rungeoMapTests` is **the** runner. Never call
`runtests('tests')` directly: a runner that reports what it did is the
instrument, and the directory-discovery entry point reports only a count.

## Selectors

| Call | Runs |
|---|---|
| `rungeoMapTests()` | contract, reference, precision, robustness, vectorisation, metamorphic |
| `rungeoMapTests("all")` | the above plus speed |
| `rungeoMapTests("speed")` | speed only |
| `rungeoMapTests("TestB1")` | name-substring filter |

`setenv('GEOMAP_SKIP_SPEED','1')` filters the speed tier as *incomplete*
rather than silently dropping it.

## Green gate

Zero failures **and** every suite loaded **and** no new warning identifier
**and** no speed budget exceeded **and** the manifest verified **and** the
category coverage clean. Not "the number went up".

## Before every run

Predict the point count. A suite that silently fails to load is
indistinguishable from a green run by the pass count alone. The runner
prints three reconciliations to compare against your prediction. **Do not
write the number into any document** — it goes stale the way a maintained
suite list does.

## Tiers, and the third-party test data

| Call | Tier | Runs on |
|---|---|---|
| `runTest_geoMap("fast")`, engine `rungeoMapTests()` | **fast**: every correctness point, less `realdata`; on a pool of workers when the Parallel Computing Toolbox is there (`geoMapRunOnPool`), the points that write the tree serially after it (`geoMapRunsInSession`) | every pull request (5 min or less on A8) |
| `runTest_geoMap("deep")`, engine `rungeoMapTests("all")` | **deep**: the fast tier, the points tagged `realdata` (they read the FULL products in the data folder and are filtered without them) and the speed budgets | when started (CI tier `deep`) |
| `rungeoMapTests("realdata")`, `rungeoMapTests("speed")` | the engine's own selectors, for a developer who wants one part alone | by hand |

A point's tier follows from what it protects, not from its time (D-077, ci-admin CI_GUIDE
D-27): a correctness point is never moved out of the fast tier because it is slow. The
`extended` tier of D-074 (151 correctness points listed by time in `EXTENDED.md`) ended in 3.1.4.

Three kinds of data feed the suite, and none is downloaded (plan 2026-11-29):

| Where | What | How it gets there |
|---|---|---|
| `data/oracle/`, `data/gmt/` | excerpts cut from the published products, in the pool's folder layout, and the GMT fixture; provenance and SHA-256 in each folder's `README.md`/`PROVENANCE.md` | committed; cut by `data/make_excerpts.m` and `../tools/makeOracleFixtures.py` |
| the data folder (`runTest_geoMap("deep", DataPool = ...)`, else `DATAPOOL`) | the FULL products the `realdata` points read | placed by the user, as `docs/DATA_POOL.md` section 6 says |
| `tempdir` | files a test writes for itself | written by the test |

The catalogue `geo.internal.dataProducts` is the one list of the pool's files.
Contract points in `TestC1_io` hold it to `docs/DATA_POOL.md` section 6, to
every literal `tc.dataFile("...")`/`tc.poolFile("...")` name in the suite, and
the committed excerpts to the SHA-256 their `README.md` records.
`tc.dataFile` answers the committed excerpt only; `tc.poolFile` the full
product only, below the pool (the old `geo.dataFolder` folder is not read
since 3.0.0), and skips as `geo:filter:fullProductAbsent` without it. The pool
keeps every file as downloaded (`docs/DATA_POOL.md` section 2): a name the
catalogue lists as an archive member (`gshhs_i.b`, `ne_10m_coastline.shp`) is
answered from the `.zip`, through `geo.internal.archiveMembers` and its cache in
`<pool>/cache/geoMap/`, never from an unpacked copy. The fast points on archives
zip the committed excerpts into a scratch pool themselves.

**Adding a point that reads a new product** therefore means adding it to the
catalogue and to `docs/DATA_POOL.md` in the same change, or the gate goes red.
No test downloads anything: a file absent from the pool filters, loudly.
