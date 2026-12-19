function varargout = optionSet(target, varargin)
%OPTIONSET  Complete, check and stamp the options of a function.
%
%   SYNTAX
%     targets = geo.optionSet()
%     opts    = geo.optionSet(target)
%     opts    = geo.optionSet(target, Name, Value, ...)
%     opts    = geo.optionSet(target, partial, Name, Value, ...)
%     T       = geo.optionSet(target, "-doc")
%     opts    = geo.optionSet(target, ..., "-save", file)
%     opts    = geo.optionSet(target, "-load", file)
%
%   DESCRIPTION
%     The single point of access to the options of every function of the
%     toolbox (the options standard, ci-admin docs/OPTIONS_STANDARD.md). A target
%     has the name of its function (a class method: Class_method). The result
%     holds every option of the target as a field, with its default where none
%     was given, checked against the target's schema, and a stamp (opts.meta)
%     with a SHA-256 of the content for a run record. Every function completes
%     and checks its options in the same way on entry, so this function is needed
%     only to prepare, inspect, save or reuse them:
%         o = geo.optionSet("animate", ...);
%         y = geo.animate(data, o, Name, Value);   % pairs win over the struct
%     What a function takes as DATA (objects, handles, tables, series) is no
%     option and is not in opts; it is passed as before.
%
%   INPUTS
%     target   (1,1) string   a target; omitted: the list of targets
%     partial  (1,1) struct   options given so far (may be a stamped result)
%     Name     (1,1) string   an option of the target (exact, case-sensitive), or
%                             a flag: "-doc", "-save" file, "-load" file,
%                             "-preset" name, "-check" "static"|"resources"
%     Value                   its value
%
%   OUTPUTS
%     opts     (1,1) struct   every option in the schema's order, and .meta:
%                             .target, .schemaVersion, .engine, .level,
%                             .assumed (1,k) string, .hash (1,1) string
%     targets  (1,n) string   the targets
%     T        (n,6) table    Name, Class, Size, Default, Kind, Description;
%                             displayed as ans when no output is asked for
%
%   ACCURACY
%     Not applicable: nothing is computed but the stamp, a SHA-256 of the
%     canonical text of the options, which is exact.
%
%   ERRORS
%     geo:options:<kind>, where <kind> is one of unknownTarget, unknownName
%     (with the nearest name), badType, badSize, badRange, notAllowed,
%     badValue, rule, missing, badCall, cannotRead, cannotWrite, wrongTarget,
%     noJvm. The engine builds the identifier from the prefix "geo". Several
%     problems of one call are ONE error; each is a cause (ME.cause{k}).
%
%   ALGORITHM
%     The engine resolves, highest first: name-value pairs, the struct, a preset,
%     a derived default, the static default; checks class, size, range, admitted
%     values, rules and (with "-check" "resources") files; stamps the result with
%     a SHA-256 of its canonical text. A stamped struct passes unchecked.
%
%   EXAMPLE
%     targets = geo.optionSet();
%     geo.optionSet(targets(1), "-doc")
%     o = geo.optionSet(targets(1));
%
%   LIMITATIONS
%     Names are exact (case-sensitive), as everywhere in geoMap (no partial
%     matching). Graphics handles, per-point and per-cell arrays, CRS structs
%     and other data are not options and are never stored in opts.
%
%   See also geo.internal.optionsEntry.
%
%   The engine is the common one of the astrobayer toolboxes
%   (private/optionsEngine.m, carried word for word; version in opts.meta.engine).
%   Generated 2026-12-18 22:12 UTC by Claude Opus 5.5 (Anthropic); convertToEngine.py.
%
%   geoMap v2.0 | 18-Dec-2026 | Claude Opus 5.5 (Anthropic)
if nargin < 1
    target = "";
end
out = optionsEngine(optionsSchemas(), "geo", target, varargin{:});
% returned, never printed: library code does not print (geoMapAudit), and a call
% without a semicolon displays the table as ans
varargout{1} = out;
end
