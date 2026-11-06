function [G, crs] = resolveMapInput(G, crs, Z, options)
%GEO.INTERNAL.RESOLVEMAPINPUT  A front's two call shapes, one grid and one crs out.
%
%   SYNTAX
%     [G, CRS] = GEO.INTERNAL.RESOLVEMAPINPUT(G, CRS, Z, CRS = OPTION)
%
%   DESCRIPTION
%     GEO.MAP takes a grid and a CRS, or the raw triplet LON, LAT, Z with
%     the projection named by CRS = ... . GEO.GMTSCRIPT takes exactly the
%     same, by D-072, so the rule that turns either shape into one
%     validated grid and one GEO.CRS lives here rather than in both
%     fronts (PV-247). Moved out of GEO.MAP unchanged.
%
%     CRS = ... FILLS THE POSITIONAL SLOT WHENEVER IT IS EMPTY, not only
%     in the triplet form. Written the narrow way first, it worked for
%     geo.map(lon, lat, Z, CRS = c) and was SILENTLY IGNORED by
%     geo.map(G, CRS = c) - the shape the v1 translator produces. The map
%     drew, in the wrong projection, without complaint.
%
%     GEO.CRS IS THE ONE CONSTRUCTOR THAT IS NOT IDEMPOTENT. geo.grid,
%     geo.track, geo.points and geo.region accept their own output; geo.crs
%     takes a NAME and rejects a crs struct. The guard is here because a
%     front is exactly where a value of unknown provenance arrives.
%
%   INPUTS
%     G          A GEO.GRID, anything GEO.GRID accepts, or LON in the
%                triplet form.
%     crs        A GEO.CRS, a projection name, [] - or LAT in the triplet
%                form.
%     Z          [] for the two-argument form; the field in the triplet.
%
%   OUTPUTS
%     G    (1,1) struct  A GEO.GRID.
%     crs  (1,1) struct  A GEO.CRS; "equirectangular" when nothing was
%                        said (D-064).
%
%   OPTIONS
%     CRS  []  The front's own CRS = ... option, passed through: a
%              GEO.CRS, a name, or [].
%
%   ACCURACY
%     Not applicable: dispatch to GEO.GRID and GEO.CRS, whose validation
%     holds.
%
%   ERRORS
%     (none of its own; GEO.GRID's and GEO.CRS's propagate)
%
%   EXAMPLE
%     [G, c] = geo.internal.resolveMapInput(-179.5:179.5, (-89.5:89.5)', ...
%         zeros(180, 360), CRS = "mollweide");
%
%   LIMITATIONS
%     Two call shapes; a third would be a change to both fronts.
%
%   See also GEO.MAP, GEO.GMTSCRIPT, GEO.GRID, GEO.CRS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Nov-2026 | Claude Opus 5.5 (Anthropic)
%   Reviewed by a human before release. Updates append below this line.

arguments
    G
    crs
    Z
    options.CRS = []
end

if ~isempty(Z)
    G = geo.grid(G, crs, Z);      % the raw triplet: lon, lat, Z
    crs = [];
end
G = geo.grid(G);
if isempty(crs)
    crs = options.CRS;
end
if isempty(crs)
    crs = "equirectangular";
end
if ~isstruct(crs)
    crs = geo.crs(crs);
end
end
