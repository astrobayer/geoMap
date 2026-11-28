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

## Third-party test data: `data/SOURCES.json`

Three kinds of data feed the suite, and only one of them is fetched:

| Where | What | How it gets there |
|---|---|---|
| `data/oracle/`, `data/gmt/` | the shipped oracle subsets and fixtures, with their `PROVENANCE.md` | committed |
| the data pool, `geo.dataFolder()` | the FULL published products the reference points prefer, each in its product folder (`ETOPO/2022`, `NaturalEarth`, `GSHHG/2.3.7`; `docs/DATA_POOL.md`) | listed in **`data/SOURCES.json`**; `geoMapSetup` fetches them by default through `geo.fetchData` (PV-252) |
| `tempdir` | files a test writes for itself | written by the test |

`data/SOURCES.json` is the authority for the second row (PV-251):
`{"schema": 1, "sources": [...]}`, one entry per download with `id`,
`url`, `folder`, `archive`, `files`, `bytes`, `sha256`, `MB`, `licence`,
`licenceText` and `description`. Since PV-252 it states the same four
sources as `geo.internal.dataProducts`, the catalogue `geo.fetchData`
fetches from, and `TestC2_dataPool/sourcesJsonIsTheCatalogue` holds the
two equal field by field: the list is under `dev/`, which a user's path
does not reach, so the shipped code cannot read it (PV-127).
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
