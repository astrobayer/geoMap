function [tf, byBody] = geoMapRunsInSession(file, procedures)
%GEOMAPRUNSINSESSION  Which points must run in the runner's session, not on a worker.
%
%   SYNTAX
%     tf = geoMapRunsInSession(file, procedures)
%     [tf, byBody] = geoMapRunsInSession(file, procedures)
%
%   DESCRIPTION
%     rungeoMapTests runs the fast tier on a pool of worker processes
%     (D-077). A point runs serially in the runner's own session, after
%     the pool, when a worker would change what it measures or what
%     another point reads:
%       - it WRITES what workers share. Workers have their own path,
%         figures and environment, but share the working tree, the
%         preference folder and the saved path: TestF2_docbuild corrupts a
%         page in html and puts it back, while TestStage03_audit
%         asserts the same tree is clean;
%       - it STARTS OR PROBES A POOL. A worker cannot open one, so
%         TestIntegration/serialEqualsParallel filtered on A8's workers
%         (parallel:lang:pool:RunOnLabs) and ran nothing;
%       - its class DECLARES it, with a constant property RunInSession
%         holding the reason: geometry a worker measures differently,
%         because a worker has no display (R-092). A second constant
%         property, OnThePool, names the points of that class that the
%         reason does not reach; what a BODY does still decides first.
%
%     A function of the file needs the session when its body
%       - calls setpref, rmpref, addpref, savepath, setup_geoMap, parpool,
%         gcp, geo.internal.hasParallelPool or canUseParallelPool, or
%       - names the tree (geoMapRoot() or geoMapDevRoot()) and calls a
%         writer: fopen with mode "w" or "a", fwrite, writelines,
%         writematrix, delete, copyfile, movefile, mkdir or rmdir,
%     or calls another function of the same file that does, at any
%     depth. Comments are removed first. A test point needs the session
%     when its own function does, or when its class declares it.
%
%   INPUTS
%     file        (1,1) string  path of a test class or function file
%     procedures  (1,N) string  ProcedureName of each point to judge
%
%   OUTPUTS
%     tf          (1,N) logical  true where the point must run in session
%     byBody      (1,N) logical  true where its BODY needs the session (it
%                                writes, or starts or probes a pool); false
%                                where only its class's declaration does.
%                                geoMapRunOnPool runs the latter in the
%                                session WHILE the pool works: they write
%                                nothing the workers read
%
%   ACCURACY
%     Not applicable: no numerical result. The rule reads names, not
%     values: a write through a function of ANOTHER file, or into a folder
%     the body reaches without naming the tree, is not seen. It errs
%     towards serial: a call inside a literal counts, and so does a write
%     into a temporary folder in a body that also names the tree.
%
%   ERRORS
%     geoMapRunsInSession:UnknownPoint - OnThePool names a point the class
%       does not have; fileread's identifiers propagate.
%
%   EXAMPLE
%     f = which("TestF2_docbuild");
%     geoMapRunsInSession(f, "theSyncGateCatchesAStalePage")
%
%   LIMITATIONS
%     Static. A point that writes the tree by a route the rule does not
%     read must be named here, by extending the rule, or it will run in
%     parallel with the points that read the tree.
%
%   See also RUNGEOMAPTESTS, GEOMAPRUNONPOOL.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 10-Dec-2026 | Claude Opus 5.5 (Anthropic)

arguments
    file (1,1) string
    procedures (1,:) string
end
code = regexprep(fileread(file), '%[^\n]*', '');
declared = ~isempty(regexp(code, '\<RunInSession\s*=', 'once'));
always = ['\<(setpref|rmpref|addpref|savepath|setup_geoMap|parpool|gcp|' ...
          'hasParallelPool|canUseParallelPool)\s*\('];
tree = '\<(geoMapRoot|geoMapDevRoot)\s*\(\s*\)';
writer = ['\<(fopen\s*\([^\n]*[''"][wa]\+?[''"]|(fwrite|writelines|' ...
          'writematrix|delete|copyfile|movefile|mkdir|rmdir)\s*\()'];
parts = regexp(code, '(?m)^\s*function\s+', 'split');
parts = parts(2:end);
names = strings(1, numel(parts));
for k = 1:numel(parts)
    head = regexp(parts{k}, '^[^\n]*', 'match', 'once');
    tok = regexp(head, '^(?:\[[^\]]*\]\s*=\s*|\w+\s*=\s*)?(\w+)', ...
        'tokens', 'once');
    names(k) = tok{1};
end
bad = false(1, numel(parts));
for k = 1:numel(parts)
    p = parts{k};
    bad(k) = ~isempty(regexp(p, always, 'once')) || ...
        (~isempty(regexp(p, tree, 'once')) && ~isempty(regexp(p, writer, 'once')));
end
changed = true;
while changed
    changed = false;
    for k = find(~bad)
        for j = find(bad)
            if ~isempty(regexp(parts{k}, ['\<' char(names(j)) '\>'], 'once'))
                bad(k) = true;
                changed = true;
                break
            end
        end
    end
end
byBody = ismember(procedures, names(bad));
free = strings(1, 0);
list = regexp(code, '\<OnThePool\s*=\s*\[([^\]]*)\]', 'tokens', 'once');
if ~isempty(list)
    free = string(regexp(list{1}, '(?<=")\w+(?=")', 'match'));
    unknown = setdiff(free, names);
    if ~isempty(unknown)
        error('geoMapRunsInSession:UnknownPoint', ...
            'OnThePool names no point of this class: %s.', strjoin(unknown, ", "));
    end
end
tf = byBody | (declared & ~ismember(procedures, free));
end
