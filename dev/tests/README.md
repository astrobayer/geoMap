# geoMap v2 tests

## Run

    >> cd <toolbox root>
    >> addpath(pwd, fullfile(pwd,'tests'), fullfile(pwd,'tools'))
    >> makeManifest                     % once, after any file change
    >> ok = rungeoMapTests("all")       % all tiers

`rungeoMapTests` is **the** runner. Never call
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
| `rungeoMapTests()` | **fast**: the correctness points, less `realdata` and less `EXTENDED.md` | every pull request (5 min or less on A8) |
| `rungeoMapTests("extended")` | correctness points too slow for the fast tier, listed by name in [`EXTENDED.md`](EXTENDED.md) | when started (`gates`, tier `extended`) |
| `rungeoMapTests("realdata")` | points tagged `realdata`: they read the FULL products in the pool and skip without them | when started (tier `realdata`) |
| `rungeoMapTests("speed")` | speed budgets | when started (tier `speed`) |
| `rungeoMapTests("all")` | everything | when started (tier `all`) |

Three kinds of data feed the suite, and none is downloaded (plan 2026-11-29):

| Where | What | How it gets there |
|---|---|---|
| `data/oracle/`, `data/gmt/` | excerpts cut from the published products, in the pool's folder layout, and the GMT fixture; provenance and SHA-256 in each folder's `README.md`/`PROVENANCE.md` | committed; cut by `data/make_excerpts.m` and `../tools/makeOracleFixtures.py` |
| the data pool (`DATAPOOL`) | the FULL products the `realdata` points read | placed by the user, as `docs/DATA_POOL.md` section 6 says |
| `tempdir` | files a test writes for itself | written by the test |

The catalogue `geo.internal.dataProducts` is the one list of the pool's files.
Contract points in `TestC1_io` hold it to `docs/DATA_POOL.md` section 6, to
every literal `tc.dataFile("...")`/`tc.poolFile("...")` name in the suite, and
the committed excerpts to the SHA-256 their `README.md` records.
`tc.dataFile` answers the committed excerpt only; `tc.poolFile` the full
product only (pool, or for one release the old `geo.dataFolder` folder), and
skips as `geo:filter:fullProductAbsent` without it.

**Adding a point that reads a new product** therefore means adding it to the
catalogue and to `docs/DATA_POOL.md` in the same change, or the gate goes red.

---|---|---|
| `data/oracle/`, `data/gmt/` | the shipped oracle subsets and fixtures, with their `PROVENANCE.md` | committed |
| the data pool, `geo.dataFolder()` | the FULL published products the reference points prefer | listed in **`data/SOURCES.json`**; toolboxInstaller provisions the pool from that list |
| `tempdir` | files a test writes for itself | written by the test |

`data/SOURCES.json` is the authority for the second row (PV-251):
`{"schema": 1, "sources": [...]}`, one entry per download with `id`,
`url`, `files`, `MB`, `licence`, `licenceText` and `description`.
Three contract points in `TestC1_io` hold it to the code, in both
directions: it is well-formed (unique ids, unique file names, every
field present); every literal `tc.dataFile("...")` name is listed or
shipped and every `tc.poolFile("...")` name is listed; and every listed
file is named by some point (a shapefile's sidecars by their `.shp`).
A pool file the list does not carry would be asserted as an exact set
in `TestC1_io.PoolFilesNotListed`, with its reason; the set is empty
since the GSHHG archive joined the list (R-086).

**Adding a point that reads a new pool file** therefore means adding its
source to `data/SOURCES.json` in the same change, or the gate goes red.
No test downloads anything: a file absent from the pool filters, loudly.
