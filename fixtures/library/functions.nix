{ lib }:
{
  add = {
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
      description = "Adds two numbers together.";
      examples = {
        alpha = {
          args = {
            a = 10;
            b = 5;
          };
          description = "Adds ten and five.";
        };
        default = {
          args = {
            a = 1;
            b = 2;
          };
          description = "Adds one and two.";
        };
      };
      returns = {
        description = "the sum of the arguments";
        type = lib.types.int;
      };
    };
  };
  greet = {
    __functor = _self: { name }: "hello ${name}";
    meta = {
      args.name = {
        description = "the name to greet";
        type = lib.types.str;
      };
      description = "Greets a name.";
      examples.default = {
        args.name = "world";
        description = "Greets the world.";
      };
    };
  };
  moduleConfig = {
    __functor = _self: { enabled }: { lib, ... }: {
      config.docsProbe.enabled = enabled;
      options.docsProbe.enabled = lib.mkOption {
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
  nested.shadowed = 1;
  positionalAdd = {
    __functor =
      _self: a: b:
      a + b;
    meta = {
      args = [
        {
          description = "left addend";
          type = lib.types.int;
        }
        {
          description = "right addend";
          type = lib.types.int;
        }
      ];
      description = "Adds two positional numbers together.";
      examples.default = {
        args = [
          1
          2
        ];
        description = "Adds one and two.";
      };
    };
  };
  readOptions = {
    __functor = _self: { opts }: opts.enabled;
    meta = {
      args.opts = {
        description = "option set whose enabled flag the function reports";
        type = lib.types.submodule {
          options.enabled = lib.mkOption {
            default = true;
            type = lib.types.bool;
          };
        };
      };
      description = "Reports the enabled flag of the option set it is handed.";
    };
  };
  second = {
    __functor = _self: { value }: value;
    meta = {
      args.value = {
        description = "the value the function returns";
        type = lib.types.anything;
      };
      description = "Summarises the second function, defined in another file.";
    };
  };
  shadowed = {
    __functor = _self: { value }: value;
    meta = {
      args.value.type = lib.types.anything;
      description = "Summarises the shadowed function, whose name also appears as a nested binding above it.";
    };
  };
  third = {
    __functor = _self: { value }: value;
    meta = {
      args.value = { };
      description = "Summarises the internal function, whose arguments are not documented.";
    };
  };
  undocumented.__functor = _self: { value }: value;
}
