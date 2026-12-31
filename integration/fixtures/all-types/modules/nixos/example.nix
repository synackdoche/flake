{ lib, ... }:
{
  config = { };
  meta = {
    description = "Enables the example subsystem.";
    examples = {
      aaa.example.enabled = false;
      default.example.enabled = true;
    };
  };
  options.example.enabled = lib.mkOption {
    default = false;
    description = "Whether the example subsystem is enabled.";
    type = lib.types.bool;
  };
}
