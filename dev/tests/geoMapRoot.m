function p = geoMapRoot()
%GEOMAPROOT  Absolute path of the toolbox root.
%
%   DESCRIPTION
%     One authority for where the tree lives. Derived from this file's own
%     location, never from pwd or from a hard-coded path: a hard-coded path
%     in an authoring harness is exactly the rot that a project-wide rename
%     cannot see.
%
%   OUTPUTS
%     p  (1,:) char   Absolute path to the directory containing +geo,
%                     +geo, data, docs and dev.
%
%   EXAMPLE
%     fullfile(geoMapDevRoot(), 'mirror')
%
%   See also RUNGEOMAPTESTS, GEOMAPDEVROOT.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 13-Aug-2026 | Claude Opus 5 (Anthropic)

p = fileparts(fileparts(fileparts(mfilename('fullpath'))));
end
