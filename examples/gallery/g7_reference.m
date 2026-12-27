function files = g7_reference(options)
%G7_REFERENCE  The reference gallery: one field and one orbit, eight figures.
%
%   SYNTAX
%     FILES = G7_REFERENCE()
%     FILES = G7_REFERENCE(Field = G, Tracks = T, Label = "...")
%
%   DESCRIPTION
%     The figures a release is judged by, made for a page: a global map at
%     two columns and at one, a polar map, tracks on a map in two styles,
%     a profile, a diagram and a time series. They are looked at by a
%     person; the script only makes them.
%
%     THE DATA ARE YOURS. geoMap downloads and processes nothing, so the
%     field arrives as a GEO.GRID and the orbit as GEO.TRACKs with Time
%     and Obs. Without them the figures show synthetic data, and every
%     title says so.
%
%   INPUTS
%     (none)
%
%   OPTIONS
%     Field   []  A signed field, GEO.GRID or a file GEO.READGRID reads.
%     Tracks  []  (1,:) GEO.TRACK, at least one revolution, with Time and
%                 Obs; a day of 5 s samples is a good size.
%     Label   ""  What the data are, for the titles.
%     Folder  ""  Where the files go. Empty: "out" beside this file.
%
%   OUTPUTS
%     files  (1,:) string  The files written, .png at 300 dpi.
%
%   ACCURACY
%     Not applicable: the verdict is read from the images.
%
%   ERRORS
%     (none of its own - failures are the toolbox's, undisguised)
%
%   EXAMPLE
%     G = geo.readGrid("C:\DATAPOOL\GravityField\mascon\field.nc");
%     g7_reference(Field = G, Tracks = T, Label = "GRACE-FO, Jan 2020");
%
%   LIMITATIONS
%     One field and one set of tracks for all figures.
%
%   See also G6_ALL, GEO.MAP, GEO.TRACKMAP, GEO.ORBITDIAGRAM.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 27-Dec-2026 | Claude (Anthropic)

arguments
    options.Field = []
    options.Tracks = []
    options.Label (1,1) string = ""
    options.Folder (1,1) string = ""
end

G = options.Field;
T = options.Tracks;
label = options.Label;
if isempty(G)
    G = syntheticField();
elseif ~isstruct(G)
    G = geo.readGrid(G);
end
if isempty(T), T = syntheticOrbit(); end
if isempty(options.Field) || isempty(options.Tracks)
    label = strtrim(label + " (synthetic)");
end
folder = options.Folder;
if folder == ""
    folder = fullfile(fileparts(mfilename('fullpath')), 'out');
end
if ~isfolder(folder), mkdir(folder); end

field = struct('Colormap', geo.colormaps("get", "vik"), ...
    'CLim', geo.symmetricLimits(G.Z));
scale = struct('Label', G.Units);
jobs = {
    "map_17cm",     17,  @() geo.map(G, "robinson", Basemap = field, ...
        Colorbar = scale, Title = "Field " + label)
    "map_8p5cm",    8.5, @() geo.map(G, "robinson", Basemap = field, ...
        Colorbar = scale, Title = "Field " + label)
    "polar",        8.5, @() polarMap(G, field, scale, "North " + label)
    "track_line",   17,  @() geo.trackmap(T, "robinson", ...
        LonLimit = [-180 180], LatLimit = [-90 90], Title = "Orbit " + label)
    "track_wiggle", 8.5, @() geo.trackmap(regional(T), "mercator", ...
        Region = [0 40 20 60], Track = struct('Style', "bicolor"), ...
        Title = "Residuals " + label)
    "profile",      8.5, @() onAxes(@(ax) geo.orbitProfile(ax, T))
    "diagram",      17,  @() onAxes(@(ax) geo.orbitDiagram(ax, T))
    "series",       17,  @() onAxes(@(ax) geo.series(ax, T(1), LineWidth = 0.5))};

files = strings(1, size(jobs, 1));
for k = 1:size(jobs, 1)
    H = jobs{k, 3}();
    files(k) = fullfile(folder, "g7_" + jobs{k, 1} + ".png");
    geo.export(H.Figure, files(k), Width = jobs{k, 2}, Resolution = 300, ...
        CloseAfter = true);
end
end

% ======================================================================
function H = polarMap(G, field, scale, name)
%POLARMAP  The field north of 60 degrees.
keep = G.Lat(:) >= 60;
cap = geo.grid(G.Lon, G.Lat(keep), G.Z(keep, :), Units = G.Units);
H = geo.map(cap, geo.crs("polarstereographic"), Basemap = field, ...
    Colorbar = scale, Title = name);
end

function H = onAxes(draw)
%ONAXES  A drawing that wants an axes, on a figure of its own.
H.Figure = figure('Visible', 'off', 'Color', 'w');
draw(axes('Parent', H.Figure));
end

function T = regional(T)
%REGIONAL  The passes over the region of the wiggle map.
%   Split first, so that a pass that leaves and comes back is two.
T = arrayfun(@(s) geo.splitTracks(s, Region = [0 40 20 60], ...
    MinTrackPoints = 1), T);
end

function G = syntheticField()
%SYNTHETICFIELD  Signed, with structure at a few hundred kilometres.
lon = -179.5:179.5;
lat = (-89.5:89.5).';
Z = 12 * sind(3 * lat) .* cosd(2 * lon + 40) + 6 * cosd(5 * lat) .* sind(4 * lon) ...
    - 30 * exp(-((lon + 42) / 12).^2 - ((lat - 72) / 7).^2);
G = geo.grid(lon, lat, Z, Units = "cm");
end

function T = syntheticOrbit()
%SYNTHETICORBIT  A day of an 89 degree orbit of 94 minutes, every 20 s.
t = 0:20:86400;
u = 17 + 360 * t / 5640;
lat = asind(sind(89) * sind(u));
lon = geo.wrapLongitude(atan2d(cosd(89) * sind(u), cosd(u)) - 360 * t / 86164, 0);
obs = 8 * sind(2 * u) + 5 * sind(6 * lat) .* cosd(3 * lon) + 2 * sin(t / 4000);
T = geo.track(lon, lat, Time = datetime(2020, 1, 1) + seconds(t), Obs = obs, ...
    Units = "nm/s");
end
