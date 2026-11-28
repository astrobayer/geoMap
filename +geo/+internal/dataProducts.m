function S = dataProducts()
%GEO.INTERNAL.DATAPRODUCTS  The products geoMap owns in the data pool.
%
%   SYNTAX
%     S = GEO.INTERNAL.DATAPRODUCTS()
%
%   DESCRIPTION
%     The one catalogue of the third-party products geoMap OWNS under the
%     astrobayer data-pool convention (docs/DATA_POOL.md, D-073): where
%     each lives below the pool, where it is fetched from, which files it
%     must yield and the SHA-256 of each. GEO.DATAFOLDER reads it to find
%     a file and GEO.FETCHDATA reads it to fetch one; nothing else states
%     a product folder.
%
%     WHY IT IS CODE AND NOT dev/tests/data/SOURCES.json. The JSON file
%     is the convention's test-data list and lives under dev/, which a
%     user's path does not reach (PV-127): +geo may not read it. So the
%     catalogue lives here, and TestC1_io compares SOURCES.json with it
%     field by field (R1: two statements of one fact, kept equal by a
%     mechanical comparison rather than by care).
%
%     THE DIGESTS ARE OF THE FILES, NOT OF THE ARCHIVES. An archive is
%     unpacked and deleted (convention section 2), so the files are what
%     remains to be checked on a later run. They were measured with
%     sha256sum on the bridge pool copies, 28-Nov-2026, whose sizes
%     equal the published byte counts the SOURCES.json descriptions
%     record and whose servers report the same Last-Modified dates.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     S  (n,1) struct, one element per source, with fields
%          Id          (1,1) string  the SOURCES.json id
%          Product     (1,1) string  "ETOPO", "NaturalEarth" or "GSHHG"
%          Folder      (1,1) string  below the pool, "/"-separated
%          Url         (1,1) string  where it is fetched from
%          Archive     (1,1) string  "zip", or "" for a single file
%          Files       (1,:) string  the files it must yield, bare names
%          Bytes       (1,:) double  their sizes, aligned with Files
%          Sha256      (1,:) string  their digests, lowercase hex
%          Patterns    (1,:) string  file-name patterns of the PRODUCT,
%                                    for finding any of its files
%          MB          (1,1) double  the download, megabytes, rounded
%          Licence     (1,1) string  licence class
%          LicenceText (1,1) string  the licence, one sentence
%
%   ACCURACY
%     Not applicable: a table of measured facts. Each digest was read
%     from the file it describes, never computed from another digest.
%
%   ERRORS
%     (none)
%
%   EXAMPLE
%     S = geo.internal.dataProducts();
%     [S.Folder]'
%
%   LIMITATIONS
%     A server that republishes a product under the same URL makes its
%     digest wrong, and GEO.FETCHDATA then REFUSES the download rather
%     than accepting a different file (R4). The repair is a new row here
%     and in SOURCES.json, in the same commit.
%
%   See also GEO.DATAFOLDER, GEO.FETCHDATA.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 28-Nov-2026 | Claude Opus 5.5 (Anthropic)

etopoLicence = "NOAA NCEI ETOPO 2022, a U.S. Government work: no " + ...
    "restriction on use (attribution requested).";
etopo = "ETOPO_2022_*";

S = [
    row("etopo2022-surface", "ETOPO", "ETOPO/2022", ...
        "https://www.ngdc.noaa.gov/thredds/fileServer/global/ETOPO2022/" + ...
        "60s/60s_surface_elev_netcdf/ETOPO_2022_v1_60s_N90W180_surface.nc", ...
        "", "ETOPO_2022_v1_60s_N90W180_surface.nc", 478290125, ...
        "74bbc5c23e85188d93f0beba8116babf69e1a8f160e8dc9f053bf8df01b197b6", ...
        etopo, 478, "open", etopoLicence)
    row("etopo2022-bed", "ETOPO", "ETOPO/2022", ...
        "https://www.ngdc.noaa.gov/thredds/fileServer/global/ETOPO2022/" + ...
        "60s/60s_bed_elev_netcdf/ETOPO_2022_v1_60s_N90W180_bed.nc", ...
        "", "ETOPO_2022_v1_60s_N90W180_bed.nc", 491284376, ...
        "d92483407c6a8f87be6fc8a47e4809332357e2d40c90a49de2e91c39cce08c54", ...
        etopo, 491, "open", etopoLicence)
    row("naturalearth-coastline", "NaturalEarth", "NaturalEarth", ...
        "https://naciscdn.org/naturalearth/10m/physical/ne_10m_coastline.zip", ...
        "zip", ...
        ["ne_10m_coastline.shp" "ne_10m_coastline.shx" ...
         "ne_10m_coastline.dbf" "ne_10m_coastline.prj"], ...
        [6806860 33164 392765 145], ...
        ["459a4a97c09db19aadf5244026612de9d43748be27f83a360242b99f7fabb3c1" ...
         "f873afee7f56779ce52253f740ec251c2f12244aea911dc40f0a85d75de8d5f2" ...
         "9ccc214342fe400bf8c7d91d7a5b276b0457b0ada03e8d4be16ac5ba13037f3b" ...
         "a02a27b1d1982c8516d83398e85a3c8b1aef1713c13ef4d84d7bde17430c07c4"], ...
        "ne_*", 7, "open", ...
        "Natural Earth, public domain: no permission is needed to use it.")
    row("gshhg-bin-2.3.7", "GSHHG", "GSHHG/2.3.7", ...
        "https://www.soest.hawaii.edu/pwessel/gshhg/gshhg-bin-2.3.7.zip", ...
        "zip", "gshhs_i.b", 5516184, ...
        "7d44bf4e16efe6056ff9d147ac0af189bbf0c16a31608426ef63ff8a91c418db", ...
        ["gshhs_*" "wdb_*"], 119, "open", ...
        "GSHHG 2.3.7 (Wessel and Smith): GNU Lesser General Public " + ...
        "License v3 (the archive's LICENSE.TXT and COPYING.LESSERv3).")
    ];
end

% ======================================================================
function s = row(id, product, folder, url, archive, files, bytes, sha, ...
        patterns, mb, licence, licenceText)
%ROW  One catalogue entry, every field typed once.
s = struct("Id", string(id), "Product", string(product), ...
    "Folder", string(folder), "Url", string(url), ...
    "Archive", string(archive), "Files", string(files), ...
    "Bytes", double(bytes), "Sha256", string(sha), ...
    "Patterns", string(patterns), "MB", double(mb), ...
    "Licence", string(licence), "LicenceText", string(licenceText));
end
