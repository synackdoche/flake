{
  pkgs,
  inputs,
  ...
}:
let
  inherit (inputs.nixpkgs) lib;
  appPackage = inputs.self.lib.internal.document.app {
    app = {
      meta.description = "probe";
      program = "/nix/store/x/bin/probe";
      type = "app";
    };
    name = "probe";
  };
  args = inputs.self.lib.internal.flake.args {
    inherit pkgs;
    checks = { };
    flake = inputs.self;
    root = inputs.self.outPath;
  };
  argsWithPublicLibrary = args // {
    library.probeFn = { value }: value;
  };
  assertionList = [
    {
      assertion =
        let
          referenced = inputs.self.lib.internal.documentation.build (
            args
            // {
              referencedDocs = [
                {
                  description = "How the design is laid out.";
                  name = "Design notes";
                  path = "docs/README.md";
                }
              ];
            }
          );
        in
        (indexOf "Additional Documentation" referenced.sections).body
        == "- [Design notes](docs/README.md) — How the design is laid out.";
      message = "a referenced README is linked by name and path from the root README, followed by its description";
    }
    {
      assertion =
        indexOf "Additional Documentation" (inputs.self.lib.internal.documentation.build args).sections
        == null;
      message = "a flake that references no README renders no Additional Documentation section";
    }
    {
      assertion =
        let
          escaped = inputs.self.lib.internal.documentation.build (
            args
            // {
              referencedDocs = [
                {
                  description = "escaped";
                  name = "Doc ] name";
                  path = "docs/a)b.md";
                }
              ];
            }
          );
        in
        (indexOf "Additional Documentation" escaped.sections).body
        == "- [Doc \\] name](docs/a\\)b.md) — escaped";
      message = "a name containing a closing bracket and a path containing a closing parenthesis are escaped, so the link stays intact";
    }
    {
      assertion =
        let
          documented = inputs.self.lib.internal.documentation.build (
            args
            // {
              packages = args.packages // {
                probe = pkgs.writeShellScriptBin "probe" "true" // {
                  meta.referencedDocs.usage = {
                    description = "How to use it";
                    path = "packages/probe/USAGE.md";
                  };
                };
              };
            }
          );
          packagesFile = lib.findFirst (file: file.relative == "packages/README.md") null documented.files;
          probeEntry = lib.findFirst (entry: entry.title == "probe") null packagesFile.sections;
        in
        (indexOf "Additional Documentation" probeEntry.sections).body
        == "- [usage](probe/USAGE.md) — How to use it"
        && indexOf "Additional Documentation" documented.sections == null
        && lib.elem "packages/probe/USAGE.md" documented.referencedPaths;
      message = "a package's meta.referencedDocs are linked under that package, relative to the README containing it, not from the root README";
    }
    {
      assertion =
        let
          section = exampleSection "withExample";
        in
        section != null
        && section.sections == [ ]
        && lib.hasInfix "enabled = true" (lib.head section.blocks).text
        && section.type == "example configuration"
        && section.description == "A configuration that satisfies the interface above.";
      message = "a module's default example renders directly under the examples heading without a titled child section";
    }
    {
      assertion =
        let
          section = exampleSection "withExamples";
        in
        lib.hasInfix "enabled = true" (lib.head section.blocks).text
        &&
          map (child: child.title) section.sections == [
            "aaa"
            "zzz"
          ]
        && lib.hasInfix "enabled = false" (lib.head (lib.head section.sections).blocks).text
        && lib.hasInfix "enabled = true" (lib.head (lib.last section.sections).blocks).text;
      message = "a module's other examples render as child sections keyed by title, sorted after the default rendered directly under examples";
    }
    {
      assertion = exampleSection "withoutExample" == null;
      message = "a module that sets no meta.examples renders no examples section";
    }
    {
      assertion = map (section: section.title) (moduleEntry "systemdUnit").sections == [ "Options" ];
      message = "a module that defines a systemd unit from a NixOS option is documented with its own options instead of failing to evaluate";
    }
    {
      assertion =
        let
          body = builtins.readFile options.bodyFile;
          options = indexOf "Options" (moduleEntry "storePathDefault").sections;
        in
        lib.hasInfix "<hello-" body
        && lib.hasInfix "-store-path>/bin/hello" body
        && !(lib.hasInfix "/nix/store/" body);
      message = "an option default containing a store path names the package under <name-store-path> instead of the derivation's hash, so the README does not change whenever the tree does";
    }
    {
      assertion =
        let
          entry = moduleEntry "withModuleArgs";
        in
        entry != null && lib.hasInfix "Builds an import from the flake and its inputs" entry.description;
      message = "a module that takes the flake and its inputs is documented instead of failing to evaluate";
    }
    {
      assertion = indexOf "Options" (moduleEntry "wiringOnly").sections == null;
      message = "a module that declares no options of its own documents no options, rather than the NixOS options it defines";
    }
    {
      assertion =
        valueSection.type == "Int"
        && valueSection.kind == "value"
        && lib.hasSuffix "values.nix" valueSection.source.path
        && valueSection.description == "The answer to everything.";
      message = "an exported value is documented with the type its doc block states and a link to the file it is defined in";
    }
    {
      assertion = lib.any (
        problem: lib.hasInfix "probeUntyped: names no type" problem
      ) libraryValues.problems;
      message = "a documented value that states no type is reported as naming no type";
    }
    {
      assertion = lib.any (
        problem: lib.hasInfix "probeBare: is an exported value that declares no meta.description" problem
      ) libraryValues.problems;
      message = "an exported value with no doc block is reported as undocumented";
    }
    {
      assertion =
        let
          file = lib.findFirst (
            candidate: indexOf "Public" (candidate.sections or [ ]) != null
          ) null libraryValues.files;
          namespace = indexOf "types" public.sections;
          nested = indexOf "nested" namespace.sections;
          public = indexOf "Public" file.sections;
        in
        nested.kind == "function" && lib.hasInfix "lib.types.nested" nested.usage;
      message = "an exported namespace is documented with its members nested under it, each under its qualified name";
    }
    {
      assertion =
        let
          file = lib.findFirst (
            candidate: indexOf "Public" (candidate.sections or [ ]) != null
          ) null libraryValues.files;
          public = indexOf "Public" file.sections;
          shape = indexOf "shape" public.sections;
        in
        shape != null && map (child: child.title) shape.sections == [ "Options" ];
      message = "an exported option type is documented with the shape of the options it defines";
    }
    {
      assertion =
        let
          file = lib.findFirst (
            candidate: indexOf "Public" (candidate.sections or [ ]) != null
          ) null libraryValues.files;
          options = indexOf "Options" shape.sections;
          public = indexOf "Public" file.sections;
          shape = indexOf "shape" public.sections;
        in
        options != null && options.bodyFile != null && options.usage == "";
      message = "the option type's shape is rendered from the base's own options renderer";
    }
    {
      assertion =
        let
          entry = indexOf "probe" file.sections;
          file = lib.findFirst (
            candidate: indexOf "probe" (candidate.sections or [ ]) != null
          ) null (exampleDocs "withExample").files;
        in
        entry.description == "Enables the example subsystem.";
      message = "a module that sets meta.description is documented with that description";
    }
    {
      assertion =
        let
          mentions = needle: lib.any (lib.hasInfix needle) problems.problems;
          problems = exampleDocs "badExample";
        in
        mentions "bogus.deep"
        && mentions "example.enabled"
        && lib.length (lib.filter (lib.hasInfix "example `bad` sets bogus.deep") problems.problems) == 1;
      message = "an example that sets an undeclared option or a mistyped value is reported once as a documentation problem (problems: ${lib.concatStringsSep " | " (exampleDocs "badExample").problems})";
    }
    {
      assertion = (exampleDocs "packageExample").problems == [ ];
      message = "a module whose example sets a package option is documented without recursing into the derivation";
    }
    {
      assertion =
        let
          built = inputs.self.lib.internal.buildDocumented.function {
            name = "probePositional";
            value = decl;
          };
          decl = {
            __functor = _self: args: args;
            meta = {
              args = [
                {
                  description = "an integer";
                  type = lib.types.int;
                }
              ];
              description = "Probe positional function.";
            };
          };
          errorText = builtins.tryEval (built "wrong");
        in
        !errorText.success;
      message = "a positional argument rejected by its declared type fails with a type error, not a missing attribute name";
    }
    {
      assertion =
        let
          named = inputs.self.lib.internal.buildDocumented.function {
            name = "probeNamedReturns";
            value = namedDecl;
          };
          namedBad = builtins.tryEval (named {
            value = "wrong";
          });
          namedDecl = {
            __functor = _self: { value }: value;
            meta = {
              args.value.type = lib.types.anything;
              description = "Returns its value after checking the declared result type.";
              returns = {
                description = "an integer result";
                type = lib.types.int;
              };
            };
          };
          namedGood = builtins.tryEval (named {
            value = 1;
          });
          positional = inputs.self.lib.internal.buildDocumented.function {
            name = "probePositionalReturns";
            value = positionalDecl;
          };
          positionalBad = builtins.tryEval (positional 1 2);
          positionalDecl = {
            __functor =
              _self: a: b:
              "${toString (a + b)}";
            meta = {
              args = [
                { type = lib.types.int; }
                { type = lib.types.int; }
              ];
              description = "Returns a string despite declaring an integer result.";
              returns = {
                description = "an integer result";
                type = lib.types.int;
              };
            };
          };
        in
        namedGood.success && namedGood.value == 1 && !namedBad.success && !positionalBad.success;
      message = "buildDocumented.function enforces meta.returns type on both named and positional functor results";
    }
    {
      assertion =
        let
          built = inputs.self.lib.internal.buildDocumented.function {
            name = "probeDefault";
            value = decl;
          };
          decl = {
            __functor = _self: args: args;
            meta = {
              args = {
                optional = {
                  default = 7;
                  description = "an integer with a default";
                  type = lib.types.int;
                };
                required = {
                  description = "a string";
                  type = lib.types.str;
                };
              };
              description = "Probe named function.";
            };
          };
        in
        (built { required = "x"; }).optional == 7
        &&
          (built {
            optional = 3;
            required = "x";
          }).optional == 3;
      message = "a named argument that declares a default uses it when omitted and accepts an explicit value";
    }
    {
      assertion =
        let
          built = inputs.self.lib.internal.documentation.build (
            args
            // {
              modules = {
                configuration = { lib, ... }: {
                  meta.description = "Declares the shared option the implementation module reads.";
                  options.shared = lib.mkOption {
                    default = "from-configuration";
                    description = "Shared value declared in configuration.";
                    type = lib.types.str;
                  };
                };
                impl =
                  { lib, config, ... }:
                  {
                    config = lib.mkIf config.impl.enable {
                      environment.variables.FROM_SHARED = config.shared;
                    };
                    meta.description = "The implementation module.";
                    options.impl = lib.mkOption {
                      default = false;
                      description = "Implementation option declared outside configuration.";
                      type = lib.types.bool;
                    };
                  };
              };
            }
          );
        in
        built.problems == [ ];
      message = "a module whose option reads a sibling module's value is documented at a scope that includes that sibling";
    }
    {
      assertion = documentation.problems == [ ];
      message = "every documented thing states how to use it and the flake description states what the flake is for (problems: ${lib.concatStringsSep " | " documentation.problems})";
    }
    {
      assertion = !failingAssertion.success;
      message = "an assertion that does not hold fails evaluation instead of reporting problems";
    }
    {
      assertion =
        lib.any (lib.hasInfix "too short to say what this flake is for")
          (inputs.self.lib.internal.documentation.build (args // { description = "too short"; })).problems;
      message = "a flake description too short to state what the flake is for is reported";
    }
    {
      assertion = lib.any (lib.hasInfix "the flake description is empty") broken.problems;
      message = "a flake whose description is empty is reported, because the description is the only statement of purpose";
    }
    {
      assertion = lib.any (lib.hasInfix "positional: is a function that declares no meta.description") broken.problems;
      message = "a function whose arguments and purpose cannot be read is reported instead of being documented as uncallable";
    }
    {
      assertion = lib.any (lib.hasInfix "usage line carries no language label") (
        inputs.self.lib.internal.documentation.problems {
          description = "A fixture description long enough to satisfy the purpose rule.";
          sections = [
            (inputs.self.lib.internal.section.make {
              title = "unlabelled";
              type = "derivation";
              usage = "nix build .#thing";
            })
          ];
        }
      );
      message = "a snippet whose language is not stated is reported, because a fenced block without a language renders without highlighting";
    }
    {
      assertion = lib.any (lib.hasInfix "names no type, so what the thing is cannot be stated") (
        inputs.self.lib.internal.documentation.problems {
          description = "A fixture description long enough to satisfy the purpose rule.";
          sections = [
            (inputs.self.lib.internal.section.make {
              language = "sh";
              title = "untyped";
              usage = "nix build .#thing";
            })
          ];
        }
      );
      message = "a thing documented without a type is reported, because the reader cannot tell what it is";
    }
    {
      assertion =
        inputs.self.lib.internal.section.tests { inherit (testedPackage) tests; }
        == "[assertions](#assertions), undocumented";
      message = "a passthru.tests entry naming a documented check becomes a link to that check, and one naming nothing documented stays plain text";
    }
    {
      assertion =
        map (test: test.documented) testedPackage.tests == [
          true
          false
        ];
      message = "each passthru.tests entry records whether the check it names is documented";
    }
    {
      assertion = lib.any (file: file.relative == "lib/README.md") documentation.files;
      message = "the library is documented in lib/README.md, next to the code it describes";
    }
    {
      assertion =
        map (section: section.title)
          (lib.findFirst (file: file.relative == "lib/README.md") null splitDocumentation.files).sections == [
          "Public"
          "Internal"
        ];
      message = "a library with public and internal functions states which is which, in one document, under Public and Internal headings";
    }
    {
      assertion =
        builtins.attrNames inputs.self.lib == [
          "internal"
          "resultEvals"
          "types"
        ];
      message = "the library exposes resultEvals and lib.types publicly while keeping the rest internal, because consumers pass result evaluators and type declarations into metadata and call the base flake directly for everything else";
    }
    {
      assertion =
        builtins.attrNames inputs.self.lib.types == [
          "moduleConfiguration"
          "outputs"
          "resultBlock"
          "resultValue"
        ]
        && inputs.self.lib.types.outputs.check { }
        && inputs.self.lib.types.moduleConfiguration.check { }
        && inputs.self.lib.types.resultValue.check "value"
        && inputs.self.lib.types.resultBlock.check {
          __docResultBlock = {
            format = true;
            language = "nix";
            text = "x";
          };
        }
        && !(inputs.self.lib.types.resultBlock.check { });
      message = "lib.types defines only the flake's return value types instead of re-exporting the nixpkgs type set";
    }
    {
      assertion = builtins.attrNames inputs.self.lib.internal != [ ];
      message = "the functions that are not part of the consuming surface are grouped under lib.internal";
    }
    {
      assertion =
        bulletLines documentation "Packages" != [ ]
        && lib.all (line: lib.hasInfix ") — " line) (bulletLines documentation "Packages");
      message = "each package in the index states its description after the link";
    }
    {
      assertion =
        bulletLines documentedChecks "Checks"
        == [ "- [probe](checks/README.md#probe) — Program that produces a familiar, friendly greeting" ];
      message = "checks are listed in the index with the description they state, like every other documented thing";
    }
    {
      assertion =
        let
          lines = bulletLines documentation "Packages";
        in
        lines == lib.sort (a: b: a < b) lines;
      message = "the entries of a section are listed in alphabetical order";
    }
    {
      assertion = runnablePackage.usage == "nix run .#runnable";
      message = "a package with a mainProgram is documented as runnable, not as something to build";
    }
    {
      assertion = buildOnlyPackage.usage == "nix build .#buildable";
      message = "a package without a mainProgram is documented as something to build";
    }
    {
      assertion = formatterPackage.usage == "nix fmt";
      message = "the derivation the flake exposes as its formatter is documented as nix fmt";
    }
    {
      assertion = appPackage.usage == "nix run .#probe";
      message = "an app is documented as something to run, without the system in the example";
    }
    {
      assertion =
        configurationPackage.usage == "nix build .#nixosConfigurations.host.config.system.build.toplevel";
      message = "a NixOS configuration is documented with the attribute path that builds it";
    }
    {
      assertion = functionPackage.usage == "lib.internal.section.group { body, sections, title }";
      message = "a function is documented under the namespace it is actually reachable from, with its argument shape";
    }
    {
      assertion =
        indexOf "Library"
          (inputs.self.lib.internal.documentation.build (args // { library = { }; })).sections == null;
      message = "a library that is entirely internal is documented in lib/README.md and adds no Library section to the index";
    }
    {
      assertion =
        let
          section = indexOf "Library" (inputs.self.lib.internal.documentation.build argsWithPublicLibrary)
          .sections;
        in
        section != null
        && lib.hasInfix "probeFn" section.body
        && !(lib.hasInfix "descriptionsProblems" section.body);
      message = "a library with public and internal functions lists the public ones in the index and none of the internal ones";
    }
    {
      assertion = args.checks == { } && args.internalLibrary == inputs.self.lib.internal;
      message = "the documentation arguments are derived from the flake: its internal library, and the checks the caller chose to document";
    }
    {
      assertion =
        args.modules == inputs.self.nixosModules
        && args.packages == inputs.self.packages.${pkgs.stdenv.hostPlatform.system}
        && args.formatter == inputs.self.formatter.${pkgs.stdenv.hostPlatform.system}
        && builtins.attrNames args.library == [ "resultEvals" ];
      message = "the documentation arguments are derived from the flake: its modules, packages, formatter and public result evaluators";
    }
    {
      assertion =
        let
          expected = map (name: "nix flake init -t ${inputs.self.url}#${name}") (
            builtins.attrNames inputs.self.templates
          );
          file = lib.findFirst (each: each.relative == "templates/README.md") null documentation.files;
          usages = map (section: section.usage) (if file == null then [ ] else file.sections);
        in
        usages == expected && expected != [ ];
      message = "each template is documented with the public command that instantiates it, nix flake init -t <flake url>#<name>";
    }
    {
      assertion =
        let
          body = if section == null then "" else section.body;
          section = indexOf "Packages" documentation.sections;
        in
        !(lib.hasInfix "docs-integration" body);
      message = "a package marked meta.internal is not documented, so a check that only runs outside the sandbox stays out of the README";
    }
    {
      assertion =
        let
          probe = inputs.self.lib.internal.documentation.build (
            args
            // {
              packages = args.packages // {
                hidden = pkgs.hello.overrideAttrs (_: {
                  meta.internal = true;
                });
              };
            }
          );
          section = indexOf "Packages" probe.sections;
        in
        !(lib.hasInfix "hidden" (if section == null then "" else section.body));
      message = "the internal marking is what hides a package, not its name";
    }
    {
      assertion =
        let
          present = map (section: section.title) documentation.sections;
        in
        present == lib.filter (title: lib.elem title present) canonicalOrder;
      message = "the index lists its sections in the canonical order, whatever subset of them the flake has: ${
        lib.concatStringsSep ", " (map (section: section.title) documentation.sections)
      }";
    }
    {
      assertion =
        let
          section = indexOf "Usage" documentation.sections;
        in
        section != null
        && section.type == "function"
        && section.language == "nix"
        && section.returns != null
        && section.returns.returnType == "attribute set of flake outputs"
        && lib.hasInfix "client flake's outputs" section.returns.returnDescription
        && lib.hasPrefix "inputs.<flake> {" section.usage
        && lib.all (argument: lib.hasInfix argument.argument section.usage) section.arguments
        && map (argument: argument.argument) section.arguments == builtins.attrNames inputs.self.meta.args
        && lib.all (
          argument: argument.argumentType != "" && argument.argumentDescription != ""
        ) section.arguments;
      message = "the flake's own call shape is documented as a Usage section, with every argument its functor declares, each stating a type and what it means";
    }
    {
      assertion =
        let
          section =
            indexOf "Usage"
              (inputs.self.lib.internal.documentation.build (args // { flake = null; })).sections;
        in
        section == null;
      message = "a flake whose functor declares no meta.args gets no Usage section, so stray metadata cannot invent a call shape";
    }
    {
      assertion =
        let
          built = inputs.self.lib.internal.documentation.build (
            args
            // {
              flake.meta.args.probe = {
                description = "value the client's functor returns";
                type = lib.types.str;
              };
            }
          );
        in
        indexOf "Usage" built.sections == null
        && lib.any (
          problem: lib.hasInfix "meta.args" problem && lib.hasInfix "__functor" problem
        ) built.problems;
      message = "a flake that declares meta.args without a __functor gets no Usage section and reports a documentation problem";
    }
    {
      assertion =
        renderedNested == [
          "printf '%s\n\n' '<a id=\"probe\"></a>' >> $out/README.md"
          "printf '%s\n\n' '### probe' >> $out/README.md"
          "printf '```%s\\n%s\\n```\\n\\n' sh 'nix run .#probe' >> $out/README.md"
          "printf '*Type:* %s\n\n' template >> $out/README.md"
        ];
      message = "a section nested in another renders one heading level deeper, with the language on the fence and its type stated";
    }
    {
      assertion =
        let
          body = if section == null then "" else section.body;
          section = indexOf "Checks" withReexports.sections;
        in
        lib.hasInfix "genuine" body
        && !(lib.hasInfix "devshell-probe" body)
        && !(lib.hasInfix "pkgs-probe" body)
        && !(lib.hasInfix "shared" body);
      message = "checks that merely re-export a devshell or a package, or that share a name with a package, are not documented a second time";
    }
    {
      assertion =
        (inputs.self.lib.internal.document.template {
          name = "probe";
          template.description = "probe template";
        }).usage == "nix flake init -t .#probe";
      message = "a flake that states no url documents its templates with the relative reference, nix flake init -t .#<name>";
    }
    {
      assertion = internalCalls == [ ];
      message = "the template only calls the public library, so a function it needs cannot stay internal: ${lib.concatStringsSep ", " (map toString internalCalls)}";
    }
    {
      assertion =
        importedFunction.documented
        && importedFunction.description == "Summarises the second function, defined in another file."
        && (lib.head importedFunction.arguments).argumentType == "anything"
        && (lib.head importedFunction.arguments).argumentDescription == "the value the function returns";
      message = "a documented declaration is read from the meta it carries: its description, and each argument's type and description";
    }
    {
      assertion =
        rfc145Function.documented
        && rfc145Function.description == "Adds two numbers together."
        &&
          (lib.map (arg: arg.argumentType) rfc145Function.arguments) == [
            "signed integer"
            "signed integer"
          ]
        &&
          (lib.map (arg: arg.argumentDescription) rfc145Function.arguments) == [
            "left addend"
            "right addend"
          ];
      message = "each argument states the option type it accepts and what it means, so the reader is told how to check a call and what to pass";
    }
    {
      assertion =
        let
          section = indexOf "examples" rfc145Function.sections;
        in
        section != null
        &&
          map (block: block.text) section.blocks == [
            "lib.add { a = 1; b = 2; }"
            "3"
          ]
        && (lib.head section.blocks).language == "nix"
        && (lib.head section.blocks).format == true
        && (lib.head section.blocks).fallback == false
        && (lib.last section.blocks).language == "nix"
        && (lib.last section.blocks).format == true
        && (lib.last section.blocks).fallback == true
        && section.description == "Adds one and two."
        && map (child: child.title) section.sections == [ "alpha" ]
        &&
          map (block: block.text) (lib.head section.sections).blocks == [
            "lib.add { a = 10; b = 5; }"
            "15"
          ]
        && (lib.head section.sections).description == "Adds ten and five.";
      message = "a function's examples take an attribute set of named args or a list of positional args, invoke the functor to evaluate each result, and render the derived call and result under the default heading or titled child sections";
    }
    {
      assertion =
        let
          file = lib.findFirst (file: file.relative == "lib/README.md") null documentation.files;
          format = indexOf "format" resultEvals.sections;
          lines = inputs.self.lib.internal.section.render {
            depth = 4;
            formatter = "";
            s = format;
          };
          module = indexOf "module" resultEvals.sections;
          moduleExamples = indexOf "examples" module.sections;
          public = indexOf "Public" file.sections;
          resultEvals = indexOf "resultEvals" public.sections;
        in
        format.returns != null
        && format.returns.returnType == "typed code block returned to the documentation renderer"
        && lib.hasInfix "typed code block" format.returns.returnDescription
        && lib.any (line: lib.hasInfix "*Returns:*" line) lines
        &&
          lib.all
            (
              name:
              let
                entry = indexOf name resultEvals.sections;
                examples = indexOf "examples" entry.sections;
              in
              examples != null
              && map (block: block.text) examples.blocks != [ ]
              && lib.hasInfix "lib.resultEvals.${name}" (lib.head examples.blocks).text
            )
            [
              "arguments"
              "format"
              "module"
              "flakeOutputs"
              "value"
            ]
        && lib.hasInfix "lib.resultEvals.module" (lib.head moduleExamples.blocks).text
        && lib.hasInfix "<function>" (lib.head moduleExamples.blocks).text
        && lib.hasInfix "resultEvalProbe = {" (lib.elemAt moduleExamples.blocks 1).text
        && lib.hasInfix "enabled = true;" (lib.elemAt moduleExamples.blocks 1).text;
      message = "resultEvals entries declare meta.returns types and descriptions, render a Returns line, and document default examples, with module declaring and configuring an option in lib/README.md";
    }
    {
      assertion =
        let
          examples = indexOf "examples" section.sections;
          result = lib.elemAt examples.blocks 1;
          section = inputs.self.lib.internal.document.function {
            fn = inputs.self.lib.resultEvals.flakeOutputs;
            name = "flakeOutputs";
            namespace = "lib";
          };
        in
        section.returns != null
        && result.language == "nix"
        && lib.hasInfix "packages" result.text
        && lib.hasInfix "nixosConfigurations" result.text
        && lib.hasInfix "nixosModules" result.text
        && lib.hasInfix "templates" result.text
        && lib.hasInfix "lib" result.text
        && lib.hasInfix "resultEvals" result.text
        && lib.hasInfix "sample" result.text;
      message = "the flakeOutputs result evaluator summarizes packages, configurations, modules and templates as a Nix code block";
    }
    {
      assertion =
        let
          inherit (moduleExample) blocks;
          examples = indexOf "examples" value.sections;
          file = lib.findFirst (file: file.relative == "lib/README.md") null documentation.files;
          moduleExample = lib.findFirst (entry: entry.title == "module") null examples.sections;
          public = indexOf "Public" file.sections;
          resultEvals = indexOf "resultEvals" public.sections;
          value = indexOf "value" resultEvals.sections;
        in
        moduleExample != null
        && lib.length blocks == 2
        && (lib.elemAt blocks 0).language == "nix"
        && lib.hasInfix "lib.resultEvals.value" (lib.elemAt blocks 0).text
        && (lib.elemAt blocks 1).language == "text"
        && (lib.elemAt blocks 1).format == false
        && lib.hasInfix "<function>" (lib.elemAt blocks 1).text;
      message = "the value resultEvals example for the module function renders the verbatim function placeholder, showing the difference from evaluating the module configuration";
    }
    {
      assertion =
        let
          section = inputs.self.lib.internal.document.function {
            fn = {
              __functor = _self: _: 1;
              meta = {
                args.value = { };
                description = "Has a non-function argsEval.";
                examples.default = {
                  args.value = 1;
                  argsEval = 1;
                };
              };
            };
            name = "badArgsEval";
            namespace = "lib";
          };
        in
        lib.any (problem: lib.hasInfix "argsEval is not a function" problem) section.problems;
      message = "an example argsEval must be a function";
    }
    {
      assertion =
        let
          section = inputs.self.lib.internal.document.function {
            fn = {
              __functor = _self: _: 1;
              meta = {
                args.value = { };
                description = "Has an argsEval returning malformed target and args.";
                examples.default = {
                  args.value = 1;
                  argsEval = _: {
                    args = 1;
                    target = 1;
                  };
                };
              };
            };
            name = "badArgsEvalReturn";
            namespace = "lib";
          };
        in
        lib.any (problem: lib.hasInfix "must return a string target" problem) section.problems
        && lib.any (
          problem: lib.hasInfix "args is not a Nix resultEvals typed code block" problem
        ) section.problems;
      message = "an example argsEval must return a string target and a Nix resultEvals typed code block in args";
    }
    {
      assertion =
        !(builtins.tryEval
          (inputs.self.lib.resultEvals.arguments {
            inheritArgs = [ "missing" ];
            value.present = 1;
          }).__docResultBlock.text
        ).success;
      message = "resultEvals.arguments rejects an inheritArgs name that value does not supply";
    }
    {
      assertion =
        let
          section = inputs.self.lib.internal.document.function {
            fn = {
              __functor = _self: _: 1;
              meta = {
                args.value = { };
                description = "Has a free-form call override.";
                examples.default = {
                  args.value = 1;
                  call = "lib.badCall { value = 2; }";
                };
              };
            };
            name = "badCall";
            namespace = "lib";
          };
        in
        lib.any (problem: lib.hasInfix "call is not supported" problem) section.problems;
      message = "the free-form call override is rejected so rendered calls come from args";
    }
    {
      assertion =
        let
          section =
            indexOf "examples"
              (inputs.self.lib.internal.document.function {
                fn = functionFixture.positionalAdd;
                name = "positionalAdd";
                namespace = "lib";
              }).sections;
        in
        section != null
        &&
          map (block: block.text) section.blocks == [
            "lib.positionalAdd 1 2"
            "3"
          ]
        && section.description == "Adds one and two.";
      message = "a function with positional meta.args takes a list of args, invoking the curried functor to derive the call text and result";
    }
    {
      assertion =
        let
          section =
            indexOf "examples"
              (inputs.self.lib.internal.document.function {
                fn = functionFixture.greet;
                name = "greet";
                namespace = "lib";
              }).sections;
        in
        section != null
        &&
          map (block: block.text) section.blocks == [
            "lib.greet { name = \"world\"; }"
            "\"hello world\""
          ];
      message = "a function example returning a string renders its result as quoted Nix source";
    }
    {
      assertion =
        let
          inherit ((lib.last section.blocks)) text;
          section =
            indexOf "examples"
              (inputs.self.lib.internal.document.function {
                inherit pkgs;
                flake = inputs.self;
                fn = functionFixture.moduleConfig;
                name = "moduleConfig";
                namespace = "lib";
              }).sections;
        in
        section != null
        && lib.hasPrefix "{" text
        && lib.hasInfix "docsProbe" text
        && lib.hasInfix "enabled = true" text
        && !(lib.hasInfix "<function" text);
      message = "a function example whose result is a NixOS module is evaluated with the module documentation harness and renders the configuration it produces for the options it introduces";
    }
    {
      assertion =
        let
          inherit ((lib.last section.blocks)) text;
          decl = functionFixture.greet // {
            meta = functionFixture.greet.meta // {
              examples.default = {
                args.name = "world";
                resultEval =
                  {
                    args,
                    value,
                    ...
                  }:
                  {
                    greeting = value;
                    who = args.name;
                  };
              };
            };
          };
          section =
            indexOf "examples"
              (inputs.self.lib.internal.document.function {
                inherit pkgs;
                fn = decl;
                name = "greet";
                namespace = "lib";
              }).sections;
        in
        lib.hasInfix "greeting = \"hello world\"" text && lib.hasInfix "who = \"world\"" text;
      message = "a function example can supply its own result evaluator function, which receives the evaluated value and example context and returns the value to pretty-print";
    }
    {
      assertion =
        let
          inherit ((lib.last section.blocks)) text;
          decl = functionFixture.greet // {
            meta = functionFixture.greet.meta // {
              examples.default = {
                args.name = "world";
                resultEval = inputs.self.lib.resultEvals.value;
              };
            };
          };
          section =
            indexOf "examples"
              (inputs.self.lib.internal.document.function {
                fn = decl;
                name = "greet";
                namespace = "lib";
              }).sections;
        in
        text == "\"hello world\"";
      message = "the public value result evaluator can be assigned to resultEval and renders the function result unchanged";
    }
    {
      assertion =
        let
          inherit ((lib.last section.blocks)) text;
          decl = functionFixture.moduleConfig // {
            meta = functionFixture.moduleConfig.meta // {
              examples.default = {
                args.enabled = true;
                resultEval = inputs.self.lib.resultEvals.module;
              };
            };
          };
          section =
            indexOf "examples"
              (inputs.self.lib.internal.document.function {
                inherit pkgs;
                flake = inputs.self;
                fn = decl;
                name = "moduleConfig";
                namespace = "lib";
              }).sections;
        in
        lib.hasInfix "docsProbe" text && lib.hasInfix "enabled = true" text;
      message = "the public module result evaluator can be assigned to resultEval and renders the configuration the returned module produces";
    }
    {
      assertion =
        let
          inherit ((lib.last section.blocks)) text;
          decl = {
            __functor = _self: _: {
              alpha = 1;
              beta = "two";
            };
            meta = {
              args = { };
              description = "Returns an attribute set for the format result evaluator.";
              examples.default = {
                args = { };
                resultEval = inputs.self.lib.resultEvals.format;
              };
            };
          };
          section =
            indexOf "examples"
              (inputs.self.lib.internal.document.function {
                fn = decl;
                name = "attributes";
                namespace = "lib";
              }).sections;
        in
        lib.hasPrefix "{" text && lib.hasInfix "alpha = 1" text && lib.hasInfix "beta = \"two\"" text;
      message = "the public format result evaluator pretty-prints a returned attrset as raw Nix text instead of quoting the text";
    }
    {
      assertion =
        let
          decl = {
            __functor =
              _self: _: x:
              x + 1;
            meta = {
              args = { };
              description = "Returns a non-module function.";
              examples.default.args = { };
            };
          };
          lines = inputs.self.lib.internal.section.render {
            depth = 4;
            formatter = lib.getExe inputs.self.formatter.${pkgs.stdenv.hostPlatform.system};
            s = section;
          };
          result = lib.last section.blocks;
          section =
            indexOf "examples"
              (inputs.self.lib.internal.document.function {
                fn = decl;
                name = "returnsFunction";
                namespace = "lib";
              }).sections;
        in
        result.language == "text"
        && result.format == false
        && lib.hasInfix "<function" result.text
        && lib.any (line: lib.hasInfix " text " line && lib.hasInfix "<function" line) lines
        && !(lib.any (line: lib.hasInfix "formatCode" line && lib.hasInfix "<function" line) lines);
      message = "a non-module function result is a verbatim code block: it renders under a text fence without being passed through the formatter";
    }
    {
      assertion =
        let
          decl = {
            __functor =
              _self: _:
              {
                x,
                y ? 2,
              }:
              x + y;
            meta = {
              args = { };
              description = "Returns a non-module function with arguments.";
              examples.default.args = { };
            };
          };
          lines = inputs.self.lib.internal.section.render {
            depth = 4;
            formatter = lib.getExe inputs.self.formatter.${pkgs.stdenv.hostPlatform.system};
            s = section;
          };
          result = lib.last section.blocks;
          section =
            indexOf "examples"
              (inputs.self.lib.internal.document.function {
                fn = decl;
                name = "returnsFormalFunction";
                namespace = "lib";
              }).sections;
        in
        result.language == "text"
        && result.format == false
        && result.text == "<function, args: {x, y?}>"
        && lib.any (line: lib.hasInfix " text " line && lib.hasInfix "<function, args: {x, y?}>" line) lines
        && !(lib.any (line: lib.hasInfix "formatCode" line && lib.hasInfix "<function, args:" line) lines);
      message = "a non-module function result with arguments renders its formal arguments verbatim under a text fence without invoking the formatter";
    }
    {
      assertion =
        let
          examples = indexOf "examples" made.sections;
          made = inputs.self.lib.internal.section.make {
            examples = {
              default = {
                blocks = [
                  {
                    fallback = false;
                    format = true;
                    language = "nix";
                    text = "default block";
                  }
                ];
                description = "Default example description.";
              };
              extra = {
                blocks = [
                  {
                    format = false;
                    language = "text";
                    text = "extra block";
                  }
                ];
                description = "Extra example description.";
              };
            };
            title = "probe";
            usage = "";
          };
        in
        examples != null
        && examples.title == "examples"
        && examples.description == "Default example description."
        && map (block: block.text) examples.blocks == [ "default block" ]
        && map (child: child.title) examples.sections == [ "extra" ]
        && map (block: block.text) (lib.head examples.sections).blocks == [ "extra block" ]
        && (lib.head (lib.head examples.sections).blocks).format == false;
      message = "section.examples adds a child section titled examples, renders the default example inline, and makes every other example a titled child subsection";
    }
    {
      assertion =
        let
          decl = {
            __functor =
              _self: _:
              {
                lib,
                ...
              }:
              throw "probe module failure ${lib.trivial.release}";
            meta = {
              args = { };
              description = "Builds a module whose evaluation fails.";
              examples.default.args = { };
            };
          };
          section = inputs.self.lib.internal.document.function {
            inherit pkgs;
            flake = inputs.self;
            fn = decl;
            name = "brokenModule";
            namespace = "lib";
          };
        in
        !(builtins.tryEval section.problems).success;
      message = "a module result whose evaluation fails propagates as an evaluation failure instead of rendering a partial configuration";
    }
    {
      assertion =
        let
          decl = functionFixture.moduleConfig // {
            meta = functionFixture.moduleConfig.meta // {
              examples.default = {
                args.enabled = true;
                resultEval = "bogus";
              };
            };
          };
          section = inputs.self.lib.internal.document.function {
            inherit pkgs;
            fn = decl;
            name = "moduleConfig";
            namespace = "lib";
          };
        in
        lib.any (problem: lib.hasInfix "resultEval is not a function" problem) section.problems
        && !(lib.any (child: child.title == "examples") section.sections);
      message = "a non-function resultEval is reported as a documentation problem and renders no example";
    }
    {
      assertion =
        let
          decl = functionFixture.positionalAdd // {
            meta = functionFixture.positionalAdd.meta // {
              examples.default = {
                args = [ 1 ];
                description = "Supplies too few positional arguments.";
              };
            };
          };
          section = inputs.self.lib.internal.document.function {
            fn = decl;
            name = "positionalAdd";
            namespace = "lib";
          };
        in
        lib.any (
          problem: lib.hasInfix "supplies 1 positional arguments" problem && lib.hasInfix "takes 2" problem
        ) section.problems
        && !(lib.any (child: child.title == "examples") section.sections);
      message = "a positional example with too few args is reported as an arity problem and renders no partial-application result";
    }
    {
      assertion =
        let
          section = inputs.self.lib.internal.document.function {
            fn = {
              __functor = _self: _: null;
              meta = {
                args = { };
                description = "Function whose example states no args.";
                examples.default.description = "States no args.";
              };
            };
            name = "probeMissingArgs";
            namespace = "lib";
          };
        in
        lib.any (lib.hasInfix "states no args, so it cannot be invoked") section.problems
        && !(lib.any (child: child.title == "examples") section.sections);
      message = "a malformed function example renders no call block, so the README cannot contain an invocation the example never stated";
    }
    {
      assertion =
        let
          decl = functionFixture.add // {
            meta = functionFixture.add.meta // {
              examples = null;
            };
          };
          section = inputs.self.lib.internal.document.function {
            fn = decl;
            name = "add";
            namespace = "lib";
          };
        in
        section.problems == [ ] && !(lib.any (child: child.title == "examples") section.sections);
      message = "function meta.examples = null is treated as no examples, matching the module option default";
    }
    {
      assertion =
        let
          lines = inputs.self.lib.internal.section.render {
            depth = 4;
            formatter = lib.getExe inputs.self.formatter.${pkgs.stdenv.hostPlatform.system};
            s = section;
          };
          section = indexOf "examples" rfc145Function.sections;
        in
        lib.length lines == 14
        && lib.any (
          line:
          lib.hasPrefix "formatted=$(formatCode nix " line && lib.hasInfix "lib.add { a = 1; b = 2; }" line
        ) lines
        && lib.any (
          line:
          lib.hasPrefix "formatted=$(formatCode nix " line
          && lib.hasInfix "formatCode nix 3 2>/dev/null" line
          && lib.hasInfix "formatted=3" line
        ) lines
        && lib.any (
          line:
          lib.hasPrefix "printf '```%s" line
          && lib.hasInfix " nix " line
          && lib.hasInfix "\"$formatted\"" line
        ) lines
        && lib.any (line: lib.hasInfix "Adds one and two." line) lines
        && lib.any (line: lib.hasInfix "Adds ten and five." line) lines
        && !(lib.any (line: lib.hasInfix "##### default" line) lines)
        && lib.any (line: lib.hasInfix "##### alpha" line) lines;
      message = "a function's examples render their description prose and paired fenced nix blocks, the default directly under examples and the rest under headings titled by their key";
    }
    {
      assertion =
        let
          formatter = lib.getExe inputs.self.formatter.${pkgs.stdenv.hostPlatform.system};
          lines = inputs.self.lib.internal.section.render {
            inherit formatter;
            depth = 2;
            s = inputs.self.lib.internal.section.make {
              language = "sh";
              title = "probe";
              usage = "nix run .#probe";
            };
          };
        in
        lib.any (
          line:
          lib.hasInfix "formatted=$(formatCode sh 'nix run .#probe' 2>/dev/null)" line
          && lib.hasInfix "formatted='nix run .#probe'" line
        ) lines;
      message = "code blocks other than nix, such as sh, are passed to the flake formatter with their language as the file extension, keeping them verbatim when no formatter matches or parsing fails";
    }
    {
      assertion =
        let
          command = builtins.unsafeDiscardStringContext file.doc.buildCommand;
          documented = inputs.self.lib.internal.documentation.build args;
          file = lib.findFirst (entry: entry.relative == "lib/README.md") null documented.files;
          formatter = builtins.unsafeDiscardStringContext (
            lib.getExe inputs.self.formatter.${pkgs.stdenv.hostPlatform.system}
          );
        in
        lib.hasInfix formatter command
        && lib.hasInfix "formatCode()" command
        && lib.hasInfix "snippet.$1" command
        && !(lib.hasInfix "nixfmt" command);
      message = "documentation formats code snippets with the flake's formatter implementation, using the fence language as the file extension instead of a hardcoded nixfmt";
    }
    {
      assertion =
        let
          built = inputs.self.lib.internal.documentation.build (
            args
            // {
              library.probeBrokenExample = {
                __functor = _self: _: null;
                meta = {
                  args = { };
                  description = "Function whose examples are malformed.";
                  examples = {
                    broken.description = "States no args.";
                    wrongDescription = {
                      args = { };
                      description = 42;
                    };
                  };
                };
              };
            }
          );
        in
        lib.any (
          problem:
          lib.hasInfix "broken" problem && lib.hasInfix "states no args, so it cannot be invoked" problem
        ) built.problems
        && lib.any (
          problem:
          lib.hasInfix "wrongDescription" problem && lib.hasInfix "description is not a string" problem
        ) built.problems;
      message = "missing args and a non-string description are reported as documentation problems";
    }
    {
      assertion =
        let
          built = inputs.self.lib.internal.documentation.build (
            args
            // {
              library.probeFailingExample = {
                __functor = _self: _: null;
                meta = {
                  args = { };
                  description = "Function whose example fails the functor's argument checks.";
                  examples.default.args.nope = 1;
                };
              };
            }
          );
        in
        !(builtins.tryEval built.problems).success;
      message = "an example whose args fail the functor's checks propagates as an evaluation failure instead of rendering an empty result block";
    }
    {
      assertion =
        shadowedFunction.documented
        &&
          shadowedFunction.description
          == "Summarises the shadowed function, whose name also appears as a nested binding above it.";
      message = "an export whose name also appears as a nested binding elsewhere in the file is documented from its own meta, with no lookup to confuse the two";
    }
    {
      assertion =
        internalFunction.documented
        && lib.any (
          problem: lib.hasInfix "argument 'value' has no documented type" problem
        ) internalProblems;
      message = "an internal function's undocumented argument is reported too, because the internal surface is published and read like any other";
    }
    {
      assertion =
        !legacyFunction.documented
        && lib.elem "undocumented: is a function that declares no meta.description, so nothing states what it is for or what it accepts" legacyProblems;
      message = "a callable export that declares no meta.description is reported, so prose in a comment cannot stand in for documentation";
    }
    {
      assertion =
        let
          entry =
            let
              public =
                indexOf "Public"
                  (lib.findFirst (
                    candidate: indexOf "Public" (candidate.sections or [ ]) != null
                  ) null libraryFunctions.files).sections;
            in
            indexOf "readOptions" public.sections;
          options = indexOf "Options" (indexOf "opts" entry.sections).sections;
        in
        entry != null
        && lib.any (
          argument: argument.argument == "opts" && argument.argumentType == "submodule"
        ) entry.arguments
        && options != null
        && options.bodyFile != null;
      message = "an argument whose type is a submodule is documented with the shape of the options it accepts";
    }
    {
      assertion =
        (inputs.self.lib.internal.buildDocumented.function {
          name = "readOptions";
          value = functionFixture.readOptions;
        })
          {
            opts.enabled = false;
          } == false;
      message = "a documented declaration whose argument is a submodule accepts an option set that satisfies it";
    }
    {
      assertion =
        !(builtins.tryEval (
          (inputs.self.lib.internal.buildDocumented.function {
            name = "readOptions";
            value = functionFixture.readOptions;
          })
            {
              opts.enabled = "yes";
            }
        )).success;
      message = "a documented declaration whose argument is a submodule rejects a mistyped option, so the argument is validated as an option set and not only as an attribute set";
    }
    {
      assertion =
        let
          inherit
            (
              (inputs.self.lib.internal.documentation.build (
                args
                // {
                  internalLibrary.plain = x: x;
                  requireInternalDocumentation = false;
                }
              ))
            )
            problems
            ;
        in
        !(lib.any (lib.hasInfix "plain") problems);
      message = "an internal export that declares no meta.description is not reported, because the internal surface may stay opaque";
    }
    {
      assertion =
        let
          inherit
            (
              (inputs.self.lib.internal.documentation.build (
                args
                // {
                  internalLibrary.plain = x: x;
                  requireInternalDocumentation = true;
                }
              ))
            )
            problems
            ;
        in
        lib.any (lib.hasInfix "plain: is a function that declares no meta.description") problems;
      message = "a flake that requires internal documentation has an undocumented internal export reported, so the exemption is configurable";
    }
    {
      assertion =
        let
          built = inputs.self.lib.internal.buildDocumented.functions {
            data = {
              a = 1;
              b.c = 2;
            };
          };
        in
        built.data == {
          a = 1;
          b.c = 2;
        };
      message = "an export that holds no declaration is published untouched, so a table of plain data keeps its shape";
    }
    {
      assertion =
        let
          built = inputs.self.lib.internal.buildDocumented.functions cyclic;
          cyclic = rec {
            aSelf = cyclic;
            zFn = {
              __functor = _self: _: 9;
              meta.description = "Returns nine.";
            };
          };
        in
        builtins.isAttrs built.zFn
        && (built.zFn ? __functor)
        && (built.zFn ? meta)
        && builtins.isAttrs built.aSelf;
      message = "a self-referential export does not overflow the walk: the depth bound stops it and the cycle is left as it was";
    }
    {
      assertion =
        inputs.self.lib.internal.flake.description { root = ../.; } == ''
          SYNACKDOCHE GAMES - Base Flake

          shared formatter, pre-commit, checks and flake scaffolding
        '';
      message = "the purpose shown in every document is read from the description the flake states about itself";
    }
    {
      assertion =
        inputs.self.lib.internal.flake.description {
          root = ../fixtures/descriptions/quoted;
        } == "A quoted description stating what this fixture is for, long enough to satisfy the rule";
      message = "a quoted description is read back verbatim, so the documented purpose matches the flake";
    }
    {
      assertion =
        inputs.self.lib.internal.flake.description {
          root = ../fixtures/descriptions/inline;
        } == "An indented one-line description stating what this fixture is for, long enough";
      message = "an indented description whose text stays on the opening line is read back";
    }
    {
      assertion =
        let
          parsed = inputs.self.lib.internal.flake.description {
            root = ../fixtures/descriptions/escaped;
          };
        in
        lib.hasInfix "A multiline description that shows an escape sequence." parsed
        && lib.hasInfix "keep reading past this line." parsed;
      message = "a multiline description is not truncated at a line that shows an escape sequence";
    }
    {
      assertion =
        inputs.self.lib.internal.flake.description {
          root = ../fixtures/descriptions/absent;
        } == "";
      message = "a flake that states no description reads back empty, so the gate reports it instead of inventing one";
    }
    {
      assertion =
        let
          build =
            modules: (inputs.self.lib.internal.documentation.build (args // { inherit modules; })).problems;
          described = build {
            described = module // {
              meta.description = "States what the described fixture module is for.";
            };
          };
          module = {
            options.toy.enable = lib.mkOption {
              default = true;
              description = "A complete sentence describing this option's contract.";
              type = lib.types.bool;
            };
          };
          reports =
            name: problem: lib.hasInfix "${name}: is a module that declares no meta.description" problem;
          undescribed = build { undescribed = module; };
        in
        lib.any (reports "undescribed") undescribed && !(lib.any (reports "described") described);
      message = "a module that states no meta.description is reported, so a module cannot ship without saying what it is for";
    }
  ];
  broken = inputs.self.lib.internal.documentation.build (
    args
    // {
      description = "";
      library = args.library // {
        positional = value: value;
      };
    }
  );
  buildOnlyPackage = inputs.self.lib.internal.document.package {
    name = "buildable";
    package = pkgs.hello.overrideAttrs (old: {
      meta = builtins.removeAttrs (old.meta or { }) [ "mainProgram" ];
    });

  };
  bulletLines =
    document: groupTitle:
    let
      group = lib.findFirst (each: each.title == groupTitle) null document.sections;
    in
    if group == null || group.body == null then
      [ ]
    else
      lib.filter (line: lib.hasPrefix "- [" line) (lib.splitString "\n" group.body);
  canonicalOrder = [
    "Usage"
    "Templates"
    "Apps"
    "Systems"
    "Modules"
    "Packages"
    "Library"
    "Checks"
  ];
  configurationPackage = inputs.self.lib.internal.document.configuration {
    configuration = {
      config.networking.hostName = "host";
      pkgs.stdenv.hostPlatform.system = "x86_64-linux";
    };
    name = "host";
  };
  documentation = inputs.self.lib.internal.documentation.build args;
  documentedChecks = inputs.self.lib.internal.documentation.build (
    args
    // {
      checks.probe = pkgs.hello;
    }
  );
  evaluated = lib.evalModules {
    modules = [
      {
        options.assertions = lib.mkOption {
          apply =
            assertions:
            let
              failed = lib.filter (each: !each.assertion) assertions;
            in
            if failed == [ ] then
              assertions
            else
              throw "Failed assertions:\n${lib.concatMapStrings (each: "- ${each.message}\n") failed}";
          default = [ ];
          description = "Assertions this check makes; evaluation fails when one does not hold.";
          type = lib.types.listOf lib.types.unspecified;
        };
      }
      { assertions = assertionList; }
    ];
  };
  exampleDocs =
    name:
    inputs.self.lib.internal.documentation.build (
      args
      // {
        modules.probe = exampleModules.${name};
      }
    );
  exampleModules = {
    badExample =
      { lib, ... }:
      {
        meta = {
          description = "Enables the example subsystem.";
          examples.bad = {
            bogus.deep = true;
            example.enabled = "yes";
          };
        };
        options.example.enabled = lib.mkOption {
          default = false;
          type = lib.types.bool;
        };
      };
    packageExample =
      { lib, ... }:
      {
        meta = {
          description = "Sets a package-valued option in its worked example.";
          examples.default.probe.pkg = pkgs.hello;
        };
        options.probe.pkg = lib.mkOption {
          default = null;
          description = "The package the example sets.";
          type = lib.types.nullOr lib.types.package;
        };
      };
    storePathDefault =
      { lib, ... }:
      {
        meta.description = "Defaults an option to a path in the store.";
        options.probe.program = lib.mkOption {
          default = "${pkgs.hello}/bin/hello";
          type = lib.types.str;
        };
      };
    systemdUnit =
      { lib, config, ... }:
      {
        config = lib.mkIf config.probeUnit.enable {
          systemd.services.probe-unit = {
            serviceConfig.ExecStart = lib.escapeShellArgs (
              [ "probe" ] ++ map toString config.probeUnit.certificates
            );
            wantedBy = [ "multi-user.target" ];
          };
        };
        meta.description = "Runs a unit from the certificate list the NixOS module system provides.";
        options.probeUnit = {
          certificates = lib.mkOption {
            default = config.security.pki.certificateFiles;
            defaultText = lib.literalExpression "config.security.pki.certificateFiles";
            description = "Certificates the unit starts with, defaulted from the NixOS option that owns them.";
            type = lib.types.listOf lib.types.path;
          };
          enable = lib.mkEnableOption "the probe unit";
        };
      };
    wiringOnly = _: {
      config.systemd.services.probe-wiring.serviceConfig.ExecStart = "probe";
      meta.description = "Defines a NixOS unit without declaring an option of its own.";
    };
    withExample =
      { lib, ... }:
      {
        meta = {
          description = "Enables the example subsystem.";
          examples.default.example.enabled = true;
        };
        options.example.enabled = lib.mkOption {
          default = false;
          type = lib.types.bool;
        };
      };
    withExamples =
      { lib, ... }:
      {
        meta = {
          description = "Enables the example subsystem with more than one worked example.";
          examples = {
            aaa.example.enabled = false;
            default.example.enabled = true;
            zzz.example.enabled = true;
          };
        };
        options.example.enabled = lib.mkOption {
          default = false;
          type = lib.types.bool;
        };
      };
    withModuleArgs =
      {
        lib,
        flake,
        inputs,
        ...
      }:
      {
        imports = lib.optional (flake ? outPath) {
          options.probe-flake.inputCount = inputs.nixpkgs.lib.mkOption {
            default = builtins.length (builtins.attrNames inputs);
            description = "Number of inputs the module received from the flake.";
            type = inputs.nixpkgs.lib.types.int;
          };
        };
        meta.description = "Builds an import from the flake and its inputs, which a blueprint system provides to every module.";
      };
    withoutExample =
      { lib, ... }:
      {
        meta.description = "Enables the example subsystem.";
        options.example.enabled = lib.mkOption {
          default = false;
          type = lib.types.bool;
        };
      };
  };
  exampleSection = name: indexOf "examples" (moduleEntry name).sections;
  failingAssertion =
    builtins.tryEval
      (lib.evalModules {
        modules = [
          {
            options.assertions = lib.mkOption {
              apply =
                assertions:
                let
                  failed = lib.filter (each: !each.assertion) assertions;
                in
                if failed == [ ] then
                  assertions
                else
                  throw "Failed assertions:\n${lib.concatMapStrings (each: "- ${each.message}\n") failed}";
              default = [ ];
              type = lib.types.listOf lib.types.unspecified;
            };
          }
          {
            assertions = [
              {
                assertion = false;
                message = "toy.good: violates the rule";
              }
            ];
          }
        ];
      }).config.assertions;
  formatterPackage = inputs.self.lib.internal.document.package {
    formatter = pkgs.hello;
    name = "formatter";
    package = pkgs.hello;
  };
  functionFixture = import ../fixtures/library/functions.nix { inherit lib; };
  functionPackage = inputs.self.lib.internal.document.function {
    fn = inputs.self.lib.internal.section.group;
    name = "group";
    namespace = "lib.internal.section";
  };
  importedFunction = inputs.self.lib.internal.document.function {
    fn = functionFixture.second;
    name = "second";
    position = builtins.unsafeGetAttrPos "second" functionFixture;
  };
  indexOf = title: lib.findFirst (section: section.title == title) null;
  internalCalls = lib.filter (
    file: lib.hasInfix "lib.internal" (builtins.readFile file)
  ) templateSources;
  internalFunction = inputs.self.lib.internal.document.function {
    fn = functionFixture.third;
    internal = true;
    name = "third";
    position = builtins.unsafeGetAttrPos "third" functionFixture;
  };
  internalProblems = inputs.self.lib.internal.documentation.problems {
    description = "A flake that exists to check the documentation rules themselves.";
    sections = [ internalFunction ];
  };
  legacyFunction = inputs.self.lib.internal.document.function {
    fn = functionFixture.undocumented;
    name = "undocumented";
    position = builtins.unsafeGetAttrPos "undocumented" functionFixture;
  };
  legacyProblems = inputs.self.lib.internal.documentation.problems {
    description = "A flake that exists to check the documentation rules themselves.";
    sections = [ legacyFunction ];
  };
  libraryFunctions = inputs.self.lib.internal.documentation.build (
    args
    // {
      library = functionFixture;
    }
  );
  libraryValues = inputs.self.lib.internal.documentation.build (
    args
    // {
      library = valueFixture;
    }
  );
  moduleEntry =
    name:
    let
      file = lib.findFirst (
        candidate: indexOf "probe" (candidate.sections or [ ]) != null
      ) null (exampleDocs name).files;
    in
    indexOf "probe" file.sections;
  renderedNested = inputs.self.lib.internal.section.render {
    depth = 3;
    s = inputs.self.lib.internal.section.make {
      language = "sh";
      title = "probe";
      type = "template";
      usage = "nix run .#probe";
    };
  };
  rfc145Function = inputs.self.lib.internal.document.function {
    fn = functionFixture.add;
    name = "add";
    position = builtins.unsafeGetAttrPos "add" functionFixture;
  };
  runnablePackage = inputs.self.lib.internal.document.package {
    name = "runnable";
    package = pkgs.writeShellScriptBin "runnable" "true" // {
      meta.mainProgram = "runnable";
    };

  };
  shadowedFunction = inputs.self.lib.internal.document.function {
    fn = functionFixture.shadowed;
    name = "shadowed";
    position = builtins.unsafeGetAttrPos "shadowed" functionFixture;
  };
  splitDocumentation = inputs.self.lib.internal.documentation.build (
    args
    // {
      library.probe =
        {
          value,
        }:
        value;
    }
  );
  templateSources = lib.filesystem.listFilesRecursive ../templates;
  testedPackage = inputs.self.lib.internal.document.package {
    checks = [ "assertions" ];
    name = "probe";
    package = pkgs.hello.overrideAttrs (old: {
      passthru = (old.passthru or { }) // {
        tests = {
          assertions = pkgs.hello;
          undocumented = pkgs.hello;
        };
      };
    });

  };
  valueFixture = import ../fixtures/library/values.nix { inherit lib; };
  valueSection =
    let
      file = lib.findFirst (
        candidate: indexOf "Public" (candidate.sections or [ ]) != null
      ) null libraryValues.files;
      public = indexOf "Public" file.sections;
    in
    indexOf "probeValue" public.sections;
  withReexports = inputs.self.lib.internal.documentation.build (
    args
    // {
      checks = args.checks // {
        devshell-probe = pkgs.hello;
        genuine = pkgs.emptyFile;
        pkgs-probe = pkgs.hello;
        shared = pkgs.emptyFile;
      };
      packages = args.packages // {
        shared = pkgs.emptyFile;
      };
    }
  );
in
pkgs.stdenv.mkDerivation {
  buildCommand = ''
    echo "${toString (lib.length evaluated.config.assertions)} assertions held"
    touch $out
  '';
  meta.description = "Checks that the generated documentation is complete and usable, and that incomplete documentation is reported.";
  name = "docs-introspection";
}
