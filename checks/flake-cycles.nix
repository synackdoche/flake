{
  pkgs,
  inputs,
  ...
}:
let
  inherit (inputs.nixpkgs) lib;
  accepts =
    allowFollows: root:
    builtins.tryEval (gate {
      inherit allowFollows pkgs root;
    });
  allowingClient = inputs.self {
    flakeCycles.allowFollows = true;
    inputs = {
      inherit (inputs) nixpkgs;
      self.outPath = ../fixtures/mixin-client;
      systems = [ "x86_64-linux" ];
    };
  };
  checks = [
    {
      assertion = !(accepts false ../fixtures/flake-cycles/followed).success;
      message = "a cycle between two flakes is rejected by default";
    }
    {
      assertion = (accepts true ../fixtures/flake-cycles/followed).success;
      message = "a cycle is accepted when both references resolve to one locked revision and cycles are allowed";
    }
    {
      assertion = !(accepts true ../fixtures/flake-cycles/divergent).success;
      message = "a cycle is rejected even when allowed, if the back-reference pins the same flake at another revision";
    }
    {
      assertion = (accepts false ../fixtures/flake-cycles/sibling).success;
      message = "one flake locked at two revisions by sibling inputs is accepted, because neither depends on the other";
    }
    {
      assertion = (accepts false ../fixtures/flake-cycles/follows-path).success;
      message = "an input written as a follows path resolves through the flake it names, not to the first segment alone";
    }
    {
      assertion = !(builtins.tryEval client.checks.x86_64-linux.flake-cycles.drvPath).success;
      message = "a client inherits the check and fails it by default on its own cycle";
    }
    {
      assertion = (builtins.tryEval allowingClient.checks.x86_64-linux.flake-cycles.drvPath).success;
      message = "a client that passes flakeCycles.allowFollows is checked with the cycle allowed";
    }
  ];
  client = inputs.self {
    inputs = {
      inherit (inputs) nixpkgs;
      self.outPath = ../fixtures/mixin-client;
      systems = [ "x86_64-linux" ];
    };
  };
  failed = lib.filter (each: !each.assertion) checks;
  gate = inputs.self.lib.internal.gate.flakeCycles;
in
assert lib.assertMsg (failed == [ ])
  "failed flake-cycles assertions:\n${
    lib.concatMapStringsSep "\n" (each: "- ${each.message}") failed
  }";
gate {
  inherit pkgs;
  root = inputs.self.outPath;
}
