function rects = axesRectPoints(handles)
%GEO.INTERNAL.AXESRECTPOINTS  Axes rectangles in figure points, read without moving them.
%
%   SYNTAX
%     RECTS = GEO.INTERNAL.AXESRECTPOINTS(AX)
%     RECTS = GEO.INTERNAL.AXESRECTPOINTS([AX1 AX2 ...])
%
%   DESCRIPTION
%     One row per handle, `[x y w h]` in figure points with a lower-left
%     origin - the same quantity `set(AX,'Units','points'); AX.Position`
%     returns, obtained WITHOUT setting anything on the axes.
%
%     WHY THE OBVIOUS WAY IS WRONG, and this is PV-157. Seven places in
%     this toolbox needed an axes rectangle in points and each wrote the
%     same four lines: save Units, set 'points', read Position, put Units
%     back. That read looks free and is not. Setting Units on an axes
%     managed by a TILEDLAYOUT forces the layout to flush a relayout it
%     had pending; the axes being read keeps the PRE-flush rectangle
%     while its siblings get the POST-flush one, and the difference is
%     PERMANENT - a later non-mutating read still shows it, and so does
%     the rendered figure.
%
%     MEASURED, because the shape of this defect defeated four earlier
%     diagnoses and was twice called non-deterministic. On a three-map
%     GEO.PANEL: read with GETPIXELPOSITION, the tiles diverged 0 times
%     in 8; read through the Units toggle, 7 times in 12 - and REVERSING
%     THE READ ORDER moved the divergence to the last tile, 8 times in
%     12. The odd tile is the first one READ, never the first one DRAWN.
%     That is why "the layout gives the first tile a different Position"
%     was the symptom and not the cause. Bad tile 62.214 pt against
%     52.679 for its siblings, on a 0.02 relative bound.
%
%     WHY GETPIXELPOSITION AND NOT ARITHMETIC. An axes Position in
%     normalized units is relative to its REFERENCE CONTAINER: the figure
%     for an axes in a figure, the panel for an axes in a UIPANEL.
%     Multiplying by the figure size is therefore silently wrong in the
%     second case - measured [105 63.27 210 126.54] where the truth is
%     [126 75.93 166.5 99.75]. GETPIXELPOSITION walks the container chain
%     and is documented. The one pixel removed below is MATLAB's 1-based
%     pixel origin, so a child at normalized [0 0] answers 0 rather than
%     one pixel; that correction was checked against the arithmetic in
%     the case where the arithmetic is right.
%
%     EXCEPT UNDER A TILEDLAYOUT, WHICH GETPIXELPOSITION DOES NOT WALK
%     (PV-211). This help used to say the reference container of a tiled
%     axes is the figure. It is not: it is the layout's OWN OuterPosition
%     box, and GETPIXELPOSITION(ax, true) ignores that box - it returns
%     the axes' fraction of the layout multiplied by the FIGURE. The two
%     coincide only while the layout fills the page, which is why every
%     panel read correctly until PV-203 put the layout on a fraction to
%     seat a shared bar. Measured on a 600 x 400 pt figure, one axes,
%     layout OuterPosition [0 0.25 1 0.75]: GETPIXELPOSITION reads
%     y = 19.0 pt, the rendered axes box starts at y = 113.6 pt, and the
%     layout-composed value is 114.25 - the same to a pixel, with and
%     without a window. On the five-tile Greenland panel the error was
%     the whole strip: tiles read 41.7 pt below where they were drawn,
%     the label overhang the shared bar clears read 18.9 pt where the
%     render shows 6.8, and the bar was placed on those numbers. So for
%     an axes whose Parent is a TiledChartLayout the rectangle is
%     COMPOSED here: the layout's OuterPosition, itself placed in its
%     container through GETPIXELPOSITION, then the axes' fraction of it.
%     The "not refreshed after a layout change" note that
%     PANELSHAREDBAR carried was this defect seen from outside; nothing
%     was stale.
%
%     IT IS DELIBERATELY NOT THE PLOTTED BOX. Under `axis equal` the map
%     fills only part of its axes. GEO.INTERNAL.PLOTTEDBOX owns that
%     correction and calls this function for the rectangle it letterboxes
%     inside - one authority, and no second copy of either rule (F6).
%
%   INPUTS
%     handles  (1,:) matlab.graphics.axis.Axes  Axes handles. Their
%                    Units, and every other property, are left exactly as
%                    they were found. A deleted handle gives a NaN row so
%                    the result still lines up with the input.
%
%   OUTPUTS
%     rects  (N,4) double  [x y w h] per handle, in FIGURE POINTS,
%                          relative to the figure and not to the handle's
%                          own parent. NaN rows for deleted handles.
%
%   ACCURACY
%     Agrees with MATLAB's own units conversion (oracle O21) to within
%     HALF A DEVICE PIXEL, and the residual is understood rather than
%     tolerated. MATLAB converts a CHILD's units against the figure's
%     pixel size ROUNDED TO AN INTEGER, while GETPIXELPOSITION and the
%     figure's own points conversion use the unrounded value. Measured
%     on four figure heights: 337.4462 -> 337, 300.6 -> 301,
%     300.4 -> 300, 401.5 -> 401 - so the rule is round-half-DOWN, not
%     round-to-nearest. A normalized position is at most 1, so the two
%     conventions can differ by at most 0.5 px, which is 0.375 pt at 96
%     dpi. That is the bound the reference test asserts, and it is a
%     derivation rather than a number chosen to pass.
%
%     THE ROUNDING RULE IS DELIBERATELY NOT IMPLEMENTED HERE. Inferring
%     an undocumented MATLAB internal from four samples and freezing it
%     into library code is a guess that would rot silently at the next
%     release; the alternative, creating a scratch axes to measure the
%     child convention, costs an object creation on every layout pass.
%     The half-pixel is accepted instead, and its blast radius is
%     bounded: every geoMap reader now goes through THIS function, so
%     no comparison in the toolbox straddles the two conventions.
%
%     Correct where the naive arithmetic is not, as under UIPANEL above,
%     which is oracle O22's composition invariant.
%
%   ERRORS
%     Input:
%       MATLAB:validators:mustBeA - a handle that is not an axes, raised
%                                   by the arguments block
%
%   EXAMPLE
%     rects = geo.internal.axesRectPoints(H.Axes);
%     widthsPt = rects(:, 3);
%
%   LIMITATIONS
%     Points, not pixels, and the conversion uses the ROOT's
%     ScreenPixelsPerInch. On a multi-monitor setup with mixed scaling
%     MATLAB reports one figure-independent value, so this function is
%     exactly as right as every other points measurement in the session
%     and no more.
%
%     It reports where the AXES is, not where the layout will put it once
%     it has settled. A caller measuring during construction gets the
%     geometry as it stands, which is the honest answer; letting the
%     layout settle first is the caller's decision and GEO.GRATICULE
%     makes it explicitly.
%
%     The tiled composition reads the axes' and the layout's normalized
%     positions, which is what both carry unless a caller has set their
%     Units to something else; an axes or a layout in other units falls
%     back to GETPIXELPOSITION and inherits its defect above. A layout
%     nested in a layout is composed one level: the outer layout is
%     placed by GETPIXELPOSITION, which has the same blind spot for it.
%     Neither shape exists in this toolbox, and both are said here
%     rather than handled by guesswork.
%
%   See also GEO.INTERNAL.PLOTTEDBOX, GEO.INTERNAL.TEXTRECTS, GETPIXELPOSITION.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Sep-2026 | Claude Fable 5.1 (Anthropic)

arguments
    handles (1,:) matlab.graphics.axis.Axes
end

% NOT CACHED. ScreenPixelsPerInch changes when a window moves between
% monitors of different scaling, and a stale value would be wrong in
% exactly the place this function exists to be right: cache a fact that
% cannot change during a run, not one that can.
toPoints = 72 / get(groot, 'ScreenPixelsPerInch');

rects = nan(numel(handles), 4);
for k = 1:numel(handles)
    if ~isvalid(handles(k))
        continue
    end
    % RELATIVE TO THE FIGURE - that is what "figure points" means and
    % what every caller here anchors against. The second argument is
    % what makes it the figure rather than the immediate parent, and it
    % is the whole reason this is not a multiply by the figure size.
    px = getpixelposition(handles(k), true);
    if isa(handles(k).Parent, 'matlab.graphics.layout.TiledChartLayout')
        px = tiledPixels(handles(k), px);
    end
    rects(k, :) = (px - [1, 1, 0, 0]) * toPoints;
end
end

% ======================================================================
function px = tiledPixels(axH, fallback)
%TILEDPIXELS  An axes' pixel rectangle composed through its layout (PV-211).
%   The axes' normalized Position is a fraction of the layout's
%   OuterPosition box, and the layout's normalized OuterPosition is a
%   fraction of ITS container, which GETPIXELPOSITION does place. Both
%   reads are non-mutating: normalized is what the two carry, and the
%   fallback keeps the old answer for any other Units rather than
%   toggling them, which is the defect this whole function replaces.
tl = axH.Parent;
if axH.Units ~= "normalized" || tl.Units ~= "normalized"
    px = fallback;
    return
end
if isa(tl.Parent, 'matlab.ui.Figure')
    base = getpixelposition(tl.Parent);
    base(1:2) = 1;                      % the figure's own 1-based origin
else
    base = getpixelposition(tl.Parent, true);
end
o = tl.OuterPosition;
box = [base(1) + o(1) * base(3), base(2) + o(2) * base(4), ...
       o(3) * base(3), o(4) * base(4)];
p = axH.Position;
px = [box(1) + p(1) * box(3), box(2) + p(2) * box(4), ...
      p(3) * box(3), p(4) * box(4)];
end
