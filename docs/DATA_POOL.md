# The data pool: how and where every toolbox stores its data

Approved 2026-11-28; sections 3 to 5 revised 2026-11-30 after the rollout of
`PLAN_USER_DATA_LEAN_CI.md` (no toolbox setup downloads; the user provides the data);
sections 2 to 5 revised 2026-12-01 (every file stays as it was downloaded: no
unpacking, no renaming, no sorting). This text is `docs/DATA_POOL.md` in every toolbox
repository, the same in each, followed by that toolbox's own product table (section 6).

## 1. One root

All data of all toolboxes live below one folder, the **pool**. Each product is stored
once, in one folder, whichever toolbox documents it or reads it.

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

## 2. One folder per product, files as downloaded

A product folder is named after the **product**, never after a toolbox. Below it, the
folders are those of the upstream server, so that a download (by hand, `wget -r`, or a
toolbox's `downloadData`) lands where the readers look:

    <pool>/<Mission or source>/<Product>/<Release>/<yyyy>/

**Every file stays exactly as it was downloaded.** Nothing is unpacked, renamed or
sorted into sub-folders:

- upstream file names are kept unchanged;
- compressed files (`.gz`) stay compressed;
- archives (`.tgz`, `.tar.gz`, `.zip`) are kept as they are, in the folder they were
  downloaded to.

The readers open `.gz` files and archives themselves. What they extract from an archive
goes to `<pool>/cache/<toolbox>/<path of the archive below the pool>/`, is reused while
the archive is unchanged, and is safe to delete; where the pool is not writable it goes
below `tempdir` instead. Nothing a reader extracts is ever written into a product folder.

## 3. The product folders

| Folder below the pool | Content, as downloaded | Owner (documents it) | Also read by |
|---|---|---|---|
| `EOP/` | IERS `eopc04.1962-now` (EOP 20 C04), `finals2000A.all` | referenceSystem (`downloadData`) | NonGravForces, orbitintegration |
| `SPICE/` | NAIF kernels: de440s, de440, pck, moon, sb441, **gm_de440.tpc, de421.bsp** | referenceSystem (`downloadData`) | NonGravForces, orbitintegration |
| `SpaceWeather/` | SW-All.csv, `Dst/`, `F30/` | NonGravForces | orbitintegration |
| `IGRF/` | IGRF-14 coefficients | NonGravForces | |
| `CERES/EBAF/` | CERES EBAF fluxes | NonGravForces | |
| `EarthRadiationPressure/` | GROOPS Earth-radiation grids | NonGravForces | |
| `ModelSources/<model>/` | model source code (NRLMSISE-00, `nrlmsis2.1.tar.gz`, HWM14, DTM2020) | NonGravForces | |
| `GRACEFO/L1B/RL04/<yyyy>/` | GRACE-FO Level-1B, `gracefo_1B_<yyyy-mm-dd>_RL04.ascii.<noLRI\|LRI\|ACX\|ACX2>.tgz` | gracefoReading | timeSeriesPreparation, lgdToolbox, NonGravForces, orbitintegration, lsqvce |
| `GRACEFO/L1A/RL04/<yyyy>/` | GRACE-FO Level-1A, `gracefo_1A_<yyyy-mm-dd>_RL04.ascii.<noLRI\|LRI\|ACX2>.tgz` | gracefoReading | timeSeriesPreparation, lgdToolbox |
| `GRACEFO/LRI1B/AEI_v54/<yyyy>/` | AEI LRI1B v54, `<yyyy>-month<mm>_RL54_Level1B.tgz` | gracefoReading | orbitintegration |
| `GRACE/L1B/JPL/RL02/<yyyy>/` | GRACE Level-1B, `grace_1B_<yyyy-mm-dd>_02.tar.gz` | gracefoReading | timeSeriesPreparation |
| `AOD1B/<RL06\|RL07>/<yyyy>/` and `AOD1B/RL06/tides/` | 6-hourly AOD1B (`.asc.gz`) and its tide set | orbitintegration | |
| `ITSG/operational/<sat>/<product>/<yyyy>/` | TU Graz kinematic and reduced-dynamic orbits, attitude, non-conservative forces (`.txt.gz`) | NonGravForces | timeSeriesPreparation, gracefoReading, orbitintegration |
| `Swarm/DNSxPOD/<yyyy>/`, `TOLEOS/<dataset>/<yyyy>/` | thermospheric densities | NonGravForces | orbitintegration |
| `GravityField/` | everything gravity-field: `TN/`, `DDK/`, `static/` (all ICGEM static models), `series/<name>/` (ICGEM and ITSG series, `.gfc` files or the series archive as downloaded), `series/GAX/`, `loveNumbers/`, `mascon/`, `GravIS/` | shAnalysis | lgdToolbox, orbitintegration |
| `Tides/<model>/` | ocean and atmospheric tide models (`graz/<MODEL>.zip`, `desai/`, FES2014b, EOT11a) | orbitintegration | lgdToolbox |
| `ESAESM/` | ESA Earth System Model | by hand (no server) | lgdToolbox, orbitintegration |
| `COSTG/softwareComparison/` | the COST-G benchmark | orbitintegration | |
| `DEM/CopernicusGLO90/` | Copernicus GLO-90 tiles | lgdToolbox | |
| `ETOPO/2022/`, `NaturalEarth/` (`ne_10m_coastline.zip`), `GSHHG/2.3.7/` (`gshhg-bin-2.3.7.zip`) | relief and coastlines | geoMap | |
| `Fixtures/<toolbox>/` | test files that are not a public product (excerpts, a private repository's fixture tag) | that toolbox | |
| `cache/<toolbox>/` | derived and extracted files, safe to delete | that toolbox | |

Changes the revision of 2026-12-01 makes to today's folders (no fallback: an unpacked
copy is not read; download the product again or put the archive back):
- `GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/` (unpacked day folders) becomes the `.tgz`
  archives in `GRACEFO/L1B/RL04/<yyyy>/`; the same for `GRACEFO/L1A/RL04/` and
  `GRACE/L1B/JPL/RL02/` (`.tar.gz`). The checksum file is no longer renamed.
- AEI LRI1B release v52 (`GRACEFO/LRI1B/AEI_v52/`) is no longer read; release v54
  replaces it: `GRACEFO/LRI1B/AEI_v54/<yyyy>/`, one `<yyyy>-month<mm>_RL54_Level1B.tgz`
  per month, as AEI serves it.
- `Tides/graz/<MODEL>/` becomes `Tides/graz/<MODEL>.zip`.
- `NaturalEarth/ne_10m_coastline.*` and `GSHHG/2.3.7/gshhs_*.b` become the downloaded
  `.zip` archives in the same folders.
- `EOP/eopc04_20.1962-now` becomes `EOP/eopc04.1962-now`, the name the IERS serves.
- Every other file that had to be renamed or moved after the download keeps its
  upstream name and place (section 6 of the owner lists them).

Each toolbox still reads the folders the revision of 2026-11-30 replaced (`Ephemeris/spice/`,
`AOD/`, ...) for one release as a fallback, and a setup offers to move the files
(`MovePool=true`, never by default).

## 4. One documenting toolbox per product

Each product is documented by exactly one toolbox, its owner: section 6 of that toolbox
names the source, the files and the folder. A toolbox that reads another's product
points to the owner's section 6. No setup downloads anything. Four toolboxes have a
download function, which you call yourself, and each writes the files exactly as a
download by hand would (section 2): `referenceSystem.downloadData` (EOP, SPICE),
`shLowLevel.downloadData` (shAnalysis: the ITSG and ICGEM series, TN, DDK, GAX, GravIS,
the Love numbers and CSR's mascons into `GravityField/`), `NonGravForces.downloadData`
(NonGravForces' products) and `gracefoReading.downloadL1b` / `gracefoReading.downloadL1a` /
`gracefoReading.downloadItsg` (the GRACE-FO Level-1B and Level-1A archives from ISDC into
`GRACEFO/L1B/RL04/` and `GRACEFO/L1A/RL04/`, and TU Graz's daily orbit products into
`ITSG/operational/<sat>/<product>/<yyyy>/`).

## 5. What a setup does

With no arguments, every setup:

1. puts the toolbox on the path and saves it (`Save=true`; CI passes `Save=false`);
2. builds everything it compiles (MEX gateways) and registers its documentation;
3. checks the pool. For every product the toolbox reads, it prints whether it is there,
   and for each missing one where to download it, which files, and the folder below the
   pool where they go, as they are. Without a pool it prints how to set `DATAPOOL`.
   Missing data never make the setup fail.

The tests that run on every change use only small excerpts committed to the
repository. The tests that read the full data in the pool (tag `realdata`) and the
speed tests (tag `speed`) run only when you start them, and a realdata test skips
when its data are absent.

## 6. This toolbox's products

**geoMap's differences from sections 1 and 5.** geoMap draws; it reads data files you
already have and downloads nothing, and its drawing functions need none of the files
below: they are what you point `geo.readGrid` and `geo.readCoastline` at.
- Section 1: `geoMapSetup` takes no `DataPool` argument. geoMap reads the pool from
  `DATAPOOL` or the preference `astrobayer/dataPool` (set by another toolbox's setup, or
  with `setpref("astrobayer", "dataPool", "E:\DATAPOOL")`). Since 3.0.0 it no longer
  reads its old preference `geoMap/DataFolder` (`geo.dataFolder` is removed); move files
  from that flat folder into the folders below.
- Section 5, item 1: `geoMapSetup` saves the path only when asked,
  `geoMapSetup(Save = true)`, because its own CI and tests call it with no arguments and
  must never write the machine's `pathdef.m`.
- Section 5, item 2: geoMap compiles nothing, so it registers its documentation only.

**The coastlines stay the `.zip` files the servers deliver** (section 2). `geo.readCoastline`
opens them: `geo.readCoastline(fullfile(pool, "NaturalEarth", "ne_10m_coastline.zip"))`,
and for GSHHG, whose archive holds several `.b` files, `Member` names the one to read:
`geo.readCoastline(fullfile(pool, "GSHHG", "2.3.7", "gshhg-bin-2.3.7.zip"), Member = "gshhs_i.b")`.
The first read extracts the whole archive to `<pool>/cache/geoMap/<folder>/<archive>/`
(below `tempdir` when the pool is not writable) and later reads reuse it while the
archive is unchanged. Since 3.1.0 unpacked copies (`ne_10m_coastline.shp`,
`gshhs_*.b` lying in these folders) are not looked for: put the downloaded `.zip` back.

The same table is held in code by `geo.internal.dataProducts`, which `geoMapSetup`
prints; a test keeps the two equal.

| Product | Folder | Files, as downloaded | Read from the archive | Download from | MB | Licence |
|---|---|---|---|---|---|---|
| ETOPO 2022 60 arc-second ice surface, netCDF | `ETOPO/2022/` | `ETOPO_2022_v1_60s_N90W180_surface.nc` | | <https://www.ngdc.noaa.gov/thredds/fileServer/global/ETOPO2022/60s/60s_surface_elev_netcdf/ETOPO_2022_v1_60s_N90W180_surface.nc> | 478 | NOAA NCEI, U.S. Government work: no restriction (cite doi:10.25921/fd45-gt74) |
| ETOPO 2022 60 arc-second bedrock, netCDF | `ETOPO/2022/` | `ETOPO_2022_v1_60s_N90W180_bed.nc` | | <https://www.ngdc.noaa.gov/thredds/fileServer/global/ETOPO2022/60s/60s_bed_elev_netcdf/ETOPO_2022_v1_60s_N90W180_bed.nc> | 491 | NOAA NCEI, U.S. Government work: no restriction (cite doi:10.25921/fd45-gt74) |
| Natural Earth 1:10m coastline, shapefile | `NaturalEarth/` | `ne_10m_coastline.zip` | `ne_10m_coastline.shp` | <https://naciscdn.org/naturalearth/10m/physical/ne_10m_coastline.zip> | 7 | Natural Earth, public domain |
| GSHHG 2.3.7 shorelines, native binary, five resolutions | `GSHHG/2.3.7/` | `gshhg-bin-2.3.7.zip` | `gshhs_c.b`, `gshhs_l.b`, `gshhs_i.b`, `gshhs_h.b`, `gshhs_f.b` | <https://www.soest.hawaii.edu/pwessel/gshhg/gshhg-bin-2.3.7.zip> | 125 | GNU LGPL v3 (Wessel and Smith) |

MB is the size of what geoMap reads (for an archive, the members above, as extracted
to the cache), not of the download.

The landing pages: ETOPO 2022 at <https://www.ncei.noaa.gov/products/etopo-global-relief-model>,
Natural Earth at <https://www.naturalearthdata.com/downloads/10m-physical-vectors/>, GSHHG at
<https://www.soest.hawaii.edu/pwessel/gshhg/>.

The committed test excerpts cut from these products are listed with their provenance in
`dev/tests/data/oracle/README.md`.
