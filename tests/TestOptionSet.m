classdef TestOptionSet < GeoMapTestCase
%TESTOPTIONSET  The options front geo.optionSet and the entry of one function.
%
%   DESCRIPTION
%     geo.optionSet is the single point of access to the options of every
%     geoMap function (ci-admin's options standard, R3). The engine behind
%     it is carried from ci-admin and tested there and by tOptionsEngine;
%     this suite asks only what is geoMap's: that the front lists the
%     targets, refuses what it does not know with geoMap's prefix, and that
%     a function takes the struct it returns exactly as it takes the pairs.
%
%   ACCURACY
%     Exact: identifiers, names and hashes are compared for equality.
%
%   ERRORS
%     (none raised; this is a test class)
%
%   EXAMPLE
%     rungeoMapTests("TestOptionSet");
%
%   LIMITATIONS
%     The schema rows themselves are judged by each function's own suite,
%     which calls the function with the options it documents.
%
%   See also geo.optionSet, tOptionsEngine, tOptionsConformance.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 18-Dec-2026 | Claude Opus 5.5 (Anthropic)

    properties (Constant)
        CoveredFunctions = "geo.optionSet"
    end

    methods (Test, TestTags = {'contract'})

        function listsOneTargetPerConvertedFunction(tc)
            targets = geo.optionSet();
            tc.verifyClass(targets, "string");
            tc.verifyTrue(all(ismember(["hillshade" "map" "niceTicks"], targets)), ...
                "the targets carry the names of their functions");
        end

        function refusesAnUnknownTarget(tc)
            tc.verifyError(@() geo.optionSet("noSuchFunction"), ...
                "geo:options:unknownTarget");
        end

        function aStructGivesWhatThePairsGive(tc)
            lon = linspace(5, 15, 8);
            lat = linspace(45, 55, 8);
            z = 100 * peaks(8);
            o = geo.optionSet("hillshade", Azimuth = 300);
            tc.verifyEqual(geo.hillshade(lon, lat, z, o), ...
                           geo.hillshade(lon, lat, z, Azimuth = 300));
        end

    end

    methods (Test, TestTags = {'robustness'})

        function refusesAnUnknownNameWithTheNearest(tc)
            try
                geo.optionSet("hillshade", Azimut = 300);
                tc.verifyFail("an unknown name must be refused");
            catch err
                tc.verifyEqual(string(err.identifier), "geo:options:unknownName");
                tc.verifySubstring(err.message, "Azimuth");
            end
        end

        function namesAreExact(tc)
            tc.verifyError(@() geo.optionSet("hillshade", azimuth = 300), ...
                "geo:options:unknownName");
        end

    end

    methods (Test, TestTags = {'metamorphic'})

        function theOrderOfThePairsDoesNotChangeTheStamp(tc)
            a = geo.optionSet("hillshade", Azimuth = 300, Elevation = 30);
            b = geo.optionSet("hillshade", Elevation = 30, Azimuth = 300);
            tc.verifyEqual(a.meta.hash, b.meta.hash);
        end

    end
end
