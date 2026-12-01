# Committed test excerpts — provenance

**These are real third-party data, not synthetic stand-ins.** Every value here
came out of a published distribution and none of it was computed. A fixture
that a test can pass against because this project also wrote it verifies
nothing; that is why nothing in this folder is constructed.

The tests that run on every change read only these files (plan 2026-11-29,
D4). The tests that need the WHOLE product are tagged `realdata`, read the
user's pool and skip without it (`docs/DATA_POOL.md` section 6 says where
each product comes from).

The folders mirror the pool's product folders, and the files keep their
upstream names, so the readers are tested as they are. Since 3.1.0 the pool
holds Natural Earth and GSHHG as the downloaded `.zip` (`docs/DATA_POOL.md`
section 2); the excerpts here are the MEMBERS of those archives, and the fast
points that read an archive zip them into a scratch pool at run time
(`TestC1_io`, "Archives as downloaded"), so no archive is committed.

`TestC1_io/everyCommittedExcerptCarriesItsRecordedDigest` recomputes the
SHA-256 of every file below and compares it with the table: a file changed
without its record, or a record without its file, is red.

## The files

| file | bytes | SHA-256 | source file (SHA-256 of the published file) | cut |
|---|---|---|---|---|
| `GSHHG/2.3.7/gshhs_c.b` | 182 724 | dd0e9e2f8f121b6ae6a421afd1259ab369c2bac7f741a430db5438820c35aee9 | `gshhs_c.b` (the same file) | none: the complete published file |
| `GSHHG/2.3.7/gshhs_l.b` | 186 924 | 333330f307e198e17fe8143933a09bf9270cf1b159abd810546a96873d2a8e8f | `gshhs_l.b`, 1 212 340 bytes (7aaa356af4e8d06438319a5c756545325b40fd9080871216d52d377d8a7f6b15) | byte-exact prefix: 15 polygons, first record boundary past 20 000 level-1 points |
| `GSHHG/2.3.7/gshhs_i.b` | 535 212 | 9d9c53e2150ff0d65f3c160a3741a98255d0c02392eb3706c24cd2f5c60572f9 | `gshhs_i.b`, 5 516 184 bytes (7d44bf4e16efe6056ff9d147ac0af189bbf0c16a31608426ef63ff8a91c418db) | byte-exact prefix: 3 polygons, first record boundary past 60 000 level-1 points |
| `ETOPO/2022/ETOPO_2022_v1_60s_N90W180_surface.nc` | 63 769 | f27d91844cd42512e03925c72ee35f41ae0df717be74347afb040f03fa65cbd4 | `ETOPO_2022_v1_60s_N90W180_surface.nc`, 478 290 125 bytes (74bbc5c23e85188d93f0beba8116babf69e1a8f160e8dc9f053bf8df01b197b6) | box [-101 -99 -81 -79]: lon index 4741-4860, lat index 541-660, 120 x 120 cells |
| `ETOPO/2022/ETOPO_2022_v1_60s_N90W180_bed.nc` | 71 175 | f7a1a527b5a1a7e6cc8c4107d2821aa1104ecc8e74343ce44a33543f0f0c6fd3 | `ETOPO_2022_v1_60s_N90W180_bed.nc`, 491 284 376 bytes (d92483407c6a8f87be6fc8a47e4809332357e2d40c90a49de2e91c39cce08c54) | the same box and cells |
| `NaturalEarth/ne_10m_coastline.shp` | 314 028 | bdf4576a97c3658c96c974347eadc4845a0f1855809a28aae681cfa774264ce3 | `ne_10m_coastline.shp`, 6 806 860 bytes (459a4a97c09db19aadf5244026612de9d43748be27f83a360242b99f7fabb3c1) | the 69 records whose bounding box meets [-11 2 49 61], copied whole (19 379 points) |
| `NaturalEarth/ne_10m_coastline.shx` | 652 | 0af1aafdb735cc91e6e4f4b3ebc4909a174636bff3df85389f47e8473248ef7f | `ne_10m_coastline.shx` (f873afee7f56779ce52253f740ec251c2f12244aea911dc40f0a85d75de8d5f2) | rewritten for the 69 records |
| `NaturalEarth/ne_10m_coastline.dbf` | 6 685 | 63e221836a22370ec021312e4429e3346ea04d847b96f850d7f0c6e276984443 | `ne_10m_coastline.dbf` (9ccc214342fe400bf8c7d91d7a5b276b0457b0ada03e8d4be16ac5ba13037f3b) | the same 69 records |
| `NaturalEarth/ne_10m_coastline.prj` | 145 | a02a27b1d1982c8516d83398e85a3c8b1aef1713c13ef4d84d7bde17430c07c4 | `ne_10m_coastline.prj` (the same file) | none: copied |

`COPYING.LESSERv3` is GSHHG's licence text, verbatim from the archive.

## How each was made

**GSHHG**, by [`dev/tools/makeOracleFixtures.py`](../../../tools/makeOracleFixtures.py)
from `gshhg-bin-2.3.7.zip` (118 617 033 bytes, retrieved 21-Aug-2026). A GSHHG
binary is a flat stream of records, each a 44-byte header of eleven big-endian
`int32` followed by its points, so a prefix cut at a record boundary is a valid
GSHHG file holding the first N polygons: no re-encoding, no re-ordering. GSHHG
is sorted by decreasing area, so a prefix holds the largest landmasses. **No
whole-product count may be asserted against `l` or `i`**; those points ask the
pool and are tagged `realdata` or `speed`.

**ETOPO 2022 and Natural Earth**, by [`../make_excerpts.m`](../make_excerpts.m)
from the published files on 29-Nov-2026:
- ETOPO: the cells whose centres lie in the box, read with `ncread` and written
  with `nccreate`/`ncwrite`, keeping every variable, attribute, type and the
  (lon, lat) storage order of the original, in its netCDF-4 classic format.
  The box surrounds the West Antarctic test box where ice surface and bed lie
  either side of sea level. Read through `geo.readGrid`, the excerpt's cells
  were checked equal (`isequal`) to the same window read from the full product.
- Natural Earth: whole records, byte for byte; only the four headers (record
  count, file length, extent) are rewritten. No vertex is clipped or moved.

## Source and licence

| product | version | licence | cite as |
|---|---|---|---|
| GSHHG (Wessel and Smith) | 2.3.7, 15-Jun-2017, <https://www.soest.hawaii.edu/pwessel/gshhg/> | GNU Lesser General Public License v3 (`COPYING.LESSERv3`) | Wessel, P., and W. H. F. Smith (1996), J. Geophys. Res., 101(B4), 8741-8743 |
| ETOPO 2022 v1, 60 arc-second (NOAA NCEI) | 2022 v1, <https://www.ncei.noaa.gov/products/etopo-global-relief-model> | U.S. Government work, no restriction on use | NOAA National Centers for Environmental Information (2022), ETOPO 2022 15 Arc-Second Global Relief Model, doi:10.25921/fd45-gt74 |
| Natural Earth 1:10m coastline | 5.0.0-pre9 (its VERSION.txt), <https://www.naturalearthdata.com/> | public domain: "No permission is needed to use Natural Earth" | Natural Earth, free vector and raster map data @ naturalearthdata.com |

All three allow redistribution; they are recorded in the third-party section of the repository's
`LICENSE`.

New committed test data in this round (plan D4 limits 5 MB per repository and
1 MB per file): 456 454 bytes, the ETOPO and Natural Earth files above. The
GSHHG files were committed on 21-Aug-2026 and are only moved here.

---

*geoMap v2.5 | 29-Nov-2026 | Claude Opus 5.5 (Anthropic)*
