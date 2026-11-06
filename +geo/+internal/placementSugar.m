function S = placementSugar(element)
%GEO.INTERNAL.PLACEMENTSUGAR  Each embellishment's Location words and defaults.
%
%   SYNTAX
%     S = GEO.INTERNAL.PLACEMENTSUGAR(ELEMENT)
%
%   DESCRIPTION
%     The vocabulary GEO.INTERNAL.PLACEMENTOF resolves: which Location
%     words an element takes, what GMT justification code each one means,
%     whether a word means outside, and where the element goes when the
%     caller says nothing. Until PV-246 each element passed its own
%     literal table, so a word like "southwest" was defined in three
%     files, and D-072's GMT compiler would have been a fourth. One table
%     now, read by every element and by the compiler (R1).
%
%     WHAT IS NOT HERE: the error identifiers. Each element still passes
%     its own `geo:<element>:BadLocation` and `PlacementOverspecified` as
%     literals, because the audit's identifierAgreement reads an
%     identifier in the file whose help documents it.
%
%   INPUTS
%     element  (1,1) string  "colorbar" | "scalebar" | "northarrow" |
%                            "inset" | "title".
%
%   OUTPUTS
%     S  (1,1) struct  Fields, in the names PLACEMENTOF takes:
%          Sugar           (1,1) struct   Location word -> code.
%          SugarOutside    (1,1) logical  Whether a word means outside.
%          DefaultCode     (1,1) string   Code when nothing is said.
%          DefaultOutside  (1,1) logical  Its side.
%
%   OPTIONS
%     (none)
%
%   ACCURACY
%     Not applicable: a lookup. The tables are the ones the five elements
%     carried before PV-246, character for character; their suites are
%     the guard that nothing moved.
%
%   ERRORS
%     Input:
%       geo:placementSugar:UnknownElement  - not one of the five
%
%   EXAMPLE
%     s = geo.internal.placementSugar("scalebar");
%     fieldnames(s.Sugar)'
%
%   LIMITATIONS
%     Five elements. A sixth embellishment adds its row here, not a table
%     of its own.
%
%   See also GEO.INTERNAL.PLACEMENTOF, GEO.INTERNAL.ANCHORRECT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Nov-2026 | Claude Opus 5.5 (Anthropic)
%   Reviewed by a human before release. Updates append below this line.

arguments
    element (1,1) string
end

compass = struct('southwest', "BL", 'south', "BC", 'southeast', "BR", ...
                 'west', "ML", 'east', "MR", ...
                 'northwest', "TL", 'north', "TC", 'northeast', "TR");
switch element
    case "colorbar"
        S = row(struct('southoutside', "BC", 'northoutside', "TC", ...
                       'eastoutside', "MR", 'westoutside', "ML"), true, "BC", true);
    case "scalebar"
        S = row(compass, false, "BL", false);
    case "northarrow"
        S = row(compass, false, "TR", false);
    case "inset"
        S = row(struct('southwest', "BL", 'southeast', "BR", ...
                       'northwest', "TL", 'northeast', "TR"), false, "BR", false);
    case "title"
        % No Location words: a title is placed by the grammar alone.
        S = row(struct(), false, "TC", true);
    otherwise
        error('geo:placementSugar:UnknownElement', ...
            ['"%s" has no placement vocabulary; the five are colorbar, ' ...
             'scalebar, northarrow, inset and title.'], element);
end
end

function S = row(sugar, sugarOutside, code, outside)
S = struct('Sugar', sugar, 'SugarOutside', sugarOutside, ...
    'DefaultCode', code, 'DefaultOutside', outside);
end
