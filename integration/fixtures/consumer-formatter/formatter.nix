{ pkgs, ... }:
(pkgs.writeShellScriptBin "consumer-formatter" ''
  for file in "$@"; do
    ${pkgs.gnused}/bin/sed -i 's/^lib\./consumer./' "$file"
  done
'')
// {
  meta.mainProgram = "consumer-formatter";
}
