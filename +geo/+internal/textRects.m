function rects = textRects(handles)
%TEXTRECTS  Text extents as rectangles in figure points.
%
%   SYNTAX
%     RECTS = GEO.INTERNAL.TEXTRECTS(HANDLES)
%
%   DESCRIPTION
%     One row per handle, `[x y w h]` in figure points, measured rather
%     than derived. Deleted handles and non-text handles give a row of
%     NaN so the result lines up with the input and a caller never has to
%     track which handles survived.
%
%     WHY MEASURED AND NOT DERIVED, which is the whole reason this
%     function exists. The obvious way to place text against a map is to
%     read the Extent in data units and scale it by the axes limits onto
%     GEO.INTERNAL.PLOTTEDBOX. That was written, shipped and wrong: the
%     plotted box is the rectangle the MAP occupies, GEO.FRAME widens the
%     limits after GEO.GRATICULE has already drawn its labels, and the two
%     rectangles then disagree. Measured on the showcase call, the derived
%     figure said the labels reached 6.9 pt below the map when they
%     reached 44.8 - a factor of six and a half, in the direction that
%     leaves the defect looking mostly fixed. CODING_GUIDE R3: a property
%     is read from the object, never inferred from a convention about how
%     the object was built.
%
%     IT RESTORES WHAT IT CHANGES. Reading an extent in points means
%     setting Units, which mutates the object. Every handle is restored
%     through a cleanup object on every path, including an error one, so
%     a caller cannot leave a figure reconfigured by having measured it.
%
%   INPUTS
%     handles  (1,:) matlab.graphics.Graphics  Text handles, or anything;
%                                              non-text entries give NaN.
%
%   OUTPUTS
%     rects  (N,4) double  [x y w h] per handle, figure points. NaN rows
%                          for handles that are gone or are not text.
%
%   ACCURACY
%     Exact given the extents MATLAB reports. Those are not final until
%     the graphics system has laid the text out, so a caller that has just
%     created the text must let it settle first - GEO.GRATICULE does,
%     immediately before it resolves collisions.
%
%   ERRORS
%     (none raised)
%
%   EXAMPLE
%     r = geo.internal.textRects(labels);
%     overlaps = r(1,1) < r(2,1) + r(2,3) && r(2,1) < r(1,1) + r(1,3);
%
%   LIMITATIONS
%     Rotated text is measured by its axis-aligned bounding box, which
%     over-reports. Nothing in this toolbox rotates a label today.
%
%   See also GEO.INTERNAL.LABELOVERHANG, GEO.GRATICULE, GEO.COLORBAR.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 22-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    handles (1,:) = matlab.graphics.GraphicsPlaceholder.empty
end

% THE SETTLE BELONGS HERE, ONCE, AND NOT IN EACH CALLER. An extent is
% not valid until the graphics system has laid the text out. This
% function's own help said so and named GEO.COLORBAR as a caller that
% lets it settle - and GEO.COLORBAR did not, because the claim was
% written and the DRAWNOW never was. On Windows the extents happened to
% be valid already and the omission was invisible; on the CI runner they
% were not, GEO.INTERNAL.LABELOVERHANG read ~0 points of overhang, and
% the colorbar landed on the longitude label row it was meant to clear -
% 20.4 points of overlap, on the one platform nobody was looking at.
%
% GEO.GRATICULE was calling DRAWNOW itself before its collision pass,
% which is the second definition of one fact (R1). It no longer does.
%
% PLAIN DRAWNOW, NOT `limitrate`. The first attempt used `limitrate`,
% which exists precisely to DROP updates when they come too fast - so it
% is free to do nothing, and here it did: the CI overlap came back at
% 20.389651828325569 points, identical to fifteen digits across the run
% before the change and the run after it. An unchanged measurement is
% the cheapest evidence available that a repair did not take effect, and
% it should be read that way rather than as bad luck.
drawnow

rects = nan(numel(handles), 4);
for k = 1:numel(handles)
    t = handles(k);
    if ~isgraphics(t, 'text')
        continue
    end
    ax = ancestor(t, 'axes');
    if isempty(ax)
        continue
    end
    % PV-157: the AXES' Units are no longer touched. Only the TEXT's
    % are, because a text object is not positioned by a layout manager
    % and an axes inside a TILEDLAYOUT is - setting Units on the latter
    % flushes a pending relayout and leaves it a different size from
    % its siblings. The text extent is relative to the axes either way,
    % so the arithmetic below is unchanged.
    % THE EXTENT IS READ NORMALIZED TO THE AXES, then scaled by the
    % PLOT BOX, so that NOTHING here straddles two units conventions.
    % Reading it in points instead mixes MATLAB's child conversion -
    % which rounds the figure's pixel size to an integer - with this
    % function's unrounded one, and the sum is wrong by up to half a
    % pixel. Measured: 0.042 pt on a world map's label, against a
    % 0.5 pt collision bound.
    %
    % PV-215: THE PLOT BOX, NOT THE POSITION RECTANGLE. Normalized
    % units are relative to the box the axes DRAWS in, and an axes
    % under `axis equal` letterboxes inside the box it was given, so
    % scaling by Position stretched every rectangle this function
    % returned by the letterbox ratio - 1.178 on a world map, which
    % put a label drawn 14 pt inside the map 3 pt outside it. PV-210
    % was filed on that output and refuted by the raster.
    %
    % NOT A RETURN TO THE APPROACH REFUTED ABOVE, which read the
    % extent in DATA units and scaled it by the axes LIMITS. Those
    % limits go stale the moment GEO.FRAME widens them. A normalized
    % extent is computed by MATLAB against whatever limits are
    % current, so there is no second reading of them here to drift.
    priorT = get(t, 'Units');
    restore = onCleanup(@() set(t, 'Units', priorT));
    set(t, 'Units', 'normalized');
    e = get(t, 'Extent');
    ap = geo.internal.plotBoxPoints(ax);
    rects(k, :) = [ap(1) + e(1) * ap(3), ap(2) + e(2) * ap(4), ...
                   e(3) * ap(3), e(4) * ap(4)];
    clear restore
end
end
