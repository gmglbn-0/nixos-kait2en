# Non-flake entrypoint for NixOS configurations, e.g.:
#   imports = [ (import /etc/nixos-kait2en).nixosModules.default ];
{
  nixosModules = rec {
    default = apple-t2;
    apple-t2 = import ./modules;
    base = import ./modules/base.nix;
    kernel = import ./modules/kernel.nix;
    graphics = import ./modules/graphics.nix;
    audio = import ./modules/audio.nix;
    touchbar = import ./modules/touchbar.nix;
    firmware = import ./modules/firmware.nix;
    touchid = import ./modules/touchid.nix;
    cdc-ncm = import ./modules/cdc-ncm.nix;
  };

  overlays = {
    default = import ./overlays;
  };

  packages = import ./pkgs;
}
