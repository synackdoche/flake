# Modules

SYNACKDOCHE GAMES - Base Flake — modules

<a id="meta-options"></a>

## meta-options

```nix
imports = [ inputs.<flake>.nixosModules.meta-options ];
```

*Type:* NixOS module

Declares the module metadata options the documentation pipeline reads, so a module states its summary, its worked examples and its referenced documentation without declaring options itself.

*Source:* [modules/nixos/meta-options.nix](nixos/meta-options.nix)

<a id="Options"></a>

### Options

<a id="option-meta.description"></a>
#### meta.description

Summary the documentation pipeline shows as the module's heading description.

*Type:* null or string

**Internal.**

<a id="option-meta.examples"></a>
#### meta.examples

Worked configurations the documentation pipeline renders under the module and checks against the module's declared options, keyed by example title; the default key renders directly under examples and other keys render as titled child sections sorted by title.

*Type:* null or (attribute set of anything)

**Internal.**

<a id="option-meta.referencedDocs"></a>
#### meta.referencedDocs

Hand-written documentation the module links under Additional Documentation, keyed by name with a description and a path.

*Type:* null or (attribute set)

**Internal.**


<a id="examples"></a>

### examples

```nix
{
  meta = {
    description = "An example";
    examples = {
      default = {
        optionA = "example";
        optionB = 42;
      };
    };
    referencedDocs = {
      usage = {
        description = "How to use the option example";
        path = "USAGE.md";
      };
    };
  };
}
```

*Type:* example configuration

A configuration that satisfies the interface above.

