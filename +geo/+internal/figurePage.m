function height = figurePage(figH, options)
%FIGUREPAGE  The one page authority: aspect-derived height, page applied.
%
%   SYNTAX
%     HEIGHT = GEO.INTERNAL.FIGUREPAGE(FIGH, OPTIONS)
%
%   DESCRIPTION
%     Extracted VERBATIM from GEO.EXPORT's pageHeight and applyPage
%     locals (the D-035 extraction pattern, second use, D-036) so that
%     GEO.ANIMATE could size its frames through the SAME machinery a
%     single exported figure uses, instead of growing a second page
%     implementation. OPTIONS carries Width, Height, Units,
%     BackgroundColor exactly as geo.export validated them.
%
%     PV-157, ON A FIGURE, is why the aspect is read the way it is.
%     The old code set figH.Units, read Position and set Units back -
%     and that round trip is NOT the identity: a figure at
%     [583 398 560 337.4462] px came back at its OUTER size
%     [583 646 576 398]. Only the ASPECT is wanted, an aspect is
%     unit-independent, and GETPIXELPOSITION does not touch the figure.
%
%   INPUTS
%     figH     (1,1) figure handle
%     options  (1,1) struct  Width, Height, Units, BackgroundColor.
%
%   OUTPUTS
%     height   (1,1) double  The page height actually applied.
%
%   ACCURACY
%     One floating division for the aspect; no numerical claim of its
%     own. The behaviour is certified end to end through GEO.EXPORT's
%     read-back points (TestE0), which exercised these exact lines
%     before and after the extraction.
%
%   ERRORS
%     None raised here: OPTIONS arrives validated by the caller's
%     arguments block, and a bad handle fails in MATLAB's own setters
%     with MATLAB's own identifiers.
%
%   EXAMPLE
%     % Inside geo.export / geo.animate, after validation:
%     % geo.internal.figurePage(figH, opts);   % page applied, height out
%
%   See also GEO.EXPORT, GEO.ANIMATE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 24-Aug-2026 | Claude Fable 5 (Anthropic)

if ~isempty(options.Height)
    height = options.Height(1);
else
    onScreen = getpixelposition(figH);
    height = options.Width * onScreen(4) / onScreen(3);
end
figH.PaperUnits = char(options.Units);
figH.PaperPositionMode = 'manual';
figH.PaperPosition = [0 0 options.Width height];
figH.PaperSize = [options.Width height];
if ~isempty(options.BackgroundColor)
    figH.Color = options.BackgroundColor;
end
end
