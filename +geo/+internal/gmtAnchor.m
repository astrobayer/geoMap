function spec = gmtAnchor(place)
%GEO.INTERNAL.GMTANCHOR  geoMap's placement as GMT's reference-point spec.
%
%   SYNTAX
%     SPEC = GEO.INTERNAL.GMTANCHOR(P)
%
%   DESCRIPTION
%     P is what GEO.INTERNAL.PLACEMENTOF returns, and SPEC is the text
%     GMT's -D (colorbar), -L (scale) and -Td (rose) all read after their
%     option letter, e.g. "jBL+jBL+o6p/0p". PV-247, D-072.
%
%     THE GRAMMAR IS ALREADY GMT'S (D-050), so three of the four fields
%     pass straight through: the code, the justification and the inside
%     or outside case (GMT's j / J). OUTSIDE mirrors the default
%     justification in both, which is why an empty Justify is left out
%     rather than filled in here.
%
%     THE OFFSET IS THE ONE THING TRANSLATED. geoMap's is a plain
%     translation, positive right and up, whatever the code
%     (GEO.INTERNAL.ANCHORRECT says why). GMT's +o points AWAY from the
%     reference point in a direction that depends on it. Measured with GMT
%     6.5.0 by rendering a bar at +o0/0 and +o1c/1c and taking the
%     centroid shift (05-Nov-2026):
%
%       inside   jTR  -x -y     jBL  +x +y     jBC  +x +y
%       outside  JBC  +x -y     JMR  +x +y
%
%     Inside, a right column or a top row flips its axis; outside, the
%     axis NORMAL to the named edge points away from the map and the
%     tangential axis behaves as inside. Each sign is its own inverse.
%
%   INPUTS
%     place  (1,1) struct  Code (1,1) string, [TMB][LCR]; Justify (1,1)
%                          string, "" or a code; Outside (1,1) logical;
%                          Offset (1,2) double, points, right and up.
%
%   OUTPUTS
%     spec  (1,1) string  e.g. "JBC+o0p/-12p".
%
%   OPTIONS
%     (none)
%
%   ACCURACY
%     Not numerical: a lookup. The sign table is a measurement of GMT
%     6.5.0 for the five codes listed. Outside CORNER codes follow the
%     rule but were not measured and are PREDICTED.
%
%   ERRORS
%     Input:
%       geo:gmtAnchor:BadCode  - Code or Justify is not [TMB][LCR]
%
%   EXAMPLE
%     P = struct(Code = "BC", Justify = "", Outside = true, Offset = [0 6]);
%     spec = geo.internal.gmtAnchor(P)     % "JBC+o0p/-6p"
%
%   LIMITATIONS
%     Offsets in points only; GMT's percentage offsets are not used.
%
%   See also GEO.INTERNAL.PLACEMENTOF, GEO.INTERNAL.ANCHORRECT, GEO.GMTSCRIPT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Nov-2026 | Claude Opus 5.5 (Anthropic)
%   Reviewed by a human before release. Updates append below this line.

arguments
    place (1,1) struct
end

code = string(place.Code);
mustBeCode(code);
spec = "j" + code;
if place.Outside
    spec = "J" + code;
end
just = string(place.Justify);
if strlength(just) > 0
    mustBeCode(just);
    spec = spec + "+j" + just;
end

row = extractBefore(code, 2);
col = extractAfter(code, 1);
if place.Outside && any(row == ["T" "B"]) && col == "C"
    sx = 1;
    sy = 1 - 2 * (row == "B");          % away from the map, vertically
elseif place.Outside && row == "M"
    sx = 1 - 2 * (col == "L");          % away from the map, horizontally
    sy = 1;
else
    sx = 1 - 2 * (col == "R");
    sy = 1 - 2 * (row == "T");
end
off = place.Offset;
if any(off ~= 0)
    spec = spec + sprintf("+o%gp/%gp", sx * off(1), sy * off(2));
end
end

function mustBeCode(c)
if isempty(regexp(c, '^[TMB][LCR]$', 'once'))
    error('geo:gmtAnchor:BadCode', ...
        'A placement code is two letters, [TMB][LCR]; got "%s".', c);
end
end
