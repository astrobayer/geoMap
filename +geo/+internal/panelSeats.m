function [rows, cols, seats] = panelSeats(spec, wanted, isMap)
%GEO.INTERNAL.PANELSEATS  Where each tile sits in the grid, and who is beside it (PV-205).
%
%   SYNTAX
%     [ROWS, COLS, SEATS] = GEO.INTERNAL.PANELSEATS(SPEC, WANTED, ISMAP)
%
%   DESCRIPTION
%     A panel was a full rectangular grid filled row-major by NEXTTILE,
%     so five tiles in [2 3] left the hole at the end of the second row
%     and the pyramid - two tiles centred over three - was unreachable.
%     MATLAB can express it already, NEXTTILE(tl, index, [rowspan
%     colspan]) on a [2 6] grid seating the top pair at 2 and 4 spanning
%     two columns each and the bottom three at 7, 9 and 11; what was
%     missing was a way to SAY it. A spec element may now carry a Tile
%     field: an index into the grid, row-major, or [index rowspan
%     colspan]. With no Tile anywhere the fill is the row-major one it
%     always was, so nothing existing moves.
%
%     ALL OR NONE. NEXTTILE without an index takes the first EMPTY cell,
%     so a mixed spec has a defined meaning in MATLAB; it is refused
%     here regardless, because two statements of one fact - where the
%     tiles go - are not resolved by precedence (R5). Seats also need an
%     explicit Layout: a near-square grid guessed from the tile count
%     cannot know what a seat spanning two of its columns needs.
%
%     OVERLAP IS REFUSED HERE BECAUSE NEXTTILE DOES NOT. Measured:
%     NEXTTILE(tl, 3, [1 2]) over a tile already seated at 2 spanning
%     [1 2] raised nothing and DELETED the earlier axes, leaving a valid
%     handle array with an invalid entry. That is the silent degrade R4
%     forbids, so every cell is accounted for before any axes exists.
%
%     THE NEIGHBOURS ARE MEASURED FROM OCCUPANCY, not from the row and
%     column. GEO.INTERNAL.OUTERTILELABELS drops a tile's longitude
%     labels when the tile below repeats them and its latitude labels
%     when the tile to the left does; PV-171 derived "below" from
%     Row < Rows and "left" from Col > 1, which is right only for a
%     FULL grid. On the five-in-[2 3] panel the top-right tile has
%     nothing beneath it and lost its longitude labels anyway - measured
%     on the Greenland gallery panel, one text object where its
%     neighbours carry six. Each seat now says whether a MAP tile holds
%     the cell immediately below any of its columns, and immediately
%     left of any of its rows; a series tile beside a map shares no axis
%     with it and does not count.
%
%   INPUTS
%     spec    (1,:) struct   GEO.PANEL's tile spec; the optional Tile
%                            field is read.
%     wanted  (1,2) double   Layout as given: [rows cols], NaN to guess.
%     isMap   (1,:) logical  True where the tile is a map.
%
%   OUTPUTS
%     rows, cols  (1,1) double  The grid.
%     seats       (1,:) struct  One per tile: Index (1,1), Span (1,2),
%                               Left and Below (1,1) logical - a map
%                               tile occupies the cell immediately left
%                               of, or below, this one.
%
%   ACCURACY
%     Not applicable: integer bookkeeping over a grid of at most a few
%     dozen cells.
%
%   ERRORS
%     Layout:
%       geo:panel:LayoutTooSmall    - a Layout with fewer cells than tiles
%       geo:panel:SeatsNeedLayout   - Tile given with Layout left to guess
%     Seats:
%       geo:panel:PartialSeating    - some elements carry Tile, some not
%       geo:panel:BadSeat           - a Tile that is not an index or
%                                     [index rowspan colspan] of positive
%                                     integers
%       geo:panel:SeatOutsideLayout - a seat, or its span, past the grid
%       geo:panel:SeatsOverlap      - two seats claim one cell
%
%   EXAMPLE
%     spec = struct('Data', {G1, G2, G3, G4, G5}, ...
%                   'Tile', {[2 1 2], [4 1 2], [7 1 2], [9 1 2], [11 1 2]});
%     [r, c, seats] = geo.internal.panelSeats(spec, [2 6], true(1, 5));
%
%   LIMITATIONS
%     A seat is an index and a span, the two things NEXTTILE takes;
%     there is no "centre this row" spelling, and the pyramid is spelled
%     on a doubled grid as GMT would spell it too.
%
%   See also GEO.PANEL, GEO.INTERNAL.OUTERTILELABELS, NEXTTILE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Sep-2026 | Claude Fable 5.1 (Anthropic)

arguments
    spec (1,:) struct
    wanted (1,2) double
    isMap (1,:) logical
end

n = numel(spec);
seated = false(1, n);
if isfield(spec, 'Tile')
    seated = arrayfun(@(s) ~isempty(s.Tile), spec);
end
if any(seated) && ~all(seated)
    error('geo:panel:PartialSeating', ...
        ['%d of %d tiles carry a Tile seat. Seat every tile or none; ' ...
         'a mixed fill order is two statements of where the tiles go.'], ...
        nnz(seated), n);
end

idx = 1:n;
span = ones(n, 2);
if ~any(seated)
    [rows, cols] = gridFor(n, wanted);
else
    if ~all(isfinite(wanted))
        error('geo:panel:SeatsNeedLayout', ...
            ['Seated tiles need an explicit Layout = [rows cols]; a grid ' ...
             'guessed from the tile count cannot hold a stated seat.']);
    end
    rows = wanted(1);
    cols = wanted(2);
    for k = 1:n
        t = spec(k).Tile;
        if ~isnumeric(t) || ~any(numel(t) == [1 3]) || ~isrow(t) ...
                || any(t < 1) || any(t ~= round(t)) || any(~isfinite(t))
            error('geo:panel:BadSeat', ...
                ['Tile %d: a seat is an index into the grid, or ' ...
                 '[index rowspan colspan], positive integers.'], k);
        end
        idx(k) = t(1);
        if numel(t) == 3
            span(k, :) = t(2:3);
        end
    end
end

% Every cell accounted for before any axes exists.
occupant = zeros(rows, cols);
r0 = zeros(1, n); r1 = r0; c0 = r0; c1 = r0;
for k = 1:n
    r0(k) = ceil(idx(k) / cols);
    c0(k) = idx(k) - (r0(k) - 1) * cols;
    r1(k) = r0(k) + span(k, 1) - 1;
    c1(k) = c0(k) + span(k, 2) - 1;
    if idx(k) > rows * cols || r1(k) > rows || c1(k) > cols
        error('geo:panel:SeatOutsideLayout', ...
            ['Tile %d is seated at %d spanning [%d %d], which does not ' ...
             'fit a %dx%d layout.'], k, idx(k), span(k, 1), span(k, 2), ...
            rows, cols);
    end
    held = occupant(r0(k):r1(k), c0(k):c1(k));
    if any(held(:))
        error('geo:panel:SeatsOverlap', ...
            'Tiles %d and %d both claim a cell of the %dx%d layout.', ...
            k, max(held(:)), rows, cols);
    end
    occupant(r0(k):r1(k), c0(k):c1(k)) = k;
end

mapTiles = find(isMap);
seats = repmat(struct('Index', 0, 'Span', [1 1], 'Left', false, ...
    'Below', false), 1, n);
for k = 1:n
    seats(k).Index = idx(k);
    seats(k).Span = span(k, :);
    if c0(k) > 1
        seats(k).Left = any(ismember(occupant(r0(k):r1(k), c0(k) - 1), mapTiles));
    end
    if r1(k) < rows
        seats(k).Below = any(ismember(occupant(r1(k) + 1, c0(k):c1(k)), mapTiles));
    end
end
end

% ======================================================================
function [rows, cols] = gridFor(n, wanted)
%GRIDFOR  The caller's layout, or the nearest thing to a square.
%   Verbatim from GEO.PANEL, where it lived until the seats joined it.
if all(isfinite(wanted))
    rows = wanted(1);
    cols = wanted(2);
    if rows * cols < n
        error('geo:panel:LayoutTooSmall', ...
            'A %dx%d layout has %d cells for %d tiles.', ...
            rows, cols, rows * cols, n);
    end
    return
end
cols = ceil(sqrt(n));
rows = ceil(n / cols);
end
