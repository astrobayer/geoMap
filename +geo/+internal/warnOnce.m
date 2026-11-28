function warnOnce(id, key, message)
%GEO.INTERNAL.WARNONCE  Raise a warning the first time its key is seen.
%
%   SYNTAX
%     GEO.INTERNAL.WARNONCE(ID, KEY, MESSAGE)
%
%   DESCRIPTION
%     A deprecation warning that repeats on every call buries the line
%     that matters: GEO.DATAFOLDER resolves a file for each of ten reader
%     points, and the same "read for one release" sentence ten times is
%     noise a user learns to ignore. This raises ID once per KEY per
%     MATLAB session (the key names WHAT is deprecated - one legacy
%     folder - so a second, different folder still warns).
%
%     The alternative rejected: WARNING('off', ID) after the first one.
%     That changes the user's warning state, outlives the call and hides
%     the SECOND legacy folder, which is a different fact.
%
%   INPUTS
%     id       (1,1) string  the warning identifier
%     key      (1,1) string  what the warning is about, for "once"
%     message  (1,1) string  the text, used verbatim (no format)
%
%   OPTIONS
%     (none). There is deliberately no Reset: a test that re-armed every
%     key would re-arm the ones the runner's banner already raised, and
%     the next reader point would then leak that warning into the
%     suite's inventory. Tests use a key of their own (a scratch folder).
%
%   OUTPUTS
%     (none)
%
%   ACCURACY
%     Not applicable: no numerical claim.
%
%   ERRORS
%     (none)
%
%   EXAMPLE
%     geo.internal.warnOnce("geo:dataFolder:Legacy", "C:\old", ...
%         "read for one release");
%
%   LIMITATIONS
%     "Once" is per session: CLEAR FUNCTIONS forgets the keys and the
%     warning returns, which is the right failure direction.
%
%   See also GEO.DATAFOLDER.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 28-Nov-2026 | Claude Opus 5.5 (Anthropic)

arguments
    id (1,1) string
    key (1,1) string
    message (1,1) string
end

persistent seen
if isempty(seen)
    seen = strings(1, 0);
end
tag = id + "|" + key;
if any(seen == tag)
    return
end
seen = [seen tag];
% The message is passed as an ARGUMENT, not as the format: a Windows path
% holds backslashes, and as a format "\D" would be eaten.
warning(char(id), '%s', message);
end
