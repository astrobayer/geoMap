function T = projectionNotes()
%PROJECTIONNOTES  What each projection distorts, and the one-line caveat.
%
%   SYNTAX
%     T = PROJECTIONNOTES()
%
%   DESCRIPTION
%     The editorial half of the projection catalogue: the distortion
%     property and a one-line note per projection. The names come from
%     GEO.INTERNAL.PROJECTIONNAMES and the class from GEO.CRS; only these
%     two columns are a judgement, and they are cited (Snyder 1987;
%     Snyder & Voxland 1989).
%
%     WHY IT IS ITS OWN FUNCTION. Two documents need it - the HTML
%     projection guide and the PDF manual - and a table copied into both
%     would be the F6 shape at its most predictable: one gets a new
%     projection, the other does not, and nothing compares them. It is
%     read from here by both, and this function REFUSES to answer if its
%     list and the authority disagree, so neither document can be built
%     against a stale table.
%
%     THE PROPERTY IS NOT TAKEN ON TRUST WHERE IT MATTERS.
%     GEO.SCALEFACTORS reports the scale along the meridian h and along
%     the parallel k at any point: equal-area means h*k = 1 everywhere,
%     conformal means h = k. The suite asserts both per projection. This
%     table is how those facts are NAMED, not how they are established.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     T  (N,3) string  Columns: name, distortion property, note. Rows in
%                      the authority's own order.
%
%   ACCURACY
%     Not a numerical function. The distortion column is a
%     classification, cited above and asserted numerically in the suite.
%
%   ERRORS
%     geo:docbuild:ProjectionGuideDrift - this table and
%                                         geo.internal.projectionNames
%                                         disagree in either direction
%
%   EXAMPLE
%     T = projectionNotes();
%
%   LIMITATIONS
%     "compromise" and "neither" are not the same thing and the
%     distinction is deliberate: a compromise projection BALANCES area
%     and shape error on purpose, while equirectangular, orthographic,
%     gnomonic and azimuthal equidistant simply preserve something else
%     - degrees, a viewpoint, straight great circles, distance from one
%     point.
%
%   See also BUILD_HELP, BUILD_MANUAL, GEO.SCALEFACTORS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 08-Sep-2026 | Claude Opus 5 (Anthropic)

T = [ ...
    "equirectangular",      "neither",    "Plots degrees. Equidistant along meridians only."
    "mercator",             "conformal",  "Area at 80N is 33x area at the equator."
    "transversemercator",   "conformal",  "True along the central meridian."
    "robinson",             "compromise", "Table-defined; area swings 2.35x pole to equator."
    "mollweide",            "equal-area", "The classic global equal-area ellipse."
    "hammer",               "equal-area", "Mollweide's ellipse with less shape strain at the rim."
    "winkeltripel",         "compromise", "The National Geographic world projection."
    "sinusoidal",           "equal-area", "True along every parallel; the rim shears."
    "lambert",              "equal-area", "Lambert azimuthal. A hemisphere, or the world."
    "stereographic",        "conformal",  "Conformal at every point, centre anywhere."
    "orthographic",         "neither",    "The view from infinity; a hemisphere at most."
    "azimuthalequidistant", "neither",    "Distance true FROM THE CENTRE only."
    "gnomonic",             "neither",    "Great circles are straight lines. Under a hemisphere."
    "polarstereographic",   "conformal",  "The polar case, with a standard parallel."
    "lambertconformal",     "conformal",  "Two standard parallels; the aviation chart."
    "albers",               "equal-area", "Two standard parallels; the census map."
    "equalearth",           "equal-area", "Savric, Patterson & Jenny (2018). The modern choice."
    "cylindricalequalarea", "equal-area", "One formula; the standard parallel names the member."
    "obliquemercator",      "conformal",  "Conformal along an oblique equator you define."];

% THE CHECK THAT MAKES THIS A CONTRACT RATHER THAN A NOTE. Both
% directions: a projection absent from the table, and a table row naming
% something that is not a projection.
have = geo.internal.projectionNames();
listed = T(:, 1).';
missing = setdiff(have, listed);
extra = setdiff(listed, have);
if ~isempty(missing) || ~isempty(extra)
    error('geo:docbuild:ProjectionGuideDrift', ...
        ['The projection notes and geo.internal.projectionNames ' ...
         'disagree. Absent from the notes: %s. Named here and not a ' ...
         'projection: %s. Add the row, or remove it - a guide that ' ...
         'omits a projection is a projection the reader never learns ' ...
         'exists (PV-220).'], ...
        join(missing, ", ") + "", join(extra, ", ") + "");
end

% ORDERED BY THE AUTHORITY, not by this file. The manual and the guide
% then list projections in the same order as geo.crs's own help, which
% is one less thing for a reader to reconcile.
[~, order] = ismember(have, listed);
T = T(order, :);
end
