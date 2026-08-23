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
%     for an axes in a figure or in a TILEDLAYOUT, but the panel for an
%     axes in a UIPANEL. Multiplying by the figure size is therefore
%     right in two cases of three and silently wrong in the third -
%     measured [105 63.27 210 126.54] where the truth is
%     [126 75.93 166.5 99.75]. GETPIXELPOSITION walks the container chain
%     and is documented. The one pixel removed below is MATLAB's 1-based
%     pixel origin, so a child at normalized [0 0] answers 0 rather than
%     one pixel; that correction was checked against the arithmetic in
%     the case where the arithmetic is right.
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
%   See also GEO.INTERNAL.PLOTTEDBOX, GEO.INTERNAL.TEXTRECTS, GETPIXELPOSITION.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 23-Aug-2026 | Claude Opus 5 (Anthropic)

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
    rects(k, :) = (px - [1, 1, 0, 0]) * toPoints;
end
end
