{
  stdenv,
  lib,
  kernel,
  kernelModuleMakeFlags ? kernel.commonMakeFlags,
}:

let
  kernelBuild = "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build";

  mkPatchedModule =
    {
      pname,
      subdir,
      patches ? [ ],
      targets ? [ "modules" ],
      extraMakeFlags ? [ ],
      postPatch ? "",
      installPhase ? null,
      description ? "Patched in-tree kernel module (${pname})",
    }:
    stdenv.mkDerivation {
      inherit pname patches postPatch;
      version = kernel.version;
      src = kernel.src;

      __structuredAttrs = true;
      strictDeps = true;
      enableParallelBuilding = true;
      hardeningDisable = [
        "format"
        "pic"
      ];

      nativeBuildInputs = kernel.moduleBuildDependencies;

      makeFlags =
        kernelModuleMakeFlags
        ++ [
          "KERNELRELEASE=${kernel.modDirVersion}"
        ]
        ++ extraMakeFlags;

      buildPhase = ''
        runHook preBuild
        make -j"$NIX_BUILD_CORES" -C ${kernelBuild} M="$PWD/${subdir}" "''${makeFlags[@]}" ${lib.escapeShellArgs targets}
        runHook postBuild
      '';

      installPhase =
        if installPhase != null then
          installPhase
        else
          ''
            runHook preInstall
            make -C ${kernelBuild} M="$PWD/${subdir}" \
              DEPMOD=true \
              INSTALL_MOD_PATH="${placeholder "out"}" \
              INSTALL_MOD_DIR=extra \
              "''${makeFlags[@]}" \
              modules_install
            runHook postInstall
          '';

      meta = {
        inherit description;
        platforms = [ "x86_64-linux" ];
        license = lib.licenses.gpl2Only;
      };
    };

  gpuRuntimePmPatches = [
    ../../src/patches/gpu-runtime-pm/0002-drm-amdgpu-Add-Apple-GMUX-runtime-PM-support.patch
    ../../src/patches/gpu-runtime-pm/0003-drm-amdgpu-add-support-for-5K-iMacs.patch
    ../../src/patches/gpu-runtime-pm/0004-drm-amdgpu-catch-register-access-while-GMUX-keeps-the-GPU-off.patch
    ../../src/patches/gpu-runtime-pm/0005-drm-amd-display-refuse-DP-AUX-while-GMUX-keeps-the-GPU-off.patch
    ../../src/patches/gpu-runtime-pm/0006-drm-amdgpu-skip-AC-DC-notification-while-the-GPU-is-runtime-suspended.patch
    ../../src/patches/gpu-runtime-pm/0007-drm-amd-display-skip-panel-power-savings-on-eDP-links-without-a-panel.patch
    ../../src/patches/gpu-runtime-pm/0008-drm-amd-pm-use-the-VBIOS-trained-UCLK-levels-on-the-MacBookPro16-1.patch
    ../../src/patches/gpu-runtime-pm/0009-drm-amd-pm-let-Apple-Navi-boards-lower-the-power-limit-to-40-percent.patch
    ../../src/patches/gpu-runtime-pm/0011-drm-amd-pm-remove-UMC-CDR-workaround-for-Apple-systems.patch
    ../../src/patches/gpu-runtime-pm/0012-drm-amd-display-avoid-MPC-pipe-split-on-the-MacBookPro16-1.patch
  ];

  brcmfmacPatches = [
    ../../src/patches/wireless/0001-wifi-brcmfmac-disable-TX-beamforming-on-BCM4364.patch
    ../../src/patches/wireless/0003-wifi-brcmfmac-use-a-200-ms-power-save-timeout-by-default.patch
    ../../src/patches/wireless/0004-wifi-brcmfmac-match-firmware-capabilities-as-whole-words.patch
    ../../src/patches/wireless/0005-wifi-brcmfmac-leave-the-AP-4-way-handshake-to-the-host-on-Apple-chips.patch
  ];

  btbcmPatches = [
    ../../src/patches/wireless/0002-Bluetooth-btbcm-raise-ACL-priority-on-Apple-Broadcom-controllers.patch
  ];
in
{
  amdgpu = mkPatchedModule {
    pname = "kait2en-patched-amdgpu";
    subdir = "drivers/gpu/drm/amd/amdgpu";
    patches = gpuRuntimePmPatches;
    postPatch = ''
      substituteInPlace drivers/gpu/drm/amd/amdgpu/amdgpu_trace.h \
        --replace-fail \
          '#define TRACE_INCLUDE_PATH ../../drivers/gpu/drm/amd/amdgpu' \
          '#define TRACE_INCLUDE_PATH .'
    '';
    description = "Patched amdgpu kernel module with Apple GMUX runtime PM support";
  };

  brcmfmac = mkPatchedModule {
    pname = "kait2en-patched-brcmfmac";
    subdir = "drivers/net/wireless/broadcom/brcm80211/brcmfmac";
    patches = brcmfmacPatches;
    description = "Patched brcmfmac kernel module for Apple Broadcom Wi-Fi";
  };

  btbcm = mkPatchedModule {
    pname = "kait2en-patched-btbcm";
    subdir = "drivers/bluetooth";
    patches = btbcmPatches;
    targets = [ "btbcm.ko" ];
    installPhase = ''
      runHook preInstall
      install -D -m 0644 drivers/bluetooth/btbcm.ko \
        "$out/lib/modules/${kernel.modDirVersion}/extra/btbcm.ko"
      runHook postInstall
    '';
    description = "Patched btbcm kernel module for Apple Broadcom Bluetooth";
  };
}
