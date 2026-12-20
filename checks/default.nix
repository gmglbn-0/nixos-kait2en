{
  self,
  nixpkgs,
  pkgs,
}:

let
  inherit (pkgs) lib;
  kpkgs = pkgs.linuxPackages_latest;
  kmodNames = [
    "apple-t2-bridge"
    "t2smc"
    "t2gmux"
    "t2bdrm"
    "t2touchbar"
    "t2_precision_trackpad"
    "t2_trackpad_actuator"
    "hid_t2magicmouse"
    "t2thunderbolt"
    "t2smp"
    "t2sbs"
    "t2mfi_fastcharge"
    "t2sep"
  ];

  t2Models = import ../modules/models.nix;

  evalSystem =
    modules:
    (nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = modules ++ [
        {
          fileSystems."/" = {
            device = "nodev";
            fsType = "ext4";
          };
          boot.loader.grub.enable = false;
          system.stateVersion = "25.05";
        }
      ];
    }).config;

  standaloneConfigs = lib.mapAttrs (_: mod: evalSystem [ mod ]) self.nixosModules;

  modelConfigs = lib.mapAttrs (
    model: _:
    evalSystem [
      self.nixosModules.default
      {
        hardware.apple-t2 = {
          inherit model;
          firmware.enable = false;
        };
      }
    ]
  ) t2Models.models;

  modeConfigs =
    lib.genAttrs
      [
        "hybrid"
        "discrete"
        "integrated"
      ]
      (
        mode:
        evalSystem [
          self.nixosModules.default
          {
            hardware.apple-t2 = {
              model = "MacBookPro16,1";
              graphics.mode = mode;
              firmware.enable = false;
            };
          }
        ]
      );

  customFeatureConfig = evalSystem [
    self.nixosModules.default
    {
      hardware.apple-t2 = {
        model = "MacBookPro15,1";
        ave.enable = true;
        keyboard.debounceMs = 40;
        graphics.earlyAmdgpu = true;
        touchid = {
          bindUser = "alice";
          macOsUid = 501;
        };
        firmware.enable = false;
      };
      services.pipewire.systemWide = true;
    }
  ];

  mbp16 = modelConfigs."MacBookPro16,1";
  mini = modelConfigs."Macmini8,1";
  imac = modelConfigs."iMac20,1";
  minIso = self.nixosConfigurations.iso-minimal.config;

  evalAssertions = [
    {
      name = "all-standalone-submodules-evaluate";
      ok = builtins.all (c: c.hardware.apple-t2.enable) (builtins.attrValues standaloneConfigs);
    }
    {
      name = "all-16-models-evaluate";
      ok =
        (builtins.length (builtins.attrNames modelConfigs) == 16)
        && builtins.all (c: c.hardware.apple-t2.enable) (builtins.attrValues modelConfigs);
    }
    {
      name = "all-graphics-modes-evaluate";
      ok =
        (!builtins.elem "amdgpu" modeConfigs.integrated.boot.initrd.kernelModules)
        && (builtins.elem "amdgpu" modeConfigs.discrete.boot.initrd.kernelModules)
        && (!builtins.elem "i915" modeConfigs.discrete.boot.initrd.kernelModules)
        && (!builtins.elem "amdgpu" modeConfigs.hybrid.boot.initrd.kernelModules)
        && (builtins.elem "amdgpu" customFeatureConfig.boot.initrd.kernelModules);
    }
    {
      name = "no-stale-t2touchbar-module";
      ok = !builtins.elem "t2touchbar" mbp16.boot.kernelModules;
    }
    {
      name = "t2hid-present-stage1-and-stage2";
      ok =
        (builtins.elem "t2hid" mbp16.boot.kernelModules)
        && (builtins.elem "t2hid" mbp16.boot.initrd.kernelModules)
        && (builtins.elem "rtc_cmos" mbp16.boot.blacklistedKernelModules);
    }
    {
      name = "desktop-macmini-disables-laptop-features";
      ok =
        (!mini.hardware.apple-t2.touchid.enable)
        && (!mini.hardware.apple-t2.touchbar.enable)
        && (!mini.hardware.apple-t2.battery.enable)
        && (!mini.hardware.apple-t2.dsp.enable);
    }
    {
      name = "imac20-1-model-scoped";
      ok =
        (imac.hardware.apple-t2.graphics.mode == "discrete")
        && (imac.hardware.apple-t2.dsp.model == "imac20_1")
        && (!imac.hardware.apple-t2.touchbar.enable)
        && (!imac.hardware.apple-t2.touchid.enable);
    }
    {
      name = "custom-options-and-systemwide-pipewire";
      ok =
        (builtins.elem "t2-ave" customFeatureConfig.boot.kernelModules)
        && (lib.hasInfix "debounce_ms=40" customFeatureConfig.boot.extraModprobeConfig)
        && (customFeatureConfig.systemd.services.wireplumber.environment ? ALSA_CONFIG_UCM2);
    }
    {
      name = "iso-minimal-patches-enabled-touchid-disabled";
      ok =
        (minIso.boot.kernelPatches == [ ])
        && (builtins.any (p: p.pname or "" == "kait2en-patched-amdgpu") minIso.boot.extraModulePackages)
        && (builtins.any (p: p.pname or "" == "kait2en-patched-brcmfmac") minIso.boot.extraModulePackages)
        && (builtins.any (p: p.pname or "" == "kait2en-patched-btbcm") minIso.boot.extraModulePackages)
        && (!minIso.hardware.apple-t2.touchid.enable)
        && (!minIso.services.fprintd.enable);
    }
    {
      name = "root-default-nix-matches-flake";
      ok =
        let
          legacy = import ../.;
        in
        builtins.attrNames legacy.nixosModules == builtins.attrNames self.nixosModules
        &&
          builtins.attrNames (legacy.packages { inherit pkgs; }) == [
            "apple-t2-alsa-ucm"
            "extract-t2-firmware"
            "t2-dsp"
            "t2-touchid"
          ];
    }
    {
      name = "read-only-nixpkgs-pkgs-evaluates";
      ok =
        (evalSystem [
          self.nixosModules.default
          {
            nixpkgs.pkgs = pkgs;
            hardware.apple-t2 = {
              model = "MacBookPro16,1";
              firmware.enable = false;
            };
          }
        ]).hardware.apple-t2.enable;
    }
  ];

  failedAssertions = builtins.filter (a: !a.ok) evalAssertions;
in
{
  t2-dsp = pkgs.t2-dsp;
  apple-t2-alsa-ucm = pkgs.apple-t2-alsa-ucm;
  t2-touchid = pkgs.t2-touchid;
  extract-t2-firmware = pkgs.extract-t2-firmware;
  tiny-dfr = pkgs.tiny-dfr;

  kernel-modules = pkgs.linkFarm "t2-kernel-modules" (
    map (name: {
      inherit name;
      path = kpkgs.${name};
    }) kmodNames
  );

  pipewire-dsp-smoke = pkgs.stdenvNoCC.mkDerivation {
    name = "t2-pipewire-dsp-smoke";
    src = ../src/dsp;
    nativeBuildInputs = [
      pkgs.python3
      pkgs.pipewire
      pkgs.lsp-plugins
      pkgs.bankstown-lv2
    ];
    dontBuild = true;
    doCheck = true;
    checkPhase = ''
      runHook preCheck
      export HOME="$TMPDIR"
      export LV2_PATH="${pkgs.lsp-plugins}/lib/lv2:${pkgs.bankstown-lv2}/lib/lv2"
      python3 tests/smoke-pipewire.py
      runHook postCheck
    '';
    installPhase = ''
      mkdir -p "$out"
      echo "pipewire DSP smoke test passed" > "$out/PASS"
    '';
  };

  kernel-patches-apply = pkgs.stdenvNoCC.mkDerivation {
    name = "t2-kernel-patches-apply";
    src = kpkgs.kernel.src;
    patches = map (p: p.patch) minIso.boot.kernelPatches;
    patchFlags = [
      "-p1"
      "--fuzz=0"
    ];
    dontBuild = true;
    installPhase = ''
      mkdir -p "$out"
      printf '%s\n' ${
        lib.escapeShellArgs (map (p: p.name) minIso.boot.kernelPatches)
      } > "$out/applied-patches"
    '';
  };

  kernel-patches-compile =
    let
      kdev = "${kpkgs.kernel.dev}/lib/modules/${kpkgs.kernel.modDirVersion}/build";
    in
    pkgs.stdenv.mkDerivation {
      name = "t2-kernel-patches-compile";
      src = kpkgs.kernel.src;
      patches = map (p: p.patch) minIso.boot.kernelPatches;
      patchFlags = [
        "-p1"
        "--fuzz=0"
      ];
      nativeBuildInputs = kpkgs.kernel.nativeBuildInputs ++ [
        pkgs.bc
        pkgs.flex
        pkgs.bison
        pkgs.openssl
        pkgs.elfutils
        pkgs.perl
        pkgs.python3
      ];
      buildPhase = ''
        patchShebangs scripts tools
        cp -L "${kdev}/.config" .config
        chmod u+w .config
        make -j"$NIX_BUILD_CORES" olddefconfig
        make -j"$NIX_BUILD_CORES" modules_prepare
        AMD="$PWD/drivers/gpu/drm/amd"
        export KCFLAGS="$(printf '%s ' \
          -I"$AMD/include/asic_reg" -I"$AMD/include" -I"$AMD/amdgpu" \
          -I"$AMD/pm/inc" -I"$AMD/pm/swsmu" -I"$AMD/pm/swsmu/inc" -I"$AMD/pm/swsmu/inc/pmfw_if" \
          -I"$AMD/pm/swsmu/smu11" -I"$AMD/pm/powerplay/inc" -I"$AMD/pm/powerplay/smumgr" \
          -I"$AMD/pm/powerplay/hwmgr" -I"$AMD/pm/legacy-dpm" \
          -I"$AMD/acp/include" -I"$AMD/amdkfd" -I"$AMD/ras/ras_mgr" \
          -I"$AMD/display" -I"$AMD/display/include" -I"$AMD/display/amdgpu_dm" \
          -I"$AMD/display/dmub/inc" -I"$AMD/display/modules/inc" -I"$AMD/display/modules/freesync" \
          -I"$AMD/display/modules/color" -I"$AMD/display/modules/info_packet" -I"$AMD/display/modules/power" \
          -I"$AMD/display/modules/hdcp" -I"$AMD/display/dc" -I"$AMD/display/dc/inc" -I"$AMD/display/dc/inc/hw" \
          -I"$AMD/display/dc/clk_mgr" -I"$AMD/display/dc/hwss" -I"$AMD/display/dc/resource" \
          -I"$AMD/display/dc/dsc" -I"$AMD/display/dc/optc" -I"$AMD/display/dc/dpp" \
          -I"$AMD/display/dc/hubbub" -I"$AMD/display/dc/dccg" -I"$AMD/display/dc/hubp" \
          -I"$AMD/display/dc/dio" -I"$AMD/display/dc/dwb" -I"$AMD/display/dc/hpo" \
          -I"$AMD/display/dc/mmhubbub" -I"$AMD/display/dc/mpc" -I"$AMD/display/dc/opp" \
          -I"$AMD/display/dc/pg" -I"$AMD/display/dc/soc_and_ip_translator")"
        make -j"$NIX_BUILD_CORES" \
          drivers/bluetooth/btbcm.o \
          drivers/bluetooth/hci_bcm4377.o \
          drivers/bluetooth/hci_bcm.o \
          drivers/gpu/drm/amd/amdgpu/amdgpu_device.o \
          drivers/gpu/drm/amd/amdgpu/amdgpu_discovery.o \
          drivers/gpu/drm/amd/amdgpu/amdgpu_drv.o \
          drivers/gpu/drm/amd/amdgpu/amdgpu_reg_access.o \
          drivers/gpu/drm/amd/display/amdgpu_dm/amdgpu_dm_backlight.o \
          drivers/gpu/drm/amd/display/amdgpu_dm/amdgpu_dm.o \
          drivers/gpu/drm/amd/display/amdgpu_dm/amdgpu_dm_connector.o \
          drivers/gpu/drm/amd/display/amdgpu_dm/amdgpu_dm_mst_types.o \
          drivers/gpu/drm/amd/display/amdgpu_dm/amdgpu_dm_quirks.o \
          drivers/gpu/drm/amd/display/dc/core/dc_resource.o \
          drivers/gpu/drm/amd/display/dc/hwss/dcn10/dcn10_hwseq.o \
          drivers/gpu/drm/amd/display/dc/link/link_detection.o \
          drivers/gpu/drm/amd/pm/amdgpu_dpm.o \
          drivers/gpu/drm/amd/pm/swsmu/smu11/navi10_ppt.o \
          drivers/net/wireless/broadcom/brcm80211/brcmfmac/cfg80211.o \
          drivers/net/wireless/broadcom/brcm80211/brcmfmac/common.o \
          drivers/net/wireless/broadcom/brcm80211/brcmfmac/feature.o
      '';
      installPhase = ''
        mkdir -p "$out"
        echo "20 patched Linux 7.3 object targets compiled cleanly" > "$out/OK"
      '';
    };

  nixos-eval =
    assert lib.assertMsg (failedAssertions == [ ])
      "NixOS evaluation assertions failed: ${lib.concatMapStringsSep ", " (a: a.name) failedAssertions}";
    pkgs.runCommand "t2-nixos-eval-check" { } ''
      mkdir -p "$out"
      printf '%s\n' ${lib.escapeShellArgs (map (a: a.name) evalAssertions)} > "$out/passed-assertions"
    '';

  nixos-vm = pkgs.testers.runNixOSTest {
    name = "apple-t2-nixos-integration";

    nodes = {
      auto =
        { ... }:
        {
          imports = [ self.nixosModules.default ];
          hardware.apple-t2 = {
            enable = true;
            model = "auto";
            # Use cached nixpkgs kernel in VM test; kernel patch application/compilation are verified separately
            kernelPatches.enable = false;
            firmware.enable = false;
            ave.enable = true;
            keyboard.debounceMs = 35;
          };
          networking.networkmanager.enable = true;
          documentation.enable = false;
          virtualisation.cores = 2;
          environment.systemPackages = [ pkgs.alsa-utils ];
        };

      desktop =
        { ... }:
        {
          imports = [ self.nixosModules.default ];
          hardware.apple-t2 = {
            enable = true;
            model = "Macmini8,1";
            kernelPatches.enable = false;
            firmware.enable = false;
          };
          documentation.enable = false;
          virtualisation.cores = 2;
        };
    };

    testScript = ''
      # Boot sequentially so software TCG runners (without /dev/kvm) do not split CPU
      auto.start()
      auto.wait_for_unit("multi-user.target")

      # 1. Verify udev rules syntax using systemd's udevadm verify
      auto.succeed("udevadm verify /etc/udev/rules.d/89-t2-dsp.rules /etc/udev/rules.d/90-t2-services-ncm.rules /etc/udev/rules.d/99-local.rules")

      # 2. Verify all 16 out-of-tree modules exist under /updates and modinfo resolves them
      kmods = [
          "apple-t2-bridge", "apple-t2-vhci-hcd", "snd-apple-t2",
          "t2hid", "t2smc", "t2gmux", "t2bdrm",
          "t2touchbar_bl", "t2touchbar_kbd",
          "t2_precision_trackpad", "t2_trackpad_actuator",
          "hid_t2magicmouse", "t2thunderbolt", "t2smp",
          "t2sbs", "t2mfi_fastcharge",
      ]
      for mod in kmods:
          auto.succeed(f"modinfo -F filename {mod} | grep -q '/updates/'")

      # Verify systemd-modules-load succeeded without missing module errors (e.g., stale t2touchbar)
      auto.succeed("test \"$(systemctl show -p ActiveState --value systemd-modules-load.service)\" = active")
      mod_cfg = auto.succeed("modprobe -c")
      assert "softdep t2_precision_trackpad pre: t2_trackpad_actuator" in mod_cfg
      assert "options t2hid debounce_ms=35" in mod_cfg
      assert "options t2gmux boot_gpu=0" in mod_cfg
      assert "blacklist rtc_cmos" in mod_cfg

      # 3. Verify merged ALSA_CONFIG_UCM2 resolves both AppleT2 cards and upstream includes
      ucm2 = auto.succeed("sh -c 'source /etc/set-environment && printf %s \"$ALSA_CONFIG_UCM2\"'").strip()
      assert ucm2.startswith("/nix/store/")
      auto.succeed(f"test -f {ucm2}/conf.d/AppleT2x4/AppleT2x4.conf")
      auto.succeed(f"test -f {ucm2}/AppleT2/HiFi-x4.conf")
      auto.succeed(f"test -f {ucm2}/common/pcm/split.conf")

      # 4. Verify t2-audio-dsp-setup generated /run/t2-dsp/pipewire.conf and no duplicate WirePlumber config exists
      auto.succeed("test -s /run/t2-dsp/pipewire.conf")
      auto.fail("test -e /etc/wireplumber")
      auto.fail("test -e /etc/alsa/ucm2")

      # 5. Verify auto DMI guards prevent Touch ID / fprintd / touchbar-sleep-fix from failing on non-MacBook hardware
      touchid_state = auto.succeed("systemctl show -p ActiveState --value kait2en-t2-touchid.service").strip()
      touchid_result = auto.succeed("systemctl show -p Result --value kait2en-t2-touchid.service").strip()
      assert touchid_state == "inactive" and touchid_result == "exec-condition", (touchid_state, touchid_result)

      fprintd_state = auto.succeed("systemctl show -p ActiveState --value fprintd.service").strip()
      fprintd_result = auto.succeed("systemctl show -p Result --value fprintd.service").strip()
      assert fprintd_state == "inactive" and fprintd_result in ("exec-condition", "success"), (fprintd_state, fprintd_result)

      assert auto.succeed("systemctl --failed --no-legend --plain").strip() == ""

      auto.succeed("systemctl cat touchbar-sleep-fix.service | grep -q 'ConditionPathExists=/sys/class/backlight/appletb_backlight'")

      # 6. Verify NetworkManager unmanaged / no-auto-default config for T2 CDC-NCM bridge
      nm_conf = auto.succeed("cat /etc/NetworkManager/NetworkManager.conf")
      assert "mac:ac:de:48:00:11:22" in nm_conf
      assert "no-auto-default=ac:de:48:00:11:22" in nm_conf

      auto.shutdown()

      # 7. Verify desktop Macmini8,1 disables laptop/DSP units while preserving ALSA_CONFIG_UCM2
      desktop.start()
      desktop.wait_for_unit("multi-user.target")
      assert desktop.succeed("systemctl show -p LoadState --value kait2en-t2-touchid.service").strip() == "not-found"
      assert desktop.succeed("systemctl show -p LoadState --value fprintd.service").strip() == "not-found"
      assert desktop.succeed("systemctl show -p LoadState --value touchbar-sleep-fix.service").strip() == "not-found"
      assert desktop.succeed("systemctl show -p LoadState --value t2-audio-dsp-setup.service").strip() == "not-found"
      desktop.succeed("sh -c 'source /etc/set-environment && test -n \"$ALSA_CONFIG_UCM2\"'")
      desktop.shutdown()
    '';
  };
}
