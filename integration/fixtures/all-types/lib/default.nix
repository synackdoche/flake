{ inputs, ... }:
let
  inherit (inputs.nixpkgs) lib;
in
{
  answer = {
    meta = {
      description = "The answer every consumer wants to read from the flake's library.";
      type = "Int";
    };
    value = 42;
  };
  attributes = {
    __functor = _self: _: {
      alpha = 1;
      beta = "two";
    };
    meta = {
      args = { };
      description = "Returns an attribute set rendered through the formatter result evaluator.";
      examples.default = {
        args = { };
        resultEval = inputs.synackdoche-flake.lib.resultEvals.format;
      };
    };
  };
  combine = {
    __functor = _self: { a, b }: a + b;
    meta = {
      args = {
        a = {
          description = "left addend";
          type = lib.types.int;
        };
        b = {
          description = "right addend";
          type = lib.types.int;
        };
      };
      description = "Sums two named arguments.";
      examples.default = {
        args = {
          a = 1;
          b = 2;
        };
        description = "Sums one and two.";
      };
    };
  };
  double = {
    __functor = _self: { x }: x * 2;
    meta = {
      args.x = {
        description = "the value to double";
        type = lib.types.int;
      };
      description = "Doubles its argument.";
      examples.default = {
        args.x = 3;
        description = "Doubles three.";
      };
      returns = {
        description = "double the input value";
        type = lib.types.int;
      };
    };
  };
  moduleOption = {
    __functor = _self: { enabled }: { lib, ... }: {
      config.allTypesProbe.enabled = enabled;
      options.allTypesProbe.enabled = lib.mkOption {
        default = false;
        type = lib.types.bool;
      };
    };
    meta = {
      args.enabled = {
        description = "whether the documented option is enabled";
        type = lib.types.bool;
      };
      description = "Builds a NixOS module that configures a probe option.";
      examples.default = {
        args.enabled = true;
        description = "Enables the probe option.";
      };
    };
  };
  triple = {
    __functor = _self: x: x * 3;
    meta = {
      args = [
        {
          description = "the value to triple";
          type = lib.types.int;
        }
      ];
      description = "Triples a positional argument.";
      examples.default = {
        args = [ 4 ];
        description = "Triples four.";
      };
    };
  };
  types = {
    strings.bla = {
      __functor = _self: { x }: toString x;
      meta = {
        args.x = {
          description = "the value to render";
          type = lib.types.anything;
        };
        description = "Renders its argument as a string.";
      };
    };
    wrap = {
      __functor = _self: { value }: [ value ];
      meta = {
        args.value = {
          description = "the value to wrap";
          type = lib.types.anything;
        };
        description = "Wraps a value in a list.";
      };
    };
  };
}
