function p = geoMapDevRoot(root)
%GEOMAPDEVROOT  Absolute path of the development tree.
%
%   DESCRIPTION
%     One authority for where the development half of the repository
%     lives. Since 4.1.1 (the common layout, ci-admin docs/REPO_LAYOUT.md)
%     it is the repository root itself: the suite in tests/, the static
%     tools, the Python mirror (tools/mirror) and the documentation
%     builder (tools/docbuild) in tools/, the gallery in examples/gallery,
%     the records in docs/dev/, the handover at the root. Until 4.1.1 it
%     was dev/ (PV-221).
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
%     It is read from this file's own location - tests/geoMapDevRoot.m,
%     so two levels up is the root.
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
%     test for it.
%
%   EXAMPLE
%     fullfile(geoMapDevRoot(), 'tools', 'mirror')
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
% Since 4.1.1 the development tree IS the repository root (the common
% layout of ci-admin docs/REPO_LAYOUT.md): tests/, tools/ and docs/dev/
% sit beside +geo. This file is tests/geoMapDevRoot.m, so the root is two
% levels up.
if isempty(root)
    p = fileparts(fileparts(mfilename('fullpath')));
else
    p = root;
end
end
