function out = tileSpec(what, s)
%GEO.INTERNAL.TILESPEC  How one element of a tile spec is read.
%
%   SYNTAX
%     T  = GEO.INTERNAL.TILESPEC("type", S)
%     NV = GEO.INTERNAL.TILESPEC("options", S)
%     V  = GEO.INTERNAL.TILESPEC("values", S)
%     TF = GEO.INTERNAL.TILESPEC("animated", S)
%
%   DESCRIPTION
%     The grammar of a GEO.PANEL spec element, in one place: what kind of
%     tile it is, which options it carries, which of its numbers decide
%     its colour, and whether it is waiting to be filled from an
%     animation's stack.
%
%     IT EXISTS BECAUSE A SECOND READER APPEARED. All four answers were
%     locals of GEO.PANEL or GEO.INTERNAL.PANELSHAREDLIMITS until PV-234
%     gave GEO.ANIMATE a panel to render once per frame - and that
%     function has to know a spec element's type to find the series
%     tile, its options to merge the film's colour flag in, and its
%     values to pool a scale over the tiles that are NOT animated. Four
%     copies of four short answers is what the audit's
%     duplicateLocalFunctions check exists to prevent (F6); it fired
%     three times in PV-233 and every one was a copy like these.
%
%     ONE FUNCTION WITH VERBS, not four files, because the four answers
%     are one fact - the spec's grammar - and a reader looking for it
%     should find it whole. GEO.INTERNAL.PAGESTYLE and
%     GEO.INTERNAL.TIMESCALE are shaped the same way.
%
%     "ANIMATED" IS AN ABSENT OR EMPTY DATA, and that spelling was free
%     rather than chosen: measured on this tree, GEO.PANEL refuses such
%     a tile today with geo:grid:NotAVector, so nothing can already mean
%     it by accident (PV-234).
%
%   INPUTS
%     what  (1,1) string  "type" | "options" | "values" | "animated".
%     s     (1,1) struct  One spec element.
%
%   OUTPUTS
%     out  The answer:
%       "type"      (1,1) string   "map" | "trackmap" | "pointmap" |
%                                  "series". A tile that says nothing is
%                                  a map, which is what GEO.PANEL has
%                                  always assumed.
%       "options"   (1,:) cell     The tile's own name-value pairs, {}
%                                  when it carries none. A non-cell
%                                  Options is wrapped rather than
%                                  refused, as GEO.PANEL has always done.
%       "values"    (:,1) double   Z for a grid, Obs for a track or a
%                                  point set, empty for anything else -
%                                  an animated tile included, whose
%                                  values are in the stack.
%       "animated"  (1,1) logical  Data absent or empty.
%
%   ACCURACY
%     Exact: the values come back as DOUBLE in the order they were
%     stored, with nothing dropped, clipped or sorted. What to do with
%     non-finite entries is the caller's rule - GEO.PANEL drops them
%     before a percentile, a film omits them from min and max.
%
%   ERRORS
%     geo:panel:UnknownType     - a Type that is not one of the four.
%                                 GEO.PANEL's identifier, kept: it is
%                                 the function the caller called, and a
%                                 film gets the same refusal before any
%                                 figure exists rather than inside
%                                 frame 1
%     geo:tileSpec:BadCommand   - the verb is not one of the four
%
%   EXAMPLE
%     if geo.internal.tileSpec("type", spec(k)) ~= "series"
%         v = geo.internal.tileSpec("values", spec(k));
%     end
%
%   LIMITATIONS
%     Z before Obs, and nothing reads both. A hypothetical tile carrying
%     a grid AND observations is coloured by its grid, which is what
%     every front that draws one does.
%
%   See also GEO.PANEL, GEO.ANIMATE, GEO.INTERNAL.PANELSHAREDLIMITS,
%   GEO.INTERNAL.FILMPLAN.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Oct-2026 | Claude Opus 5 (Anthropic)

arguments
    what (1,1) string
    s (1,1) struct
end

switch what
    case "type"
        out = typeOf(s);
    case "options"
        out = optionsOf(s);
    case "values"
        out = valuesOf(s);
    case "animated"
        out = ~isfield(s, 'Data') || isempty(s.Data);
    otherwise
        error('geo:tileSpec:BadCommand', ...
            ['"%s" is not a tile-spec query. Known: type, options, ' ...
             'values, animated.'], what);
end
end

% ======================================================================
function t = typeOf(s)
%TYPEOF  The tile's kind, defaulting to a map.
t = "map";
if isfield(s, 'Type') && strlength(string(s.Type)) > 0
    t = string(s.Type);
end
if ~any(t == ["map" "trackmap" "pointmap" "series"])
    error('geo:panel:UnknownType', ...
        ['"%s" is not a tile type. The four are map, trackmap, ' ...
         'pointmap and series.'], t);
end
end

% ======================================================================
function nv = optionsOf(s)
%OPTIONSOF  The caller's own options for this tile.
nv = {};
if isfield(s, 'Options') && ~isempty(s.Options)
    nv = s.Options;
    if ~iscell(nv)
        nv = {nv};
    end
end
end

% ======================================================================
function v = valuesOf(s)
%VALUESOF  The numbers this tile will colour by, as a column.
v = [];
if ~isfield(s, 'Data')
    return
end
d = s.Data;
if isstruct(d) && isfield(d, 'Z')
    v = double(d.Z(:));
elseif isstruct(d) && isfield(d, 'Obs')
    v = double(d.Obs(:));
end
end
