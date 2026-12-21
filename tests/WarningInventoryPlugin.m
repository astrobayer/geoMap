classdef WarningInventoryPlugin < matlab.unittest.plugins.TestRunnerPlugin
%WARNINGINVENTORYPLUGIN  Collect warning identifiers raised during a run.
%
%   DESCRIPTION
%     Exactly one identifier may appear in a clean run's inventory - a
%     deliberate test probe. Any other identifier is new and fails the
%     gate. Expressed that way the rule needs no allow-list to maintain,
%     which is the point.
%
%   LIMITATIONS
%     MATLAB offers no global warning hook, so this plugin resets and reads
%     LASTWARN around each test method and therefore captures only the LAST
%     identifier raised per method. A method raising two distinct
%     identifiers reports one. This UNDER-reports and is recorded as
%     finding PV-013.
%
%     It is adequate for the gate it serves, because the gate asserts the
%     inventory is empty apart from one probe: any leak makes it non-empty
%     regardless of ordering. It is NOT adequate for counting warnings, and
%     no count from it should be quoted.
%
%     LASTWARN IS SET EVEN FOR A DISABLED WARNING, so an identifier that
%     was deliberately turned off would otherwise be reported as a leak.
%     This plugin therefore asks the warning STATE before recording, and
%     skips anything already off. Consequence worth knowing: an identifier
%     disabled globally by a careless earlier session becomes invisible
%     here. That is the same exposure every warning-state-dependent check
%     has, and VALIDATION_GUIDE Part 5's rule about state-changing REPL
%     experiments is what guards it.
%
%   EXAMPLE
%     runner.addPlugin(WarningInventoryPlugin());
%
%     THE TWO SUITES CARRIED FROM CI-ADMIN (tOptionsEngine,
%     tOptionsConformance) are not inventoried. tOptionsEngine provokes the
%     engine's warnings on purpose (verifyWarning on a former option name),
%     and a carried file is edited only in ci-admin, so it cannot call
%     tc.suppressWarning; the rejected alternative, registering
%     geo:options:deprecatedName as allowed, would excuse the same warning
%     leaking from geoMap's own code. Judged there, not here - as the
%     coverage report already says of them.
%
%   See also RUNGEOMAPTESTS.
%
%   ---------------------------------------------------------------------
%   geoMap v2.0 | 13-Aug-2026 | Claude Opus 5 (Anthropic)
%   Carried suites skipped: 19-Dec-2026 | Claude Opus 5.5 (Anthropic)

    properties (SetAccess = private)
        Inventory = struct()
    end

    properties (Constant, Access = private)
        % the suites carried word for word from ci-admin options/
        Carried = ["tOptionsEngine" "tOptionsConformance" "tLogbook"]
    end

    methods (Access = protected)
        function runTest(plugin, pluginData)
            lastwarn('');
            runTest@matlab.unittest.plugins.TestRunnerPlugin(plugin, pluginData);
            [~, id] = lastwarn();

            % AN IDENTIFIER SOMEBODY DELIBERATELY TURNED OFF IS NOT A LEAK.
            % LASTWARN is set even for a DISABLED warning: turning an
            % identifier off suppresses its DISPLAY, not its record. That
            % is not a guess - CI run 237 captured
            % MATLAB:graphics:HardwareUnavailable in this inventory while
            % the same log contains no printed warning anywhere, because
            % RUNGEOMAPTESTS had disabled it (D-029). Suppression and a
            % lastwarn-based capture do not compose, and the capture won.
            %
            % Asking the warning STATE keeps the no-allow-list property
            % that makes this gate worth having. The decision to excuse an
            % identifier still lives in exactly one place - the code that
            % disabled it, next to its reason - rather than in a list here
            % that would drift from the reasons behind it. It also makes
            % GEOMAPTESTCASE.SUPPRESSWARNING mean what its name says: a
            % test that documents and disables a warning it provokes is no
            % longer reported as having leaked one.
            if ~isempty(id) && any(startsWith(string(pluginData.Name), ...
                    plugin.Carried + "/"))
                id = '';
            end

            if ~isempty(id)
                state = warning('query', id);
                if strcmp(state.state, 'off')
                    id = '';
                end
            end

            if ~isempty(id)
                key = matlab.lang.makeValidName(id);
                if isfield(plugin.Inventory, key)
                    plugin.Inventory.(key).count = ...
                        plugin.Inventory.(key).count + 1;
                else
                    plugin.Inventory.(key) = struct('id', string(id), ...
                                                    'count', 1);
                end
            end
        end
    end
end
