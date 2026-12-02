{ pkgs, ... }:
pkgs.writeShellScriptBin "thing" "true"
// {
  meta = {
    description = "A thing";
    referencedDocs.usage = {
      description = "How to use the package";
      path = ./USAGE-readme.md;
    };
  };
}
