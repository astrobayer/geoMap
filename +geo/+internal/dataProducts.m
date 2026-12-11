function P = dataProducts()
%GEO.INTERNAL.DATAPRODUCTS  The products geoMap reads from the data pool.
%
%   SYNTAX
%     P = GEO.INTERNAL.DATAPRODUCTS()
%
%   DESCRIPTION
%     The one catalogue of the third-party files geoMap can read and that
%     the repository does not carry: where to download each, which files,
%     the folder below the pool they go to as they are downloaded, which
%     files geoMap reads from inside an archive, and the licence.
%     setup_geoMap prints it with [ok]/[missing] per product
%     (GEO.INTERNAL.DATAREPORT), docs/DATA_POOL.md section 6 is the same
%     table, and TestC1_io holds the two equal.
%
%     NOTHING HERE DOWNLOADS (plan 2026-11-29, D1). geoMap draws; it does
%     not fetch (D-028). The user downloads the files and places them; the
%     catalogue only says where from and where to.
%
%     NOTHING IS UNPACKED BY HAND (docs/DATA_POOL.md section 2, revised
%     01-Dec-2026). Natural Earth and GSHHG stay the .zip files the
%     servers deliver; GEO.READCOASTLINE opens them and extracts to
%     <pool>/cache/geoMap/. An unpacked copy in the product folder is not
%     looked for and reads [missing]: new layout only, no fallback (the
%     owner's ruling). The Unpack field of 2.5 to 3.0 is gone with the
%     instruction it carried.
%
%     THE TESTS TAGGED realdata LOOK THE FILES UP HERE, so a file a test
%     opens and a file the user is told to provide cannot drift apart.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     P  (1,:) struct  One element per product, with fields
%          Id       (1,1) string  stable key, e.g. "etopo2022-surface"
%          Name     (1,1) string  what the product is, for the message
%          Folder   (1,1) string  folder below the pool, "/"-separated
%          Files    (1,:) string  the files as downloaded, upstream names
%          Members  (1,:) string  for an archive, the files geoMap reads
%                                 from inside it; empty otherwise
%          From     (1,1) string  the download URL (or landing page)
%          MB       (1,1) double  size of the files geoMap reads (for an
%                                 archive, its Members as extracted), MB
%          Licence  (1,1) string  the licence, in one line
%
%   ACCURACY
%     Not applicable: no numerical claim. Sizes are the sizes of the
%     files geoMap reads, measured on 2026-11-29 from the then unpacked
%     files of one machine's pool, rounded to whole MB (Natural Earth:
%     the four shapefile files then, of which the .shp alone is
%     6 806 860 bytes, dev/tests/data/oracle/README.md, so 7 stands for
%     the one member read now; GSHHG: the five gshhs_*.b files
%     together). The sizes of the .zip downloads were not measured here.
%
%   ERRORS
%     (none raised)
%
%   EXAMPLE
%     P = geo.internal.dataProducts();
%     [P.Folder]
%     P(3).Members      % "ne_10m_coastline.shp", read from the .zip
%
%   LIMITATIONS
%     Only the members a geoMap function or test is known to read are
%     listed. GSHHG's archive also holds the WDB borders and rivers; they
%     are not listed because nothing here reads them. Natural Earth's
%     .shx, .dbf and .prj travel in the same archive and are not read.
%
%   See also GEO.INTERNAL.DATAPOOL, GEO.INTERNAL.DATAREPORT, SETUP_GEOMAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Nov-2026 | Claude Opus 5.5 (Anthropic)

etopo = "https://www.ngdc.noaa.gov/thredds/fileServer/global/ETOPO2022/60s/";
noaa = "NOAA NCEI, U.S. Government work: no restriction (cite doi:10.25921/fd45-gt74)";
P = [ ...
    product("etopo2022-surface", ...
        "ETOPO 2022 60 arc-second ice surface, netCDF", "ETOPO/2022", ...
        "ETOPO_2022_v1_60s_N90W180_surface.nc", strings(1, 0), ...
        etopo + "60s_surface_elev_netcdf/ETOPO_2022_v1_60s_N90W180_surface.nc", ...
        478, noaa)
    product("etopo2022-bed", ...
        "ETOPO 2022 60 arc-second bedrock, netCDF", "ETOPO/2022", ...
        "ETOPO_2022_v1_60s_N90W180_bed.nc", strings(1, 0), ...
        etopo + "60s_bed_elev_netcdf/ETOPO_2022_v1_60s_N90W180_bed.nc", ...
        491, noaa)
    product("naturalearth-coastline-10m", ...
        "Natural Earth 1:10m coastline, shapefile", "NaturalEarth", ...
        "ne_10m_coastline.zip", "ne_10m_coastline.shp", ...
        "https://naciscdn.org/naturalearth/10m/physical/ne_10m_coastline.zip", ...
        7, ...
        "Natural Earth, public domain")
    product("gshhg-2.3.7", ...
        "GSHHG 2.3.7 shorelines, native binary, five resolutions", "GSHHG/2.3.7", ...
        "gshhg-bin-2.3.7.zip", ...
        ["gshhs_c.b" "gshhs_l.b" "gshhs_i.b" "gshhs_h.b" "gshhs_f.b"], ...
        "https://www.soest.hawaii.edu/pwessel/gshhg/gshhg-bin-2.3.7.zip", ...
        125, ...
        "GNU LGPL v3 (Wessel and Smith)")]';
end

% ======================================================================
function s = product(id, name, folder, files, members, from, mb, licence)
%PRODUCT  One catalogue row, so every row has every field.
s = struct("Id", string(id), "Name", string(name), "Folder", string(folder), ...
    "Files", string(files), "Members", string(members), "From", string(from), ...
    "MB", mb, "Licence", string(licence));
end
