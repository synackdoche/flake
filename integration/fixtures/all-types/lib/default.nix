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
