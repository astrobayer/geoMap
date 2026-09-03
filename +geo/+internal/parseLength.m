function [value, unit] = parseLength(spec, defaultUnit, allowed)
%GEO.INTERNAL.PARSELENGTH  A length that carries its unit (D-051).
%
%   SYNTAX
%     [value, unit] = GEO.INTERNAL.PARSELENGTH(spec, defaultUnit, allowed)
%
%   DESCRIPTION
%     One grammar for every length a caller can hand this toolbox: a
%     NUMBER means the element's legacy unit, a STRING means a number
%     followed by its unit, as GMT spells MAP_FRAME_WIDTH = 5p. The
%     frame's width (PV-176), the scale bar's length (PV-181) and the
%     wiggle's amplitude (PV-201) all read through here, which is what
%     D-051 decided: one convention, decided once, implemented
%     separately - so this file is the convention and the three callers
%     are its instances.
%
%     WHY A STRING AND NOT A SECOND OPTION. A ThicknessPt beside a
%     Thickness is two authorities for one fact, and a caller who sets
%     both has said something the function cannot honour. A value that
%     carries its unit cannot be overspecified.
%
%   INPUTS
%     spec         double or string  A positive number, or a string
%                                    like "0.8pt", "5p", "2cm", "0.012".
%                                    A bare numeric string takes the
%                                    default unit.
%     defaultUnit  (1,1) string      The unit a bare number means.
%     allowed      (1,:) string      The units this caller reads.
%
%   OUTPUTS
%     value  (1,1) double  The number.
%     unit   (1,1) string  One of ALLOWED, canonical: "pt" for either
%                          "p" or "pt", "fraction", "cm", "km", ...
%
%   ACCURACY
%     Exact: str2double on the numeric part, no conversion between units
%     here. Converting is the caller's business because only the caller
%     knows what a fraction is a fraction OF.
%
%   ERRORS
%     Input:
%       geo:parseLength:Unreadable    - the string is not number+unit
%       geo:parseLength:NotPositive   - the number is not positive
%       geo:parseLength:UnknownUnit   - a unit this caller does not read
%
%   EXAMPLE
%     [v, u] = geo.internal.parseLength("0.8pt", "fraction", ["fraction" "pt"]);
%
%   See also GEO.FRAME, GEO.SCALEBAR.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 03-Sep-2026 | Claude Opus 5 (Anthropic)

arguments
    spec
    defaultUnit (1,1) string
    allowed (1,:) string
end

if isnumeric(spec)
    value = double(spec);
    unit = defaultUnit;
else
    s = strtrim(string(spec));
    m = regexp(s, '^([0-9]*\.?[0-9]+(?:[eE][-+]?[0-9]+)?)\s*([A-Za-z]*)$', ...
        'tokens', 'once');
    if isempty(m)
        error('geo:parseLength:Unreadable', ...
            ['"%s" is not a length. Write a number, or a number ' ...
             'followed by its unit, as in "0.8pt".'], s);
    end
    value = str2double(m{1});
    unit = string(m{2});
    if strlength(unit) == 0
        unit = defaultUnit;
    end
end
if ~isscalar(value) || ~isfinite(value) || value <= 0
    error('geo:parseLength:NotPositive', 'A length must be a positive finite number.');
end
% "p" and "pt" are one unit, spelled GMT's way and MATLAB's way.
if unit == "p", unit = "pt"; end
if ~any(unit == allowed)
    error('geo:parseLength:UnknownUnit', ...
        'Unit "%s" is not read here; the units are %s.', unit, ...
        strjoin("""" + allowed + """", ", "));
end
end
