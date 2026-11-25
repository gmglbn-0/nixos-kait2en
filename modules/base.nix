{
  config,
  lib,
  options,
  ...
}:

let
  t2Models = import ./models.nix;
  cfg = config.hardware.apple-t2;
in
{
  options.hardware.apple-t2 = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable Apple T2 Mac hardware support (KaiT2en modules, patches, DSP, and power management)";
    };

    model = lib.mkOption {
      type = lib.types.enum ([ "auto" ] ++ builtins.attrNames t2Models.models);
      default = "auto";
      example = "MacBookPro16,1";
      description = ''
        Apple T2 hardware model identifier (matching `/sys/class/dmi/id/product_name`).
        When set to a specific model, hardware defaults (graphics mode, Touch Bar,
        Touch ID, battery driver, and DSP profile) are scoped to that machine.
        `"auto"` enables universal runtime-guarded defaults suitable for Live ISOs
        and portable configurations.
      '';
    };
  };

  config = lib.mkIf cfg.enable (
    # Skip mutating nixpkgs.overlays when the caller uses read-only nixpkgs.pkgs
    lib.optionalAttrs (!(options.nixpkgs.overlays.internal or false)) {
      nixpkgs.overlays = [ (import ../overlays) ];
    }
  );
}
