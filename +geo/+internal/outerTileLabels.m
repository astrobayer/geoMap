function nv = outerTileLabels(nv, place, shared)
%GEO.INTERNAL.OUTERTILELABELS  Interior tiles do not repeat a shared axis.
%
%   SYNTAX
%     NV = GEO.INTERNAL.OUTERTILELABELS(NV, PLACE, SHARED)
%
%   DESCRIPTION
%     PV-171, and the discharge route for V17. A panel draws each tile
%     with its own GEO.GRATICULE, and a graticule could annotate exactly
%     one edge per axis - never none. So every interior tile repeated the
%     latitude labels its left-hand neighbour already carried, and on
%     hosted CI two of those pairs OVERLAPPED across the tile boundary:
%     one tile's bottom longitude label against its neighbour's left
%     latitude label. The bridge drew the same panel without a collision,
%     which is what made it a tier disagreement rather than a plain bug.
%
%     ONLY WHERE THE AXIS IS ACTUALLY SHARED, and this is the whole care
%     of the function. Dropping an interior tile's labels is correct when
%     its neighbour's axis says the same thing and WRONG otherwise - a
%     panel of four different regions needs four sets of labels, and
%     silently deleting three of them would put unlabelled maps in a
%     paper. GEO.PANEL measures whether the limits agree and passes the
%     answer in; this function never assumes it. It is the same rule the
%     shared colour bar already follows, which refuses to draw one scale
%     over tiles that carry two.
%
%     THE CALLER'S OWN CHOICE WINS (R5). An explicit LonLabelEdge or
%     LatLabelEdge in the tile's options is left exactly as it was, so an
%     omission stays distinguishable from a decision.
%
%     A NEIGHBOUR IS A TILE THAT IS THERE, NOT A ROW NUMBER (PV-205).
%     The first version derived "a tile below" from Row < Rows and "a
%     tile to the left" from Col > 1, which is right only for a FULL
%     grid: on five tiles in [2 3] the top-right tile has nothing beneath
%     it and lost its longitude labels anyway - measured on the Greenland
%     gallery panel, one text object where its neighbours carry six. And
%     once a tile can be seated and can span (PV-205), the row-major
%     Row and Col are not even where it is. GEO.INTERNAL.PANELSEATS now
%     reads the occupancy grid and says, per tile, whether a MAP tile
%     holds the cell immediately below or immediately left; this function
%     drops a label only where that neighbour would repeat it.
%
%   INPUTS
%     nv      (1,:) cell    The tile's name/value list, as GEO.MAP takes it.
%     place   (1,1) struct  Fields Left, Below (1,1) logical - a map tile
%                           occupies the cell immediately left of, or
%                           below, this one (GEO.INTERNAL.PANELSEATS).
%     shared  (1,1) struct  Fields Lon, Lat (1,1) logical. True where
%                           EVERY map tile carries the same limits on
%                           that axis, measured by the caller.
%
%   OUTPUTS
%     nv  (1,:) cell  The list, with a Graticule struct added or extended
%                     only where a label would have been a repeat.
%
%   ACCURACY
%     Exact and discrete. A tile with a map tile below it drops its
%     longitude labels when Lon is shared; a tile with a map tile to its
%     left drops its latitude labels when Lat is shared; nothing else
%     changes.
%
%   ERRORS
%     (none raised) A Graticule that is false, or any non-struct value,
%     is returned untouched - the caller has turned the element off or
%     spelled it a way this function does not own.
%
%   EXAMPLE
%     nv = geo.internal.outerTileLabels(nv, ...
%              struct(Left = true, Below = false), ...
%              struct(Lon = true, Lat = true));
%
%   LIMITATIONS
%     "Below" and "left" are the only neighbours read, because bottom and
%     left are where GEO.PANEL's tiles carry their labels by default; a
%     tile whose caller has moved its labels to the top or right edge
%     keeps them, since an explicit LonLabelEdge or LatLabelEdge is never
%     overwritten.
%
%   See also GEO.PANEL, GEO.INTERNAL.PANELSEATS, GEO.GRATICULE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Sep-2026 | Claude Fable 5.1 (Anthropic)

arguments
    nv (1,:) cell
    place (1,1) struct
    shared (1,1) struct
end

dropLon = shared.Lon && place.Below;
dropLat = shared.Lat && place.Left;
if ~dropLon && ~dropLat
    return
end

idx = find(strcmpi(nv(1:2:end), 'Graticule'), 1);
g = struct();
if ~isempty(idx)
    v = nv{2 * idx};
    if ~isstruct(v)
        return          % false, true, or a spelling this does not own
    end
    g = v;
end

if dropLon && ~isfield(g, 'LonLabelEdge')
    g.LonLabelEdge = "none";
end
if dropLat && ~isfield(g, 'LatLabelEdge')
    g.LatLabelEdge = "none";
end

if isempty(idx)
    nv = [nv, {'Graticule'}, {g}];
else
    nv{2 * idx} = g;
end
end
