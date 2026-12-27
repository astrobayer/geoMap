classdef TestE6_gmt < GeoMapTestCase
%TESTE6_GMT  The optional GMT backend: geo.gmtScript and geo.gmtRender (D-072).
%
%   DESCRIPTION
%     PV-247. Compile is tested everywhere; it needs no GMT. The points that
%     RUN GMT are conditional filters on `geo:filter:gmtAbsent`
%     (FILTERS.md), the same probe geo.gmtRender makes, so a machine
%     without GMT reports them as not run rather than as passed.
%
%     Oracle O24: GMT mapproject, frozen in tests/data/gmt/
%     gmt_mapproject.json by tools/mirror/make_gmt_fixture.py.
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

        function [S, crs, G2] = obliqueStrip(tc, varargin)
            %OBLIQUESTRIP  The Europe strip PV-248 was measured on.
            %   Azimuth 30 over central Europe: the case R-080 described
            %   as "a strip over Europe came out as a box over North
            %   America". 16 cm so the page numbers are the recorded
            %   ones.
            lon = -9.75:0.5:29.75;
            lat = (35.25:0.5:59.75)';
            G2 = geo.grid(lon, lat, sind(2 * lat) * cosd(3 * lon));
            crs = geo.crs("obliquemercator", CenterLongitude = 10, ...
                CenterLatitude = 48, Azimuth = 30);
            % 'Name', value and not Name = value: a name=value argument
            % may not precede varargin{:}, which is MATLAB:lang:
            % NameValueNotLast and is why COMPILE above is written so.
            S = geo.gmtScript(G2, crs, 'Basemap', struct(Hillshade = "off"), ...
                'Width', "16c", varargin{:});
            tc.assertEqual(S.Crs.Name, "obliquemercator");
        end

        function v = cornersOf(tc, S)
            %CORNERSOF  The four numbers of the script's -R...+r.
            R = string(regexp(strjoin(S.Lines, newline), '-R\S+', 'match', 'once'));
            tc.assertTrue(endsWith(R, "+r"), ...
                "the oblique region must be GMT's corner form: " + R);
            v = sscanf(char(extractAfter(extractBefore(R, "+r"), "-R")), ...
                '%f/%f/%f/%f');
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
            % obliquemercator was here until PV-248 and is now DRAWN;
            % the point below states the other half, that the identifier
            % still fires for the projection GMT genuinely cannot draw.
            tc.verifyError(@() geo.gmtScript(tc.G, "equalearth"), ...
                'geo:gmtScript:ProjectionNotDrawn');
        end

        function anObliqueStripIsDrawnFromItsCorners(tc)
            % PV-248. GMT reads -R in the ROTATED system for -JO, so the
            % extent is written as GMT's corner form. Asserted on EVERY
            % -R in the script, not the first: a second command left in
            % the lon/lat form would draw its layer somewhere else.
            S = tc.obliqueStrip();
            rs = string(regexp(strjoin(S.Lines, newline), '-R\S+', 'match'));
            tc.assertNotEmpty(rs, "the script states no region at all");
            tc.verifyTrue(all(endsWith(rs, "+r")), ...
                "every region in an oblique script is the corner form; " + ...
                "these are not: " + strjoin(rs(~endsWith(rs, "+r")), " "));
            tc.verifyNumElements(tc.cornersOf(S), 4, ...
                "the corner form carries two corners");
            tc.verifyTrue(all(isfinite(tc.cornersOf(S))), ...
                "a NaN corner would be written into the script verbatim");
        end

        function shadingWarnsWhenItIsNotGeoMaps(tc)
            % R5: geo.map shades a grid that carries Topo and GMT cannot
            % shade the same way, so an OMITTED Hillshade warns there and
            % only there (PV-272); "off" is silent. Read
            % through LASTWARN under suppressWarning, as handover 2.5
            % prescribes: a disabled warning still sets lastwarn, which is
            % what lets the silent half be asserted the same way.
            tc.suppressWarning('geo:gmtScript:ShadingNotEquivalent');
            relief = tc.G;
            relief.Topo = relief.Z;
            other = tc.G;
            other.Topo = -relief.Z;
            shades = @(S) any(contains(S.Lines, "-I+a"));
            lastwarn('');
            S = geo.gmtScript(relief, "mollweide");
            [~, id] = lastwarn;
            tc.verifyEqual(id, 'geo:gmtScript:ShadingNotEquivalent');
            tc.verifyTrue(shades(S), "relief must be illuminated");
            lastwarn('');
            S = geo.gmtScript(other, "mollweide");
            [~, id] = lastwarn;
            tc.verifyEqual(id, 'geo:gmtScript:ShadingNotEquivalent');
            tc.verifyFalse(shades(S), "a field must not be shaded by itself");
            lastwarn('');
            S = geo.gmtScript(tc.G, "mollweide");
            [~, id] = lastwarn;
            tc.verifyEqual(id, '', "a grid without Topo is not shaded");
            tc.verifyFalse(shades(S));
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

        function theObliqueRegionPutsThePageWhereGeoMapPutsIt(tc)
            % PV-248, and the oracle is GMT ITSELF rather than the frozen
            % fixture: what is under test is the REGION this file writes,
            % and O24 carries flags and projected points, not regions.
            % geoMap's side is derived from the SCRIPT's own corners -
            % projecting what it wrote - so the two sides share the flag
            % and no code at all.
            tc.requireGmt();
            [S, crs] = tc.obliqueStrip();
            txt = strjoin(S.Lines, newline);
            R = string(regexp(txt, '-R\S+', 'match', 'once'));
            J = string(regexp(txt, '-JO\S+', 'match', 'once'));
            tc.assertNotEmpty(char(J), "no -JO flag in an oblique script");
            v = tc.cornersOf(S);
            [xll, yll] = geo.project(v(1), v(2), crs);
            [xur, yur] = geo.project(v(3), v(4), crs);
            W = 16;                        % the Width obliqueStrip asks for
            H = W * (yur - yll) / (xur - xll);
            ctrl = [10 48; 0 50; 25 45; -5 58; 28 38];
            [px, py] = geo.project(ctrl(:, 1)', ctrl(:, 2)', crs);
            want = [W * (px' - xll) / (xur - xll), ...
                    H * (py' - yll) / (yur - yll)];

            % GMT runs in a folder of its own, as geo.gmtRender does:
            % mapproject leaves a gmt.history where it is run, and the
            % working tree is not the place for it.
            d = tc.scratchDir();
            fid = fopen(fullfile(d, "ctrl.txt"), 'w');
            tc.assertNotEqual(fid, -1, "could not write the control points");
            fprintf(fid, '%.12g %.12g\n', ctrl');
            fclose(fid);
            if ispc, cdCmd = "cd /d "; else, cdCmd = "cd "; end
            pre = cdCmd + """" + d + """ && gmt mapproject ";
            [st, out] = system(pre + "ctrl.txt " + J + " " + R);
            tc.assertEqual(st, 0, "gmt mapproject failed: " + string(out));
            got = sscanf(out, '%f %f', [2 Inf])';
            tc.assertSize(got, size(want), "gmt returned: " + string(out));
            [st2, out2] = system(pre + J + " " + R + " -W");
            tc.assertEqual(st2, 0, "gmt mapproject -W failed: " + string(out2));
            page = sscanf(out2, '%f %f');

            % 1e-6 cm. GMT prints twelve significant digits and the
            % measured residual is zero at that precision, on this strip
            % and on one across the antimeridian; the bound is five
            % decades above the printing resolution and still far below
            % anything a plotter can place.
            tc.verifyAndRecord(abs(page(2) - H), 1e-6, ...
                "GMT's oblique page height vs geoMap's", "cm");
            tc.verifyAndRecord(max(abs(got(:) - want(:))), 1e-6, ...
                "GMT's page position of five control points vs geoMap's", "cm");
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

        function theCornerFormIsGeoRegionsCornerForm(tc)
            % R1's OTHER remedy, and the reason gmtScript states this
            % correspondence a second time instead of sharing an
            % internal: geo.region(Corners = true) reads two corners
            % INTO a region (PV-186b) and gmtScript writes a region OUT
            % as two corners. Two statements of one convention are
            % allowed only with a mechanical comparison between them,
            % and this is it. If either side's idea of "lower-left"
            % drifts, the rectangles stop coinciding here.
            [S, crs] = tc.obliqueStrip();
            v = tc.cornersOf(S);
            [xll, yll] = geo.project(v(1), v(2), crs);
            [xur, yur] = geo.project(v(3), v(4), crs);
            % THE ORDER IS CHECKED HERE RATHER THAN BY GEO.REGION, which
            % refuses a swapped pair with geo:region:InvalidBoundingBox.
            % That refusal is correct and it reaches the runner as an
            % ERRORED point, printing its message in place of this one
            % and naming neither rectangle (R-081, one row ago). Fault
            % injection B - the two corners swapped - lands here.
            tc.assertTrue(xur > xll && yur > yll, ...
                "the script's corners are not a lower-left and an " + ...
                "upper-right: they project to [" + xll + " " + yll + ...
                "] and [" + xur + " " + yur + "]");
            reg = geo.region(v', Corners = true, CRS = crs);
            [ox, oy] = geo.project(reg.Outline(:, 1)', reg.Outline(:, 2)', crs);
            % 1e-12 Earth radii: geo.project's own ACCURACY, and the
            % outline is that rectangle's perimeter unprojected and
            % projected again, so nothing else enters.
            tc.verifyAndRecord(max(abs([min(ox) - xll, max(ox) - xur, ...
                min(oy) - yll, max(oy) - yur])), 1e-12, ...
                "the rectangle geo.region reads back from gmtScript's " + ...
                "corners vs the one gmtScript stated", "Earth radii");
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
            fields = {Z, Z, Z, Z, 7 * ones(size(Z)), NaN(size(Z)), Z, Z};
            cases = {struct(), struct(Divergent = true), ...
                struct(CLimMode = "percentile"), struct(CLim = [-2 3]), ...
                struct(), struct(), struct(), struct(CLim = [-2 3])};
            kinds = [repmat("", 1, 6), "anomaly", "anomaly"];      % D-083
            for k = 1:numel(cases)
                G2 = geo.grid(tc.G.Lon, tc.G.Lat, fields{k});
                G2.FieldKind = kinds(k);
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

        function hostileObliqueExtentsStillStateTwoCorners(tc)
            % Three extents chosen against the bounding box rather than
            % for it: one across the ANTIMERIDIAN, where geoMap's
            % projected x wraps at +/- pi; one spanning every longitude
            % in a polar band, where "lower-left" is barely meaningful;
            % and one 0.5 degrees across, where the rectangle is nearly
            % degenerate. A corner that failed to come back would be
            % written into the script as the literal NaN and GMT would
            % refuse the page - so finiteness is asserted, not assumed.
            cases = {[169.75 210.25], [14.75 45.25], 190, 30, 30; ...
                     [-179.75 179.75], [60.25 84.75], 0, 70, 0; ...
                     [9.75 10.25], [47.75 48.25], 10, 48, 30};
            for k = 1:size(cases, 1)
                lon = cases{k, 1}(1):0.5:cases{k, 1}(2);
                lat = (cases{k, 2}(1):0.5:cases{k, 2}(2))';
                G2 = geo.grid(lon, lat, cosd(lat) * sind(lon));
                crs = geo.crs("obliquemercator", ...
                    CenterLongitude = cases{k, 3}, ...
                    CenterLatitude = cases{k, 4}, Azimuth = cases{k, 5});
                S = geo.gmtScript(G2, crs, ...
                    Basemap = struct(Hillshade = "off"), Width = "16c");
                v = tc.cornersOf(S);
                tc.verifyNumElements(v, 4, "case " + k);
                tc.verifyTrue(all(isfinite(v)), ...
                    "case " + k + " wrote a non-finite corner: " + ...
                    strjoin(string(v'), "/"));
                tc.verifyTrue(all(abs(v([2 4])) <= 90), ...
                    "case " + k + " wrote a corner latitude off the globe: " + ...
                    strjoin(string(v'), "/"));

                % AND THE RECTANGLE IS THE EXTENT'S. The reference point
                % cannot see this: it reads the corners the script wrote
                % and so does geoMap, and a WRONG rectangle read alike
                % still agrees. Here the extent is walked independently,
                % at 97 points an edge against the script's 200, and
                % must lie inside the rectangle and touch it.
                [xll, yll] = geo.project(v(1), v(2), crs);
                [xur, yur] = geo.project(v(3), v(4), crs);
                n = 97;
                t = linspace(0, 1, n);
                lo = [G2.LonRegion(1) + diff(G2.LonRegion) * t, ...
                      repmat(G2.LonRegion(2), 1, n), ...
                      G2.LonRegion(2) - diff(G2.LonRegion) * t, ...
                      repmat(G2.LonRegion(1), 1, n)];
                la = [repmat(G2.LatRegion(1), 1, n), ...
                      G2.LatRegion(1) + diff(G2.LatRegion) * t, ...
                      repmat(G2.LatRegion(2), 1, n), ...
                      G2.LatRegion(2) - diff(G2.LatRegion) * t];
                [ex, ey] = geo.project(lo, la, crs);
                span = max(xur - xll, yur - yll);
                % 2e-4 of the span, and the number is the difference
                % between two perimeter samplings rather than a margin
                % for error: neither 97 nor 200 points contains the
                % other's parameter values, so each finds extremes the
                % other misses - measured at 4.9e-5 on case 2, the worst
                % of the three. What it has to catch is four VERTICES
                % instead of a walk, which on case 2 leaves half the
                % extent outside: 0.5, four decades above this bound.
                tc.verifyLessThanOrEqual( ...
                    max([xll - min(ex), max(ex) - xur, ...
                         yll - min(ey), max(ey) - yur]) / span, 2e-4, ...
                    "case " + k + ": the field's own extent projects " + ...
                    "outside the rectangle the script states");
                tc.verifyLessThanOrEqual( ...
                    max([min(ex) - xll, xur - max(ex), ...
                         min(ey) - yll, yur - max(ey)]) / span, 2e-4, ...
                    "case " + k + ": the rectangle is not tight on the " + ...
                    "extent, so GMT would draw a margin geoMap does not");
            end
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
