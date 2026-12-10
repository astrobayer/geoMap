function tf = geoMapWritesTree(file, procedures)
%GEOMAPWRITESTREE  Which points of a test class write what other points read.
%
%   SYNTAX
%     tf = geoMapWritesTree(file, procedures)
%
%   DESCRIPTION
%     rungeoMapTests runs the fast tier on a pool of worker processes
%     (D-077). Workers have their own path, figures and environment, but
%     they share the working tree, the preference folder and the saved
%     path. A point that writes one of those changes what a point on
%     another worker reads at that moment: TestF2_docbuild corrupts a page
%     in docs/html and puts it back, while TestStage03_audit asserts the
%     same tree is clean. Such points run serially, after the pool. This
%     function names them.
%
%     A function of the file WRITES when its body
%       - calls setpref, rmpref, addpref, savepath or geoMapSetup, or
%       - names the tree (geoMapRoot() or geoMapDevRoot()) and calls a
%         writer: fopen with mode "w" or "a", fwrite, writelines,
%         writematrix, delete, copyfile, movefile, mkdir or rmdir,
%     or calls another function of the same file that writes, at any
%     depth. Comments are removed first. A test point writes when its own
%     function does.
%
%   INPUTS
%     file        (1,1) string  path of a test class or function file
%     procedures  (1,N) string  ProcedureName of each point to judge
%
%   OUTPUTS
%     tf          (1,N) logical  true where the point writes shared state
%
%   ACCURACY
%     Not applicable: no numerical result. The rule reads names, not
%     values: a write through a function of ANOTHER file, or into a folder
%     the body reaches without naming the tree, is not seen. It errs
%     towards serial: a call inside a literal counts, and so does a write
%     into a temporary folder in a body that also names the tree.
%
%   ERRORS
%     none of its own; fileread's identifiers propagate.
%
%   EXAMPLE
%     f = which("TestF2_docbuild");
%     geoMapWritesTree(f, "aStalePageFailsTheAudit")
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
always = '\<(setpref|rmpref|addpref|savepath|geoMapSetup)\s*\(';
tree = '\<(geoMapRoot|geoMapDevRoot)\s*\(\s*\)';
writer = ['\<(fopen\s*\([^\n]*[''"][wa]\+?[''"]|fwrite|writelines|' ...
          'writematrix|delete|copyfile|movefile|mkdir|rmdir)\s*\('];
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
tf = ismember(procedures, names(bad));
end
