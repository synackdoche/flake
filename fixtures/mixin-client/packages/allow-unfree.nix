{ pkgs }:
pkgs.writeText "allow-unfree" (if pkgs.config.allowUnfree or false then "unfree" else "free")
