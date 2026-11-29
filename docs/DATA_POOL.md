# The data pool

geoMap draws; it reads data files you already have and downloads nothing. This page says
which third-party files it can read, where to get them and where to put them. The
drawing functions need none of them: they are what you point `geo.readGrid` and
`geo.readCoastline` at.

## 1. One root

All data of all astrobayer toolboxes live below one folder, the **pool**. Each product is
stored once, in one folder, whichever toolbox reads it.

The pool is resolved in this order:

1. the environment variable **`DATAPOOL`**;
2. the MATLAB preference **`astrobayer/dataPool`**.

Set it once, for example on Windows with `setx DATAPOOL E:\DATAPOOL`, and restart MATLAB.
`geoMapSetup` then reports what the pool holds (section 5).

geoMap's old preference `geoMap/DataFolder` (`geo.dataFolder`), a single flat folder
holding all the files, is still read for one release: `geoMapSetup` reports a product
found there as `[old]` and names the folder to move it to. Nothing is moved for you.

## 2. One folder per product

A product folder is named after the **product**, never after a toolbox. Upstream file
names are kept unchanged. Archives (`.zip`) are unpacked into the product's folder and
the archive is not kept.

## 3. The product folders geoMap reads

| Folder below the pool | Content | Documented by |
|---|---|---|
| `ETOPO/2022/` | ETOPO 2022 relief, ice surface and bedrock | geoMap (section 6) |
| `NaturalEarth/` | Natural Earth 1:10m coastline | geoMap (section 6) |
| `GSHHG/2.3.7/` | GSHHG shorelines | geoMap (section 6) |

The other toolboxes' folders are listed in their own `docs/DATA_POOL.md`.

## 4. One documenting toolbox per product

Each product is documented by exactly one toolbox, its owner: section 6 of that toolbox
names the source, the files and the folder. A toolbox that reads another's product
points to the owner's section 6. No toolbox downloads anything.

## 5. What a setup does

With no arguments, every setup:

1. puts the toolbox on the path and saves it (`Save=true`);
2. builds everything it compiles (MEX gateways) and registers its documentation;
3. checks the pool. For every product the toolbox reads, it prints whether it is there,
   and for each missing one where to download it, which files, and the folder below the
   pool where they go (and whether to unpack them). Without a pool it prints how to set
   `DATAPOOL`. Missing data never make the setup fail.

The tests that run on every change use only small excerpts committed to the
repository. The tests that read the full data in the pool (tag `realdata`) and the
speed tests (tag `speed`) run only when you start them, and a realdata test skips
when its data are absent.

**geoMap's differences.** geoMap compiles nothing, so item 2 is the documentation alone.
Item 1: `geoMapSetup` saves the path only when asked, `geoMapSetup(Save = true)`, because
its own CI and tests call it with no arguments and must never write the machine's
`pathdef.m`.

## 6. This toolbox's products

The same table is held in code by `geo.internal.dataProducts`, which `geoMapSetup`
prints; a test keeps the two equal.

| Product | Folder | Files | Download from | Unpack | MB | Licence |
|---|---|---|---|---|---|---|
| ETOPO 2022 60 arc-second ice surface, netCDF | `ETOPO/2022/` | `ETOPO_2022_v1_60s_N90W180_surface.nc` | <https://www.ngdc.noaa.gov/thredds/fileServer/global/ETOPO2022/60s/60s_surface_elev_netcdf/ETOPO_2022_v1_60s_N90W180_surface.nc> | | 478 | NOAA NCEI, U.S. Government work: no restriction (cite doi:10.25921/fd45-gt74) |
| ETOPO 2022 60 arc-second bedrock, netCDF | `ETOPO/2022/` | `ETOPO_2022_v1_60s_N90W180_bed.nc` | <https://www.ngdc.noaa.gov/thredds/fileServer/global/ETOPO2022/60s/60s_bed_elev_netcdf/ETOPO_2022_v1_60s_N90W180_bed.nc> | | 491 | NOAA NCEI, U.S. Government work: no restriction (cite doi:10.25921/fd45-gt74) |
| Natural Earth 1:10m coastline, shapefile | `NaturalEarth/` | `ne_10m_coastline.shp`, `ne_10m_coastline.shx`, `ne_10m_coastline.dbf`, `ne_10m_coastline.prj` | <https://naciscdn.org/naturalearth/10m/physical/ne_10m_coastline.zip> | unzip, delete the .zip | 7 | Natural Earth, public domain |
| GSHHG 2.3.7 shorelines, native binary, five resolutions | `GSHHG/2.3.7/` | `gshhs_c.b`, `gshhs_l.b`, `gshhs_i.b`, `gshhs_h.b`, `gshhs_f.b` | <https://www.soest.hawaii.edu/pwessel/gshhg/gshhg-bin-2.3.7.zip> | unzip, keep the gshhs_*.b files, delete the .zip | 125 | GNU LGPL v3 (Wessel and Smith) |

The landing pages: ETOPO 2022 at <https://www.ncei.noaa.gov/products/etopo-global-relief-model>,
Natural Earth at <https://www.naturalearthdata.com/downloads/10m-physical-vectors/>, GSHHG at
<https://www.soest.hawaii.edu/pwessel/gshhg/>.

The committed test excerpts cut from these products are listed with their provenance in
`dev/tests/data/oracle/README.md`.
