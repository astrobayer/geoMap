# The data pool: how and where every toolbox stores its data

Sections 1 to 5 are the astrobayer data-pool convention, approved by
the owner on 2026-11-28, copied verbatim from
`toolboxInstaller/DATA_POOL_CONVENTION.md` and identical in every
toolbox repository. Section 6 is geoMap's own. Where this repository's
code differs from sections 1 to 5, the code is wrong (D-073, PV-252).

## 1. One root

All data of all toolboxes live below one folder, the **pool**. Each product is stored
once, in one folder, whichever toolbox fetched it or reads it.

Every toolbox resolves the pool the same way, in this order:

1. the `DataPool` argument of the call or setup, if given;
2. the environment variable **`DATAPOOL`**;
3. the MATLAB preference **`astrobayer/dataPool`**, which every setup writes when it is
   given `DataPool`;
4. otherwise an error with an identifier, saying how to set it.

`READING_DATA_POOL`, `ORBITINTEGRATION_DATAPOOL`, the hard-coded `E:\DATAPOOL` and the
per-toolbox preferences (`referenceSystem/dataFolder`, `shAnalysis/dataFolder`,
`geoMap/DataFolder`) are read for one release as fallbacks, with a warning naming the
replacement, and then removed.

Set the pool once, either with a system environment variable (Windows:
`setx DATAPOOL E:\DATAPOOL`) or by passing `DataPool=...` to any one setup.

## 2. One folder per product

A product folder is named after the **product**, never after a toolbox. Inside it, a
time series is split by release, then year, then day or month where it has them:

    <pool>/<Mission or source>/<Product>/<Release>/<yyyy>/[<yyyy-mm-dd> | <yyyy-mm>]/

Upstream file names are kept unchanged. Compressed files stay compressed when the
readers can read them (`.gz`); archives (`.tgz`, `.zip`) are unpacked into the folder
of their day or product, and the archive is not kept.

## 3. The product folders

| Folder below the pool | Content | Owner (fetches it) | Also read by |
|---|---|---|---|
| `EOP/` | IERS EOP 20 C04, finals2000A | referenceSystem (`downloadEop`) | NonGravForces, orbitintegration |
| `SPICE/` | NAIF kernels: de440s, de440, pck, moon, sb441, **gm_de440.tpc, de421.bsp** | referenceSystem (`downloadKernels`) | NonGravForces, orbitintegration |
| `SpaceWeather/` | SW-All.csv, `Dst/`, `F30/` | NonGravForces | orbitintegration |
| `IGRF/` | IGRF-14 coefficients | NonGravForces | |
| `CERES/EBAF/` | CERES EBAF fluxes | NonGravForces | |
| `EarthRadiationPressure/` | GROOPS Earth-radiation grids | NonGravForces | |
| `GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/` | GRACE-FO Level-1B, one folder per day | gracefoReading (`fetchL1b`, new) | timeSeriesPreparation, lgdToolbox, NonGravForces, orbitintegration |
| `GRACEFO/L1A/RL04/<yyyy>/<yyyy-mm-dd>/` | GRACE-FO Level-1A | gracefoReading | timeSeriesPreparation |
| `GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/` | AEI LRI1B | gracefoReading | orbitintegration |
| `GRACE/L1B/JPL/RL02/<yyyy>/<yyyy-mm-dd>/` | GRACE Level-1B (gets a day folder) | gracefoReading | timeSeriesPreparation |
| `AOD1B/<RL06\|RL07>/<yyyy>/` and `AOD1B/RL06/tides/` | 6-hourly AOD1B and its tide set | orbitintegration | |
| `ITSG/operational/<sat>/<product>/<yyyy>/` | TU Graz kinematic and reduced-dynamic orbits, attitude, non-conservative forces | NonGravForces | timeSeriesPreparation, gracefoReading, orbitintegration |
| `Swarm/DNSxPOD/<yyyy>/`, `TOLEOS/<dataset>/<yyyy>/` | thermospheric densities | NonGravForces | orbitintegration |
| `GravityField/` | everything gravity-field: `TN/`, `DDK/`, `static/` (all ICGEM static models), `series/<name>/` (ICGEM and ITSG series), `series/GAX/`, `loveNumbers/`, `mascon/`, `GravIS/` | shAnalysis (`fetch*`) | lgdToolbox, orbitintegration |
| `Tides/<model>/` | ocean and atmospheric tide models (`graz/<MODEL>`, `desai/`, FES2014b, EOT11a) | orbitintegration | lgdToolbox |
| `ESAESM/` | ESA Earth System Model | by hand (no server) | lgdToolbox, orbitintegration |
| `COSTG/softwareComparison/` | the COST-G benchmark | orbitintegration | |
| `DEM/CopernicusGLO90/` | Copernicus GLO-90 tiles | lgdToolbox | |
| `ETOPO/2022/`, `NaturalEarth/`, `GSHHG/2.3.7/` | relief and coastlines | geoMap (new fetch) | |
| `Fixtures/<toolbox>/` | test files that are not a public product (excerpts, a private repository's fixture tag) | that toolbox | |
| `cache/<toolbox>/` | derived files, safe to delete | that toolbox | |

Changes this makes to today's folders:
- `Ephemeris/spice/` becomes `SPICE/`.
- `GravityStatic/icgem/` and `GravityTimeVariable/icgem/` become `GravityField/static/` and `GravityField/series/`.
- `AOD/` becomes `AOD1B/`.
- `<sat>/<product>/<yyyy>/` at the pool root becomes `ITSG/operational/<sat>/<product>/<yyyy>/`.
- `RawData/tests/realdata/` is dissolved: each file moves into its product folder (Level-1B days, ITSG files).
- geoMap's `<pool>/geoMap/` becomes `ETOPO/`, `NaturalEarth/` and `GSHHG/`.
- shAnalysis' `tests/test_data/` in the repository becomes `Fixtures/shAnalysis/`.

Each toolbox reads the old folder for one release as a fallback, and a setup offers to
move the files (`MovePool=true`, never by default).

## 4. One owner per product

Each product has exactly one owner, the toolbox whose function fetches it. A toolbox
that needs another toolbox's product calls the owner's fetch function, and only when it
already depends on the owner. It never has a second download of its own. NonGravForces'
own finals2000A download (from datacenter.iers.org) goes, for example, and it calls
`referenceSystem.downloadEop`.

## 5. What a setup does by default

With no arguments, every setup:

1. puts the toolbox on the path and saves it (`Save=true`);
2. builds everything it compiles (MEX gateways) and registers its documentation;
3. fetches every model source it compiles;
4. downloads its **test data** into the product folders, from its
   `tests/data/SOURCES.json` (URL, files, size, SHA-256, licence), skipping files
   already there with the recorded digest;
5. downloads its **bulk data**: every product it owns, at the extent its catalogue
   declares as its default (for an open-ended series, the reference days or months the
   catalogue names, not the whole mission);
6. prints what it did and what it skipped.

Every step has an option to turn it off (`Fetch="none"`, `TestData=false`,
`Build="never"`, ...). A step that downloads asks nothing, but it states the size
before it starts and refuses when the pool is not set.

## 6. This toolbox's products

### 6.1 Owned by geoMap

geoMap owns three products. `geo.fetchData` fetches them; `geoMapSetup`
calls it by default, after printing what it will fetch and how big it is.
The catalogue is `+geo/+internal/dataProducts.m`. It is code because it
ships under `+geo`, which a user's path reaches. `dev/tests/data/SOURCES.json`
states the same four sources, and `TestC2_dataPool/sourcesJsonIsTheCatalogue`
keeps the two equal field by field.

| Folder below the pool | Source id | Fetched from | Download | Licence | Files checked (SHA-256) |
|---|---|---|---|---|---|
| `ETOPO/2022/` | `etopo2022-surface` | `www.ngdc.noaa.gov` (THREDDS) | 478 MB, one netCDF-4 file | NOAA NCEI, U.S. Government work: no restriction (attribution requested) | `ETOPO_2022_v1_60s_N90W180_surface.nc` |
| `ETOPO/2022/` | `etopo2022-bed` | `www.ngdc.noaa.gov` (THREDDS) | 491 MB, one netCDF-4 file | as above | `ETOPO_2022_v1_60s_N90W180_bed.nc` |
| `NaturalEarth/` | `naturalearth-coastline` | `naciscdn.org` | 3 MB zip, 7 MB unpacked | public domain | `ne_10m_coastline.shp`, `.shx`, `.dbf`, `.prj` |
| `GSHHG/2.3.7/` | `gshhg-bin-2.3.7` | `www.soest.hawaii.edu` | 119 MB zip, all five resolutions and the WDB borders and rivers | LGPL v3 (the archive's `LICENSE.TXT`, `COPYING.LESSERv3`) | `gshhs_i.b` |

About 1.1 GB in all, nearly all of it ETOPO. An archive is unpacked into
its product folder and deleted; everything it holds is kept, including
the files that are not checked (GSHHG's other resolutions and its licence).

**Nothing is placed until it has been checked.** A download goes into a
staging folder inside the product folder and is unpacked there. Only when
every listed file has its recorded size and SHA-256 is anything moved into
place. A digest that differs is refused (`geo:fetchData:DigestMismatch`)
and the staging folder is removed. If a server republishes a product under
the same name, the catalogue and `SOURCES.json` get a new row in one
commit; the old row is not overwritten.

The digests were measured with `sha256sum` on 28 Nov 2026, on the bridge
pool's copies. Their sizes equal the published byte counts, and the
servers report the same Last-Modified dates (ETOPO 4 Oct 2022, Natural
Earth 8 Dec 2021, GSHHG 15 Jun 2017).

### 6.2 Read by geoMap, owned by others

None. geoMap reads no other toolbox's product.

### 6.3 Test data

geoMap's test data are its owned products, so section 6.1 lists them
already. The reference points in `TestC1_io` read them through
`geo.dataFolder(File = ...)`. When a file is absent, its point uses the
shipped subset (`dev/tests/data/oracle/`) or filters, and says which
(`geo:filter:oracleDataAbsent`, `geo:filter:fullProductAbsent`). There is
no `Fixtures/geoMap/`: every file the suite reads is either a public
product or ships in the repository.

### 6.4 How geoMap finds a file

`geo.dataFolder(File = NAME)` takes the product from the name's pattern
(`ETOPO_2022_*`, `ne_*`, `gshhs_*`, `wdb_*`). It then looks in these
places, in this order:

1. `<pool>/<product folder>/NAME`: the convention;
2. `<pool>/geoMap/NAME`: the old installer's flat layout;
3. `<pool>/NAME`: a flat folder given as the pool;
4. `<geoMap/DataFolder>/NAME`: the folder of the old preference.

Places 2 to 4 are read **for one release**. Each warns once per folder per
session (`geo:dataFolder:Legacy`). `geoMapSetup(MovePool = true)` moves
the files into their product folders. It never overwrites a file that is
already in place, and it leaves alone any file that belongs to no product.

The old preference `geoMap/DataFolder` is also the last source of the pool
root, again for one release with a warning. A setup never writes into it.
`geo.dataFolder(Set = PATH)` writes the shared preference
`astrobayer/dataPool`, and `geo.dataFolder(Reset = true)` clears both
preferences.

### 6.5 Switches

| Step of section 5 | geoMap | Off with |
|---|---|---|
| 1. path, saved | `geoMapSetup` adds the root and `dev/` folders and calls `savepath` | `Save = false` |
| 2. builds, documentation | nothing to compile; `docs/html` ships generated | n/a |
| 3. model sources | none | n/a |
| 4. test data | the products of 6.1 | `Fetch = "none"` |
| 5. bulk data | the products of 6.1, whole (none is a time series) | `Fetch = "none"` |
| 6. report | the plan with sizes, then what was fetched or found | n/a |

Developer harnesses (CI, `dev/buildfile.m`, `dev/tools/gates.sh`) call
`geoMapSetup(Save = false, Fetch = "none")`. The suite does the same, and
`TestStage0_instruments/noSuiteCallOfSetupSavesThePath` checks this in the
suite's own source.
