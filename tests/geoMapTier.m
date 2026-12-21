function suite = geoMapTier(suite, selector)
%GEOMAPTIER  The points a tier selector names.
%
%   SYNTAX
%     suite = geoMapTier(suite, selector)
%
%   DESCRIPTION
%     "default" is the FAST tier, the one every pull request runs: every
%     correctness point (the six correctness tags), less the points tagged
%     realdata, which read the user's whole products. "realdata", "speed"
%     and "all" run only when started. Any other selector is a substring
%     filter on the test name.
%
%     A point's tier follows from what it protects, not from its time
%     (ci-admin CI_GUIDE D-27, D-077): no correctness point leaves the fast
%     tier because it is slow. The extended tier of D-074, 151 correctness
%     points listed by time, ended with D-077 (3.1.4); the fast tier runs
%     on a pool of workers instead (geoMapRunOnPool).
%
%   INPUTS
%     suite     (1,N) matlab.unittest.Test  the declared points
%     selector  (1,1) string  "default" | "realdata" | "speed" | "all" |
%                             a name substring
%
%   OUTPUTS
%     suite     (1,M) matlab.unittest.Test  the selected points, in order
%
%   ACCURACY
%     Not applicable: no numerical result.
%
%   ERRORS
%     none of its own.
%
%   EXAMPLE
%     s = geoMapTier(matlab.unittest.TestSuite.fromFolder(pwd), "default");
%
%   LIMITATIONS
%     Reads tags only. A correctness point that forgets its category tag
%     is in no tier but "all"; the category coverage judge reports it.
%
%   See also RUNGEOMAPTESTS, GEOMAPRUNONPOOL.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 10-Dec-2026 | Claude Opus 5.5 (Anthropic)

arguments
    suite (1,:) matlab.unittest.Test
    selector (1,1) string
end
correctnessTags = ["contract" "reference" "precision" "robustness" ...
                   "vectorisation" "metamorphic"];
hasTag = @(tags) arrayfun(@(x) any(ismember(tags, string(x.Tags))), suite);
% The two test classes of the common options standard are carried word for
% word from ci-admin and carry no tag; the standard has every runner run
% them whole on every pull request, so the default tier takes them by name.
carried = startsWith(string({suite.Name}), ["tOptionsEngine/" "tOptionsConformance/" ...
    "tLogbook/"]);
switch selector
    case "default"
        suite = suite((hasTag(correctnessTags) | carried) & ~hasTag("realdata"));
    case "realdata"
        suite = suite(hasTag("realdata"));
    case "speed"
        suite = suite(hasTag("speed"));
    case "all"
        % everything
    otherwise
        suite = suite(contains(string({suite.Name}), selector));
end
end
