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
  hasTouchBar = if cfg ? touchbar then cfg.touchbar.enable else modelCaps.touchbar;

  # Note: 0001-drm-amdgpu-reset-VI-ASIC-on-MacBookPro15-1.patch was upstreamed in Linux 7.3
  gpuRuntimePmPatches = [
    {
      name = "0002-drm-amdgpu-Add-Apple-GMUX-runtime-PM-support";
      patch = ../src/patches/gpu-runtime-pm/0002-drm-amdgpu-Add-Apple-GMUX-runtime-PM-support.patch;
    }
    {
      name = "0003-drm-amdgpu-add-support-for-5K-iMacs";
      patch = ../src/patches/gpu-runtime-pm/0003-drm-amdgpu-add-support-for-5K-iMacs.patch;
    }
    {
      name = "0004-drm-amdgpu-catch-register-access-while-GMUX-keeps-the-GPU-off";
      patch = ../src/patches/gpu-runtime-pm/0004-drm-amdgpu-catch-register-access-while-GMUX-keeps-the-GPU-off.patch;
    }
    {
      name = "0005-drm-amd-display-refuse-DP-AUX-while-GMUX-keeps-the-GPU-off";
      patch = ../src/patches/gpu-runtime-pm/0005-drm-amd-display-refuse-DP-AUX-while-GMUX-keeps-the-GPU-off.patch;
    }
    {
      name = "0006-drm-amdgpu-skip-AC-DC-notification-while-the-GPU-is-runtime-suspended";
      patch = ../src/patches/gpu-runtime-pm/0006-drm-amdgpu-skip-AC-DC-notification-while-the-GPU-is-runtime-suspended.patch;
    }
    {
      name = "0007-drm-amd-display-skip-panel-power-savings-on-eDP-links-without-a-panel";
      patch = ../src/patches/gpu-runtime-pm/0007-drm-amd-display-skip-panel-power-savings-on-eDP-links-without-a-panel.patch;
    }
    {
      name = "0008-drm-amd-pm-use-the-VBIOS-trained-UCLK-levels-on-the-MacBookPro16-1";
      patch = ../src/patches/gpu-runtime-pm/0008-drm-amd-pm-use-the-VBIOS-trained-UCLK-levels-on-the-MacBookPro16-1.patch;
    }
    {
      name = "0009-drm-amd-pm-let-Apple-Navi-boards-lower-the-power-limit-to-40-percent";
      patch = ../src/patches/gpu-runtime-pm/0009-drm-amd-pm-let-Apple-Navi-boards-lower-the-power-limit-to-40-percent.patch;
    }
    {
      name = "0011-drm-amd-pm-remove-UMC-CDR-workaround-for-Apple-systems";
      patch = ../src/patches/gpu-runtime-pm/0011-drm-amd-pm-remove-UMC-CDR-workaround-for-Apple-systems.patch;
    }
    {
      name = "0012-drm-amd-display-avoid-MPC-pipe-split-on-the-MacBookPro16-1";
      patch = ../src/patches/gpu-runtime-pm/0012-drm-amd-display-avoid-MPC-pipe-split-on-the-MacBookPro16-1.patch;
    }
  ];

  wirelessPatches = [
    {
      name = "0001-wifi-brcmfmac-disable-TX-beamforming-on-BCM4364";
      patch = ../src/patches/wireless/0001-wifi-brcmfmac-disable-TX-beamforming-on-BCM4364.patch;
    }
    {
      name = "0002-Bluetooth-btbcm-raise-ACL-priority-on-Apple-Broadcom-controllers";
      patch = ../src/patches/wireless/0002-Bluetooth-btbcm-raise-ACL-priority-on-Apple-Broadcom-controllers.patch;
    }
    {
      name = "0003-wifi-brcmfmac-use-a-200-ms-power-save-timeout-by-default";
      patch = ../src/patches/wireless/0003-wifi-brcmfmac-use-a-200-ms-power-save-timeout-by-default.patch;
    }
    {
      name = "0004-wifi-brcmfmac-match-firmware-capabilities-as-whole-words";
      patch = ../src/patches/wireless/0004-wifi-brcmfmac-match-firmware-capabilities-as-whole-words.patch;
    }
    {
      name = "0005-wifi-brcmfmac-leave-the-AP-4-way-handshake-to-the-host-on-Apple-chips";
      patch = ../src/patches/wireless/0005-wifi-brcmfmac-leave-the-AP-4-way-handshake-to-the-host-on-Apple-chips.patch;
    }
  ];

  kmods =
    if config.boot.kernelPackages ? apple-t2-bridge then
      config.boot.kernelPackages
    else
      config.boot.kernelPackages.callPackage ../pkgs/kernel-modules {
        inherit (config.boot.kernelPackages) kernel;
      };

  patchedModules = config.boot.kernelPackages.callPackage ../pkgs/patched-modules {
    inherit (config.boot.kernelPackages) kernel;
  };
in
{
  imports = [
    ./base.nix
    ./cdc-ncm.nix
  ];

  options.hardware.apple-t2 = {
    kernelPatches = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Apply KaiT2en Linux kernel runtime patches for AMDGPU GMUX runtime PM and Broadcom WiFi/BT";
      };
      gpuRuntimePm = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Apply AMDGPU and GMUX runtime power management patches";
      };
      wireless = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Apply Broadcom BCM4364 Wi-Fi and Bluetooth runtime patches";
      };
    };

    ave.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Load the Apple T2 Video Encoder (t2-ave) V4L2 mem2mem kernel module on boot";
    };

    battery.enable = lib.mkOption {
      type = lib.types.bool;
      default = modelCaps.battery;
      defaultText = lib.literalExpression "model-dependent (true for MacBooks/auto, false for desktops)";
      description = "Enable T2 Smart Battery System (t2sbs) and MFi fast-charge kernel modules";
    };

    keyboard.debounceMs = lib.mkOption {
      type = lib.types.nullOr lib.types.ints.unsigned;
      default = null;
      example = 40;
      description = ''
        Software debounce interval in milliseconds for Apple Butterfly keyboards via `t2hid.debounce_ms`.
        Useful on MacBookPro15,* and MacBookAir8,* models experiencing double key presses.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;

    # Ensure redistributable firmware (i915 GuC/HuC, AMDGPU, etc.) is available
    hardware.enableRedistributableFirmware = lib.mkDefault true;

    # Out-of-tree kernel modules (including patched in-tree drivers to avoid full kernel rebuilds)
    boot.extraModulePackages = [
      kmods.apple-t2-bridge
      kmods.t2smc
      kmods.t2gmux
      kmods.t2touchbar
      kmods.t2_precision_trackpad
      kmods.t2_trackpad_actuator
      kmods.hid_t2magicmouse
      kmods.t2thunderbolt
      kmods.t2smp
    ]
    ++ lib.optional hasTouchBar kmods.t2bdrm
    ++ lib.optionals cfg.battery.enable [
      kmods.t2sbs
      kmods.t2mfi_fastcharge
    ]
    ++ lib.optional (cfg.kernelPatches.enable && cfg.kernelPatches.gpuRuntimePm) patchedModules.amdgpu
    ++ lib.optionals (cfg.kernelPatches.enable && cfg.kernelPatches.wireless) [
      patchedModules.brcmfmac
      patchedModules.btbcm
    ];

    # Early initrd modules for keyboard, storage, battery charge limit, RTC, and graphics
    boot.initrd.availableKernelModules = [
      "xhci_pci"
      "nvme"
      "thunderbolt"
      "apple-t2-bridge"
      "apple-t2-vhci-hcd"
      "t2hid"
      "t2smc"
      "t2gmux"
    ]
    ++ lib.optionals cfg.battery.enable [
      "sbshc"
      "t2sbs"
    ];

    boot.initrd.kernelModules = [
      "apple-t2-bridge"
      "apple-t2-vhci-hcd"
      "t2hid"
      "t2smc"
      "t2gmux"
    ]
    ++ lib.optional cfg.battery.enable "t2sbs";

    # Load core Apple T2 drivers on boot
    boot.kernelModules = [
      "apple-t2-bridge"
      "apple-t2-vhci-hcd"
      "snd-apple-t2"
      "t2hid"
      "t2smc"
      "t2gmux"
    ]
    ++ lib.optionals hasTouchBar [
      "t2bdrm"
      "t2touchbar_bl"
      "t2touchbar_kbd"
    ]
    ++ lib.optional cfg.ave.enable "t2-ave";

    # Ensure trackpad haptic actuator loads before precision trackpad resolves symbol_get(t2_actuator_fire)
    boot.extraModprobeConfig = lib.mkMerge [
      ''
        softdep t2_precision_trackpad pre: t2_trackpad_actuator
      ''
      (lib.mkIf (cfg.keyboard.debounceMs != null) ''
        options t2hid debounce_ms=${toString cfg.keyboard.debounceMs}
      '')
    ];

    # Kernel parameters
    boot.kernelParams = [
      "amdgpu.aspm=1"
      "i915.enable_guc=2"
      "intel_iommu=on"
      "iommu=pt"
      "pm_async=off"
      "pcie_aspm=force"
      "pcie_aspm.policy=powersave"
      "pcie_ports=compat"
      "pci=noaer"
      "mem_sleep_default=deep"
      "initcall_blacklist=cmos_init,magicmouse_driver_init"
    ];

    # Blacklist conflicting in-tree kernel drivers
    boot.blacklistedKernelModules = [
      "acpi_tad"
      "applesmc"
      "macsmc"
      "rtc_cmos"
      "hid_apple"
      "hid_appletb_bl"
      "hid_appletb_kbd"
      "hid_magicmouse"
      "appletbdrm"
      "apple_bce"
      "apple_mfi_fastcharge"
      "apple_gmux"
      "sbs"
    ];

    # Power management / suspend handling
    powerManagement.enable = lib.mkDefault true;
  };
}
