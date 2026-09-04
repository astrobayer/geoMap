function P = placementOf(options, spec)
%GEO.INTERNAL.PLACEMENTOF  Two spellings of a placement into one, or a refusal.
%
%   SYNTAX
%     P = GEO.INTERNAL.PLACEMENTOF(options, Sugar = s, SugarOutside = tf, ...
%             DefaultCode = "BL", DefaultOutside = false, Ids = ids)
%
%   DESCRIPTION
%     Every embellishment reads its place two ways: LOCATION, a word from
%     the element's own short list, and the GRAMMAR - Reference, Justify,
%     Offset, Outside, and Orientation where the element has one - which
%     is GMT's justification code and reaches every corner, inside or
%     out. Location is SUGAR: it fixes Reference and Outside at once (and
%     Orientation, for an element that has one). Naming any of those
%     beside it is two statements of one fact the function cannot
%     honour, so it refuses rather than picking - PV-185b's rule. Justify
%     and Offset ride with either spelling.
%
%     WHY ONE FUNCTION. The first caller wrote this as a local; the
%     second would have copied it, and the fifth copy is how the three
%     vocabularies PV-168 removed began. Each caller passes its own
%     sugar list and its own identifiers, so the audit still sees every
%     identifier as a literal in the file whose help documents it.
%
%   INPUTS
%     options  struct  The caller's options; read for Location, Reference,
%                      Justify, Offset, Outside and, if present, Orientation.
%
%   OPTIONS
%     Sugar           struct   Location word -> GMT code, e.g.
%                              struct('southwest', "BL").
%     SugarOutside    logical  Whether a Location word means outside.
%     DefaultCode     string   The code when nothing at all was said.
%     DefaultOutside  logical  Its side.
%     Ids             struct   Fields BadLocation and Overspecified: the
%                              caller's own identifiers, as literals.
%
%   OUTPUTS
%     P  struct  Code, Justify, Outside (logical), Offset (1,2) points,
%                Horizontal (logical; derived where Orientation exists,
%                true otherwise).
%
%   ACCURACY
%     Not applicable: a lookup and a refusal.
%
%   ERRORS
%     The caller's own, raised here with the identifiers it passed:
%       Location not in its list; Location beside Reference, Outside
%       or Orientation.
%
%   EXAMPLE
%     P = geo.internal.placementOf(options, Sugar = struct('southwest', "BL"), ...
%         SugarOutside = false, DefaultCode = "BL", DefaultOutside = false, ...
%         Ids = struct('BadLocation', 'geo:scalebar:BadLocation', ...
%         'Overspecified', 'geo:scalebar:PlacementOverspecified'));
%
%   See also GEO.INTERNAL.ANCHORRECT, GEO.COLORBAR, GEO.SCALEBAR.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 03-Sep-2026 | Claude Opus 5 (Anthropic)

arguments
    options (1,1) struct
    spec.Sugar (1,1) struct
    spec.SugarOutside (1,1) logical
    spec.DefaultCode (1,1) string
    spec.DefaultOutside (1,1) logical
    spec.Ids (1,1) struct
end
sugar = spec.Sugar;  sugarOutside = spec.SugarOutside;
defaultCode = spec.DefaultCode;  defaultOutside = spec.DefaultOutside;
ids = spec.Ids;

known = string(fieldnames(sugar)).';
hasOrientation = isfield(options, 'Orientation');
orient = "";
if hasOrientation, orient = string(options.Orientation); end
loc = "";
if isfield(options, 'Location'), loc = string(options.Location); end   % a title has none

if strlength(loc) > 0
    if ~any(loc == known)
        error(ids.BadLocation, ...
            ['"%s" is not a location here. Known: %s. For anything else ' ...
             'use Reference - GMT''s justification code - with Outside.'], ...
            loc, strjoin(known, ", "));
    end
    if strlength(options.Reference) > 0 || ~isempty(options.Outside) || ...
            strlength(orient) > 0
        error(ids.Overspecified, ...
            ['Location = "%s" already fixes Reference and Outside. Give ' ...
             'Location alone, or Reference with Outside, not both.'], loc);
    end
    code = sugar.(loc);
    outside = sugarOutside;
elseif strlength(options.Reference) > 0
    code = options.Reference;
    outside = ~isempty(options.Outside) && logical(options.Outside);
else
    code = defaultCode;
    outside = defaultOutside;
end

switch orient
    case "horizontal", horizontal = true;
    case "vertical",   horizontal = false;
    otherwise
        % ML and MR are the only codes that read vertical; a corner is
        % horizontal by the rule recorded on PV-168's row.
        horizontal = ~any(code == ["ML" "MR"]);
end
P = struct('Code', code, 'Justify', string(options.Justify), ...
    'Outside', outside, 'Offset', options.Offset, 'Horizontal', horizontal);
end
