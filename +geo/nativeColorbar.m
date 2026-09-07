function H = nativeColorbar(axH, options)
%GEO.NATIVECOLORBAR  MATLAB's own colour bar, with this toolbox's fonts.
%
%   SYNTAX
%     H = GEO.NATIVECOLORBAR(ax)
%     H = GEO.NATIVECOLORBAR(ax, Location = "eastoutside", Label = "m")
%
%   DESCRIPTION
%     Draws MATLAB's own COLORBAR on a map axes and applies the
%     toolbox's label, font and discrete-level settings to it. Nothing
%     else: the bar is MATLAB's object, positioned by MATLAB, and every
%     property MATLAB documents for it applies unchanged.
%
%     WHY IT IS ITS OWN FUNCTION AND NOT A STYLE (D-061). It used to be
%     GEO.COLORBAR's Style = "native", and that was one option name
%     asking two questions: "gmt", "half" and "dual" are LAYOUTS of
%     the toolbox's own bar, while "native" chose a different
%     RENDERER. The consequences were not cosmetic. Half of
%     GEO.COLORBAR's documented return went empty or NaN under it -
%     Strip, Ticks, Reserved, Clearance, Deficit - so its output was
%     not one type and GEO.PANEL's make-room loop could not run against
%     it; the resize path had to except it by name; and once the
%     placement grammar arrived (PV-168) it could honour none of it, so
%     the option would have been granted only when it happened to
%     coincide with what was asked for. That is the silently-ignored
%     option this project refuses elsewhere (PV-185b).
%
%     SPLIT RATHER THAN DELETED, because a MATLAB-rendered bar is worth
%     keeping: it is the reference a reader compares against, it
%     inherits whatever MathWorks does to colorbars next, and it costs
%     nothing here now that it constrains no other contract.
%
%     IT IS NOT REGISTERED WITH THE LAYOUT MANAGER, deliberately.
%     MATLAB positions this bar itself and repositions it on resize,
%     which is the whole reason to want it; registering it would put two
%     managers on one object.
%
%   INPUTS
%     axH  (1,1) matlab.graphics.axis.Axes  An axes with a basemap. Its
%                                           CLim and colormap are what
%                                           the bar reports - this
%                                           function sets neither.
%
%   OPTIONS
%     Location        "southoutside"  Also north/east/westoutside.
%                                     MATLAB's own four; the toolbox's
%                                     placement grammar does not apply
%                                     here, which is the point of the
%                                     split.
%     Label           ""             Text along the bar.
%     DiscreteLevels  NaN            Put ticks on the boundaries of N
%                                    equal blocks instead of MATLAB's
%                                    automatic ones. NaN leaves them
%                                    alone.
%     FontName        ""  Empty: Helvetica.
%     FontSize        []  Empty: derived from the axes by
%                GEO.INTERNAL.TEXTSTYLE (PV-173); a number is obeyed.
%
%   OUTPUTS
%     H  (1,1) struct  Fields:
%                        Bar       (1,1) ColorBar  MATLAB's object.
%                        Location  (1,1) string    As applied.
%                        CLim      (1,2) double    The limits it reports,
%                                                  read from AXH (R2:
%                                                  the answer carries
%                                                  where it came from).
%
%   ACCURACY
%     Not applicable: it sets properties on a MATLAB object and computes
%     no geometry of its own. Where DiscreteLevels is given, the tick
%     positions are LINSPACE over CLim, exact to floating point.
%
%   ERRORS
%     Input geometry:
%       MATLAB:validators:mustBeMember - Location is not one of
%                                        MATLAB's four
%
%   EXAMPLE
%     G = geo.grid(-180:2:180, (-80:2:80).', zeros(81, 181));
%     ax = axes();
%     geo.basemap(G, geo.crs("robinson"), Parent = ax);
%     H = geo.nativeColorbar(ax, Label = "m");
%
%   LIMITATIONS
%     THIS BAR AND GEO.COLORBAR'S ARE TWO DIFFERENT OBJECTS. Calling
%     both on one axes leaves both drawn: this one is not registered
%     with the layout manager, so GEO.COLORBAR cannot find it to
%     replace it, and it would not want to - they are different bars
%     with different owners. Use one.
%
%     It has no caps, no subticks, no dual scale and no anchor: those
%     are GEO.COLORBAR's, and asking for them here would rebuild it.
%
%   See also GEO.COLORBAR, GEO.BASEMAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 30-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    axH (1,1) matlab.graphics.axis.Axes
    options.Location (1,1) string {mustBeMember(options.Location, ...
        ["southoutside" "northoutside" "eastoutside" "westoutside"])} ...
        = "southoutside"
    options.Label (1,1) string = ""
    options.DiscreteLevels (1,1) double = NaN
    % EMPTY (R5, PV-173): size and face resolve through GEO.INTERNAL.TEXTSTYLE
    % from the axes unless the caller names them; a number or a face is obeyed.
    options.FontName string {mustBeScalarOrEmpty} = ""
    options.FontSize double {mustBeScalarOrEmpty, mustBePositive} = []
end

[options.FontSize, options.FontName] = geo.internal.textStyle(axH, "annotation", ...
    FontSize = options.FontSize, FontName = options.FontName);

% UNQUALIFIED ON PURPOSE. Inside a package an unqualified name resolves
% against the PATH and not the package, so this reaches MATLAB's builtin
% and not GEO.COLORBAR - the one place in this toolbox where that rule
% is relied upon rather than guarded against.
cLim = get(axH, 'CLim');
cb = colorbar(axH, char(options.Location));

cb.Label.String = options.Label;
cb.FontName = options.FontName;
cb.FontSize = options.FontSize;
if ~isnan(options.DiscreteLevels)
    cb.Ticks = linspace(cLim(1), cLim(2), round(options.DiscreteLevels) + 1);
end

H = struct('Bar', cb, 'Location', options.Location, 'CLim', cLim);
end
