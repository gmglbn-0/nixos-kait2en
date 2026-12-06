{ pkgs, lib, ... }:

let
  # Installation instructions placed on the live desktop and in /home/nixos
  t2InstallGuide = pkgs.writeText "T2-Mac-Installation-Guide.txt" ''
    ====================================================================
      Apple T2 Mac NixOS Installation Guide (2018-2020 T2 Models)
    ====================================================================

    This Live ISO includes support for Apple T2 hardware:
    - Internal Keyboard, Touchpad & Force Touch Haptics (apple-t2-bridge / t2_precision_trackpad / t2hid)
    - Internal NVMe SSD, SMC Telemetry & Apple T2 Security Chip (t2smc)
    - Touch Bar display, backlight & input (t2bdrm / t2touchbar_bl / t2touchbar_kbd / tiny-dfr)
    - Hybrid Graphics Runtime Power Management (Intel iGPU + AMD Radeon Pro D3cold)
    - Calibrated Speaker DSP Profiles (PipeWire / WirePlumber + ALSA UCM2)

    --------------------------------------------------------------------
    1. Network & Broadcom Wi-Fi / Bluetooth Firmware
    --------------------------------------------------------------------
    Broadcom Wi-Fi and Bluetooth firmware is pre-baked into this Live ISO,
    so Wi-Fi works out of the box without manual extraction.

    Fallback options if you are installing offline or need local blobs:
    A) USB Tethering / USB-Ethernet:
       Connect a smartphone via USB and enable "USB Tethering", or use a
       USB-C Ethernet adapter for immediate internet access.

    B) Extract firmware from an unencrypted APFS macOS partition or USB copy
       for offline NixOS configuration (`hardware.apple-t2.firmware.path`):
           sudo mkdir -p /mnt/macos
           sudo apfs-fuse -o allow_other /dev/nvme0n1p2 /mnt/macos
           extract-t2-firmware /mnt/etc/nixos/firmware /mnt/macos
       (Or extract from pre-copied `/usr/share/firmware/{wifi,bluetooth}` on USB.)

    --------------------------------------------------------------------
    2. Installation Method
    --------------------------------------------------------------------
    A) Graphical Installation with Calamares (Full ISO):
       Click the "Install NixOS" icon on your desktop to launch Calamares.
       Follow the wizard to partition your drive and configure your user.

    B) Manual / Terminal Installation (Minimal or Full ISO):
       Partition your disk, generate config, and install manually:
           sudo parted /dev/nvme0n1 ...
           sudo nixos-generate-config --root /mnt
           nano /mnt/etc/nixos/configuration.nix
           sudo nixos-install

    --------------------------------------------------------------------
    3. Enabling Apple T2 Support in Your Installed System
    --------------------------------------------------------------------
    The nixos-kait2en repository is embedded directly on this ISO at:
        /etc/nixos-kait2en

    For non-flake /etc/nixos/configuration.nix:

        imports = [
          ./hardware-configuration.nix
          (import /etc/nixos-kait2en).nixosModules.default
        ];

        hardware.apple-t2 = {
          enable = true;
          # Use a specific DMI model (e.g. "MacBookPro16,1", "MacBookAir9,1",
          # "Macmini8,1", "iMac20,1") for model-scoped defaults, or "auto":
          model = "auto";
        };

    For Flake configurations (/etc/nixos/flake.nix), add input:
        kait2en.url = "github:gmglbn-0/nixos-kait2en";
    (or locally: kait2en.url = "path:/etc/nixos-kait2en";)
    and include `kait2en.nixosModules.default` in your NixOS modules.

    If you extracted firmware locally above, add:
        hardware.apple-t2.firmware.path = ./firmware;
    Otherwise, tested firmware is fetched cleanly by Nix at build time.

    ====================================================================
  '';
in
{
  hardware.apple-t2 = {
    enable = true;
    # Build Live ISOs with KaiT2en kernel patches (AMDGPU GMUX PM & Wi-Fi/BT fixes)
    kernelPatches.enable = lib.mkDefault true;
    # Disable Touch ID on Live ISOs so sudo/installer prompts never wait on SEP
    touchid.enable = lib.mkDefault false;
  };

  # zfs is broken on 7.3 at moment of writing this
  boot.supportedFilesystems.zfs = lib.mkForce false;

  # Bundle the nixos-kait2en repository onto the ISO for immediate use
  environment.etc."nixos-kait2en".source = lib.cleanSource ../.;

  environment.systemPackages = [
    pkgs.extract-t2-firmware
    pkgs.apfs-fuse
    pkgs.git
    pkgs.pciutils
    pkgs.usbutils
    pkgs.efibootmgr
    pkgs.parted
  ];

  # getty login message helper for minimal console & TTYs
  services.getty.helpLine = ''
    Apple T2 Mac NixOS Live Installer:
    - Offline firmware extraction: extract-t2-firmware <out_dir> <macOS_mountpoint>
    - Installation guide: cat ~/T2-Mac-Installation-Guide.txt
  '';

  # place installation guide on the live desktop and in user home
  system.activationScripts.t2DesktopGuide = ''
    mkdir -p /home/nixos/Desktop
    cp -f ${t2InstallGuide} /home/nixos/Desktop/T2-Mac-Installation-Guide.txt
    cp -f ${t2InstallGuide} /home/nixos/T2-Mac-Installation-Guide.txt
    chown -R nixos:users /home/nixos || true
  '';
}
