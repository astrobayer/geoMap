function P = particles(G, options)
%GEO.PARTICLES  Tracers advected through a gridded velocity field.
%
%   SYNTAX
%     P = GEO.PARTICLES(G, U = U, V = V, SeedLon = s1, SeedLat = s2)
%     P = GEO.PARTICLES(..., File = "flow.gif", CRS = "robinson")
%
%   DESCRIPTION
%     Integrates tracer positions through the velocity field (U, V)
%     given on G's own nodes, and — when File names a container —
%     renders the trails as an animation. Flow is what a static arrow
%     field only hints at (G.4b(ii)); the vector pair is real and
%     already exists: shAnalysis's gradient ships exactly this.
%
%     VELOCITIES ARE READ THROUGH THE ONE INTERPOLATION AUTHORITY
%     (D-039, the R-043 binding): both components are evaluated by
%     GEO.INTERNAL.GRIDINTERPOLANT at every integration stage, so the
%     flow a tracer feels is bitwise the field GEO.SAMPLE would report
%     at that point — advection cannot grow a second bilinear.
%
%     THE INTEGRATOR IS CLASSIC FIXED-STEP RK4 in lon/lat:
%     dlon/dt = u / (R cos(lat)), dlat/dt = v / R, in degrees via
%     180/pi. Fourth order, so the step budget is spent on the field's
%     resolution rather than on the clock. A particle whose velocity
%     reads NaN — off a regional grid, or inside a data gap — is DEAD
%     from that step on: its positions are NaN, its trail shows a gap,
%     and nothing freezes silently in place pretending to be data.
%     Longitudes wrap; a particle pushed past a pole is dead too
%     (|lat| > 90 has no honest continuation in this parameterisation,
%     and the display this function feeds cannot draw one).
%
%     DRAWING DELEGATES TO GEO.ANIMATE. With File set, every frame is
%     the background G under the trails-so-far, drawn through
%     geo.animate's FrameFcn hook — one page authority, one encoder,
%     one colour scale, exactly as D-034 divided the labour.
%
%   INPUTS
%     G  (1,1) struct  A GEO.GRID: the axes U and V live on, and the
%                      background every frame draws when File is set.
%
%   OUTPUTS
%     P  (1,1) struct
%          Lon    (nSeeds, NSteps+1) double  Trajectories, degrees.
%          Lat    (nSeeds, NSteps+1) double  NaN once a particle dies.
%          TimeDays (1, NSteps+1) double     Elapsed time.
%          NumAlive (1,1) double             Alive at the final step.
%          Animation                          geo.animate's report, or
%                                             [] when File was "".
%
%   OPTIONS
%     U         (M,N) double []     Eastward velocity, m/s, on G's
%                                   nodes. REQUIRED, by name - a
%                                   component pair cannot be swapped
%                                   silently.
%     V         (M,N) double []     Northward velocity, m/s. REQUIRED.
%     SeedLon   (1,:) double []     Seed longitudes, deg. REQUIRED.
%     SeedLat   (1,:) double []     Seed latitudes, deg. REQUIRED.
%     NSteps    (1,1) double [200]  Integration steps.
%     TimeStep  (1,1) double [1]    Days per step.
%     Radius    (1,1) double [6371000]  Sphere radius, m. An option so
%                                   the test's solid body and a user's
%                                   planet state their assumption; the
%                                   default is the mean Earth radius.
%     File      (1,1) string [""]   Animation destination; "" computes
%                                   trajectories only.
%     CRS       (1,1) string ["equirectangular"]  Forwarded to
%                                   geo.animate when File is set.
%     FrameStride   (1,1) double [5]  Every FrameStride-th step becomes a
%                                   frame.
%     TrailColor   (1,3) double [0.1 0.1 0.1]
%     AnimateArgs   (1,:) cell {}     Forwarded to GEO.ANIMATE verbatim
%                                   (Width, Resolution, FrameRate,
%                                   GeoArgs, ...), not restated here.
%
%   ACCURACY
%     Certified against oracle O19, the solid-body rotation: for
%     U = -Omega R sin(lat) cos(lon), V = Omega R sin(lon) - rotation
%     about the equatorial x-axis - every tracer returns to its start
%     after exactly one period. The closure error has TWO derived
%     contributors: RK4's O(h^4) with h the angular step per
%     integration step, and the bilinear floor of reading a curved
%     field from a 1-degree grid, O(step^2) ~ 4e-5 relative per
%     evaluation. The precision point's tolerance states both; the
%     convergence point halves the time step and asserts the RK4 slope
%     until the floor, then the floor's existence.
%
%   ERRORS
%     Identity:
%       geo:particles:NotAGrid         - G is not a geo.grid
%     Components:
%       geo:particles:MissingComponent - U, V, SeedLon or SeedLat was
%                                        not given; all four are
%                                        required, by name
%       geo:particles:SizeMismatch     - U or V is not sized like G's
%                                        axes, or the seed vectors
%                                        differ in length
%       geo:particles:AllDead          - every seed is dead at step 0:
%                                        outside the grid or on NaN
%                                        velocity; nothing to advect,
%                                        and silence would hide that
%
%   EXAMPLE
%     % dq = g.gradient(...); U = dq.east; V = dq.north;   % shAnalysis
%     % P = geo.particles(G, U = U, V = V, ...
%     %         SeedLon = -150:30:150, SeedLat = zeros(1, 11), ...
%     %         File = "flow.gif", CRS = "robinson");
%
%   LIMITATIONS
%     Fixed step, no adaptivity: the display budget is frames, not
%     error control. No streamlines (a later element if wanted), no
%     physics beyond advection, no analysis (D-025). Velocities are
%     frozen in time - a monthly field animates as a steady flow;
%     time-varying fields are shAnalysis series territory and arrive
%     one epoch at a time.
%
%   See also GEO.OVERLAYVECTORS, GEO.ANIMATE, GEO.SAMPLE, GEO.GRID.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 25-Aug-2026 | Claude Fable 5 (Anthropic)

arguments
    G (1,1) struct
    options.U double = []
    options.V double = []
    options.SeedLon (1, :) double = []
    options.SeedLat (1, :) double = []
    options.NSteps (1, 1) double {mustBePositive, mustBeInteger} = 200
    options.TimeStep (1, 1) double {mustBePositive} = 1
    options.Radius (1, 1) double {mustBePositive} = 6371000
    options.File (1, 1) string = ""
    options.CRS (1, 1) string = "equirectangular"
    options.FrameStride (1, 1) double {mustBePositive, mustBeInteger} = 5
    options.TrailColor (1, 3) double {mustBeInRange(options.TrailColor, 0, 1)} = [0.1 0.1 0.1]
    options.AnimateArgs (1, :) cell = {}
end

geo.internal.mustBeIdentity(G, "geo.grid", 'geo:particles:NotAGrid');
if isempty(options.U) || isempty(options.V) ...
        || isempty(options.SeedLon) || isempty(options.SeedLat)
    error('geo:particles:MissingComponent', ...
        ['U, V, SeedLon and SeedLat are all required, by name: ' ...
         'U = eastward m/s, V = northward m/s on G''s nodes, and ' ...
         'the seed vectors. Named rather than positional so a pair ' ...
         'cannot be swapped silently.']);
end
want = [numel(G.Lat), numel(G.Lon)];
if ~isequal(size(options.U), want) || ~isequal(size(options.V), want) ...
        || numel(options.SeedLon) ~= numel(options.SeedLat)
    error('geo:particles:SizeMismatch', ...
        ['U is %s and V is %s where G''s axes give %s, and the seed ' ...
         'vectors hold %d and %d points. Components live on G''s ' ...
         'nodes; seeds come in pairs.'], mat2str(size(options.U)), ...
        mat2str(size(options.V)), mat2str(want), ...
        numel(options.SeedLon), numel(options.SeedLat));
end

% Both components through the ONE kernel (R-043 binding). The grids
% carry U respectively V as their Z; everything else - flip, seam pad
% on the measured IsGlobalLon, extrapolation NaN - is the kernel's.
GU = geo.grid(G.Lon, G.Lat, options.U);
GV = geo.grid(G.Lon, G.Lat, options.V);
[FU, ctr] = geo.internal.gridInterpolant(GU, "bilinear");
FV = geo.internal.gridInterpolant(GV, "bilinear");

n = numel(options.SeedLon);
T = options.NSteps;
lon = nan(n, T + 1);
lat = nan(n, T + 1);
lon(:, 1) = options.SeedLon(:);
lat(:, 1) = options.SeedLat(:);

dtS = options.TimeStep * 86400;
degPerM = 180 / (pi * options.Radius);

for k = 1:T
    lo = lon(:, k); la = lat(:, k);
    [k1lon, k1lat] = rate(lo, la, FU, FV, ctr, degPerM);
    [k2lon, k2lat] = rate(lo + dtS / 2 * k1lon, la + dtS / 2 * k1lat, FU, FV, ctr, degPerM);
    [k3lon, k3lat] = rate(lo + dtS / 2 * k2lon, la + dtS / 2 * k2lat, FU, FV, ctr, degPerM);
    [k4lon, k4lat] = rate(lo + dtS * k3lon, la + dtS * k3lat, FU, FV, ctr, degPerM);
    lonNew = lo + dtS / 6 * (k1lon + 2 * k2lon + 2 * k3lon + k4lon);
    latNew = la + dtS / 6 * (k1lat + 2 * k2lat + 2 * k3lat + k4lat);
    % Death is explicit: NaN anywhere in the stages, or past a pole.
    dead = isnan(lonNew) | isnan(latNew) | abs(latNew) > 90;
    lonNew(dead) = NaN;
    latNew(dead) = NaN;
    lon(:, k + 1) = lonNew;
    lat(:, k + 1) = latNew;
    if k == 1 && all(dead)
        error('geo:particles:AllDead', ...
            ['Every seed died on the first step: outside the grid, ' ...
             'on NaN velocity, or past a pole. Nothing to advect, ' ...
             'and drawing nothing silently would hide that.']);
    end
end

P = struct('Lon', lon, 'Lat', lat, ...
    'TimeDays', (0:T) * options.TimeStep, ...
    'NumAlive', nnz(~isnan(lon(:, end))), 'Animation', []);

if strlength(options.File) > 0
    frames = 1:options.FrameStride:(T + 1);
    stack = repmat(G, 1, numel(frames));
    col = options.TrailColor;
    % The crs is normalised ONCE, to the struct geo.project wants -
    % handing the name down was exactly the G.4b(i) defect (R-046).
    crsS = geo.crs(options.CRS);
    % Quoted name-value spelling on purpose: the equals syntax must be
    % last in a call, and AnimateArgs expands in the middle (FVAPN).
    P.Animation = geo.animate(stack, options.File, ...
        'CRS', options.CRS, options.AnimateArgs{:}, ...
        'FrameFcn', @(ax, k) drawTrail(ax, lon, lat, frames(k), ...
        crsS, col));
end
end

% ======================================================================
function [dLon, dLat] = rate(lo, la, FU, FV, ctr, degPerM)
%RATE  Degrees per second at (lo, la), NaN off-grid.
%   A LOCAL function with arguments, not a nested one: it would share
%   four workspace variables, and the coding guide's rule is that a
%   nested function needing that many should have taken them as
%   arguments. The kernel's extrapolation answers the honesty
%   question - NaN off the grid - not this loop.
u = FU(la, geo.wrapLongitude(lo, ctr));
v = FV(la, geo.wrapLongitude(lo, ctr));
c = max(cosd(la), 1e-9);
dLon = u .* degPerM ./ c;
dLat = v .* degPerM;
end

% ======================================================================
function drawTrail(ax, lon, lat, upTo, crs, col)
%DRAWTRAIL  The trails-so-far, projected like everything else.
%   One NaN-separated line for all trails, one marker set for the
%   heads - the overlayVectors drawing idiom, through the same
%   geo.project authority, so a trail bends exactly as the map does.
[nP, ~] = size(lon);
segs = cell(1, nP);
for p = 1:nP
    segs{p} = [lon(p, 1:upTo), NaN; lat(p, 1:upTo), NaN];
end
XY = [segs{:}];
[x, y] = geo.project(XY(1, :), XY(2, :), crs);
line(ax, x, y, 'Color', col, 'LineWidth', 0.9);
[hx, hy] = geo.project(lon(:, upTo).', lat(:, upTo).', crs);
line(ax, hx, hy, 'LineStyle', 'none', 'Marker', '.', ...
    'MarkerSize', 8, 'Color', col);
end
