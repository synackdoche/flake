{
  pkgs,
  inputs,
  ...
}:
inputs.self.lib.internal.gate.readme (
  inputs.self.lib.internal.flake.args {
    inherit pkgs;
    checks = inputs.self.checks.${pkgs.stdenv.hostPlatform.system} or { };
    flake = inputs.self;
    root = inputs.self.outPath;
  }
)
