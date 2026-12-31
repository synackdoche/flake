{ lib, ... }:
let
  perDefiningModule =
    type:
    type
    // {
      merge = _loc: defs: defs;
    };
in
{
  meta = {
    description = "Declares the module metadata options the documentation pipeline reads, so a module states its summary, its worked examples and its referenced documentation without declaring options itself.";
    examples.default.meta = {
      description = "An example";
      examples.default = {
        optionA = "example";
        optionB = 42;
      };
      referencedDocs.usage = {
        description = "How to use the option example";
        path = "USAGE.md";
      };
    };
  };
  options.meta = {
    description = lib.mkOption {
      default = null;
      description = "Summary the documentation pipeline shows as the module's heading description.";
      internal = true;
      type = perDefiningModule (lib.types.nullOr lib.types.str);
    };
    examples = lib.mkOption {
      default = null;
      description = "Worked configurations the documentation pipeline renders under the module and checks against the module's declared options, keyed by example title; the default key renders directly under examples and other keys render as titled child sections sorted by title.";
      internal = true;
      type = perDefiningModule (lib.types.nullOr (lib.types.attrsOf lib.types.anything));
    };
    referencedDocs = lib.mkOption {
      default = null;
      description = "Hand-written documentation the module links under Additional Documentation, keyed by name with a description and a path.";
      internal = true;
      type = perDefiningModule (lib.types.nullOr lib.types.attrs);
    };
  };
}
