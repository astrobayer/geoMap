function varargout = pageStyle(command, varargin)
%GEO.INTERNAL.PAGESTYLE  One authority for the page and the ink on it.
%
%   SYNTAX
%     [page, ink] = GEO.INTERNAL.PAGESTYLE("declare", H, PAGE, INK)
%     [page, ink, stated] = GEO.INTERNAL.PAGESTYLE("inForce", H)
%     c = GEO.INTERNAL.PAGESTYLE("of", H, ROLE)
%     c = GEO.INTERNAL.PAGESTYLE("of", H, ROLE, STATED)
%
%   DESCRIPTION
%     D-066 gave the toolbox one authority for every text SIZE and FACE
%     and left colour where it was: eleven black literals in the
%     drawing calls and eight more as option defaults. On a white page
%     that is invisible, because all eleven agree. On a dark page it is
%     the whole defect - the page moves and the ink does not follow, so
%     a figure arrives with its title, its frame, its graticule labels
%     and its scale bar drawn in the page's own colour. Measured: the
%     furniture paints 2888 near-black pixels on a white page, and
%     those are the marks that vanish.
%
%     EVERY GREY THE TOOLBOX SHIPS IS ALREADY A MIXTURE of page and
%     ink, which is what makes one authority possible without changing
%     a single stored figure. Measured against the defaults as shipped:
%
%       role      fraction   today's literal   who asks for it
%       ink        1.00      [0 0 0]           title, labels, rules
%       grid       0.65      [0.35 0.35 0.35]  the graticule's lines
%       cursor     0.80      [0.2 0.2 0.2]     GEO.TIMECURSOR
%       band       0.08      [0.92 0.92 0.92]  GEO.TIMEBANDS
%       page       0.00      [1 1 1]           the arrow's light half
%       rail         -       [0 0 0; 1 1 1]    frame and scale-bar bands
%
%     0.35 is exactly 65 per cent of the way from a white page to black
%     ink, 0.92 is 8 per cent, 0.2 is 80, and the frame's pair IS ink
%     and page. So the fractions are not invented here; they are what
%     the toolbox already drew, read back out of it.
%
%     NOTHING STATED RETURNS THE LITERAL, NOT THE MIXTURE, and the
%     reason is one ulp. `1 - 0.65` need not be the same double as the
%     literal `0.35`, and a default must not move by so much as a last
%     bit on the strength of a refactor - D-064's rule is that a
%     default reaches every stored figure. The mixture is computed only
%     once a caller has stated a page or an ink, where no stored figure
%     is involved. The "default unchanged" claim is therefore
%     STRUCTURAL rather than arithmetic: the literal is handed back
%     untouched.
%
%     THE PAGE IS NOT STORED HERE, BECAUSE IT ALREADY HAS AN AUTHORITY:
%     it is `figH.Color`. Declaring a page SETS that property, which is
%     configuration of an object the figure already owns and not
%     drawing - the same distinction GEO.TIMESERIES draws about writing
%     YLabel.String. Only the ink is kept beside it, in the layout
%     registry, on the FIGURE's own entry: a page is a property of the
%     page, not of one axes on it.
%
%     AN INK IS DERIVED FROM THE PAGE WHEN ONLY THE PAGE IS STATED, by
%     Rec. 601 luma against a threshold of half: light ink on a dark
%     page, dark ink on a light one. The weights are scaled to integers
%     - 299 R + 587 G + 114 B against 500 - because 299 + 587 + 114 is
%     1000 exactly while 0.299 + 0.587 + 0.114 is not quite 1, and a
%     page of exactly mid-grey otherwise decided the comparison on
%     round-off (measured: 0.49999999999999994, light ink, on the wrong
%     side of the rule as written). A
%     caller who states both is obeyed exactly (R5), and a caller who
%     states neither gets today's figure untouched.
%
%     INVERTHARDCOPY IS NOT TOUCHED, and that is a measurement rather
%     than an omission. An explicitly set `figH.Color` ALREADY wins on
%     print - a black page prints black with InvertHardcopy on or off
%     (corner pixel [0 0 0] both ways, and GEO.EXPORT's BackgroundColor
%     reaches the written file today). Setting the property explicitly
%     makes `print` warn MATLAB:print:InvertHardcopyIgnoredFigureColorUsed,
%     and the gate's warning inventory allows exactly one identifier in
%     a clean run. So the obvious step - force the invert off so a dark
%     page survives - is unnecessary AND would fail the gate.
%
%   INPUTS
%     command  (1,1) string  "declare" | "inForce" | "of".
%     H        (1,1) handle  A figure, or any axes on one.
%     PAGE     [] or (1,3) double  The page colour, or empty for "not
%              stated".
%     INK      [] or (1,3) double  The ink colour, or empty to derive
%              it from the page.
%     ROLE     (1,1) string  A row of the table above.
%     STATED   [] or (N,3) double  A caller's explicit colour, obeyed
%              exactly when non-empty. N is 2 only for "rail".
%
%   OUTPUTS
%     page    (1,3) double  The page in force - always the figure's own
%             Color, read back rather than remembered.
%     ink     (1,3) double  The ink in force.
%     stated  (1,1) logical  Whether anything was ever declared on this
%             figure. FALSE is what keeps every default exactly as it
%             shipped.
%     c       (N,3) double  The colour for ROLE.
%
%   ACCURACY
%     Exact where it matters: with nothing declared, every role returns
%     the literal the toolbox shipped, bit for bit, because no
%     arithmetic is done. With a page and an ink declared, the mixture
%     is one multiply and one add per channel, clamped to [0 1].
%
%   ERRORS
%     Command and role:
%       geo:pageStyle:BadCommand  - not one of the three verbs
%       geo:pageStyle:BadRole     - not a row of the table
%     Colour:
%       geo:pageStyle:BadColour   - not one or two RGB rows in [0 1]
%       geo:pageStyle:Conflict    - a second, different statement on
%                                   one figure
%     Handle:
%       geo:pageStyle:DeletedHandle - the figure or axes is gone
%
%   EXAMPLE
%     geo.internal.pageStyle("declare", figH, [0 0 0], []);
%     c = geo.internal.pageStyle("of", axH, "ink", options.Color);
%
%   LIMITATIONS
%     One page per figure, which is what a page is. A panel whose tiles
%     wanted different inks would need the statement per axes, and
%     nothing here offers that: the reference case is one film on one
%     page. The derived ink is a two-way choice, not a palette - it
%     gives black or white, never a tinted grey.
%
%   See also GEO.INTERNAL.TEXTSTYLE, GEO.INTERNAL.LAYOUT,
%   GEO.INTERNAL.FIGUREPAGE, GEO.EXPORT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Oct-2026 | Claude Opus 5 (Anthropic)

arguments
    command (1,1) string
end
arguments (Repeating)
    varargin
end

switch command
    case "declare"
        ink = [];
        if numel(varargin) >= 3
            ink = varargin{3};
        end
        [page, inkOut] = doDeclare(varargin{1}, varargin{2}, ink);
        out = {page, inkOut};
    case "inForce"
        [page, ink, stated] = doInForce(varargin{1});
        out = {page, ink, stated};
    case "of"
        stated = [];
        if numel(varargin) >= 3
            stated = varargin{3};
        end
        out = {doOf(varargin{1}, string(varargin{2}), stated)};
    otherwise
        error('geo:pageStyle:BadCommand', ...
            ['"%s" is not a page-style command. Known: declare, ' ...
             'inForce, of.'], command);
end
varargout = out(1:max(nargout, 1));
end

% ======================================================================
function T = roleTable()
%ROLETABLE  The fractions, and the literals they reproduce.
%   ONE PLACE, and the literals live here rather than in eleven drawing
%   calls - that is the whole point of the row. A fraction is "how far
%   from the page towards the ink"; a literal is what the toolbox drew
%   before this function existed and still draws when nothing is
%   declared.
T = struct( ...
    'ink', struct('Fraction', 1, 'Literal', [0 0 0]), ...
    'grid', struct('Fraction', 0.65, 'Literal', [0.35 0.35 0.35]), ...
    'cursor', struct('Fraction', 0.8, 'Literal', [0.2 0.2 0.2]), ...
    'band', struct('Fraction', 0.08, 'Literal', [0.92 0.92 0.92]), ...
    'page', struct('Fraction', 0, 'Literal', [1 1 1]), ...
    'rail', struct('Fraction', NaN, 'Literal', [0 0 0; 1 1 1]));
end

function [page, ink] = doDeclare(h, page, ink)
%DODECLARE  State the page and the ink, once, for a whole figure.
fig = figureOf(h);
page = mustBeColour(page, "Page");
ink = mustBeColour(ink, "Ink");
prior = stored(fig);
if isempty(page) && isempty(ink) && isempty(prior)
    % A FRONT PASSING ITS EMPTY DEFAULTS MUST CHANGE NOTHING. This is
    % what makes the row opt-in: with no statement there is no entry,
    % and every role falls back to its literal.
    [page, ink] = doInForce(fig);
    return
end
if ~isempty(prior)
    page = agreeing(page, prior.Page, "page");
    ink = agreeing(ink, prior.Ink, "ink");
end
if ~isempty(page)
    fig.Color = page;
end
if isempty(ink)
    ink = inkFor(fig.Color);
end
geo.internal.layout("register", fig, "pageStyle", @(~) []);
geo.internal.layout("setData", fig, "pageStyle", ...
    struct('Page', page, 'Ink', ink));
page = fig.Color;
end

function [page, ink, stated] = doInForce(h)
%DOINFORCE  What this figure is drawing on, and with.
%   THE PAGE IS READ BACK off the figure rather than remembered, so a
%   caller who sets Color directly afterwards is not contradicted by a
%   stale copy (R3: measured, never declared).
fig = figureOf(h);
page = reshape(double(fig.Color), 1, 3);
s = stored(fig);
stated = ~isempty(s);
if stated
    ink = s.Ink;
else
    ink = [0 0 0];
end
end

function c = doOf(h, role, stated)
%DOOF  The colour for one role: obeyed, literal, or mixed - in that order.
T = roleTable();
if ~isfield(T, role)
    error('geo:pageStyle:BadRole', ...
        '"%s" is not a page-style role. Known: %s.', role, ...
        strjoin(string(fieldnames(T)).', ", "));
end
if ~isempty(stated)
    % R5: AN EXPLICIT COLOUR IS OBEYED, whatever the page is. A caller
    % who asked for red gets red on a black page too.
    c = mustBeColour(stated, "Color");
    return
end
[page, ink, isStated] = doInForce(h);
if ~isStated
    c = T.(role).Literal;
    return
end
if role == "rail"
    % THE RAILS ARE INK AND PAGE, in that order: a banded frame is
    % alternating marks and gaps, and on a dark page the gap is dark.
    c = [ink; page];
    return
end
c = page + T.(role).Fraction * (ink - page);
c = min(max(c, 0), 1);
end

% ======================================================================
function ink = inkFor(page)
%INKFOR  Light ink on a dark page, dark ink on a light one.
%   REC. 601 LUMA, threshold 0.5. The weights are the ITU-R BT.601
%   coefficients for luma from gamma-corrected RGB - the same ones
%   MATLAB's own RGB2GRAY uses - so "dark" here means what a reader
%   would call dark rather than what the mean of three channels would.
%
%   SCALED TO INTEGERS, and that is a conditioning repair rather than a
%   flourish. Written as 0.299 R + 0.587 G + 0.114 B < 0.5, a page of
%   exactly mid-grey decides the comparison on double round-off: the
%   three products sum to 0.49999999999999994 and mid-grey took LIGHT
%   ink, on the wrong side of the documented boundary. 299 + 587 + 114
%   is 1000 exactly, every product of a halved channel is exact, and
%   mid-grey therefore lands on 500 exactly - so the rule "below half
%   is dark" is now true at the boundary as well as either side of it.
luma1000 = 299 * page(1) + 587 * page(2) + 114 * page(3);
if luma1000 < 500
    ink = [1 1 1];
else
    ink = [0 0 0];
end
end

function out = agreeing(given, prior, what)
%AGREEING  One statement per figure; a second, different one is refused.
%   REFUSED RATHER THAN RANKED, the same rule GEO.INTERNAL.TIMESCALE
%   applies to a time convention: a figure with two statements of its
%   page would put every mark somewhere plausible and none of them
%   right.
if isempty(given)
    out = prior;
    return
end
if ~isempty(prior) && ~isequal(given, prior)
    error('geo:pageStyle:Conflict', ...
        ['This figure already states its %s as %s and this call says ' ...
         '%s. One page has one %s, and two statements of it cannot ' ...
         'both be honoured, so neither is guessed: state it once, on ' ...
         'whichever call draws first.'], what, mat2str(prior, 4), ...
        mat2str(given, 4), what);
end
out = given;
end

function c = mustBeColour(c, what)
%MUSTBECOLOUR  Empty, or RGB rows in [0 1] - nothing else.
if isempty(c)
    c = [];
    return
end
c = double(c);
if ~ismatrix(c) || size(c, 2) ~= 3 || size(c, 1) < 1 || size(c, 1) > 2 ...
        || any(~isfinite(c(:))) || any(c(:) < 0) || any(c(:) > 1)
    error('geo:pageStyle:BadColour', ...
        ['%s must be one RGB row in [0 1] - or two, for a pair of ' ...
         'rails - and this is %s.'], what, mat2str(size(c)));
end
end

function v = stored(fig)
%STORED  This figure's page entry, or [] when nothing was declared.
v = geo.internal.layout("data", fig, "pageStyle");
end

function fig = figureOf(h)
%FIGUREOF  The figure a handle belongs to, figure or axes.
%   NO isa BRANCH: ANCESTOR returns the object itself when it is
%   already of the type asked for - measured, ancestor(fig, 'figure')
%   is fig - so the branch GEO.INTERNAL.LAYOUT's own copy carries is
%   not needed here, and writing it would have made two owners of one
%   fact (the audit's duplicateLocalFunctions said so on the first run).
if ~isvalid(h)
    error('geo:pageStyle:DeletedHandle', ...
        'The figure or axes given has been deleted, so it has no page.');
end
fig = ancestor(h, 'figure');
end
