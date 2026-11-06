classdef TestE6_gmt < GeoMapTestCase
%TESTE6_GMT  The optional GMT backend: geo.gmtScript and geo.gmtRender (D-072).
%
%   DESCRIPTION
%     PV-247. Compile is tested everywhere; it needs no GMT. The points that
%     RUN GMT are conditional filters on `geo:filter:gmtAbsent`
%     (FILTERS.md), the same probe geo.gmtRender makes, so a machine
%     without GMT reports them as not run rather than as passed.
%
%     Oracle O24: GMT mapproject, frozen in dev/tests/data/gmt/
%     gmt_mapproject.json by dev/mirror/make_gmt_fixture.py.
%
%   See also GEO.GMTSCRIPT, GEO.GMTRENDER, GEO.INTERNAL.GMTPROJECTIONFLAG.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 06-Nov-2026 | Claude Opus 5.5 (Anthropic)

    properties (Constant)
        CoveredFunctions = ["geo.gmtScript" "geo.gmtRender" ...
                            "geo.internal.gmtProjectionFlag" ...
                            "geo.internal.gmtAnchor" ...
                            "geo.internal.colormapToCpt"]
    end

    properties
        G
    end

    methods (TestClassSetup)
        function buildField(tc)
            lon = -179.5:179.5;
            lat = (-89.5:89.5)';
            tc.G = geo.grid(lon, lat, cosd(lat) * sind(2 * lon));
        end
    end

    methods (Access = private)
        function S = compile(tc, varargin)
            % Hillshade OFF unless a point is about shading: the default
            % warns by design, and the warning inventory is a gate.
            S = geo.gmtScript(tc.G, "mollweide", ...
                'Basemap', struct(Hillshade = "off"), varargin{:});
        end

        function requireGmt(tc)
            [status, ~] = system('gmt --version');
            if status ~= 0
                tc.filterBecause("geo:filter:gmtAbsent", ...
                    "GMT 6 is not on this machine's path, so the script " + ...
                    "cannot be run; compile is still tested in full.");
            end
        end

        function ref = oracle(~)
            p = fullfile(geoMapDevRoot(), 'tests', 'data', 'gmt', ...
                'gmt_mapproject.json');
            ref = jsondecode(fileread(p));
        end
    end

    methods (Static, Access = private)
        function c = refCrs(name)
            % The CRS each O24 row was generated for (make_gmt_fixture.py).
            a = {'CenterLongitude', 20};
            switch name
                case {"lambert", "stereographic", "orthographic", ...
                        "azimuthalequidistant", "gnomonic"}
                    a = [a {'CenterLatitude', 30}];
                case {"lambertconformal", "albers"}
                    a = [a {'CenterLatitude', 40, 'StandardParallel', 30, ...
                            'StandardParallel2', 60}];
                case "obliquemercator"
                    a = [a {'CenterLatitude', 30, 'Pole', [-150 50]}];
            end
            c = geo.crs(name, a{:});
        end
    end

    % ====================================================================
    methods (Test, TestTags = {'contract'})
        function theScriptCarriesItsFields(tc)
            S = tc.compile();
            tc.verifyEqual(S.Identity, "geo.gmtScript");
            tc.verifyEqual(S.Lines(1), "gmt begin map pdf");
            tc.verifyEqual(S.Lines(end), "gmt end");
            tc.verifyTrue(startsWith(S.Lines(2), "gmt set PROJ_ELLIPSOID Sphere"), ...
                "the sphere must be set before anything is projected");
            tc.verifyEqual(S.Output, "map.pdf");
            tc.verifySize(S.CLim, [1 2]);
        end

        function compilingIsDeterministic(tc)
            tc.verifyEqual(tc.compile().Lines, tc.compile().Lines);
        end

        function everyElementIdentifierFires(tc)
            tc.verifyError(@() tc.compile(Contours = true), 'geo:gmtScript:Unsupported');
            tc.verifyError(@() tc.compile(Export = "x.png"), 'geo:gmtScript:Unsupported');
            tc.verifyError(@() tc.compile(Graticule = struct(Wiggle = 1)), ...
                'geo:gmtScript:UnsupportedOption');
            tc.verifyError(@() tc.compile(Coastline = 3), 'geo:gmtScript:BadElement');
            tc.verifyError(@() tc.compile(ScaleBar = true), 'geo:gmtScript:ScaleBarLength');
            tc.verifyError(@() tc.compile(NorthArrow = true), ...
                'geo:gmtScript:NorthArrowOffGlobe');
            tc.verifyError(@() tc.compile(ScaleBar = struct(Length = 500, ...
                Location = "nowhere")), 'geo:gmtScript:BadLocation');
            tc.verifyError(@() tc.compile(ScaleBar = struct(Length = 500, ...
                Location = "south", Reference = "BC")), ...
                'geo:gmtScript:PlacementOverspecified');
        end

        function everyInputIdentifierFires(tc)
            tc.verifyError(@() tc.compile(Width = "15"), 'geo:gmtScript:BadWidth');
            tc.verifyError(@() tc.compile(Output = "map.svg"), 'geo:gmtScript:BadOutput');
            tc.verifyError(@() tc.compile(Title = "a ""b"""), 'geo:gmtScript:QuoteInText');
            tc.verifyError(@() geo.gmtScript(tc.G, "equalearth"), ...
                'geo:gmtScript:ProjectionNotDrawn');
            tc.verifyError(@() geo.gmtScript(tc.G, geo.crs("obliquemercator", ...
                CenterLatitude = 30, Pole = [-150 50])), ...
                'geo:gmtScript:ProjectionNotDrawn');
        end

        function shadingWarnsWhenItIsNotGeoMaps(tc)
            % R5: geo.map shades by default and GMT cannot shade the same
            % way, so an OMITTED Hillshade warns; "off" is silent. Read
            % through LASTWARN under suppressWarning, as handover 2.5
            % prescribes: a disabled warning still sets lastwarn, which is
            % what lets the silent half be asserted the same way.
            tc.suppressWarning('geo:gmtScript:ShadingNotEquivalent');
            lastwarn('');
            geo.gmtScript(tc.G, "mollweide");
            [~, id] = lastwarn;
            tc.verifyEqual(id, 'geo:gmtScript:ShadingNotEquivalent');
            lastwarn('');
            tc.compile();
            [~, id] = lastwarn;
            tc.verifyEqual(id, '', "Hillshade = ""off"" must not warn");
        end

        function theFlagTableRefusesWhatItCannotSay(tc)
            tc.verifyError(@() geo.internal.gmtProjectionFlag(geo.crs("robinson"), ...
                "15cm"), 'geo:gmtProjectionFlag:BadSize');
            % Every one of the nineteen has a row, so Unsupported is
            % reachable only through a CRS whose name has no row - which
            % is exactly what a twentieth projection would be.
            c = geo.crs("robinson");
            c.Name = "notaprojection";
            tc.verifyError(@() geo.internal.gmtProjectionFlag(c), ...
                'geo:gmtProjectionFlag:Unsupported');
        end

        function theAnchorAndTheColourTableRefuse(tc)
            P = struct(Code = "XX", Justify = "", Outside = false, Offset = [0 0]);
            tc.verifyError(@() geo.internal.gmtAnchor(P), 'geo:gmtAnchor:BadCode');
            tc.verifyError(@() geo.internal.colormapToCpt(gray(4), [1 1]), ...
                'geo:colormapToCpt:BadLimits');
            P = struct(Code = "BC", Justify = "", Outside = true, Offset = [0 6]);
            tc.verifyEqual(geo.internal.gmtAnchor(P), "JBC+o0p/-6p");
            tc.verifySize(geo.internal.colormapToCpt(gray(7), [0 1]), [11 1]);
        end

        function renderRefusesWhatIsNotAScript(tc)
            tc.verifyError(@() geo.gmtRender(struct(a = 1)), 'geo:gmtRender:NotAScript');
        end

        function renderWithoutGmtRefuses(tc)
            [status, ~] = system('gmt --version');
            if status == 0
                tc.filterBecause("geo:filter:gmtPresent", ...
                    "GMT is installed here, so the NoGMT refusal cannot fire.");
            end
            tc.verifyError(@() geo.gmtRender(tc.compile()), 'geo:gmtRender:NoGMT');
        end
    end

    % ====================================================================
    methods (Test, TestTags = {'reference'})
        function everyFlagProjectsLikeGeoProject(tc)
            % Oracle O24. The FLAG is asserted first: the fixture certifies
            % the string and the numbers together. Tolerance 1e-12 Earth
            % radii: geo.project agrees with PROJ to <= 1e-12 (its ACCURACY)
            % and the fixture holds 16 significant digits. Winkel tripel
            % 6e-5: GMT's -JR standard parallel is not PROJ's - a measured
            % difference, recorded in O24, not a tolerance chosen to pass.
            % Oblique Mercator agrees up to a TRANSLATION, because GMT puts
            % the centre at its origin and geoMap does not, and x modulo
            % 2*pi because geoMap wraps at its cut: so its residual's
            % SPREAD is asserted, not its value.
            ref = tc.oracle();
            tc.assertEqual(numel(ref.p), numel(geo.internal.projectionNames()), ...
                "O24 must carry a row for every projection");
            for k = 1:numel(ref.p)
                r = ref.p(k);
                c = TestE6_gmt.refCrs(string(r.name));
                tc.verifyEqual(geo.internal.gmtProjectionFlag(c, "1:1"), ...
                    string(r.flag), r.name + ": the flag O24 certified");
                [x, y] = geo.project(ref.lon', ref.lat', c);
                rx = r.x';
                ry = r.y';
                in = isfinite(x) & isfinite(y) & isfinite(rx) & isfinite(ry);
                tc.assertGreaterThanOrEqual(nnz(in), 15, r.name + ": premise");
                dx = x(in) - rx(in);
                dy = y(in) - ry(in);
                if r.name == "obliquemercator"
                    dx = angle(exp(1i * dx));
                    dx = dx - dx(1);
                    dy = dy - dy(1);
                end
                tol = 1e-12;
                if r.name == "winkeltripel", tol = 6e-5; end
                tc.verifyAndRecord(max(abs([dx dy])), tol, ...
                    "O24 " + r.name + " vs geo.project", "Earth radii");
            end
        end

        function gmtWritesThePage(tc)
            % End to end, GMT as the authority that writes the page: a
            % whole-world map with every element GMT can draw there.
            tc.requireGmt();
            S = tc.compile(Output = "e6.png", Title = "TestE6", ...
                Colorbar = struct(Label = "EWH [m]"), ...
                ScaleBar = struct(Length = 2000, Location = "south"));
            f = geo.gmtRender(S);
            tc.addTeardown(@() delete(f));
            tc.verifyTrue(isfile(f));
            % A regional conic with a north arrow - on the globe, so GMT
            % can orient it - and an outside colour bar.
            lon = -30.25:0.5:44.75;
            lat = (30.25:0.5:71.75)';
            G2 = geo.grid(lon, lat, sind(3 * lat) * cosd(4 * lon));
            c = geo.crs("lambertconformal", CenterLongitude = 10, ...
                CenterLatitude = 50, StandardParallel = 35, StandardParallel2 = 65);
            S2 = geo.gmtScript(G2, c, Basemap = struct(Hillshade = "off"), ...
                Output = "lcc.png", NorthArrow = true, ...
                ScaleBar = struct(Length = 500), ...
                Colorbar = struct(Location = "eastoutside"));
            f2 = geo.gmtRender(S2);
            tc.addTeardown(@() delete(f2));
            tc.verifyTrue(isfile(f2));
        end
    end

    % ====================================================================
    methods (Test, TestTags = {'precision'})
        function theColourTableIsTheColormap(tc)
            % Edges: the first and last ARE the limits. Colours: GMT's
            % integer RGB, so <= 0.5/255 per channel (plus eps).
            cmap = geo.colormaps("get", "viridis", 16);
            c = geo.internal.colormapToCpt(cmap, [-2.5 7]);
            body = split(c(2:17), char(9));
            tc.verifyEqual(str2double(body(1, 1)), -2.5);
            tc.verifyEqual(str2double(body(end, 3)), 7);
            rgb = str2double(split(body(:, 2), "/")) / 255;
            tc.verifyAndRecord(max(abs(rgb(:) - cmap(:))), 0.5 / 255 + eps, ...
                "CPT colour rounding", "fraction of full scale");
        end

        function thePageIsTheMapsSize(tc)
            % A 15 cm map with annotations and an outside colour bar fits
            % in [15, 20] cm at GMT's PNG default of 300 dpi. The upper
            % bound is the one a defect crossed: cmd.exe ate the % of
            % "+w60%" and drew a 60 cm bar (7103 px); the lower bound is
            % the map itself. Measured 06-Nov-2026: 1879 px.
            tc.requireGmt();
            f = geo.gmtRender(tc.compile(Output = "w.png", ...
                Colorbar = struct(Label = "EWH [m]")));
            tc.addTeardown(@() delete(f));
            info = imfinfo(f);
            tc.verifyAndRecord(info.Width, 20 / 2.54 * 300, ...
                "GMT page width, 15 cm map", "px");
            tc.verifyAndRecord(info.Width, 15 / 2.54 * 300, ...
                "GMT page width, at least the map", "px", ">=");
        end
    end

    % ====================================================================
    methods (Test, TestTags = {'metamorphic'})
        function trueIsTheEmptyStruct(tc)
            % geo.map's grammar: TRUE draws with the element's defaults,
            % which is what an empty struct says. Bitwise.
            tc.verifyEqual(tc.compile(Graticule = true, Colorbar = true).Lines, ...
                tc.compile(Graticule = struct(), Colorbar = struct()).Lines);
        end

        function theTripletIsTheGrid(tc)
            % geo.map's two call shapes compile to the same script,
            % bitwise: one resolver (geo.internal.resolveMapInput).
            a = geo.gmtScript(tc.G, "robinson", Basemap = struct(Hillshade = "off"));
            b = geo.gmtScript(tc.G.Lon, tc.G.Lat, tc.G.Z, CRS = "robinson", ...
                Basemap = struct(Hillshade = "off"));
            tc.verifyEqual(b.Lines, a.Lines);
        end

        function aCentreShiftMovesOnlyTheRegionAndTheCentre(tc)
            % Bitwise: integer degrees in %.15g.
            a = geo.gmtScript(tc.G, geo.crs("robinson"), ...
                Basemap = struct(Hillshade = "off"));
            b = geo.gmtScript(tc.G, geo.crs("robinson", CenterLongitude = 40), ...
                Basemap = struct(Hillshade = "off"));
            tc.verifyEqual(find(a.Lines ~= b.Lines), 3);
            tc.verifyEqual(b.Lines(3), replace(replace(a.Lines(3), ...
                "-R-180/180/", "-R-140/220/"), "-JN0/", "-JN40/"));
        end

        function theOffsetSignIsItsOwnInverse(tc)
            for r = ["T" "M" "B"]
                for c = ["L" "C" "R"]
                    for out = [false true]
                        P = struct(Code = r + c, Justify = "", Outside = out, ...
                            Offset = [3 5]);
                        a = sscanf(extractAfter(geo.internal.gmtAnchor(P), "+o"), '%gp/%gp');
                        P.Offset = -P.Offset;
                        b = sscanf(extractAfter(geo.internal.gmtAnchor(P), "+o"), '%gp/%gp');
                        tc.verifyEqual(b, -a, r + c);
                    end
                end
            end
        end

        function bothRenderersStateOneLimit(tc)
            % PV-245: the limit GMT is told is the limit geo.basemap draws,
            % because both call geo.internal.resolveCLim. Bitwise, over the
            % cases the prototype's hand copy MISSED: a constant field and
            % an all-NaN one, which are widened, not refused.
            f = tc.figureFor([400 300]);
            ax = axes('Parent', f);
            Z = tc.G.Z + 0.3;
            Z(1:5, :) = NaN;
            fields = {Z, Z, Z, Z, 7 * ones(size(Z)), NaN(size(Z))};
            cases = {struct(), struct(Divergent = true), ...
                struct(CLimMode = "percentile"), struct(CLim = [-2 3]), ...
                struct(), struct()};
            for k = 1:numel(cases)
                G2 = geo.grid(tc.G.Lon, tc.G.Lat, fields{k});
                o = cases{k};
                o.Hillshade = "off";
                args = namedargs2cell(o);
                cla(ax);
                [~, ~, H] = geo.basemap(G2, "mollweide", args{:}, Parent = ax);
                S = geo.gmtScript(G2, "mollweide", Basemap = o);
                tc.verifyEqual(S.CLim, H.CLim, sprintf("case %d", k));
            end
        end
    end

    % ====================================================================
    methods (Test, TestTags = {'vectorisation'})
        function theColourTableIsItsBins(tc)
            % N bins at once equal N one-bin calls on the same edges,
            % bitwise. The only function here with a batched form;
            % geo.gmtScript and geo.gmtRender take one map and return one
            % script or one page.
            cmap = geo.colormaps("get", "viridis", 9);
            c = geo.internal.colormapToCpt(cmap, [-1 2]);
            body = split(c(2:10), char(9));
            for k = 1:9
                one = geo.internal.colormapToCpt(cmap(k, :), str2double(body(k, [1 3])));
                tc.verifyEqual(one(2), c(k + 1), sprintf("bin %d", k));
            end
        end
    end

    % ====================================================================
    methods (Test, TestTags = {'robustness'})
        function aRegionalGridKeepsItsRegion(tc)
            % The region is GEO.GRID's own, read, not derived (R3).
            lon = 5.25:0.5:19.75;
            lat = (45.25:0.5:55.75)';
            G2 = geo.grid(lon, lat, lat * ones(size(lon)));
            S = geo.gmtScript(G2, "mercator", Basemap = struct(Hillshade = "off"));
            R = sprintf("-R%.15g/%.15g/%.15g/%.15g ", G2.LonRegion, G2.LatRegion);
            tc.verifyTrue(contains(S.Lines(3), R), S.Lines(3));
        end

        function anEmptyFieldIsWidenedNotRefused(tc)
            % As geo.basemap draws it: an all-NaN field has no range and
            % gets [-0.5 0.5] about 0, so the script is still well formed.
            G2 = geo.grid(tc.G.Lon, tc.G.Lat, NaN(size(tc.G.Z)));
            S = geo.gmtScript(G2, "mollweide", Basemap = struct(Hillshade = "off"));
            tc.verifyEqual(S.CLim, [-0.5 0.5]);
        end

        function theSouthPoleIsAPole(tc)
            c = geo.crs("polarstereographic", Hemisphere = "south");
            tc.verifyTrue(startsWith(geo.internal.gmtProjectionFlag(c), "-JS0/-90/"));
        end

        function oneBinIsAColourTable(tc)
            tc.verifySize(geo.internal.colormapToCpt([0 0 0], [0 1]), [5 1]);
        end

        function anEmptyFieldStillRenders(tc)
            tc.requireGmt();
            G2 = geo.grid(tc.G.Lon, tc.G.Lat, NaN(size(tc.G.Z)));
            f = geo.gmtRender(geo.gmtScript(G2, "robinson", ...
                Basemap = struct(Hillshade = "off"), Output = "nan.png"));
            tc.addTeardown(@() delete(f));
            tc.verifyTrue(isfile(f));
        end
    end

    % ====================================================================
    methods (Test, TestTags = {'speed'})
        function compilingCostsLessThanDrawing(tc)
            % Compile against the native basemap redrawn into ONE axes, on
            % the same 64 800-cell grid. expected 0.22, budget 0.66 = 3x.
            % BASELINED 06-Nov-2026 in this harness: 0.2377 on the bridge
            % (MATTHIASPC), 0.2091 on CI (A8). The prototype predicted 0.12
            % on a DIFFERENT pair - a new figure per native draw, a dearer
            % denominator - and that prediction is replaced, not widened:
            % both runs passed the old 0.37 (R-080).
            crs = geo.crs("mollweide");
            f = tc.figureFor([400 300]);
            ax = axes('Parent', f);
            tc.assertRatioBudget( ...
                @() geo.gmtScript(tc.G, crs, Basemap = struct(Hillshade = "off")), ...
                @() redraw(ax, tc.G, crs), ...
                0.66, 0.22, "gmtScript / basemap, 64800 cells");
        end
    end
end

function redraw(ax, G, crs)
cla(ax);
geo.basemap(G, crs, Hillshade = "off", Parent = ax);
end
