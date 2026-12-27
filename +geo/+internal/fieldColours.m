function out = fieldColours(what, first, second)
%GEO.INTERNAL.FIELDCOLOURS  What an unstated colour option of a field means.
%
%   SYNTAX
%     OPTIONS = GEO.INTERNAL.FIELDCOLOURS("resolve", OPTIONS, G)
%     NAME = GEO.INTERNAL.FIELDCOLOURS("name", ISANOMALY, CLIM)
%     TF = GEO.INTERNAL.FIELDCOLOURS("isAnomaly", G)
%
%   DESCRIPTION
%     D-083. A grid whose FieldKind is "anomaly" is signed about a zero
%     that means something, so it is drawn on limits symmetric about zero
%     and in vik, whose neutral colour stands in the middle. Any other
%     grid keeps the plain range and viridis. GEO.BASEMAP and
%     GEO.GMTSCRIPT ask here, GEO.PANEL and GEO.ANIMATE too, for the one
%     name their tiles and frames share: one rule, not four.
%
%     THE COLOUR MAP FOLLOWS THE LIMITS. On limits that are not symmetric
%     about zero the neutral colour of vik would stand on another value,
%     a false zero, so an anomaly on such limits is drawn in viridis.
%     Only what is UNSTATED is filled in: an empty Divergent, an empty
%     ColormapName.
%
%   INPUTS
%     what    (1,1) string  "resolve" | "name" | "isAnomaly".
%     first   The basemap options for "resolve", a logical for "name",
%             the grid for "isAnomaly".
%     second  The grid for "resolve", the colour limits (1,2) for "name".
%
%   OUTPUTS
%     out  "resolve": OPTIONS with Divergent and ColormapName stated.
%          "name": "vik" or "viridis". "isAnomaly": (1,1) logical, false
%          for data that carries no FieldKind.
%
%   ACCURACY
%     Not applicable: no arithmetic. The test for symmetry is exact:
%     GEO.SYMMETRICLIMITS returns [-a a] bit for bit, and so does a caller
%     who writes it.
%
%   ERRORS
%     geo:fieldColours:BadCommand - the verb is not one of the three
%
%   EXAMPLE
%     o = geo.internal.fieldColours("resolve", options, G);
%
%   LIMITATIONS
%     Reads FieldKind and never the values: a signed field that does not
%     say it is an anomaly is drawn as any other.
%
%   See also GEO.BASEMAP, GEO.INTERNAL.RESOLVECLIM, GEO.SYMMETRICLIMITS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 27-Dec-2026 | Claude (Anthropic)

arguments
    what (1,1) string
    first
    second = []
end

switch what
    case "isAnomaly"
        out = isstruct(first) && isscalar(first) && ...
            isfield(first, 'FieldKind') && isequal(string(first.FieldKind), "anomaly");
    case "name"
        out = "viridis";
        if first && all(isfinite(second)) && second(1) == -second(2)
            out = "vik";
        end
    case "resolve"
        out = first;
        signed = geo.internal.fieldColours("isAnomaly", second);
        if isempty(out.Divergent)
            out.Divergent = signed;
        end
        if out.ColormapName == ""
            cLim = [NaN NaN];
            if signed               % the limits decide, so they are asked
                cLim = geo.internal.resolveCLim(out, second.Z);
            end
            out.ColormapName = geo.internal.fieldColours("name", signed, cLim);
        end
    otherwise
        error('geo:fieldColours:BadCommand', ...
            '"%s" is not a question. Known: resolve, name, isAnomaly.', what);
end
end
