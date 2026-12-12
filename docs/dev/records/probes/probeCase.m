function s = probeCase(name, fn)
%PROBECASE  One probe case, with the warning it raised part of the result.
%
%   SYNTAX
%     S = PROBECASE(NAME, FN)
%
%   DESCRIPTION
%     Runs one measurement, prints its heading, and returns what it
%     measured - or, where it raised, the identifier and message, which
%     for a probe is an answer and not a failure. A probe exists to find
%     out; a case that errors has found something out.
%
%     THE WARNING IS PART OF THE ANSWER, and that is why it is captured
%     here rather than left to each case. The gate's warning inventory
%     allows exactly one identifier in a clean run, so a mechanism that
%     warns once per figure would fail it - PV-233 met that with
%     MATLAB:print:InvertHardcopyIgnoredFigureColorUsed, which decided
%     the row's design. A probe that did not record warnings would have
%     measured the colour correctly and missed the reason the obvious
%     implementation could not ship.
%
%     IT IS A FILE RATHER THAN A LOCAL because the second probe needed
%     it. The audit's duplicateLocalFunctions check found this runner
%     copied between PV-233's probe and PV-234's and said so, which is
%     exactly what that check is for (F6) - the probes are record
%     artefacts, but they are also code in the tree and they are held to
%     the same rule.
%
%   INPUTS
%     name  (1,1) string         The case's heading, printed verbatim.
%     fn    (1,1) function_handle  Takes nothing, returns a struct of
%                                measurements.
%
%   OUTPUTS
%     s  (1,1) struct  What the case returned, plus:
%          Status      "ok" | "error"
%          Warning     The last warning's identifier, "" if none
%          Identifier  On error only: the refusal's identifier
%          Message     On error only
%
%   ACCURACY
%     Not applicable: it runs a measurement and reports it unchanged.
%
%   ERRORS
%     (none raised) Every refusal from the case is caught and reported;
%     that is the point.
%
%   EXAMPLE
%     R.C1 = probeCase('C1 what the page prints to', @c1_page);
%
%   LIMITATIONS
%     CLOSE ALL FORCE after every case. A probe that left figures behind
%     would measure the next case against them, and the bridge's session
%     outlives the call (see the project's bridge notes).
%
%   See also PV233_PAGE_PROBE, PV234_FILM_PROBE.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 29-Oct-2026 | Claude Opus 5 (Anthropic)

arguments
    name (1,1) string
    fn (1,1) function_handle
end

fprintf('\n--- %s ---\n', name);
lastwarn('');
try
    s = fn();
    s.Status = "ok";
catch err
    s = struct('Status', "error", 'Identifier', string(err.identifier), ...
        'Message', string(err.message));
    fprintf('  ERROR %s\n  %s\n', err.identifier, err.message);
end
[~, wid] = lastwarn;
s.Warning = string(wid);
if ~isempty(wid)
    fprintf('  (case raised warning [%s])\n', wid);
end
close all force
end
