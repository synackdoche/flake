# Checks

SYNACKDOCHE GAMES - Base Flake — checks

<a id="assertions"></a>

## assertions

```sh
nix build .#checks.x86_64-linux.assertions
```

*Type:* derivation

Checks that an assertion keeps its condition and states the violation, the expectation and the fix.

*Source:* [checks/assertions.nix](assertions.nix)

<a id="descriptions"></a>

## descriptions

```sh
nix build .#checks.x86_64-linux.descriptions
```

*Type:* derivation

Checks that option descriptions are present, long enough to state a contract, unique, and free of other components of this flake.

*Source:* [checks/descriptions.nix](descriptions.nix)

<a id="dev-shell-config"></a>

## dev-shell-config

```sh
nix build .#checks.x86_64-linux.dev-shell-config
```

*Type:* derivation

Checks that an evalModule-shaped devShellConfig is merged into the default development shell and that its packages and shell hook survive.

*Source:* [checks/dev-shell-config.nix](dev-shell-config.nix)

<a id="docs-introspection"></a>

## docs-introspection

```sh
nix build .#checks.x86_64-linux.docs-introspection
```

*Type:* derivation

Checks that the generated documentation is complete and usable, and that incomplete documentation is reported.

*Source:* [checks/docs-introspection.nix](docs-introspection.nix)

<a id="flake-cycles"></a>

## flake-cycles

```sh
nix build .#checks.x86_64-linux.flake-cycles
```

*Type:* derivation

Fails a flake whose flake.lock contains a dependency cycle, or, when cycles are allowed, pins one flake at two revisions along a dependency chain.

*Source:* [checks/flake-cycles.nix](flake-cycles.nix)

<a id="flake-inputs"></a>

## flake-inputs

```sh
nix build .#checks.x86_64-linux.flake-inputs
```

*Type:* derivation

Fails a flake whose flake.lock pins a path input that resolves outside the repository.

*Source:* [checks/flake-inputs.nix](flake-inputs.nix)

<a id="formatter-config"></a>

## formatter-config

```sh
nix build .#checks.x86_64-linux.formatter-config
```

*Type:* derivation

Checks that an evalModule-shaped formatterConfig is merged into the canonical formatter and that the pre-commit hook runs the resulting formatter.

*Source:* [checks/formatter-config.nix](formatter-config.nix)

<a id="messages"></a>

## messages

```sh
nix build .#checks.x86_64-linux.messages
```

*Type:* derivation

Checks that an assertion message names a declared option and states both the expectation and the fix.

*Source:* [checks/messages.nix](messages.nix)

<a id="mixin-arguments"></a>

## mixin-arguments

```sh
nix build .#checks.x86_64-linux.mixin-arguments
```

*Type:* derivation

Asserts the mixin accepts blueprint's argument set: `prefix`, `nixpkgs` and a `systems` default.

*Source:* [checks/mixin-arguments.nix](mixin-arguments.nix)

<a id="pre-commit"></a>

## pre-commit

```sh
nix build .#checks.x86_64-linux.pre-commit
```

*Type:* derivation

Runs treefmt through this flake's formatter, plus deadnix, statix and pedantix.

*Source:* [checks/pre-commit.nix](pre-commit.nix)

<a id="pre-commit-tracked-tree"></a>

## pre-commit-tracked-tree

```sh
nix build .#checks.x86_64-linux.pre-commit-tracked-tree
```

*Type:* derivation

Checks that the jail hook copies only tracked files, so untracked secrets never reach the Nix store.

*Source:* [checks/pre-commit-tracked-tree.nix](pre-commit-tracked-tree.nix)

<a id="readme"></a>

## readme

```sh
nix build .#checks.x86_64-linux.readme
```

*Type:* derivation

Fails when a committed README differs from the generated documentation, or when README.md and checks/README.md disagree about a check.

*Source:* [checks/readme.nix](readme.nix)

