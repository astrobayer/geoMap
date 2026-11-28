function plan = buildfile
%BUILDFILE  buildtool tasks for geoMap v2.
%
%   DESCRIPTION
%     Every gate must run locally, byte-identical, on a fresh clone. CI is
%     the shared instrument, not the only one: a contributor who cannot
%     reproduce the gates locally ships guesses and polls. These tasks are
%     what CI invokes, so there is one definition of each gate.
%
%   TASKS
%     check    Static analysis over the toolbox sources.
%     test     Correctness tiers (no speed).
%     testall  All tiers, including speed budgets.
%
%   EXAMPLE
%     >> cd dev
%     >> buildtool test
%     >> buildtool testall
%
%   See also RUNGEOMAPTESTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 13-Aug-2026 | Claude Opus 5 (Anthropic)

plan = buildplan(localfunctions);
plan.DefaultTasks = ["check" "test"];
end

function checkTask(~)
%CHECKTASK  Static analysis. Fails the build on any error-level issue.
% THE ROOT IS RESOLVED FROM THIS FILE, NOT FROM PWD. buildtool runs
% from the folder holding buildfile.m, which is dev/ since PV-221,
% so addpath(pwd) would put the development tree on the path and
% leave +geo off it.
% AND THE NAME OF THIS FOLDER IS NOT WRITTEN EITHER: this file IS in
% it, so both paths come from its own location.
devDir = fileparts(mfilename("fullpath"));
root = fileparts(devDir);
addpath(root); geoMapSetup(Save = false, Fetch = "none");
targets = [fullfile(devDir, "tests"), fullfile(devDir, "tools")];
if isfolder(fullfile(root, "+geo"))
    targets(end+1) = fullfile(root, "+geo");
end
issues = codeIssues(targets);
nErr = sum(issues.Issues.Severity == "error");
fprintf('codeIssues: %d total, %d error-level\n', ...
    height(issues.Issues), nErr);
if nErr > 0
    disp(issues.Issues(issues.Issues.Severity == "error", :));
    error('geo:build:StaticAnalysis', ...
        '%d error-level issues. A warning is a finding too - read them.', nErr);
end
end

function testTask(~)
%TESTTASK  Correctness tiers.
addpath(fileparts(fileparts(mfilename("fullpath")))); geoMapSetup(Save = false, Fetch = "none");
makeManifest;
ok = rungeoMapTests();
assert(ok, 'geo:build:GateFailed', 'Green gate failed; read the log.');
end

function testallTask(~)
%TESTALLTASK  All tiers including speed budgets.
addpath(fileparts(fileparts(mfilename("fullpath")))); geoMapSetup(Save = false, Fetch = "none");
makeManifest;
ok = rungeoMapTests("all");
assert(ok, 'geo:build:GateFailed', 'Green gate failed; read the log.');
end
