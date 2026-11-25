{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.hardware.apple-t2;
  t2Models = import ./models.nix;
  modelCaps = t2Models.getModel cfg.model;
  isHybrid = cfg.graphics.mode == "hybrid";
  isDiscrete = cfg.graphics.mode == "discrete";
  isIntegrated = cfg.graphics.mode == "integrated";
in
{
  imports = [ ./base.nix ];

  options.hardware.apple-t2.graphics = {
    mode = lib.mkOption {
      type = lib.types.enum [
        "hybrid"
        "discrete"
        "integrated"
      ];
      default = modelCaps.gpu;
      defaultText = lib.literalExpression "model-dependent (hybrid for dual-GPU/auto, integrated for iGPU-only, discrete for dGPU-only)";
      description = ''
        Graphics mode for Apple T2 Macs:
        - hybrid: Intel iGPU drives the internal display (`t2gmux boot_gpu=0`), AMD dGPU enters D3cold (0W) when idle and wakes via `DRI_PRIME=1`.
        - discrete: AMD discrete GPU is primary (`t2gmux boot_gpu=1` on dual-GPU models; native for iMac/Mac Pro).
        - integrated: Intel iGPU only (`t2gmux boot_gpu=0`; keeps `amdgpu` out of stage-1 initrd).
      '';
    };

    earlyAmdgpu = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Load `amdgpu` in stage-1 initrd even in hybrid mode. Disabled by default to avoid
        pulling large AMD GPU firmware blobs into small shared macOS EFI `/boot` partitions;
        stage-2 udev still loads `amdgpu` automatically for PRIME offloading and D3cold power management.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    # Early DRM loading in initrd scoped to the selected graphics mode
    boot.initrd.kernelModules =
      lib.optional (!isDiscrete) "i915"
      ++ lib.optional (isDiscrete || (isHybrid && cfg.graphics.earlyAmdgpu)) "amdgpu";

    # Configure GMUX boot GPU selection for dual-GPU MacBook Pros
    boot.extraModprobeConfig =
      if isDiscrete then
        ''
          options t2gmux boot_gpu=1
        ''
      else
        ''
          options t2gmux boot_gpu=0
        '';

    # Runtime power management for Intel iGPU and AMD dGPU (plus peer AMD HDMI audio for D3cold)
    services.udev.extraRules = lib.mkMerge [
      (lib.mkIf (!isDiscrete) ''
        # Enable runtime power management for Intel display controller only
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x8086", ATTR{class}=="0x03*", ATTR{power/control}="auto"
      '')
      (lib.mkIf isHybrid ''
        # Enable runtime power management for AMD dGPU and its peer HDMI audio function (D3cold)
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x1002", ATTR{class}=="0x03*|0x0403*", ATTR{power/control}="auto"
      '')
    ];

    # Dynamic PRIME offloading and hardware acceleration support
    hardware.graphics = {
      enable = lib.mkDefault true;
      enable32Bit = lib.mkDefault true;
    };
  };
}
