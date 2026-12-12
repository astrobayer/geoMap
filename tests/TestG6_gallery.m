classdef TestG6_gallery < GeoMapTestCase
    %TESTG6_GALLERY  The rot guard for the acceptance gallery.
    %
    %   DESCRIPTION
    %     Gallery scripts age silently: the API moves on and nobody
    %     renders. Two cheap representatives run here and assert only
    %     that FILES APPEAR AND ARE NON-TRIVIAL - no pixel compare
    %     (software OpenGL makes those brittle), just "the gallery
    %     still runs" as a gate. Structural criteria per figure
    %     arrive after the bridge-day verdicts, the PV pattern.
    %
    %   See also G6_ALL, G6_SINAI, G6_SWARM.
    %
    %   -----------------------------------------------------------------
    %   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

    properties (Constant)
        % A scenario suite: it renders gallery scripts, which are not
        % catalogue functions - declared empty so the coverage gate
        % can measure that claim instead of failing to find one.
        CoveredFunctions = strings(1, 0)
    end

    methods (TestClassSetup)
        function galleryOnPath(tc)
            p = fullfile(geoMapDevRoot(), "examples", "gallery");
            addpath(p);
            tc.addTeardown(@() rmpath(p));
        end
    end

    methods (Test, TestTags = {'contract'})

        function theSeriesFigureStillRenders(tc)
            f = g6_sinai();
            tc.addTeardown(@() delete(f));
            tc.assertTrue(isfile(f), "g6_sinai wrote nothing");
            d = dir(f);
            tc.verifyGreaterThan(d.bytes, 20e3, ...
                "a trivial file is a blank figure in disguise");
        end

        function theSingleMapStillRenders(tc)
            f = g6_swarm("single");
            tc.addTeardown(@() delete(f));
            tc.assertTrue(isfile(f), "g6_swarm wrote nothing");
            d = dir(f);
            tc.verifyGreaterThan(d.bytes, 50e3, ...
                "a trivial file is a blank figure in disguise");
        end
    end
end
