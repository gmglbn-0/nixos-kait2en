{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./base.nix
    ./kernel.nix
    ./graphics.nix
    ./audio.nix
    ./touchbar.nix
    ./firmware.nix
    ./touchid.nix
  ];
}
