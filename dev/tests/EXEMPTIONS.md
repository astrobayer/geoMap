# Test-category exemptions

An exemption is a claim that the test is **impossible**, not that it is
inconvenient. One row per function per category, each with a reason. The
runner reads this file and reports any uncovered category not listed here
as a gap.

Mechanically enforced: **`contract` may not be exempted for any function
that validates its arguments.** Argument validation runs before the body,
so a rejected call is refutable in microseconds however expensive a
successful one is. Two exemptions in a reference project reasoned from an
expensive *success* to an impossible test and were wrong when written.

Re-read at every stage boundary (obligation OB-5). An exemption that has
become false is a finding.

| Function | Category | Reason |
|---|---|---|
| GeoMapTestCase | vectorisation | A test-harness class has no batched form. |
| GeoMapTestCase | metamorphic | No invariance to state; its observable is a qualified assertion. |
| geoMapTestRecord | vectorisation | Accumulator with a scalar interface. |
| geoMapTestRecord | metamorphic | Order of records is meaningful, so no permutation invariance exists. |
| geoMapTestRecord | speed | Its cost is a cell append; a budget would measure the timer. |
| geoMapTestRecord | reference | No external authority certifies an in-process store. |
| geoMapTestRecord | precision | No numerical claim. |
| verifyManifest | vectorisation | Operates on one tree. |
| verifyManifest | metamorphic | File order in the manifest is fixed by the generator. |
| verifyManifest | speed | I/O bound on a fixture of a few files; a ratio would measure the filesystem cache. |
| verifyManifest | precision | No numerical claim; the hash comparison is exact by construction. |
| geo.internal.sha256OfText | metamorphic | A hash has no invariance worth asserting beyond determinism, which is covered under `contract`. Re-read 20-Aug-2026 when the function moved into +geo (PV-127) and still true: SHA-256 is deliberately not homomorphic, so there is no relation between the digest of a part and the digest of the whole to assert. |
| geo.internal.sha256OfText | speed | Not on any hot path. `geo.cache` calls it once per coastline key, against a read that takes orders of magnitude longer. A budget would measure the JVM. |
| geo.internal.sha256OfText | precision | Exact by construction, and asserted against the NIST vectors rather than against itself under `reference`. |
| geo.internal.sha256OfText | vectorisation | Single char-vector interface. There is no array-of-strings form, and adding one to satisfy a category would be inventing an interface nothing calls. |
| geoMapAudit | precision | No numerical claim; its criterion is behavioural and is asserted under contract and reference. |
| geoMapAudit | vectorisation | Operates on one tree. There is no batched form to compare against. |
| geoMapAudit | speed | Its cost is dominated by file I/O and by MATLAB's Code Analyzer, neither of which this project owns; a ratio would measure the filesystem cache and the analyser's version. |
| geoMapAuditFixtures | precision | Writes text. No numerical claim exists to bound. |
| geoMapAuditFixtures | vectorisation | Builds one tree per call by construction; a batched form would defeat the one-defect-per-fixture rule. |
| geoMapAuditFixtures | speed | Not on any hot path; it runs once per audit invocation. |
| geoMapAuditFixtures | metamorphic | Its observable is a directory of files with one planted defect. No invariance applies. |
| v1_defect_probes | precision | Its numbers come from v1, which is the subject, not a claim of this project. The tolerances that matter are asserted in Stage B against the oracles. |
| v1_defect_probes | vectorisation | Eighteen distinct probes, each with its own call. There is no batched form. |
| v1_defect_probes | speed | Measures a tree that will be deleted at Stage F. A budget would outlive its subject. |
| v1_defect_probes | metamorphic | The probes assert what v1 does at named points; there is no invariance of v1's behaviour to assert. |
| v1_option_inventory | precision | Extracts names. No numerical claim. |
| v1_option_inventory | vectorisation | Reads five files once. No batched form. |
| v1_option_inventory | speed | Runs once per stage boundary at most. |
| v1_option_inventory | metamorphic | Its observable is a name mapping; permuting the input files changes only the recorded order of the Fronts column, which is meaningful and therefore not an invariance. |
| geo.basemap | precision | The claim is geometric and is asserted under `contract` at TolGeom, per handover 2.3.2. The numerical claims it composes - projection, hillshade, colour mapping - are asserted where they are made, in Stages B and C. |
| geo.basemap | vectorisation | One call draws into one axes. There is no batched form to compare a loop against. |
| geo.graticule | precision | Same as geo.basemap: geometric, asserted under `contract`. The two closed-form assertions (0-meridian x, Mollweide span) run there at 1e-9 rather than at a drawing tolerance. |
| geo.graticule | vectorisation | One call draws into one axes. |
| geo.graticule | robustness | **NOT EXEMPT** - listed here only to record that it was considered and rejected. Its degenerate cases run inside geo.basemap's rows, because a graticule with no basemap raises before it draws. |
| geo.frame | precision | Geometric, asserted under `contract` by patch count and under `metamorphic` by the resize invariant. |
| geo.frame | vectorisation | One call draws into one axes. |
| geo.internal.layout | precision | A registry stores and returns rectangles unchanged. There is no arithmetic to bound; that it does not alter them is asserted under `contract`. |
| geo.internal.textStyle | reference | The basis (2.6% of the axes height, floor 6, cap 9) and the role ratios (1, 8/9, 11/9, 13/9) are this toolbox's own stated choices (PV-164, D-066); the one external authority, GMT's FONT_ANNOT/LABEL/TITLE defaults of 12/16/24p, was read and deliberately not adopted, so agreement with it is not a claim to assert. |
| geo.internal.textStyle | vectorisation | One axes and one role per call, which is how every element asks; there is no array-of-roles form and adding one to satisfy a category would be inventing an interface nothing calls. |
| geo.internal.textStyle | speed | One rectangle read (GEO.INTERNAL.AXESRECTPOINTS, which carries its own budget) and a switch; a ratio budget here would time that read again. |
| geo.internal.layout | vectorisation | Its interface is one command at a time by construction. |
| geo.internal.layout | reference | No external authority certifies a figure resize registry. |
| geo.internal.layout | speed | Its cost is a struct-array append against a graphics redraw that dominates it by orders of magnitude; a ratio would measure MATLAB's renderer. |
| geo.coastline | precision | The coordinates are GEO.READCOASTLINE's, asserted exact for shapefiles in Stage C, passed through GEO.PROJECT, certified against PROJ. This function adds no arithmetic of its own to bound. |
| geo.coastline | vectorisation | One call draws into one axes. |
| geo.northarrow | precision | The bearing is a central difference of GEO.PROJECT and inherits its measured 1e-8; the claim asserted under `reference` is the stronger one, that north is measured AT the arrow rather than once for the map. |
| geo.northarrow | vectorisation | One call draws one glyph. |
| geo.scalebar | precision | Its numerical claim - that the bar is as long as it says - is asserted under `reference` by walking the drawn bar, which is a stronger instrument than a tolerance on an intermediate. |
| geo.internal.projectPolyline | precision | It projects and decides; the projection's accuracy is GEO.PROJECT's and is asserted there, and the decision is a boolean asserted under `contract`. |
| geo.internal.projectPolyline | vectorisation | It IS the vectorised form; there is no scalar version to compare a loop against. |
| geo.scalebar | vectorisation | One call draws one bar. |
| geo.internal.projectPolyline | reference | No external authority certifies where a projection's branch cuts lie; the criterion is behavioural - a segment that will not shrink - and is asserted under `contract` and `robustness`. |
| geo.internal.projectPolyline | speed | Its cost is dominated by GEO.PROJECT, which has its own budgets; a ratio here would measure that function twice. |
| geo.internal.plottedBox | precision | Exact arithmetic on a Position and two axis limits; that it is exact is asserted under `contract` at 1e-9, which is the whole claim. |
| geo.internal.plottedBox | vectorisation | One axes per call. |
| geo.internal.plottedBox | reference | No external authority certifies MATLAB's own letterboxing; the assertion is against the arithmetic it must satisfy. |
| geo.internal.plottedBox | speed | Two property reads and a division. A budget would measure the timer. |
| geo.internal.plottedBox | metamorphic | Its output is a pure function of the axes state; there is no invariance to state to assert. |
| geo.internal.plottedBox | robustness | A degenerate aspect returns the axes rectangle, which is asserted under `contract`; there is no other degenerate input, because the argument block rejects anything that is not an axes. |
| geo.overlayPolygons | precision | Its two numerical claims - that a polygon takes exactly the basemap's colour for its value, and that a seam-crossing polygon's parts total exactly its own width - are asserted under `reference` at 0 and 1e-9. A separate precision row would assert the same two things less directly. |
| geo.overlayPolygons | vectorisation | One call draws one polygon set; the per-polygon loop IS the interface. |
| geo.stipple | precision | The marks sit at projected cell centres and inherit GEO.PROJECT's accuracy; the claim that matters is determinism, asserted under `metamorphic` as bit-identical output. |
| geo.stipple | vectorisation | One call marks one mask. |
| geo.overlayContours | precision | Vertices are CONTOURC's, unmodified; this function projects them and decides where to break, and both are asserted behaviourally. |
| geo.overlayContours | vectorisation | One call contours one field. |
| geo.overlayTrack | precision | Its numerical claim - the wiggle amplitude is exactly Obs times Scale - is asserted under `reference` at 1e-12 relative, which is the same assertion a precision row would make. |
| geo.overlayTrack | vectorisation | One call draws one track; the per-run loop IS the interface. |
| geo.overlayPoints | precision | Its numerical claim - a legend circle has its own marker's radius - is asserted under `reference` at exactly 0 points. |
| geo.overlayPoints | vectorisation | One call draws one point set, in one Scatter object. |
| geo.colorbar | precision | Its one geometric claim - a tick sits at the exact fraction along the bar - is asserted under `reference` at TolGeom. Everything else it does is layout, which has no correct answer to be precise about. |
| geo.colorbar | vectorisation | One call draws one bar. |
| geo.inset | precision | Geometric, asserted under `robustness` by the extent outline closing exactly. The projection's own accuracy is GEO.PROJECT's. |
| geo.inset | vectorisation | One call draws one locator. |
| geo.inset | reference | No external authority certifies a locator globe's appearance; its projection is Stage B's and is certified there. |
| geo.internal.avoidRectCollisions | precision | Rectangle edges are compared and added exactly; the only constant is a 4-point clearance, which is a typographic choice and not a measurement. There is no error to bound. |
| geo.internal.avoidRectCollisions | reference | Ported verbatim from v1, which is the thing being replaced and is not an authority on correctness. Its geometry is asserted directly under `contract`. |
| geo.internal.avoidRectCollisions | vectorisation | Moves one rectangle. |
| geo.internal.avoidRectCollisions | speed | At most eight passes over a handful of rectangles; a budget would measure the timer. |
| geo.internal.avoidRectCollisions | metamorphic | Order-dependent BY DESIGN - it is a greedy solver and obstacle order changes the result. Asserting a permutation invariance would assert something false. |
| build_help | precision | Its one number — the fraction of documented arguments rendered — is a COUNT of strings found in files, asserted under `reference` at exactly 0 missing. A count has no error to bound; it is right or it is wrong. |
| build_help | vectorisation | It walks 43 functions once and writes 46 files. There is no batched form of "render the manual", and a second one would be a second renderer. |
| build_help | speed | It runs once per release, takes a few seconds, and its cost is dominated by `checkcode` on the examples — which is MATLAB's, not ours. A budget here would measure the Code Analyzer. |
| projectionNotes | precision | It returns a table of NAMES and CLASSIFICATIONS. There is no number in it, so there is nothing to bound. The one numerical fact about a projection's distortion - h*k = 1, or h = k - is asserted against `geo.scaleFactors` in TestB1, which is where it belongs. |
| projectionNotes | vectorisation | One call returns the whole table. There is no per-projection form to batch, and adding one would be a second way to ask the same question. |
| projectionNotes | speed | It returns a literal and compares two string arrays of nineteen elements. A budget here would measure the timer. |
| geo.internal.hasParallelPool | precision | It returns a logical. There is no number and therefore no error to bound. |
| geo.internal.hasParallelPool | vectorisation | One question, one answer. |
| geo.panel | vectorisation | One call draws one figure; the per-tile loop is the layout. |
| geo.series | precision | Its one numerical claim — the drawn ordinate is Obs plus Offset — is asserted under `reference` at exactly 0, on the stack `geo.timeseries` builds, because that is where an offset means anything. A precision test here would assert the same addition through one less layer. |
| geo.series | vectorisation | Draws one series. The band's per-run loop IS the interface: a run is a stretch with data in it, and there is no batched form of "one station". |
| geo.series | speed | Its cost is one `plot3` and one `patch` per run. Budgeted where the total is, in `geo.timeseries`. |
| geo.internal.pageStyle | vectorisation | A page has one colour per role, and the one multi-row answer — `rail` — is two colours of a single kind rather than N independent calls, so there is no batched form to compare against a scalar one. The roles themselves are a fixed table of five, asserted one by one under `contract`. |
| geo.timeCursor | vectorisation | A cursor marks ONE instant. Several instants are several claims about where "now" is, and the registry holds one cursor per axes by design, so there is no batched form to compare against N scalar calls. |
| geo.timeBands | vectorisation | The periods ARE the batch: one call draws every band across the span, and the scalar form it would be compared against — one call per band — is not something the function offers or could offer, since the second call replaces the first. |
| geo.internal.timeScale | speed | Its cost is one `datenum` or `posixtime` call on an array. A ratio against a baseline would time MATLAB's own calendar conversion, not anything this function does, and the budget that matters — moving a cursor against redrawing a series — is asserted on `geo.timeCursor`, where the per-frame cost actually lands. |
| geo.timeseries | precision | Its two numbers, the ordinate and the spacing, are asserted under `reference` at 0 and 1e-12. There is no third claim for a precision test to make. |
| geo.timeseries | vectorisation | One call draws one stack; the per-station loop is the stack. |
| geo.trackmap | precision | Its one number - the pad - is exact and asserted under `reference` at 1e-12 relative. Everything else on the figure belongs to an element. |
| geo.trackmap | vectorisation | One call draws one map. |
| geo.pointmap | precision | As `geo.trackmap`: the same resolver, the same claim, asserted once for both. |
| geo.pointmap | vectorisation | One call draws one map. |
| geo.pointmap | speed | Budgeted once, in `geo.trackmap`, because the two share every line that costs anything. Timing both would time `geo.map` twice. |
| geo.internal.mapBackdrop | precision | Its one numerical claim — the pad — is asserted under `reference` at 1e-12 relative, on the limits both fronts return, because that is where a reader looks for it. The arithmetic itself is `geo.region`'s: this function chooses which spec form to hand it and deliberately owns no second padding rule. |
| geo.internal.mapBackdrop | vectorisation | Resolves one extent and reads one window. |
| geo.internal.mapBackdrop | speed | Its cost is `geo.readGrid`'s and `geo.regrid`'s, budgeted where those are. What it adds is four comparisons. |
| geo.internal.splitOptions | precision | Partitions a list by name equality. No arithmetic. |
| geo.internal.splitOptions | vectorisation | Walks one option list once. |
| geo.internal.splitOptions | speed | At most a few dozen names, once per figure. |
| geo.internal.splitOptions | reference | Nothing external certifies how a name-value list should be partitioned; the partition IS the specification and is asserted under `contract`. |
| geo.internal.withData | precision | Writes absent struct fields. No arithmetic. |
| geo.internal.withData | vectorisation | One struct. |
| geo.internal.withData | speed | One struct. |
| geo.internal.withData | reference | As `splitOptions`: the merge rule is the specification. |
| geo.internal.backdropOptions | precision | A list of names. |
| geo.internal.backdropOptions | vectorisation | A list of names. |
| geo.internal.backdropOptions | speed | A list of names. |
| geo.internal.backdropOptions | reference | A list of names, and the only claim about it - that it has no duplicates and that both fronts use it rather than a literal - is asserted under `contract`. |
| geo.internal.backdropOptions | robustness | Takes no input, so there is no malformed one to survive. |
| geo.internal.backdropOptions | metamorphic | A constant. There is no input to vary. |
| geo.internal.dataFile | precision | Returns a path. A path is right or it is not. |
| geo.internal.dataFile | vectorisation | One name. |
| geo.internal.dataFile | speed | One `fileparts`. |
| geo.internal.dataFile | metamorphic | Its output depends only on the name, and that it is independent of the MATLAB path is the whole point - asserted under `reference`, which is the stronger statement. |
| geo.internal.v1Options | precision | It moves names and carries values across unchanged. There is no arithmetic and therefore no error to bound; the one value it rewrites, `Illuminate` to a `Hillshade` string, is a substitution asserted exactly under `contract`. |
| geo.internal.v1Options | vectorisation | Walks one option list once. |
| geo.internal.v1Options | speed | It runs once per figure over at most 120 names, against a map that takes seconds to draw. A budget here would measure the timer. |
| geo.internal.v1OptionTable | precision | A table of strings. |
| geo.internal.v1OptionTable | vectorisation | A table of strings. |
| geo.internal.v1OptionTable | speed | A table of strings, built once. |
| geo.internal.v1OptionTable | metamorphic | It is a constant. There is no input to vary. |
| geo.internal.v1OptionTable | robustness | It takes no input, so there is no malformed one to survive. Its own consistency — every row present, unique, and pointing at an option that exists — is asserted under `contract`. |
| geo.v1.imagesc | precision | Three lines of forwarding. Every number belongs to `geo.map` and its elements. |
| geo.v1.imagesc | vectorisation | One call draws one map. |
| geo.v1.imagesc | speed | Budgeted where the cost is, in `geo.map`. |
| geo.v1.imagesc | metamorphic | Its invariances are the translator's and are asserted there; it adds no state of its own. |
| geo.v1.imagesc | reference | v1 is the thing being replaced and is not an authority on correctness — several of its pictures were wrong, which is why v2 exists. That the OPTION NAMES match v1 exactly is asserted under `contract` against v1's own source, which is the only claim v1 can certify. |
| geo.map | precision | It computes nothing. Every number on the figure belongs to an element and is asserted where that element is; what a front can get wrong is COMPOSITION, which is asserted under `reference` against the same map built by hand. A precision test here would re-assert geo.basemap's arithmetic through one more layer. |
| geo.map | vectorisation | One call draws one map. Several maps side by side are `geo.panel`. |
| geo.title | precision | Its one number - the clearance above the map - is exact arithmetic on the plotted box and is asserted under `reference` at 1e-9 relative. There is no second, finer claim. |
| geo.title | vectorisation | Draws one title. The multi-line form is one Text object, not a loop. |
| geo.title | speed | One Text object and one Extent read. A budget would measure the renderer's text metrics, which are not ours; the front's total cost is budgeted once, in `geo.map`. |
| geo.title | metamorphic | Its observable is a position, which is a function of the plotted box alone. The invariance worth asserting - that a resize re-places it - is the layout manager's and is asserted there. |
| geo.export | precision | Its numerical claim - the page is the size that was asked for - is asserted under `reference` against the produced file, at 0.05 cm and 1 px. There is no second, finer claim for a precision test to make. |
| geo.export | vectorisation | The batch form IS the vectorised form, and it is asserted under `contract` and `metamorphic` rather than timed: a batch of N writes N files, and no arithmetic is repeated per file that could be lifted out of a loop. |
| geo.internal.writeFigureFile | precision | It selects an instrument and writes a file. It computes nothing, so there is no error to bound; the size claim belongs to `geo.export`, which owns the page. |
| geo.internal.writeFigureFile | reference | Its output IS a file written by MATLAB's own exporters. Certifying it against an external authority would certify PRINT, not this. The one thing it decides - which route each extension takes - is asserted under `contract` on the returned method. |
| geo.internal.writeFigureFile | vectorisation | Writes one file. |
| geo.internal.writeFigureFile | speed | One disk write through the graphics stack; a budget here would measure PRINT and the filesystem. The wrapper's own cost is budgeted once, in `geo.export`. |
| geo.internal.writeFigureFile | metamorphic | Determinism is asserted where it is observable, on the produced image, under `geo.export`'s metamorphic tests. |

## Reserved rows, to be filled at their stage

These are anticipated in the handover (Part 2.3.2) but must not be
pre-approved before the function exists and the claim can be checked.

| Function | Category | Reason | Status |
|---|---|---|---|
| L3 graphics elements | vectorisation | No batched form; each call draws into one axes. | **filled 16-Aug-2026**, per function above |
| L3/L4 graphics | precision | The claim is geometric, asserted under contract with TolGeom. | **filled 16-Aug-2026** for D.1; D.2/D.3 rows follow at their checkpoints |
| geo.cache | metamorphic | Its observable is a hit or a miss, which has no invariance to state. | **withdrawn 15-Aug-2026**: a metamorphic test DID exist - the cache is transparent, so a cached read equals an uncached one. The exemption was false. |
| geo.export | reference | No external authority certifies a PDF's byte content. | **withdrawn 16-Aug-2026**: the exemption was false. Nothing certifies the *content*, but the file's own MediaBox certifies its *size*, and the size is the claim. `geo.export` has four reference tests. |
| geo.internal.mapBoundary | vectorisation | One extent has one boundary. There is no batched form of "where this map is". |
| geo.internal.mapBoundary | precision | It introduces no arithmetic of its own: the coordinates are GEO.PROJECT's, certified against PROJ as oracle O4. The one number it does introduce is the coincidence tolerance, and that is a threshold separating two measured populations sixteen orders apart - asserted under `contract` as a decision, not under `precision` as an accuracy. |
| geo.internal.clipToBoundary | vectorisation | One polyline, one boundary. Clipping several against the same ring is the caller's loop, and a batched form would only move it. |
| geo.overlayPolygons | reference | A ring that STRADDLES the frame is drawn whole rather than cut (PV-142). Cutting a filled ring leaves it open, and closing it again means walking the boundary between exit and re-entry - which needs the projected ring PV-137 showed does not always exist. Rings wholly outside ARE dropped. Carried openly: a wrong shape is worse than an honest overhang. Closes when a boundary walk exists that works on a domain-limited projection. |

| geo.dataFolder | precision | It carries no numerical claim; a path is not a quantity whose precision can be round-tripped. |
| geo.dataFolder | vectorisation | There is one pool. A batched form would be a list of settings, which is the second-authority defect this function exists to prevent; a list of File names is the caller's loop over one lookup (PV-252). |
| geo.dataFolder | speed | A `getenv`/`getpref` read and at most four `isfile` probes are far below the millisecond floor, where `VALIDATION_GUIDE` Part 4 says you are timing the timer rather than the function. Budgeting it would report the harness. |
| geo.fetchData | precision | Its only claim is exact: a file's SHA-256 equals the recorded one or not. There is no quantity whose precision could be bounded; the digest itself is checked against the NIST vectors under `reference` (PV-252). |
| geo.fetchData | speed | Its cost is the server's and the disk's: a download, or a hash of up to 491 MB that `geo.internal.sha256OfFile` already owns. A ratio would measure the network or the file cache, not this code. |
| geo.fetchData | vectorisation | `Ids` already takes a list, and the batched call IS the loop over sources; there is no scalar form whose N calls a batched one could be compared against bitwise except the same loop. |
| geo.internal.dataProducts | precision | A table of measured facts with no arithmetic; its digests were read from the files they describe. |
| geo.internal.dataProducts | speed | It builds four structs; far below the millisecond floor. |
| geo.internal.dataProducts | vectorisation | It takes no input. |
| geo.internal.sha256OfFile | precision | Exact by construction, and asserted against the NIST vectors under `reference` rather than against itself. |
| geo.internal.sha256OfFile | speed | Disk-bound: 1.8 s for 491 MB on the bridge, measured 28-Nov-2026. A ratio against another hash of the same file would measure the file cache. |
| geo.internal.sha256OfFile | vectorisation | One file, one digest. A list of files is the caller's loop. |
| geo.internal.warnOnce | precision | No numerical claim. |
| geo.internal.warnOnce | speed | A string comparison against a handful of keys; below the millisecond floor. |
| geo.internal.warnOnce | vectorisation | One warning per call by design; a batched form would raise several warnings in one call, of which the runner's inventory keeps only the last (PV-013). |
| geo.version | reference | The authority it reads is a file in THIS repository. There is no outside toolkit that can say what geoMap's own version is, which is the case `VALIDATION_GUIDE` Part 2 names as legitimately exempt. Its correctness against the EVIDENCE is a green-gate condition (D-058), not a reference test. |
| geo.version | precision | It reports text it did not compute. The three components are exact digit-run conversions; there is no numerical claim to bound. |
| geo.version | vectorisation | A toolbox has one version. A batched form would be a list of versions, which is the second authority this function exists to prevent. |
| geo.version | speed | One small file read, far below the millisecond floor where `VALIDATION_GUIDE` Part 4 says you are timing the timer. Its only hot caller is a gate that runs once. |
| geoMapSetup | reference | The folder list it applies IS this project's definition of a developer path. There is no outside toolkit that can say what geoMap's own layout should be, which is `VALIDATION_GUIDE` Part 2's legitimately-exempt case. |
| geoMapSetup | precision | It adds folders to a path; a folder is on it or it is not, and there is no quantity whose precision could be round-tripped. |
| geoMapSetup | vectorisation | There is one path and one tree. A batched form would be several trees at once, which is the six-copies defect PV-126 wrote this function to end. |
| geoMapSetup | speed | `addpath` over five folders is far below the millisecond floor where `VALIDATION_GUIDE` Part 4 says you are timing the timer. |
| geoMapSetup | robustness | Its edge is a tree missing a folder, and the only honest way to build one is to mutilate the tree under test - Part 10's rule against a test reconfiguring what it measures. A scratch copy would exercise a COPY's resolution rather than this one's, since the folders are resolved from the file's own location. The `geo:setup:MissingFolder` identifier is asserted statically by the audit's identifierAgreement check instead. |
| geo.internal.anchorRect | reference | It implements GMT's reference-point grammar, but GMT places items on ITS canvas in ITS units; the only comparable quantity would be a rectangle this project computed itself, which is not an outside authority. The nine placements are asserted against a hand-computed table instead, which is what a worked example would have given. |
| geo.internal.anchorRect | vectorisation | It places ONE item against ONE box. A batched form would be several embellishments at once, which is precisely the collision question that belongs to `geo.internal.avoidRectCollisions` and is kept out of here on purpose. |
| geo.internal.anchorRect | speed | Six additions and two comparisons, far below the millisecond floor where `VALIDATION_GUIDE` Part 4 says you are timing the timer. Its callers are drawn once per figure. |
| geo.nativeColorbar | reference | It sets properties on a MATLAB object and computes nothing. The only outside authority would be MATLAB itself, and asserting that MATLAB's colorbar behaves as MATLAB documents is a test of the host rather than of this toolbox. |
| geo.nativeColorbar | precision | It carries no numerical claim of its own. The one arithmetic it does - LINSPACE over CLim for DiscreteLevels - is exact and is asserted as a contract, not to a tolerance. |
| geo.nativeColorbar | vectorisation | One axes carries one colour bar; MATLAB's own COLORBAR returns the existing object rather than a second. A batched form would be several axes, which is the caller's loop. |
| geo.nativeColorbar | speed | Four property assignments. Far below the millisecond floor where `VALIDATION_GUIDE` Part 4 says you are timing the timer. |
| geo.nativeColorbar | metamorphic | Its observable is MATLAB's object, whose geometry MATLAB owns and repositions on its own schedule - that is the reason to want it. There is no invariance this toolbox can assert through it that would be a statement about THIS code rather than about the host's layout manager. |
| geoMapRepeatRate | reference | The rate it reports is a property of THIS machine and THIS suite; no outside authority holds it. Its one numerical claim — the Wilson interval — is checked against the published value under `precision`, which is where the authority actually applies. |
| geoMapRepeatRate | speed | It is a harness whose cost IS N runs of the suite it wraps. A budget would measure the suite, not the wrapper, and `VALIDATION_GUIDE` Part 4 forbids a ratio whose two sides do not do the same work. |
| geoMapRepeatRate | vectorisation | It has no batched form: running N times IS the batch, and that is the argument, not the shape of the call. |
| geoMapRepeatRate | metamorphic | The observable is a random variable. Two runs of the same input are not required to agree, which is the whole reason this function exists, so there is no invariance to assert through the API. |
| geo.animate | vectorisation | The stack IS the batched form: a video's frames are sequential by the definition of the artefact, and there is no second, element-wise entry point to compare against. |
| geo.animate | reference | The artefact is produced by the function under test at runtime; no external authority ships in-repo to certify a container this suite just wrote. Read-back (O18) is asserted with MATLAB's own readers under `contract`, and their agreement with the ask is the analytic invariant the register names. |
| geo.internal.figurePage | vectorisation | Applies a page to one figure; extracted verbatim from geo.export, whose suite covers the behaviour end to end. |
| geo.internal.figurePage | metamorphic | Three property writes and one aspect read; no invariance beyond what TestE0's export round-trips already assert through it. |
| geo.internal.figurePage | reference | No external authority for a MATLAB paper rectangle; certified through geo.export's read-back points. |
| geo.internal.figurePage | speed | Property writes; a budget would time the graphics system's setter. |
| geo.internal.figurePage | precision | The aspect division is one floating operation asserted through TestE0's page tests. |
| geo.overlayVectors | reference | No external authority draws arrows in this projection's own tangent frame; the direction claim is analytic (precision point: identity on equirectangular at the equator) and the projection beneath it carries its own PROJ-certified references. |
| geo.overlayVectors | speed | Renderer-dominated: cost is one line object; a ratio would time the graphics system (VALIDATION Part 4, weak evidence). |
| geo.overlayVectors | vectorisation | One call draws ALL arrows as a single NaN-separated line by construction; there is no element-wise entry point to compare against. |
| geo.particles | reference | O19 — the solid-body rotation — is an analytic invariant, consumed under `precision`, `convergence` and `metamorphic`; no external toolkit advects tracers through THIS display kernel, and comparing against one that uses its own interpolant would measure the difference between two interpolants, not a defect. |
| geo.particles | speed | Cost is NSteps x 4 evaluations of geo.internal.gridInterpolant plus optional geo.animate frames; both carry their own budgets, and a particles ratio would time them twice (VALIDATION Part 4). |
