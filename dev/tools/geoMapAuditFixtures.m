function fx = geoMapAuditFixtures(action, arg)
%GEOMAPAUDITFIXTURES  Build the fault-injection trees the audit is proved on.
%
%   SYNTAX
%     fx   = GEOMAPAUDITFIXTURES("list")
%     dir  = GEOMAPAUDITFIXTURES("build", name)
%     GEOMAPAUDITFIXTURES("clean", dir)
%
%   DESCRIPTION
%     Every check in GEOMAPAUDIT ships a fixture proving it FIRES on a
%     broken tree and is SILENT on a healthy one. This function is where
%     those trees live, kept apart from the audit itself for one reason
%     worth stating: a fixture built inside the code under test can be
%     built to match the check rather than to match the defect. Here they
%     are written as the defect, in the form it would actually take in a
%     source file.
%
%     The healthy control is not decoration. A check proven only to fire is
%     half a check: it can fire on everything, including correct code, and
%     look exactly as convincing.
%
%     Each fixture is the healthy tree plus ONE mutation, so a finding
%     attributes to one check. Trees are built under TEMPNAME and never
%     inside the repository — a mutator is proved on a scratch copy before
%     it is pointed at the tree (handover 2.9).
%
%   INPUTS
%     action  (1,1) string  "list" | "build" | "clean".
%     arg     (1,1) string  Fixture name for "build", directory for
%                           "clean". Ignored for "list".
%
%   OUTPUTS
%     fx  For "list": (1,:) struct with fields
%           name   (1,1) string  Fixture identifier.
%           check  (1,1) string  The check that must fire on it. "" for
%                                the healthy control, on which nothing may.
%           why    (1,1) string  The defect this reproduces, in one line.
%         For "build": (1,1) string, the directory built.
%         For "clean": [].
%
%   ACCURACY
%     Not a numerical function; it has no oracle and makes no numerical
%     claim. Its correctness criterion is behavioural and is asserted in
%     TestStage03_audit: exactly the named check fires on each fixture, and
%     none fires on the control.
%
%   ERRORS
%     Argument validation:
%       geo:auditFixtures:UnknownFixture  - name not in the register
%       geo:auditFixtures:UnknownAction   - action not one of the three
%       geo:auditFixtures:RefusedToClean  - the directory is not a fixture
%                                           this function built: not under
%                                           the system temporary folder, or
%                                           without the marker file BUILD
%                                           writes (PV-257)
%
%   EXAMPLE
%     fx = geoMapAuditFixtures("list");
%     d  = geoMapAuditFixtures("build", fx(1).name);
%     c  = onCleanup(@() geoMapAuditFixtures("clean", d));
%
%   LIMITATIONS
%     The trees are small and synthetic. A fixture shares the target's
%     failure surface only for the defect it plants; it says nothing about
%     scale, and a check that passes here can still be slow or blind on the
%     real tree. That is why the audit also runs against the repository
%     itself in the same invocation.
%
%   See also GEOMAPAUDIT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)

arguments
    action (1,1) string {mustBeMember(action, ["list" "build" "clean"])}
    arg (1,1) string = ""
end

switch action
    case "list"
        fx = fixtureRegister();
    case "clean"
        % Under the temporary folder is not enough: a clone kept there
        % (as lgdToolbox's sessions keep theirs) is under it too, and
        % refusesToCleanOutsideTemp hands this the repository's root.
        % That deleted a working tree on 07-Dec-2026 (PV-257). Only a
        % folder BUILD made carries the marker.
        tmp = string(tempdir());
        if ~startsWith(arg, tmp) || ~isfolder(arg) || ~isfile(fullfile(arg, markerName()))
            error('geo:auditFixtures:RefusedToClean', ...
                ['Refusing to delete "%s": it is not a fixture this ' ...
                 'function built (under "%s", with %s). A cleanup that ' ...
                 'can reach the working tree is a mutator without a ' ...
                 'scratch copy.'], arg, tmp, markerName());
        end
        rmdir(arg, 's');
        fx = [];
    otherwise
        fx = buildFixture(arg);
end
end

% ======================================================================
function reg = fixtureRegister()
%FIXTUREREGISTER  One row per check, plus the control. The single authority
%   on what the audit is proved against.
r = @(n, c, w) struct('name', string(n), 'check', string(c), ...
                      'why', string(w));
reg = [ ...
    r("healthy", "", ...
      "template-complete tree on which NO check may fire") ...
    r("forbidden", "forbiddenFunctions", ...
      "F1: range() is a Statistics Toolbox function, called at ~15 v1 sites") ...
    r("shadowed", "shadowedBuiltins", ...
      "F11: a variable named clim shadows clim(), forcing deprecated caxis") ...
    r("agrow", "arrayGrowth", ...
      "F13: coastline readers grow arrays in the record loop, O(N^2)") ...
    r("printing", "barePrinting", ...
      "library code that prints bypasses geo.internal.verbosity") ...
    r("identifier", "identifierAgreement", ...
      "an error identifier raised but never documented; the help lies") ...
    r("helptext", "helpTemplate", ...
      "a help block missing ACCURACY: the numerical claim goes unstated") ...
    r("longfunction", "functionLength", ...
      "F8: geoImagesc is 3413 lines; D-003 caps a function at 400") ...
    r("arity", "positionalArity", ...
      "F7: geoNorthArrow takes 15 positional arguments") ...
    r("duplicate", "duplicateLocalFunctions", ...
      "F6: six local functions duplicated across the main plotters") ...
    r("version", "versionAgreement", ...
      "a version string maintained in two places drifts in one of them") ...
    r("exemption", "contractExemption", ...
      "contract exempted for a function that validates its arguments") ...
    r("analyzer", "codeAnalyzer", ...
      "a parse error MATLAB's own reader sees and a text checker does not") ...
    r("analyzerorphan", "codeAnalyzer", ...
      "PV-245: a truncated move left statements after a function's END and one END closing nothing - the parse error this project has actually committed, where the bracket above is one nobody here has written") ...
    r("purity", "orchestrationPurity", ...
      "F8: an L4 front that draws instead of orchestrating - one text()") ...
    r("puritylength", "orchestrationPurity", ...
      "F8 by accretion: a front over the 200-line orchestration budget") ...
    r("staledoc", "documentationSync", ...
      "a shipped manual page describing a help block that has since changed") ...
    r("absorbedoption", "optionsRendered", ...
      "PV-209: an OPTIONS row written with one space after its name is absorbed into the row above; hash and completeness both stay green") ...
    r("escapes", "packageClosure", ...
      "PV-127: +geo calling a tools/ helper - green here, undefined once installed") ...
    r("unitstoggle", "unitsToggleReads", ...
      "PV-157: an axes rectangle read by SETTING Units - the write flushes a pending relayout and the rectangle read back is the stale one; nine copies outlived two sweeps because nothing looked for them") ...
    r("projectioncount", "projectionCount", ...
      "PV-220: a help block stating a number of projections that is not the number there are - the shape PV-219 fixed in ONE file while the same sentence sat wrong in five others, including the authority own first line") ...
    r("projectionguide", "projectionGuide", ...
      "PV-220: the built guide omits a projection. Nothing else can see it: documentationSync hashes help blocks and this page has none, and rebuilding reproduces the omission byte for byte because the prose IS the generator") ...
    ];
end

% ======================================================================
function d = buildFixture(name)
reg = fixtureRegister();
if ~any([reg.name] == name)
    error('geo:auditFixtures:UnknownFixture', ...
        'No fixture named "%s". Known: %s.', name, ...
        strjoin([reg.name], ', '));
end

d = string(tempname());
mkdir(d);
writeText(fullfile(d, markerName()), "built by geoMapAuditFixtures; CLEAN deletes this folder");
mkdir(fullfile(d, '+geo'));
mkdir(fullfile(d, '+geo', '+internal'));
% THE FIXTURE TREE MIRRORS THE REAL ONE, dev/ included. The audit
% resolves EXEMPTIONS.md and HANDOVER.md through GEOMAPDEVROOT
% against the root it is GIVEN, so a fixture laid out the old way
% would leave two checks reading nothing and reporting silence
% (PV-221).
mkdir(fullfile(d, 'dev'));
mkdir(fullfile(d, 'dev', 'tests'));

writeText(fullfile(d, '+geo', 'healthy.m'), healthySource());
writeText(fullfile(d, '+geo', 'frontish.m'), frontSource());
writeText(fullfile(d, '+geo', '+internal', 'log.m'), logSource());
writeText(fullfile(d, 'Contents.m'), contentsSource("2.0.0"));
writeText(fullfile(d, 'README.md'), ...
    "# fixture" + newline + "geoMap **v2.0.0**" + newline);
writeText(fullfile(d, 'dev', 'HANDOVER.md'), ...
    "# fixture handover" + newline);
writeText(fullfile(d, 'dev', 'tests', 'EXEMPTIONS.md'), ...
    exemptionsSource(false));
% THE PROJECTION AUTHORITY AND THE PAGE THAT MUST AGREE WITH IT. Both
% are in the CONTROL tree, not only in the two defect fixtures, so the
% healthy run proves the checks are silent on a correct tree instead of
% merely dormant on one that gives them nothing to read.
mkdir(fullfile(d, 'docs', 'html'));
writeText(fullfile(d, '+geo', '+internal', 'projectionNames.m'), ...
    projectionNamesSource());
writeText(fullfile(d, 'docs', 'html', 'projections.html'), ...
    projectionGuideSource(["aitoff" "briesemeister"]));

switch name
    case "healthy"
        % nothing further: this is the control
    case "forbidden"
        appendToBody(fullfile(d, '+geo', 'healthy.m'), ...
            "y = y + range(x);");
    case "shadowed"
        appendToBody(fullfile(d, '+geo', 'healthy.m'), ...
            "clim = [0 1];" + newline + "y = y * clim(2);");
    case "agrow"
        % A REAL pragma, on a line that carries code. The control tree
        % separately contains a COMMENT naming the same pragma, so this
        % fixture proves the check tells the two apart rather than
        % matching the string wherever it appears.
        appendToBody(fullfile(d, '+geo', 'healthy.m'), ...
            "for k = 1:3" + newline + ...
            "    y(end+1) = k; %#ok<AGROW>" + newline + "end");
    case "printing"
        appendToBody(fullfile(d, '+geo', 'healthy.m'), ...
            "fprintf('scaled %d values\\n', numel(y));");
    case "identifier"
        appendToBody(fullfile(d, '+geo', 'healthy.m'), ...
            "if any(~isfinite(y))" + newline + ...
            "    error('geo:healthy:NotFinite', 'y is not finite.');" + ...
            newline + "end");
    case "helptext"
        stripSection(fullfile(d, '+geo', 'healthy.m'), "ACCURACY");
    case "longfunction"
        appendToBody(fullfile(d, '+geo', 'healthy.m'), ...
            join(repmat("y = y + 0;", 1, 420), newline));
    case "arity"
        writeText(fullfile(d, '+geo', 'wide.m'), wideAritySource());
    case "duplicate"
        writeText(fullfile(d, '+geo', 'twinA.m'), twinSource("twinA"));
        writeText(fullfile(d, '+geo', 'twinB.m'), twinSource("twinB"));
    case "version"
        writeText(fullfile(d, 'README.md'), ...
            "# fixture" + newline + "geoMap **v2.1.0**" + newline);
    case "exemption"
        writeText(fullfile(d, 'dev', 'tests', 'EXEMPTIONS.md'), ...
            exemptionsSource(true));
    case "analyzer"
        % A parse error, not a style warning. This fixture is the one that
        % proves the audit reads something tools/mcheck.py cannot: the
        % unmatched bracket below is invisible to a line-oriented text
        % checker and is an ERROR to MATLAB's Code Analyzer. Its ancestor
        % is real - three stale AGROW pragmas reached a green run because
        % only the Code Analyzer could see them (RECORDS R-004).
        writeText(fullfile(d, '+geo', 'broken.m'), brokenSource());
    case "analyzerorphan"
        % THE PARSE ERROR THIS PROJECT HAS ACTUALLY COMMITTED, in the
        % shape it took. PV-245 moved a local function out of
        % GEO.BASEMAP with an awk that cut at the first column-0 `end` -
        % which closes the if-chain, not the function - leaving the tail
        % of the body at file scope and one `end` with nothing to close.
        % It reached a commit (6076dc6) and 143 points of one subset
        % read MATLAB:m_illegal_reserved_keyword_usage before the second
        % move repaired it. BROKENSOURCE's unmatched bracket is the
        % defect someone imagined; this is the one that shipped, and a
        % check proved only against the imagined one is proved against
        % the wrong thing (the lesson of R-078, and of this batch's own
        % hand-copied rule).
        writeText(fullfile(d, '+geo', 'truncated.m'), orphanEndSource());
    case "purity"
        % ONE primitive, in the form the erosion actually takes: not a
        % rewrite, just a label the front drew itself "for now" because
        % reaching for geo.colorbar felt like more work. Six of those and
        % the front is a plotter; 3413 lines of them and it is F8.
        appendToBody(fullfile(d, '+geo', 'frontish.m'), ...
            "text(0, 0, 'a label the front drew itself');");
    case "unitstoggle"
        % The idiom verbatim, in the shape it kept coming back in: not
        % a clever construction, just the obvious way to ask an axes how
        % big it is. Nothing here is a parse error, nothing is banned,
        % and on an axes with no layout manager it returns the right
        % answer - which is exactly why it survived PV-157's sweep,
        % PV-193's, and PV-173's pass through the very file that held
        % two of the copies.
        appendToBody(fullfile(d, '+geo', 'healthy.m'), ...
            join(["axH = gca;"
                  "set(axH, 'Units', 'points');"
                  "pos = get(axH, 'Position');"
                  "y = y + pos(3);"], newline));
    case "escapes"
        % The defect exactly as it occurred: a helper in tools/, called
        % unqualified from inside the package. Nothing here is a parse
        % error and nothing is stylistically wrong - in a checkout it
        % runs, and that is precisely why it survived eleven checkpoints
        % in geo.cache. It fails only where nobody was looking, on an
        % installed toolbox, which ships +geo and not tools/.
        mkdir(fullfile(d, 'dev', 'tools'));
        writeText(fullfile(d, 'dev', 'tools', 'harnessHelper.m'), ...
            join(["function y = harnessHelper(x)"
                  "%HARNESSHELPER  A harness utility. Not shipped."
                  "y = x;"
                  "end"], newline));
        appendToBody(fullfile(d, '+geo', 'healthy.m'), ...
            "y = harnessHelper(y);");
    case "staledoc"
        % A page that renders, reads well, and describes a help block
        % that no longer exists. Nothing else in the tree is wrong -
        % which is the point: this is the defect that a test suite
        % cannot see, because the page is not code.
        writeText(fullfile(d, 'docs', 'html', 'geo_healthy.html'), ...
            join(["<!DOCTYPE html><html><body><h1>geo.healthy</h1>"
                  "<p>Scale a vector, as a control for the static audit.</p>"
                  "</body></html>"
                  "<!-- helpsha256: " + repmat('a', 1, 64) + " -->"], newline));
        appendToContents(fullfile(d, 'Contents.m'), ...
            "%     geo.healthy  - Scale a vector, as a control for the static audit.");
    case "absorbedoption"
        % The built page for a function whose help wrote Scale with ONE
        % space after the name. The builder took that line as a
        % continuation of the row above, so Scale's text sits INSIDE
        % Other's cell and there is no row for Scale at all. The hash is
        % irrelevant here - documentationSync may fire too - because the
        % defect is in the RENDERING, which no hash sees.
        writeText(fullfile(d, 'docs', 'html', 'geo_healthy.html'), ...
            join(["<!DOCTYPE html><html><body><h1>geo.healthy</h1>"
                  "<h2>Options</h2><table>"
                  "<tr><th>Option</th><th>Default</th><th>Description</th></tr>"
                  "<tr><td><code>Other</code></td><td>(1,1) double</td>"
                  "<td>[1] Something. Scale (1,1) double [2] Multiplier.</td></tr>"
                  "</table></body></html>"
                  "<!-- helpsha256: " + repmat('a', 1, 64) + " -->"], newline));
        appendToContents(fullfile(d, 'Contents.m'), ...
            "%     geo.healthy  - Scale a vector, as a control for the static audit.");
    case "projectioncount"
        % A COUNT IN PROSE, AND NOTHING COMPARES IT TO ANYTHING. The
        % tree holds two projections and the help block says three.
        % That is exactly the shipped defect: geo.crs said sixteen
        % against eighteen, and the authority own H1 line said sixteen
        % against nineteen.
        appendToHelp(fullfile(d, '+geo', 'healthy.m'), ...
            "%     Drawn on any of the three supported projections.");
    case "projectionguide"
        % THE GUIDE OMITS ONE. Rebuilding the manual does not find this
        % and neither does the hash: the page has no help block behind
        % it, so it is stale and self-consistent at the same time.
        writeText(fullfile(d, 'docs', 'html', 'projections.html'), ...
            projectionGuideSource("aitoff"));
    case "puritylength"
        % No forbidden call anywhere - only length. A front can violate
        % the rule without ever naming a primitive, by accumulating
        % orchestration until nothing can be read at once, and the budget
        % is the only thing that catches that shape of the defect.
        appendToBody(fullfile(d, '+geo', 'frontish.m'), ...
            join("y = y + " + string(1:210) + ";", newline));
end
end

% ======================================================================
% Sources. Written out rather than templated: a fixture a reader cannot
% read is a fixture nobody checks.
% ======================================================================
function s = healthySource()
s = join([
"function y = healthy(x, options)"
"%GEO.HEALTHY  Scale a vector, as a control for the static audit."
"%"
"%   SYNTAX"
"%     Y = GEO.HEALTHY(X)"
"%     Y = GEO.HEALTHY(X, Scale = S)"
"%"
"%   DESCRIPTION"
"%     Exists so the audit can be shown to be SILENT on a healthy tree."
"%     A check proven only to fire is half a check."
"%"
"%   INPUTS"
"%     x  (1,:) double  Values to scale."
"%"
"%   OUTPUTS"
"%     y  (1,:) double  Scaled values."
"%"
"%   OPTIONS"
"%     Scale  (1,1) double  [2]  Multiplier."
"%"
"%   ACCURACY"
"%     Exact: one multiplication in double precision. No oracle applies."
"%"
"%   ERRORS"
"%     Input geometry:"
"%       geo:healthy:Empty  - when x is empty"
"%"
"%   EXAMPLE"
"%     y = geo.healthy([1 2 3]);"
"%"
"%   LIMITATIONS"
"%     A fixture. It does nothing useful and is not shipped."
"%"
"%   See also GEOMAPAUDIT."
"%"
"%   ---------------------------------------------------------------------"
"%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)"
""
"arguments"
"    x (1,:) double"
"    options.Scale (1,1) double = 2"
"end"
"% This comment names %#ok<AGROW> deliberately. Prose about a banned"
"% pragma is documentation, not a pragma, and a check that cannot tell"
"% them apart fires on the file explaining why the ban exists - which is"
"% exactly what happened to +geo/splitAntimeridian.m on its first run."
"if isempty(x)"
"    error('geo:healthy:Empty', 'x must not be empty.');"
"end"
"y = x * options.Scale;"
"end"
], newline);
end

function s = frontSource()
%FRONTSOURCE  A healthy L4 front, and the control for CHECKPURITY.
%   It is in the BASE tree, not in one fixture, which makes every fixture
%   a test of the lookbehind: c.text(1) is indexing and geo.healthy() is
%   the whole point of a front, and neither may be read as a primitive.
%   Were the regex written without (?<![\w.]), the control would fail and
%   the check's claims would be void on every run.
s = join([
"function y = frontish(x)"
"%GEO.FRONTISH  A one-call front, as a control for the purity check."
"%"
"%   L4-FRONT"
"%"
"%   SYNTAX"
"%     Y = GEO.FRONTISH(X)"
"%"
"%   DESCRIPTION"
"%     Orchestration only: it calls a public geo.* function and draws"
"%     nothing. Exists so CHECKPURITY can be shown to stay SILENT on a"
"%     front that obeys the rule, which is the half of the proof that"
"%     firing on a defect does not give."
"%"
"%   INPUTS"
"%     x  (1,:) double  Values to pass through."
"%"
"%   OUTPUTS"
"%     y  (1,:) double  Whatever the element returned."
"%"
"%   ACCURACY"
"%     Exact: it adds nothing of its own, which is the property under"
"%     test. No oracle applies."
"%"
"%   ERRORS"
"%     Input geometry:"
"%       geo:frontish:Empty  - when x is empty"
"%"
"%   EXAMPLE"
"%     y = geo.frontish([1 2 3]);"
"%"
"%   LIMITATIONS"
"%     A fixture. It does nothing useful and is not shipped."
"%"
"%   See also GEOMAPAUDIT."
"%"
"%   ---------------------------------------------------------------------"
"%   geoMap v2.0 | 16-Aug-2026 | Claude Opus 5 (Anthropic)"
""
"arguments"
"    x (1,:) double"
"end"
"if isempty(x)"
"    error('geo:frontish:Empty', 'x must not be empty.');"
"end"
"y = geo.healthy(x);"
"cfg.text = numel(y);"
"y = y + cfg.text(1);"
"end"
], newline);
end

function s = logSource()
s = join([
"function log(level, fmt, varargin)"
"%GEO.INTERNAL.LOG  The only place library code is allowed to print."
"%"
"%   SYNTAX"
"%     GEO.INTERNAL.LOG(LEVEL, FMT, ...)"
"%"
"%   DESCRIPTION"
"%     Every diagnostic in the toolbox goes through here, so verbosity is"
"%     one setting rather than a search-and-replace."
"%"
"%   INPUTS"
"%     level  (1,1) double  Verbosity threshold."
"%     fmt    (1,:) char    printf format."
"%"
"%   OUTPUTS"
"%     (none)"
"%"
"%   ACCURACY"
"%     No numerical claim."
"%"
"%   ERRORS"
"%     (none raised)"
"%"
"%   EXAMPLE"
"%     geo.internal.log(1, 'hello');"
"%"
"%   LIMITATIONS"
"%     A fixture stub."
"%"
"%   See also GEOMAPAUDIT."
"%"
"%   ---------------------------------------------------------------------"
"%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)"
""
"arguments"
"    level (1,1) double"
"    fmt (1,:) char"
"end"
"arguments (Repeating)"
"    varargin"
"end"
"if level > 0"
"    fprintf(fmt, varargin{:});"
"end"
"end"
], newline);
end

function s = wideAritySource()
s = join([
"function y = wide(a, b, c, d)"
"%GEO.WIDE  Four positional arguments, which is one too many."
"%"
"%   SYNTAX"
"%     Y = GEO.WIDE(A, B, C, D)"
"%"
"%   DESCRIPTION"
"%     Reproduces F7: v1's geoNorthArrow took fifteen positional"
"%     arguments, so a caller could not tell which one it had got wrong."
"%"
"%   INPUTS"
"%     a  (1,1) double  First."
"%     b  (1,1) double  Second."
"%     c  (1,1) double  Third."
"%     d  (1,1) double  Fourth, the one too many."
"%"
"%   OUTPUTS"
"%     y  (1,1) double  Sum."
"%"
"%   ACCURACY"
"%     Exact."
"%"
"%   ERRORS"
"%     (none raised)"
"%"
"%   EXAMPLE"
"%     y = geo.wide(1, 2, 3, 4);"
"%"
"%   LIMITATIONS"
"%     A fixture."
"%"
"%   See also GEOMAPAUDIT."
"%"
"%   ---------------------------------------------------------------------"
"%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)"
""
"y = a + b + c + d;"
"end"
], newline);
end

function s = twinSource(name)
s = join([
"function y = " + name + "(x)"
"%GEO." + upper(name) + "  Carries a local function duplicated elsewhere."
"%"
"%   SYNTAX"
"%     Y = GEO." + upper(name) + "(X)"
"%"
"%   DESCRIPTION"
"%     Reproduces F6: six local functions duplicated across v1's main"
"%     plotters, so one repair had to be applied five more times."
"%"
"%   INPUTS"
"%     x  (1,:) double  Input."
"%"
"%   OUTPUTS"
"%     y  (1,:) double  Output."
"%"
"%   ACCURACY"
"%     Exact."
"%"
"%   ERRORS"
"%     (none raised)"
"%"
"%   EXAMPLE"
"%     y = geo." + name + "([1 2]);"
"%"
"%   LIMITATIONS"
"%     A fixture."
"%"
"%   See also GEOMAPAUDIT."
"%"
"%   ---------------------------------------------------------------------"
"%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)"
""
"y = localNormalise(x);"
"end"
""
"function v = localNormalise(v)"
"m = max(abs(v));"
"if m > 0"
"    v = v / m;"
"end"
"end"
], newline);
end

function s = brokenSource()
s = join([
"function y = broken(x)"
"%GEO.BROKEN  Carries a parse error only MATLAB's own reader sees."
"%"
"%   SYNTAX"
"%     Y = GEO.BROKEN(X)"
"%"
"%   DESCRIPTION"
"%     The bracket on the assignment below is never closed. A line-"
"%     oriented text checker reads the line and moves on."
"%"
"%   INPUTS"
"%     x  (1,:) double  Input."
"%"
"%   OUTPUTS"
"%     y  (1,:) double  Output."
"%"
"%   ACCURACY"
"%     None; it does not run."
"%"
"%   ERRORS"
"%     (none raised)"
"%"
"%   EXAMPLE"
"%     y = geo.broken([1 2]);"
"%"
"%   LIMITATIONS"
"%     A fixture. It is deliberately unparseable."
"%"
"%   See also GEOMAPAUDIT."
"%"
"%   ---------------------------------------------------------------------"
"%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)"
""
"y = sum(x * 2;"
"end"
], newline);
end

function s = orphanEndSource()
%ORPHANENDSOURCE  The orphan END a truncated move leaves behind.
%   Every line here is valid on its own, the brackets all close, and the
%   file does not parse: the statements after the function's own END sit
%   at file scope and the last END closes nothing. MATLAB raises
%   MATLAB:m_illegal_reserved_keyword_usage on it, PCODE refuses to
%   compile it, and a line-oriented text checker reads all of it and has
%   nothing to say - which is why the fixture is written as the defect
%   rather than as something the check is known to catch.
s = join([
"function y = truncated(x)"
"%GEO.TRUNCATED  Carries the orphan END left by a half-moved rule."
"%"
"%   SYNTAX"
"%     Y = GEO.TRUNCATED(X)"
"%"
"%   DESCRIPTION"
"%     The tail below was cut off from the function it belonged to. It"
"%     reads as code, it is indented like code, and it is outside every"
"%     function in the file."
"%"
"%   INPUTS"
"%     x  (1,:) double  Input."
"%"
"%   OUTPUTS"
"%     y  (1,:) double  Output."
"%"
"%   ACCURACY"
"%     None; it does not run."
"%"
"%   ERRORS"
"%     (none raised)"
"%"
"%   EXAMPLE"
"%     y = geo.truncated([1 2]);"
"%"
"%   LIMITATIONS"
"%     A fixture. It is deliberately unparseable."
"%"
"%   See also GEOMAPAUDIT."
"%"
"%   ---------------------------------------------------------------------"
"%   geoMap v2.0 | 15-Aug-2026 | Claude Opus 5 (Anthropic)"
""
"y = x;"
"end"
""
"if y > 0"
"    % The half of the rule the cut left behind."
"    y = 1;"
"end"
"end"
], newline);
end

function s = projectionNamesSource()
%PROJECTIONNAMESSOURCE  A two-name projection authority for the fixtures.
%   TWO, not nineteen. The check reads the tree it is pointed at, so the
%   fixture states its own truth and the real toolbox count never leaks
%   into a test of the instrument.
s = join([
"function names = projectionNames()"
"%GEO.INTERNAL.PROJECTIONNAMES  The two supported projections, once."
"%"
"%   SYNTAX"
"%     names = GEO.INTERNAL.PROJECTIONNAMES()"
"%"
"%   DESCRIPTION"
"%     The fixture authority on which projections exist."
"%"
"%   INPUTS"
"%     (none)"
"%"
"%   OUTPUTS"
"%     names  (1,:) string  The projection names."
"%"
"%   ACCURACY"
"%     Exact: a name is in the list or it is not."
"%"
"%   ERRORS"
"%     (none raised)"
"%"
"%   EXAMPLE"
"%     names = geo.internal.projectionNames();"
"%"
"%   LIMITATIONS"
"%     A fixture stub."
"%"
"%   See also GEOMAPAUDIT."
"%"
"%   ---------------------------------------------------------------------"
"%   geoMap v2.0 | 08-Sep-2026 | Claude Opus 5 (Anthropic)"
""
"names = [""aitoff"" ""briesemeister""];"
"end"
], newline);
end

function s = projectionGuideSource(named)
%PROJECTIONGUIDESOURCE  A built guide naming exactly the projections given.
rows = "<tr><td><code>" + named(:) + "</code></td><td>a fixture row</td></tr>";
s = join([
"<!DOCTYPE html><html><body><h1>Choosing a projection</h1>"
"<table class=""args"">"
rows
"</table></body></html>"], newline);
end

function s = contentsSource(ver)
s = join([
"% geoMap fixture toolbox"
"% Version " + ver + " 15-Aug-2026"
"%"
"%   healthy  - scale a vector"
], newline);
end

function s = exemptionsSource(withBadRow)
rows = [
"| Function | Category | Reason |"
"|---|---|---|"
"| healthy | speed | A fixture on no hot path. |"
];
if withBadRow
    rows(end+1) = "| healthy | contract | Too expensive to call. |";
end
s = join(["# fixture exemptions"; ""; rows], newline);
end

% ======================================================================
function n = markerName()
%MARKERNAME  The file BUILD writes and CLEAN requires (PV-257).
n = ".geoMapAuditFixture";
end

% ======================================================================
function writeText(p, s)
fid = fopen(p, 'w');
if fid < 0
    error('geo:auditFixtures:WriteFailed', 'Cannot write %s.', p);
end
c = onCleanup(@() fclose(fid));
fwrite(fid, char(s));
end

function appendToContents(p, row)
%APPENDTOCONTENTS  One catalogue row, so the doc check has a subject.
lines = string(splitlines(string(fileread(p))));
writeText(p, join([lines; row], newline));
end

function appendToHelp(p, row)
%APPENDTOHELP  One line into the DESCRIPTION block.
%   Into the help and not the body: a count is a documentation claim, and
%   a fixture that planted it in code would prove the check reads the
%   wrong half of the file.
lines = string(splitlines(string(fileread(p))));
k = find(startsWith(strtrim(lines), "%   INPUTS"), 1);
if isempty(k)
    error('geo:auditFixtures:NoDescription', ...
        'No INPUTS section in %s to insert ahead of.', p);
end
lines = [lines(1:k-1); row; "%"; lines(k:end)];
writeText(p, join(lines, newline));
end

function appendToBody(p, snippet)
%APPENDTOBODY  Insert before the function's final END.
%   Inserting rather than appending matters: text after the closing END is
%   not in the function, so a check that reads function bodies would not
%   see the planted defect and the fixture would silently prove nothing.
lines = string(splitlines(string(fileread(p))));
last = find(strtrim(lines) == "end", 1, 'last');
lines = [lines(1:last-1); string(splitlines(snippet)); lines(last:end)];
writeText(p, join(lines, newline));
end

function stripSection(p, section)
%STRIPSECTION  Delete one help section, leaving the rest well formed.
lines = string(splitlines(string(fileread(p))));
i0 = find(strtrim(lines) == "%   " + section, 1);
if isempty(i0)
    error('geo:auditFixtures:UnknownFixture', ...
        'Section %s not present to strip.', section);
end
% The section ends at the next section HEADER, which is the only thing in
% this block matching "%   " followed by an all-capitals word and nothing
% else. Anchoring on that rather than on a blank line keeps the fixture
% valid if a section ever gains or loses an internal blank.
isHeader = ~cellfun(@isempty, regexp(cellstr(lines), ...
    '^%   [A-Z][A-Z ]*[A-Z]$', 'once'));
nxt = find(isHeader(:) & ((1:numel(lines))' > i0), 1);
if isempty(nxt)
    nxt = numel(lines) + 1;
end
lines(i0:nxt-1) = [];
writeText(p, join(lines, newline));
end
