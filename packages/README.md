# Packages

SYNACKDOCHE GAMES - Base Flake — packages

<a id="docs"></a>

## docs

```sh
nix run .#docs
```

*Type:* derivation

Writes the generated documentation into the working tree, or checks that it is current and staged.

*Source:* [packages/docs.nix](docs.nix)

<a id="formatter"></a>

## formatter

```sh
nix fmt
```

*Type:* derivation

treefmt wrapper running deadnix, flake-edit, pedantix and statix with the canonical configuration.

