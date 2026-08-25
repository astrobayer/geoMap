function out = g6_all()
%G6_ALL  Render the entire G.6 gallery in one command.
%
%   SYNTAX
%     OUT = G6_ALL()
%
%   DESCRIPTION
%     The one-command runner for the acceptance day: every gallery
%     family in sequence, continuing past failures and reporting
%     them at the end - a red figure is a FINDING to read, not a
%     reason to lose the rest of the set.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     out  (1,1) struct  Files (string array) and Failures (table of
%                        name, identifier, message).
%
%   ACCURACY
%     Not applicable: gallery scripts assert nothing numeric.
%
%   ERRORS
%     (none of its own - per-figure failures land in the report)
%
%   EXAMPLE
%     r = g6_all(); disp(r.Failures)
%
%   LIMITATIONS
%     Runtime is dominated by g6_figures(3), the 288-tile matrix.
%
%   See also G6_FIGURES, G6_SWARM, G6_HAWAII, G6_SPLINES, G6_WIGGLES,
%   G6_INSETS, G6_CLIPPING, G6_TASMAN, G6_GREENLAND, G6_SINAI,
%   G6_VECTORS, G6_BASIN, G6_HOVMOLLER, G6_ANIMATE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

jobs = { ...
    "figures_124", @() g6_figures([1 2 4]); ...
    "swarm",       @() g6_swarm("both"); ...
    "hawaii_a",    @() g6_hawaii("a"); ...
    "hawaii_b",    @() g6_hawaii("b"); ...
    "hawaii_pan",  @() g6_hawaii("panel"); ...
    "splines_a",   @() g6_splines("a"); ...
    "splines_pan", @() g6_splines("panel"); ...
    "wiggles",     @() g6_wiggles(); ...
    "insets",      @() g6_insets("both"); ...
    "clipping",    @() g6_clipping(); ...
    "tasman",      @() g6_tasman(); ...
    "greenland",   @() g6_greenland(); ...
    "sinai",       @() g6_sinai(); ...
    "vectors",     @() g6_vectors(); ...
    "basin",       @() g6_basin(); ...
    "hovmoller",   @() g6_hovmoller(); ...
    "animate",     @() g6_animate(); ...
    "figures_3",   @() g6_figures(3)};   % the slow one last

files = strings(1, 0);
fName = strings(0, 1); fId = strings(0, 1); fMsg = strings(0, 1);
for k = 1:size(jobs, 1)
    try
        files = [files, jobs{k, 2}()]; %#ok<AGROW>
    catch ME
        fName(end+1, 1) = jobs{k, 1};                    %#ok<AGROW>
        fId(end+1, 1) = string(ME.identifier);           %#ok<AGROW>
        fMsg(end+1, 1) = string(ME.message);             %#ok<AGROW>
    end
end
out = struct('Files', files, ...
    'Failures', table(fName, fId, fMsg, ...
    'VariableNames', ["name" "identifier" "message"]));
end
