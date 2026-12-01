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
