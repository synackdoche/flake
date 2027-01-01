# SYNACKDOCHE GAMES - Base Flake

shared formatter, pre-commit, checks and flake scaffolding

<a id="Usage"></a>

## Usage

```nix
inputs.<flake> { __functor, devShellConfig, flakeCycles, flakeInputs, formatterConfig, inputs, meta, nixpkgs, preCommitHooks, prefix, referencedDocs, systems }
```

*Type:* function

*Arguments:*

- `__functor` (`*null or (function that evaluates to a(n) (attribute set))*`): a client's own flake functor, passed through lib.__functor so blueprint exposes it as the top-level callable shape
- `devShellConfig` (`*attribute set*`): evalModule-shaped configuration merged into the default development shell, so a client adds packages or a shell hook
- `flakeCycles` (`*attribute set*`): settings of the flake-cycles gate, whose allowFollows names whether a cycle resolved to one locked revision is accepted
- `flakeInputs` (`*attribute set*`): settings of the flake-inputs gate, whose ignore list names inputs allowed to resolve outside the repository
- `formatterConfig` (`*attribute set*`): evalModule-shaped treefmt configuration merged into the canonical formatter
- `inputs` (`*attribute set*`): the client flake's inputs, which the mixin reads for the client's own outputs and nixpkgs
- `meta` (`*null or (attribute set)*`): the client flake functor's documentation metadata, placed on its outputs so its README documents the client functor's call shape
- `nixpkgs` (`*attribute set*`): nixpkgs configuration handed to blueprint, so a client pins overlays or config exactly as it would with blueprint itself
- `preCommitHooks` (`*function that evaluates to a(n) (attribute set)*`): function of the system's package set returning git-hooks definitions merged into the pre-commit hook set
- `prefix` (`*null or absolute path or string*`): subdirectory of the client flake that holds the sources, as blueprint's `prefix`
- `referencedDocs` (`*attribute set*`): hand-written documentation the root README links to under Additional Documentation, keyed by name, each stating a description and a path
- `systems` (`*list of string*`): systems the mixin emits outputs for, empty when the client states none

*Returns:* (`*attribute set of flake outputs*`): The client flake's outputs with the mixin applied.

Mixes the shared formatter, pre-commit hook set, documentation gate, checks and development shell into a client flake.

<a id="examples"></a>

### examples

```nix
inputs.synackdoche-flake {
  inherit inputs;
  systems = [ "x86_64-linux" ];
}
```

```nix
{
  checks.x86_64-linux = [
    "assertions"
    "descriptions"
    "dev-shell-config"
    "devshell-default"
    "docs-introspection"
    "documentation"
    "flake-cycles"
    "flake-inputs"
    "formatter-config"
    "messages"
    "mixin-arguments"
    "pkgs-docs"
    "pkgs-formatter"
    "pre-commit"
    "pre-commit-tracked-tree"
    "readme"
  ];
  devShells.x86_64-linux = [
    "default"
  ];
  docsSettings = [
    "referencedDocs"
  ];
  formatter.x86_64-linux = "<package>";
  lib = {
    internal = {
      buildDocumented = [
        "function"
        "functions"
        "namespace"
      ];
      descriptions = [
        "problems"
      ];
      dev = [
        "preCommit"
      ];
      docs = [
        "app"
        "tree"
      ];
      document = [
        "app"
        "check"
        "configuration"
        "function"
        "package"
        "template"
        "value"
      ];
      documentation = [
        "build"
        "problems"
      ];
      flake = [
        "args"
        "description"
      ];
      gate = [
        "docs"
        "flakeCycles"
        "flakeInputs"
        "readme"
      ];
      message = [
        "assertion"
        "problems"
      ];
      section = [
        "group"
        "make"
        "render"
        "tests"
        "write"
      ];
      shells = [
        "dev"
      ];
    };
    resultEvals = {
      arguments = "<function>";
      flakeOutputs = "<function>";
      format = "<function>";
      module = "<function>";
      value = "<function>";
    };
    types = {
      moduleConfiguration = "<type>";
      outputs = "<type>";
      resultBlock = "<type>";
      resultValue = "<type>";
    };
  };
  mkPackagesFor = "<function>";
  modules = [
    "nixos"
  ];
  nixosModules = [
    "meta-options"
  ];
  packages.x86_64-linux = [
    "docs"
    "formatter"
  ];
  templates = [
    "minimal"
  ];
}
```

<a id="Templates"></a>

## Templates

- [minimal](templates/README.md#minimal) — Minimal repository — the smallest flake that uses the SYNACKDOCHE base flake

<a id="Modules"></a>

## Modules

- [meta-options](modules/README.md#meta-options) — Declares the module metadata options the documentation pipeline reads, so a module states its summary, its worked examples and its referenced documentation without declaring options itself.

<a id="Packages"></a>

## Packages

- [docs](packages/README.md#docs) — Writes the generated documentation into the working tree, or checks that it is current and staged.
- [formatter](packages/README.md#formatter) — treefmt wrapper running deadnix, flake-edit, pedantix and statix with the canonical configuration.

<a id="Library"></a>

## Library

- [resultEvals](lib/README.md#resultevals)

<a id="Checks"></a>

## Checks

- [assertions](checks/README.md#assertions) — Checks that an assertion keeps its condition and states the violation, the expectation and the fix.
- [descriptions](checks/README.md#descriptions) — Checks that option descriptions are present, long enough to state a contract, unique, and free of other components of this flake.
- [dev-shell-config](checks/README.md#dev-shell-config) — Checks that an evalModule-shaped devShellConfig is merged into the default development shell and that its packages and shell hook survive.
- [docs-introspection](checks/README.md#docs-introspection) — Checks that the generated documentation is complete and usable, and that incomplete documentation is reported.
- [flake-cycles](checks/README.md#flake-cycles) — Fails a flake whose flake.lock contains a dependency cycle, or, when cycles are allowed, pins one flake at two revisions along a dependency chain.
- [flake-inputs](checks/README.md#flake-inputs) — Fails a flake whose flake.lock pins a path input that resolves outside the repository.
- [formatter-config](checks/README.md#formatter-config) — Checks that an evalModule-shaped formatterConfig is merged into the canonical formatter and that the pre-commit hook runs the resulting formatter.
- [messages](checks/README.md#messages) — Checks that an assertion message names a declared option and states both the expectation and the fix.
- [mixin-arguments](checks/README.md#mixin-arguments) — Asserts the mixin accepts blueprint's argument set: `prefix`, `nixpkgs` and a `systems` default.
- [pre-commit](checks/README.md#pre-commit) — Runs treefmt through this flake's formatter, plus deadnix, statix and pedantix.
- [pre-commit-tracked-tree](checks/README.md#pre-commit-tracked-tree) — Checks that the jail hook copies only tracked files, so untracked secrets never reach the Nix store.
- [readme](checks/README.md#readme) — Fails when a committed README differs from the generated documentation, or when README.md and checks/README.md disagree about a check.

