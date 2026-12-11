function p = geoMapDevRoot(root)
%GEOMAPDEVROOT  Absolute path of the development tree.
%
%   DESCRIPTION
%     One authority for where the development half of the repository
%     lives. Everything a USER needs sits at the root - +geo, data,
%     docs/html, Contents.m, info.xml, setup_geoMap - and everything only
%     a DEVELOPER needs sits under dev/: the suite, the static tools, the
%     Python mirror, the documentation builder, the gallery, the records
%     and the handover.
%
%     WHY THIS FUNCTION AND NOT A LITERAL. Before PV-221 the folder names
%     were joined to the root at about twenty call sites. Moving them one
%     level down would have written the literal "dev" into every one of
%     those, which is the F6 shape this project has now paid for six
%     times: a fact in twenty places is a fact that will disagree with
%     itself the next time it moves. The folder NAMES stay at their call
%     sites, because a caller asking for the suite should say "tests";
%     the LAYOUT lives here.
%
%     AND THE NAME IS NOT WRITTEN HERE EITHER. It is read from this
%     file's own location - dev/tests/geoMapDevRoot.m, so two levels up
%     is the development tree and its last segment is its name. Renaming
%     the folder therefore needs one edit, in SETUP_GEOMAP, which is the
%     one place that must find it without help because it is what puts
%     everything else on the path.
%
%   SYNTAX
%     p = GEOMAPDEVROOT()
%     p = GEOMAPDEVROOT(root)
%
%   INPUTS
%     root  (1,:) char  ['']  Tree to resolve against; empty means this
%                       file's own. Given explicitly by GEOMAPAUDIT,
%                       which audits whatever tree it is pointed at -
%                       the synthetic fixture trees included - and must
%                       never resolve against the repository it happens
%                       to be running from.
%
%   OUTPUTS
%     p  (1,:) char  Absolute path to the development tree.
%
%   ACCURACY
%     Exact: a path is a path.
%
%   ERRORS
%     (none raised) - it reports where the tree WOULD be, so a caller can
%     test for it. A missing dev/ is SETUP_GEOMAP's error to raise, and it
%     names the folder that is absent.
%
%   EXAMPLE
%     fullfile(geoMapDevRoot(), 'mirror')
%
%   LIMITATIONS
%     It resolves a location and does not check one. ISFOLDER is the
%     caller's to run, and SETUP_GEOMAP does.
%
%   See also GEOMAPROOT, SETUP_GEOMAP.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 08-Sep-2026 | Claude Opus 5 (Anthropic)

arguments
    root (1,:) char = ''
end
here = fileparts(fileparts(mfilename('fullpath')));
if isempty(root)
    p = here;
    return
end
[~, devName] = fileparts(here);
p = fullfile(root, devName);
end
