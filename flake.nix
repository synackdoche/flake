{
  description = ''
    SYNACKDOCHE GAMES - Base Flake

    shared formatter, pre-commit, checks and flake scaffolding
  '';
  inputs = {
    blueprint = {
      inputs = {
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
      };
      url = "github:numtide/blueprint";
    };
    flake-compat.url = "github:NixOS/flake-compat";
    git-hooks = {
      inputs = {
        flake-compat.follows = "flake-compat";
        nixpkgs.follows = "nixpkgs";
      };
      url = "github:cachix/git-hooks.nix";
    };
    nixpkgs.url = "github:synackdoche/nixpkgs/nixos-26.11";
    pedantix = {
      inputs = {
        git-hooks-nix.inputs.flake-compat.follows = "flake-compat";
        nixpkgs.follows = "nixpkgs";
        treefmt-nix.follows = "treefmt-nix";
      };
      url = "github:swarsel/pedantix";
    };
    systems.url = "github:nix-systems/default";
    treefmt-nix = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:numtide/treefmt-nix";
    };
  };
  outputs =
    { blueprint, ... }@inputs:
    let
      baseSystems = import inputs.systems;
      checkedMixin = own.lib.internal.buildDocumented.function {
        name = "synackdoche-flake";
        value = {
          __functor = _self: mixin;
          meta = mixinMeta;
        };
      };
      docsFor =
        system:
        let
          docs = own.lib.internal.docs.app { pkgs = inputs.nixpkgs.legacyPackages.${system}; };
        in
        docs
        // {
          meta = (docs.meta or { }) // {
            mainProgram = "docs";
          };
        };
      formatterFor =
        pkgs: formatterConfig:
        import ./formatter.nix {
          inherit pkgs formatterConfig;
          flake.inputs = {
            inherit (inputs) pedantix treefmt-nix;
          };
        };
      functorArgs = {
        __functor = {
          default = null;
          description = "a client's own flake functor, passed through lib.__functor so blueprint exposes it as the top-level callable shape";
          type = lib.types.nullOr (lib.types.functionTo lib.types.attrs);
        };
        devShellConfig = {
          default = { };
          description = "evalModule-shaped configuration merged into the default development shell, so a client adds packages or a shell hook";
          type = lib.types.attrs;
        };
        flakeCycles = {
          default = { };
          description = "settings of the flake-cycles gate, whose allowFollows names whether a cycle resolved to one locked revision is accepted";
          type = lib.types.attrs;
        };
        flakeInputs = {
          default = { };
          description = "settings of the flake-inputs gate, whose ignore list names inputs allowed to resolve outside the repository";
          type = lib.types.attrs;
        };
        formatterConfig = {
          default = { };
          description = "evalModule-shaped treefmt configuration merged into the canonical formatter";
          type = lib.types.attrs;
        };
        inputs = {
          description = "the client flake's inputs, which the mixin reads for the client's own outputs and nixpkgs";
          type = lib.types.attrs;
        };
        meta = {
          default = null;
          description = "the client flake functor's documentation metadata, placed on its outputs so its README documents the client functor's call shape";
          type = lib.types.nullOr lib.types.attrs;
        };
        nixpkgs = {
          default.config = { };
          description = "nixpkgs configuration handed to blueprint, so a client pins overlays or config exactly as it would with blueprint itself";
          type = lib.types.attrs;
        };
        preCommitHooks = {
          default = _: { };
          description = "function of the system's package set returning git-hooks definitions merged into the pre-commit hook set";
          type = lib.types.functionTo lib.types.attrs;
        };
        prefix = {
          default = null;
          description = "subdirectory of the client flake that holds the sources, as blueprint's `prefix`";
          type = lib.types.nullOr (lib.types.either lib.types.path lib.types.str);
        };
        referencedDocs = {
          default = { };
          description = "hand-written documentation the root README links to under Additional Documentation, keyed by name, each stating a description and a path";
          type = lib.types.attrs;
        };
        systems = {
          default = baseSystems;
          description = "systems the mixin emits outputs for, empty when the client states none";
          type = lib.types.listOf lib.types.str;
        };
      };
      lib = inputs.nixpkgs.lib;
      mixin =
        {
          inputs,
          __functor ? null,
          devShellConfig ? { },
          flakeCycles ? { },
          flakeInputs ? { },
          formatterConfig ? { },
          meta ? null,
          nixpkgs ? {
            config = { };
          },
          preCommitHooks ? (_: { }),
          prefix ? null,
          referencedDocs ? { },
          systems ? (if inputs ? systems then import inputs.systems else baseSystems),
        }:
        let
          inherit (inputs) self;
          clientLib =
            (generated.lib or { })
            // lib.optionalAttrs (__functor != null) {
              inherit __functor;
            };
          defaults = lib.listToAttrs (
            map (system: {
              name = system;
              value = defaultsFor system;
            }) systems
          );
          defaultsFor =
            system:
            let
              docs = docsFor system;
              existingChecks = generated.checks.${system} or { };
              formatter =
                if hasOwnFormatter then generated.formatter.${system} else formatterFor pkgs formatterConfig;
              pkgs = inputs.nixpkgs.legacyPackages.${system};
              preCommit = own.lib.internal.dev.preCommit {
                inherit docs formatter pkgs;
                extraHooks = preCommitHooks pkgs;
                src = self.outPath;
              };
            in
            {
              inherit formatter;
              checks =
                { }
                // lib.optionalAttrs (!(existingChecks ? readme)) {
                  readme = own.lib.internal.gate.readme (
                    own.lib.internal.flake.args {
                      inherit pkgs;
                      checks = self.checks.${system} or { };
                      flake = self;
                      root = self.outPath;
                    }
                  );
                }
                // lib.optionalAttrs (!(existingChecks ? "pre-commit")) {
                  pre-commit = preCommit;
                }
                // lib.optionalAttrs (!(existingChecks ? documentation)) {
                  documentation = own.lib.internal.gate.docs {
                    inherit pkgs;
                    flake = self;
                    root = self.outPath;
                  };
                }
                // lib.optionalAttrs (!(existingChecks ? "flake-inputs")) {
                  flake-inputs = own.lib.internal.gate.flakeInputs {
                    inherit pkgs;
                    ignore = flakeInputs.ignore or [ ];
                    root = self.outPath;
                  };
                }
                // lib.optionalAttrs (!(existingChecks ? "flake-cycles")) {
                  flake-cycles = own.lib.internal.gate.flakeCycles {
                    inherit pkgs;
                    allowFollows = flakeCycles.allowFollows or false;
                    root = self.outPath;
                  };
                };
              devShells.default =
                (generated.devShells.${system} or { }).default or (own.lib.internal.shells.dev {
                  inherit pkgs;
                  inherit devShellConfig;
                  preCommit = existingChecks.pre-commit or preCommit;
                });
              packages.docs = (generated.packages.${system} or { }).docs or docs;
            };
          generated = blueprint {
            inherit
              inputs
              nixpkgs
              prefix
              systems
              ;
          };
          hasOwnFormatter = builtins.pathExists (self.outPath + "/formatter.nix");
          outputs =
            generated
            // {
              checks =
                (generated.checks or { })
                // lib.mapAttrs (system: d: (generated.checks.${system} or { }) // d.checks) defaults;
              devShells =
                (generated.devShells or { })
                // lib.mapAttrs (system: d: (generated.devShells.${system} or { }) // d.devShells) defaults;
              docsSettings = {
                inherit referencedDocs;
              };
              formatter = (generated.formatter or { }) // lib.mapAttrs (_system: d: d.formatter) defaults;
              nixosConfigurations = lib.mapAttrs (
                _name: configuration:
                configuration.extendModules {
                  modules = [ strippedMetaOptions ];
                }
              ) (generated.nixosConfigurations or { });
              nixosModules = lib.mapAttrs (_name: module: {
                imports = [ strippedMetaOptions ] ++ lib.toList module;
              }) (generated.nixosModules or { });
              packages =
                (generated.packages or { })
                // lib.mapAttrs (system: d: (generated.packages.${system} or { }) // d.packages) defaults;
            }
            // lib.optionalAttrs (generated ? lib || __functor != null) {
              lib =
                clientLib
                // own.lib.internal.buildDocumented.functions (builtins.removeAttrs clientLib [ "internal" ]);
            }
            // lib.optionalAttrs (meta != null) {
              inherit meta;
            };
        in
        if __functor != null || ((generated.lib or { }) ? __functor) then
          outputs
        else
          builtins.removeAttrs outputs [ "__functor" ];
      mixinMeta = rootMeta // {
        args = rootMeta.args // {
          systems = rootMeta.args.systems // {
            defaultFromArgs = args: args.inputs.systems or baseSystems;
          };
        };
      };
      own = blueprint {
        inherit inputs;
        systems = baseSystems;
      };
      rootMeta = {
        args = lib.mapAttrs (name: _hasDefault: functorArgs.${name}) (builtins.functionArgs mixin);
        description = "Mixes the shared formatter, pre-commit hook set, documentation gate, checks and development shell into a client flake.";
        examples.default = {
          args = {
            inherit inputs;
            systems = [ "x86_64-linux" ];
          };
          argsEval = args: {
            args = own.lib.resultEvals.arguments {
              inheritArgs = [ "inputs" ];
              value = args;
            };
            target = "inputs.synackdoche-flake";
          };
          resultEval = own.lib.resultEvals.flakeOutputs;
        };
        returns = {
          description = "The client flake's outputs with the mixin applied.";
          type = own.lib.types.outputs;
        };
      };
      strippedMetaOptions = ./lib/meta-options.nix;
    in
    own
    // {
      __functor = _self: checkedMixin;
      docsSettings.requireInternalDocumentation = true;
      lib =
        own.lib // own.lib.internal.buildDocumented.functions (builtins.removeAttrs own.lib [ "internal" ]);
      meta = rootMeta;
      url = "github:synackdoche/flake";
    };
}
