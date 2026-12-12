classdef TestF2_docbuild < GeoMapTestCase
%TESTF2_DOCBUILD  Stage F: the manual says what the code says.
%
%   DESCRIPTION
%     The documentation builder parses every public function's help into
%     HTML and reports how much of it it actually rendered. This suite
%     asserts the report, and asserts it against the FILES ON DISK
%     rather than against the builder's own account of itself.
%
%     WHY THAT DISTINCTION IS THE POINT. A reference project parsed
%     argument descriptions into its documentation model for years while
%     the renderer never read the field. Every audit stayed green,
%     because a builder reporting "42 of 42 documented" from its own
%     parse tree is reporting on its parser and not on the manual
%     (handover F1). Completeness here is counted by reading the written
%     page back and looking for each documented name inside a table
%     cell.
%
%   ACCURACY
%     Completeness is a count of strings found in files, so it is exact.
%     100% of documented arguments must be rendered, and there must be
%     no broken cross-reference.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestF2");
%
%   LIMITATIONS
%     It checks that the manual contains what the help contains. It
%     cannot check that either is a good explanation, and nothing
%     automated can. The rendered pages still have to be looked at,
%     which is a release-checklist item and not a test.
%
%   See also BUILD_HELP, CONTENTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 20-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["build_help" "projectionNotes"]
    end

    methods (Access = private)

        function [rep, d] = buildToScratch(tc)
            %BUILDTOSCRATCH  Never into html: a test must not
            %   overwrite the artefact the release ships.
            d = string(tempname());
            mkdir(d);
            tc.addTeardown(@() rmdir(d, 's'));
            rep = build_help(OutDir = d);
        end

        function heads = headingsIn(~, src)
            %HEADINGSIN  The group headings in one file's ERRORS and
            %   WARNINGS blocks: a shallow run ending in a colon with an
            %   entry under it. The colon is judged on the RUN, because
            %   geo.wrapLongitude's heading wraps onto a second line.
            L = string(readlines(src));
            heads = strings(1, 0);
            starts = find(strtrim(L) == "%   ERRORS" | ...
                strtrim(L) == "%   WARNINGS");
            for a = starts(:).'
                nxt = find(~cellfun(@isempty, ...
                    regexp(L, '^%   [A-Z]', 'once')));
                nxt = nxt(nxt > a);
                if isempty(nxt), b = numel(L); else, b = nxt(1) - 1; end
                pend = strings(1, 0);
                for k = a + 1:b
                    body = extractAfter(L(k), 1);
                    t = strtrim(body);
                    isEntry = ~isempty(regexp(body, ...
                        '^\s+\S+:\S+\s*-\s*', 'once'));
                    if isEntry
                        if ~isempty(pend)
                            cut = find(endsWith(pend, "."), 1, 'last');
                            if ~isempty(cut) && cut < numel(pend)
                                pend = pend(cut + 1:end);
                            end
                            run = strjoin(pend, " ");
                            if endsWith(run, ":")
                                heads(end + 1) = run; %#ok<AGROW>
                            end
                            pend = strings(1, 0);
                        end
                    elseif strlength(t) == 0
                        pend = strings(1, 0);
                    else
                        lead = strlength(regexp(body, '^\s*', 'match', 'once'));
                        if lead < 7
                            pend(end + 1) = t; %#ok<AGROW>
                        end
                    end
                end
            end
        end
    end

    methods (Static, Access = private)

        function writeBack(page, text)
            %WRITEBACK  Put a fault-injected file back as it was.
            fid = fopen(page, 'w');
            fwrite(fid, text);
            fclose(fid);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})
        function theNotesNameEveryProjectionAndNoOther(tc)
            % PV-223. The projection guide and the PDF manual read ONE
            % table, and it is held to the authority in BOTH directions:
            % a projection with no row, and a row naming something that
            % is not a projection, are the two ways a catalogue goes
            % wrong and only one of them is obvious.
            T = projectionNotes();
            have = geo.internal.projectionNames();
            tc.verifyEqual(sort(T(:, 1).'), sort(have), ...
                "the notes and the projection register disagree");
            tc.verifyEqual(T(:, 1).', have, ...
                "the notes are not in the authority's order");
            tc.verifyTrue(all(ismember(T(:, 2), ...
                ["equal-area" "conformal" "compromise" "neither"])), ...
                "a distortion column that is none of the four kinds");
            tc.verifyTrue(all(strlength(T(:, 3)) > 0), ...
                "a projection with no note");
        end

        function theHelpDumpIsTheSameParseAsThePages(tc)
            % PV-223. The PDF manual is built from a JSON dump rather
            % than from a second parser, so this asserts the dump
            % carries every catalogued function and that its sections
            % are the ones the help template requires. If it drifted,
            % the manual would describe a different toolbox from the
            % HTML pages while both looked freshly generated.
            d = string(tempname());
            tc.addTeardown(@() rmdir(d, 's'));
            f = fullfile(d, "help.json");
            build_help(OutDir = fullfile(d, "html"), Dump = f);
            tc.verifyTrue(isfile(f), "Dump wrote nothing");

            dump = jsondecode(fileread(f));
            names = string(arrayfun(@(x) string(x.name), ...
                dump.functions, UniformOutput = false));
            L = string(splitlines(fileread( ...
                fullfile(geoMapRoot(), "Contents.m"))));
            rows = regexp(L, '^%\s+(geo\.[\w.]+)\s+-\s', 'tokens', 'once');
            rows = rows(~cellfun(@isempty, rows));
            catalogued = string(cellfun(@(c) c{1}, rows, ...
                UniformOutput = false)).';
            tc.verifyEqual(sort(names.'), sort(catalogued), ...
                "the dump and the catalogue name different functions");

            % ACCURACY is the section this project never lets be
            % missing, so it is the one worth asserting on every entry.
            for k = 1:numel(dump.functions)
                tc.verifyTrue(isfield(dump.functions(k).sections, ...
                    'ACCURACY'), ...
                    "no ACCURACY in the dump for " + ...
                    string(dump.functions(k).name));
            end
        end

        function anEmptyDumpWritesNothing(tc)
            % R5's idiom: the empty default is distinguishable from a
            % choice. Not asking for a dump must not leave a file
            % somewhere, and must not change what the pages contain.
            d = string(tempname());
            tc.addTeardown(@() rmdir(d, 's'));
            build_help(OutDir = fullfile(d, "html"));
            tc.verifyEmpty(dir(fullfile(d, "*.json")), ...
                "a dump was written without being asked for");
        end


        function aPageIsWrittenForEveryCatalogueEntry(tc)
            [rep, d] = tc.buildToScratch();
            L = string(splitlines(fileread(fullfile(geoMapRoot(), "Contents.m"))));
            listed = regexp(L, '^%\s+(geo\.[\w.]+)\s+-\s', 'tokens', 'once');
            listed = listed(~cellfun(@isempty, listed));
            tc.verifyEqual(rep.Functions, numel(listed), ...
                'one page per catalogue entry, no more and no fewer');
            for k = 1:numel(listed)
                page = fullfile(d, replace(string(listed{k}{1}), ".", "_") + ".html");
                tc.verifyTrue(isfile(page), "no page for " + string(listed{k}{1}));
            end
        end

        function theIndexAndTheTocAreWrittenTogether(tc)
            [~, d] = tc.buildToScratch();
            for f = ["index.html" "projections.html" "grace_workflow.html" ...
                     "helptoc.xml"]
                tc.verifyTrue(isfile(fullfile(d, f)), "missing " + f);
            end
            % Both come from Contents.m, so neither can name a function
            % the other does not.
            idx = string(fileread(fullfile(d, "index.html")));
            toc = string(fileread(fullfile(d, "helptoc.xml")));
            names = unique(string(regexp(idx, 'geo\.[\w.]+', 'match')));
            for n = names
                tc.verifyTrue(contains(toc, n), ...
                    n + " is in the index and not in the toc");
            end
        end

        function theProjectionGuideStatesTheSphericalCaveat(tc)
            % The single most important sentence in the manual: this is
            % a visualisation tool and the model is a sphere. A guide
            % that omitted it would invite someone to survey with it.
            [~, d] = tc.buildToScratch();
            guide = string(fileread(fullfile(d, "projections.html")));
            tc.verifyTrue(contains(guide, "SPHERE"), ...
                'the guide must say the model is spherical');
            tc.verifyTrue(contains(guide, "0.3%"), ...
                'and state the size of the resulting error');
            tc.verifyTrue(contains(guide, "not a survey tool"), ...
                'and say plainly what it is not for');
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'reference'})

        function everyDocumentedArgumentIsRenderedInTheArtefact(tc)
            % Counted in the written HTML, not in the parse tree.
            rep = tc.buildToScratch();
            tc.verifyGreaterThan(rep.ArgsDocumented, 300, ...
                'a completeness ratio over a handful of arguments proves nothing');
            tc.verifyAndRecord(1 - rep.Completeness, 0, ...
                "documented arguments missing from the rendered pages", ...
                "fraction");
        end

        function everyGroupHeadingSurvivesIntoTheArtefact(tc)
            % PV-192. The renderer had ONE bucket for anything that was
            % not an identifier line: append it to the entry above, or
            % drop it when there was no entry above. Where a heading came
            % first it VANISHED - geo.hillshade's *Input geometry:* was
            % absent from its page entirely. Where it followed an entry
            % it was ABSORBED, and geo_splitTracks shipped the sentence
            % *fewer than two samples remain after applying Region
            % WARNINGS*. 52 headings across the package were in one of
            % those two states, so the guide's *group by cause* was
            % asked for everywhere and delivered nowhere.
            %
            % NOTHING COULD SEE IT. documentationSync compares a HASH, so
            % it proves the page matches the help it was built from and
            % says nothing about whether the rendering is right. This is
            % the round trip that was missing: read the headings out of
            % the SOURCE, then require each one in the BUILT page.
            %
            % It shares the source-side rule with the generator, which is
            % a real limitation and is why the next point exists: that
            % one needs no shared rule at all.
            [~, d] = tc.buildToScratch();
            files = dir(fullfile(geoMapRoot(), "+geo", "*.m"));
            checked = 0;
            missing = strings(1, 0);
            for fn = string({files.name})
                short = extractBefore(fn, strlength(fn) - 1);
                src = fullfile(geoMapRoot(), "+geo", fn);
                if ~isfile(src)
                    continue
                end
                heads = tc.headingsIn(src);
                if isempty(heads)
                    continue
                end
                page = fullfile(d, "geo_" + short + ".html");
                tc.assertTrue(isfile(page), "no page for " + short);
                html = string(fileread(page));
                for h = heads
                    checked = checked + 1;
                    if ~contains(html, "errgroup"">" + h + "</p>")
                        missing(end + 1) = short + " / " + h; %#ok<AGROW>
                    end
                end
            end
            % The premise: there ARE headings to check. A rule that
            % matched nothing would pass in silence, which is the
            % failure this row is about.
            tc.assertGreaterThan(checked, 40, ...
                "fewer headings found than the package carries; the " + ...
                "premise for this check is not built");
            tc.verifyEmpty(missing, sprintf( ...
                "%d of %d group heading(s) did not reach the page: %s", ...
                numel(missing), checked, strjoin(["(none)" missing], ", ")));
        end

        function noEntryAbsorbedTheHeadingBelowIt(tc)
            % The other half of PV-192, and it needs NO rule shared with
            % the generator: whatever a description says, it cannot end
            % with a section name. That is the signature absorption
            % leaves - geo_splitTracks' *...after applying Region
            % WARNINGS* - and it is checkable from the artefact alone.
            [~, d] = tc.buildToScratch();
            pages = dir(fullfile(d, "*.html"));
            sections = ["SYNTAX" "DESCRIPTION" "INPUTS" "OPTIONS" ...
                "OUTPUTS" "ACCURACY" "ERRORS" "WARNINGS" "EXAMPLE" ...
                "LIMITATIONS"];
            bad = strings(1, 0);
            for p = string({pages.name})
                html = string(fileread(fullfile(d, p)));
                dd = regexp(html, '<dd>(.*?)</dd>', 'tokens');
                for k = 1:numel(dd)
                    body = strtrim(string(dd{k}{1}));
                    for s = sections
                        if endsWith(body, s)
                            bad(end + 1) = p + ": ..." + ...
                                extractAfter(body, max(0, strlength(body) - 48)); %#ok<AGROW>
                        end
                    end
                end
            end
            tc.verifyEmpty(bad, sprintf( ...
                "%d description(s) end in a section name, which is what " + ...
                "an absorbed heading looks like: %s", numel(bad), ...
                strjoin(["(none)" bad], " | ")));
        end

        function thereAreNoBrokenCrossReferences(tc)
            rep = tc.buildToScratch();
            tc.verifyAndRecord(numel(rep.BrokenLinks), 0, ...
                "See-also targets resolving to no page and no function", ...
                "links");
        end

        function everySectionTheParserNeedsIsPresent(tc)
            rep = tc.buildToScratch();
            tc.verifyEmpty(rep.MissingSections, ...
                "help blocks missing a required header: " + ...
                strjoin(rep.MissingSections, ", "));
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'robustness'})

        function everyExampleInTheManualParses(tc)
            % An example that does not parse is documentation that will
            % be pasted into a session and fail there.
            rep = tc.buildToScratch();
            tc.verifyEmpty(rep.BadExamples, ...
                "examples that do not parse: " + ...
                strjoin(rep.BadExamples, ", "));
        end

        function theCompletenessCounterDiscriminates(tc)
            % HALF A CHECK IS ONE THAT ONLY EVER PASSES. The counter
            % looks for a documented name inside a table cell of the
            % written page; if that predicate matched anything, 100%
            % would be meaningless. So it is exercised both ways on a
            % real artefact: a name that IS documented must be found,
            % and one that is not must not.
            %
            % Stated limitation: this proves the PREDICATE
            % discriminates, not that the whole pipeline fails when a
            % renderer drops a field. Doing that properly needs the
            % builder to accept an alternative input tree, which it does
            % not, and inventing a weaker claim would be worse than
            % naming the gap.
            [~, d] = tc.buildToScratch();
            page = string(fileread(fullfile(d, "geo_title.html")));
            tc.verifyTrue(contains(page, "<td><code>Gap</code>"), ...
                'a documented option must appear as a table cell');
            tc.verifyFalse(contains(page, "<td><code>NoSuchOption</code>"), ...
                'and a name that is not documented must not');
        end

        function theSyncGateCatchesAStalePage(tc)
            % A DOCUMENTATION PAGE DOES NOT ROT LOUDLY. It was correct
            % when built, it still renders, it still reads well, and it
            % describes a function that has since changed. No test
            % suite notices, because the page is not code and the help
            % is not executed.
            %
            % So each page carries the SHA-256 of the help block it was
            % built from, and the audit recomputes it. Proved here by
            % corrupting one page and putting it back: a check never
            % seen to fire is not a check.
            page = fullfile(geoMapRoot(), "html", "geo_title.html");
            if ~isfile(page)
                tc.filterBecause("geo:filter:manualNotBuilt", ...
                    ['html has not been built in this tree, so ' ...
                     'there is nothing to be stale.']);
            end
            orig = fileread(page);
            restore = onCleanup(@() TestF2_docbuild.writeBack(page, orig)); %#ok<NASGU>

            [okBefore, ~] = geoMapAudit(geoMapRoot(), Verbose = false, SelfTest = false);
            tc.verifyTrue(okBefore, 'the tree must be clean before it is broken');

            fid = fopen(page, 'w');
            fwrite(fid, strrep(orig, 'helpsha256: ', 'helpsha256: ff'));
            fclose(fid);
            [okAfter, found] = geoMapAudit(geoMapRoot(), Verbose = false, SelfTest = false);
            tc.verifyFalse(okAfter, 'a stale page must fail the audit');
            tc.verifyTrue(any([found.check] == "documentationSync"), ...
                'and must fail it as a documentation finding');
        end

        function theGettingStartedGuideParses(tc)
            % It is published as the toolbox's front door. One that does
            % not parse is a front door that does not open. Read from examples/
            % by its path: the gate does not put examples/ on the path (D-079).
            guide = fullfile(geoMapRoot(), 'examples', 'GettingStarted.m');
            tc.assertTrue(isfile(guide), 'examples/GettingStarted.m is missing');
            issues = checkcode(guide, '-struct');
            bad = issues(contains(lower(string({issues.message})), ...
                ["parse error" "unbalanced" "invalid"]));
            tc.verifyEmpty(bad, ...
                "GettingStarted.m does not parse: " + ...
                strjoin(string({bad.message}), "; "));
        end

        function buildingIntoAMissingFolderCreatesIt(tc)
            d = fullfile(string(tempname()), "nested", "out");
            tc.addTeardown(@() rmdir(fileparts(fileparts(d)), 's'));
            rep = build_help(OutDir = d);
            tc.verifyTrue(isfolder(d));
            tc.verifyGreaterThan(rep.Functions, 0);
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'metamorphic'})

        function buildingTwiceGivesTheSameBytes(tc)
            % A manual that differs between builds cannot be reviewed:
            % every rebuild would show a diff nobody wrote.
            [~, a] = tc.buildToScratch();
            [~, b] = tc.buildToScratch();
            files = dir(fullfile(a, "*.html"));
            for k = 1:numel(files)
                x = fileread(fullfile(a, files(k).name));
                y = fileread(fullfile(b, files(k).name));
                tc.verifyEqual(y, x, files(k).name + " differs between builds");
            end
        end
    end
end
