{
  pkgs,
  inputs,
  ...
}:
let
  inherit (inputs.nixpkgs) lib;
  call =
    args:
    inputs.self (
      {
        inputs = {
          inherit (inputs) nixpkgs;
          self = client;
          systems = [ "x86_64-linux" ];
        };
      }
      // args
    );
  client = {
    outPath = ../fixtures/mixin-client;
  };
  defaultSystems = call { };
  forwarded = call {
    __functor = _: args: args;
    meta = {
      args.probe = {
        description = "value the client's functor returns";
        type = lib.types.str;
      };
      description = "client metadata";
    };
    systems = [ "x86_64-linux" ];
  };
  metaOnly = call {
    meta = {
      args.probe = {
        description = "value the client's functor returns";
        type = lib.types.str;
      };
      description = "client metadata";
    };
    systems = [ "x86_64-linux" ];
  };
  plain = call {
    systems = [ "x86_64-linux" ];
  };
  prefixed = call {
    prefix = "sub";
    systems = [ "x86_64-linux" ];
  };
  unfree = call {
    nixpkgs.config.allowUnfree = true;
    systems = [ "x86_64-linux" ];
  };
in
assert lib.assertMsg
  ((forwarded.lib.__functor forwarded) { probe = "kept"; } == { probe = "kept"; })
  "a client's own __functor argument is placed in lib.__functor for blueprint's top-level functor to delegate to";
assert lib.assertMsg (
  forwarded.meta.args.probe.description == "value the client's functor returns"
) "a client's own meta argument is forwarded into the outputs";
assert lib.assertMsg (
  !(metaOnly ? __functor)
) "meta without __functor does not expose blueprint's broken top-level functor";
assert lib.assertMsg (
  plain.packages.x86_64-linux ? greeting
) "the mixin builds the client's packages from the flake root";
assert lib.assertMsg (
  builtins.attrNames defaultSystems.packages == [ "x86_64-linux" ]
) "omitting `systems` generates the systems the client's own inputs declare, as blueprint does";
assert lib.assertMsg (
  prefixed.packages.x86_64-linux ? sub-greeting && !(prefixed.packages.x86_64-linux ? greeting)
) "`prefix = \"sub\"` reads the client's sources from that subdirectory, as blueprint does";
assert lib.assertMsg (
  unfree.packages.x86_64-linux ? allow-unfree
) "a `nixpkgs` argument is accepted and forwarded to blueprint";
pkgs.runCommand "mixin-arguments" { } ''
  grep -qx free ${plain.packages.x86_64-linux.allow-unfree}
  grep -qx unfree ${unfree.packages.x86_64-linux.allow-unfree}
  touch $out
''
// {
  meta.description = "Asserts the mixin accepts blueprint's argument set: `prefix`, `nixpkgs` and a `systems` default.";
}
