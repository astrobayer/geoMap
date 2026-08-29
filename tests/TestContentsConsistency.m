classdef TestContentsConsistency < GeoMapTestCase
%TESTCONTENTSCONSISTENCY  Stage F: the catalogue tells the truth.
%
%   DESCRIPTION
%     Contents.m lists every public function with a one-line summary and
%     carries the version the whole project is checked against. Both are
%     facts stated twice - once here and once in the function itself -
%     and this is what stops the second copy drifting.
%
%     WHY EXACT AND NOT "SIMILAR". A summary that paraphrases is a
%     second description of the same thing, which is F6 applied to
%     prose: it drifts, and the drift is invisible because both halves
%     read plausibly. Character-for-character is the only comparison
%     that a human cannot talk themselves past.
%
%   ACCURACY
%     Exact string equality throughout. No tolerance applies to prose.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestContentsConsistency");
%
%   LIMITATIONS
%     It checks that the catalogue matches the code. It cannot check
%     that either is a good description - that is what reading is for.
%
%   See also CONTENTS, GEOMAPAUDIT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 20-Aug-2026 | Claude Opus 5 (Anthropic)

    properties (Constant)
        CoveredFunctions = "geo.version"
    end

    methods (Access = private)

        function s = contentsText(tc)
            p = fullfile(geoMapRoot(), "Contents.m");
            tc.assertTrue(isfile(p), 'Contents.m is the version authority.');
            s = string(splitlines(fileread(p)));
        end

        function [names, summaries] = listedEntries(tc)
            %LISTEDENTRIES  The geo.* rows of the catalogue.
            L = tc.contentsText();
            m = regexp(L, '^%\s+(geo\.[\w.]+)\s+-\s+(.+)$', 'tokens', 'once');
            hit = ~cellfun(@isempty, m);
            m = m(hit);
            names = strings(1, numel(m));
            summaries = strings(1, numel(m));
            for k = 1:numel(m)
                names(k) = string(m{k}{1});
                summaries(k) = strtrim(string(m{k}{2}));
            end
        end

        function h1 = h1Of(~, fn)
            %H1OF  The function's own one-line summary, from its source.
            L = string(splitlines(fileread(which(fn))));
            h1 = regexprep(L(2), '^%\S*\s+', '');
        end

        function names = publicFunctions(~)
            d = dir(fullfile(geoMapRoot(), "+geo", "*.m"));
            names = "geo." + string(erase({d.name}, ".m"));
        end
    end

    % ==================================================================
    methods (Test, TestTags = {'contract'})

        function everyPublicFunctionIsListed(tc)
            listed = tc.listedEntries();
            missing = setdiff(tc.publicFunctions(), listed);
            tc.verifyEmpty(missing, ...
                "public and not in Contents.m: " + strjoin(missing, ", "));
        end

        function noEntryNamesAFunctionThatDoesNotExist(tc)
            listed = tc.listedEntries();
            for fn = listed
                tc.verifyNotEmpty(which(fn), ...
                    fn + " is listed in Contents.m and does not exist");
            end
        end

        function everySummaryIsItsOwnH1CharacterForCharacter(tc)
            % The assertion this file exists for.
            [names, summaries] = tc.listedEntries();
            for k = 1:numel(names)
                tc.verifyEqual(summaries(k), tc.h1Of(names(k)), ...
                    names(k) + ": Contents.m and the function disagree");
            end
        end

        function theVersionLineParses(tc)
            L = tc.contentsText();
            tok = regexp(L, '^%\s*Version\s+(\S+)\s', 'tokens', 'once');
            tok = tok(~cellfun(@isempty, tok));
            tc.verifyNumElements(tok, 1, ...
                'exactly one Version line, or it is not an authority');
            v = string(tok{1}{1});
            tc.verifyTrue(~isempty(regexp(v, '^\d+\.\d+\.\d+', 'once')), ...
                "version " + v + " is not a dotted triple");
        end

        function theLayerGroupingCoversEveryFunction(tc)
            % A catalogue in which a function is listed but under no
            % heading is a catalogue that has stopped describing the
            % architecture.
            L = tc.contentsText();
            headings = find(~cellfun(@isempty, ...
                regexp(L, '^%\s{3}(L\d|Compatibility|Instruments)', 'once')));
            tc.verifyGreaterThanOrEqual(numel(headings), 5, ...
                'the five layers plus compatibility');
            rows = find(~cellfun(@isempty, ...
                regexp(L, '^%\s+geo\.[\w.]+\s+-\s', 'once')));
            tc.verifyGreaterThan(min(rows), min(headings), ...
                'every entry must sit under a heading');
        end

        function theVersionArrivesAsFieldsAndNotAsAString(tc)
            % D-058. The gate compares PATCH, a number, with the
            % declared point count. If this returned only a string the
            % first thing every caller would do is split it, which is
            % the defect that cost a sibling project an entire test
            % report - so the contract asserted here is that the parts
            % arrive AS PARTS.
            v = geo.version();
            tc.verifyTrue(isstruct(v) && isscalar(v));
            tc.verifyEqual(sort(string(fieldnames(v)).'), ...
                sort(["Major" "Minor" "Patch" "Date" "String" "File"]));
            for f = ["Major" "Minor" "Patch"]
                tc.verifyClass(v.(f), 'double', f + " must be a number");
                tc.verifyTrue(isscalar(v.(f)) && mod(v.(f), 1) == 0);
            end
            tc.verifyClass(v.Date, 'string');
            tc.verifyClass(v.String, 'string');
            % The composed form is DERIVED from the parts, not parsed
            % beside them: one authority, two presentations.
            tc.verifyEqual(v.String, ...
                string(v.Major) + "." + string(v.Minor) + "." + string(v.Patch));
            % Metadata travels with the answer (R2): a surprising
            % version names the file it came from.
            tc.verifyTrue(isfile(v.File));
            tc.verifyTrue(endsWith(v.File, "Contents.m"));
        end
    end

    methods (Test, TestTags = {'metamorphic'})

        function twoReadsOfOneAuthorityAgree(tc)
            % Idempotence, and it is not idle: this function REFUSES to
            % memoise, so the second call re-reads and re-parses the
            % file. Two calls disagreeing would mean the parse depends
            % on something other than the file.
            a = geo.version();
            b = geo.version();
            tc.verifyEqual(b, a);
        end
    end

    methods (Test, TestTags = {'robustness'})

        function itFindsItsAuthorityFromAnyWorkingDirectory(tc)
            % PV-115's shape, guarded before it can happen again: a
            % reader that composes its path from the harness or from
            % PWD works in every test and fails in an installed
            % toolbox. GEO.VERSION derives from its OWN location, so
            % the answer must not move when the caller does.
            here = pwd;
            restore = onCleanup(@() cd(here)); %#ok<NASGU>
            expected = geo.version();
            cd(tempdir);
            tc.verifyEqual(geo.version(), expected, ...
                "the version changed with the working directory");
        end
    end
end
