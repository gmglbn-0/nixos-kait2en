# nixos-kait2en

[![NixOS](https://img.shields.io/badge/NixOS-unstable-blue.svg)](https://nixos.org)
[![License](https://img.shields.io/badge/License-GPLv2%20%7C%20GPLv3-green.svg)](LICENSE)
[![Apple T2](https://img.shields.io/badge/Apple-T2%20Security%20Chip-silver.svg)](https://t2linux.org)

Comprehensive NixOS hardware support flake for **all Apple T2 Macs (2018–2020)** powered by the [KaiT2en](https://github.com/kaiT2en/KaiT2en-Fedora) modular driver stack, hybrid graphics runtime power management, universal Touch Bar support, and calibrated speaker DSP.

Works out of the box on **MacBook Pro (13", 15", 16")**, **MacBook Air**, **Mac mini**, **Mac Pro**, **iMac Pro**, and **iMac (2020)**.

---

## Supported Devices

| Model | Codename | GPU Type | Audio / DSP | Touch Bar | Touch ID |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **MacBook Pro 16" (2019)** | `MacBookPro16,1`, `16,4` | Hybrid (Intel UHD 630 + AMD Radeon Pro 5300M/5500M/5600M) | Calibrated DSP | Supported (`tiny-dfr`) | Yes |
| **MacBook Pro 15" (2018–2019)** | `MacBookPro15,1`, `15,3` | Hybrid (Intel UHD 630 + AMD Radeon Pro) | Calibrated DSP | Supported (`tiny-dfr`) | Yes |
| **MacBook Pro 13" (2018–2020)** | `MacBookPro15,2`, `15,4`, `16,2`, `16,3` | Integrated (Intel Iris Plus) | Calibrated DSP | Supported (`tiny-dfr`) | Yes |
| **MacBook Air (2018–2020)** | `MacBookAir8,1`, `8,2`, `9,1` | Integrated (Intel UHD / Iris Plus) | Calibrated DSP | N/A (function keys) | Yes |
| **Mac mini (2018)** | `Macmini8,1` | Integrated (Intel UHD 630) | Standard PCM (ALSA UCM2) | N/A | No |
| **Mac Pro (2019)** | `MacPro7,1` | Discrete PCIe AMD GPU | Standard PCM (ALSA UCM2) | N/A | No |
| **iMac Pro (2017)** | `iMacPro1,1` | Discrete AMD Radeon Pro Vega | Calibrated DSP (`imacpro1_1`) | N/A | No |
| **iMac 27" 5K (2020)** | `iMac20,1`, `20,2` | Discrete AMD Radeon Pro | Calibrated DSP (`imac20_1`) / PCM (`20,2`) | N/A | No |

---

## Features

- **Model-Scoped Hardware Profiles**:
  - Set `hardware.apple-t2.model` (e.g. `"MacBookPro16,1"`, `"MacBookAir9,1"`, `"Macmini8,1"`, `"iMac20,1"`) to automatically scope defaults for `graphics.mode`, `touchbar.enable`, `touchid.enable`, `battery.enable`, `dsp.enable`, and `dsp.model`.
  - Keep `hardware.apple-t2.model = "auto"` (the default) for portable configs or Live ISOs using runtime DMI detection and service guards.
- **Automated Wi-Fi & Bluetooth Firmware**:
  - Broadcom BCM4364 / BCM4355 / BCM4377 firmware blobs are **automatically fetched and installed** out of the box via pinned GitHub releases (`RNGDesign/t2-apple-fw`), with Redistributable Firmware enabled by default for Intel/AMD GPUs.
  - Pre-baked into the Live ISOs — Wi-Fi works immediately on first boot.
  - Offline extraction tool (`extract-t2-firmware`) supports macOS partitions with BCM4364, BCM4355, and BCM4377 blobs via `hardware.apple-t2.firmware.path`.
- **Calibrated Speaker DSP & ALSA UCM2 (PipeWire / WirePlumber)**:
  - **Automatic model detection**: resolves `/sys/class/dmi/id/product_name` against `models.json` at boot and exports `ALSA_CONFIG_UCM2` with upstream `alsa-ucm-conf` merged alongside `AppleT2` profiles.
  - Multi-band crossovers, Biquad EQs, `lsp-plugins` limiters (speaker protection against blowout), and `bankstown-lv2` virtual bass.
- **Universal Touch Bar Support (`tiny-dfr`)**:
  - `t2bdrm`, `t2hid`, `t2touchbar_bl`, and `t2touchbar_kbd` kernel drivers.
  - Pre-patched `tiny-dfr` daemon with adaptive display/Touch Bar backlight synchronization across Intel iGPU (`intel_backlight`), Apple panel (`apple-panel-bl`), and AMD dGPU (`amdgpu_bl*`), plus sleep/wake recovery.
- **Hybrid Graphics & Power Management (AMD + Apple GMUX)**:
  - Custom kernel runtime power management for dual-GPU models (`MacBookPro15,1`, `15,3`, `16,1`, `16,4`).
  - Supports `"hybrid"` (Intel primary + AMD D3cold 0W idle + `DRI_PRIME=1` offload), `"discrete"`, and `"integrated"` modes via `t2gmux` (`boot_gpu`), initrd module selection, and GPU-scoped PCI runtime PM udev rules.
- **SMC Telemetry, Fans, Battery & Input**:
  - `t2smc` provides `hwmon` temperature/current/voltage/power sensors, manual fan control (`fanN_target`), battery charge limit (`CHLS` via standard `charge_control_end_threshold`, automatically clearing legacy `BCLM` caps), RTC, and watchdog.
  - Unified `apple-t2-bridge` stack (`apple-t2-bridge`, `apple-t2-vhci-hcd`, `snd-apple-t2`, optional `t2-ave` V4L2 encoder), `t2_precision_trackpad` with Force Touch haptics (`t2_trackpad_actuator`), `t2sbs`/`t2mfi_fastcharge` battery stack, and optional Butterfly keyboard debounce (`t2hid.debounce_ms`).
- **Touch ID Biometrics (Apple Secure Enclave bridge)**:
  - `t2-touchid` daemon bridges macOS-enrolled fingerprints over the internal T2 CDC-NCM Ethernet bridge (`05ac:8233`, automatically configured via udev and excluded from NetworkManager) to `fprintd` and PAM.
  - Configurable `bindUser` and `macOsUid` mapping for GDM/SDDM/lockscreen unlock and `sudo`.

---

## Feature Comparison

| Component / Feature | Stock Upstream Linux | Legacy t2linux | KaiT2en / `nixos-kait2en` |
| :--- | :--- | :--- | :--- |
| **Wi-Fi & Bluetooth** | ❌ Missing firmware | ⚠️ Manual extraction required | ✅ **Automatic download out-of-the-box** + pre-baked in Live ISOs |
| **Audio & Speakers** | ❌ No audio | ⚠️ Raw PCM (danger of blowing tweeters) | ✅ **Automatic DSP detection** + calibrated speaker protection |
| **Touch Bar Display** | ❌ Blank / default ESC row | ⚠️ May crash on dGPU/AMD backlight | ✅ **Universal**: patched `tiny-dfr` with fallback across all T2 Macs |
| **Keyboard & Trackpad** | ❌ Unusable | ⚠️ Monolithic `apple-bce` | ✅ Unified `apple-t2-bridge` + native Force Touch haptics |
| **Hybrid GPU (15" & 16")** | ❌ dGPU stuck on (25W+ drain) | ⚠️ Discrete only or broken sleep | ✅ **D3cold (0W) runtime PM** with Intel primary + `DRI_PRIME=1` |
| **Touch ID** | ❌ Unsupported | ❌ Unsupported | ✅ **Integrated**: Secure Enclave (SEP) bridge to `fprintd` & PAM |

---

## Live Installation ISOs

Ready-to-use NixOS live installer ISOs matching the official NixOS format, pre-loaded with the stock NixOS kernel + out-of-tree KaiT2en-patched modules (`kernelPatches.enable = true`), T2 kernel modules, Wi-Fi/Bluetooth firmware, and DSP configs (with Touch ID disabled by default on the installer so `sudo` prompts never stall):

- **`iso-full`**: Graphical live installer with the **Calamares GUI installer** and desktop picker (**GNOME** & **KDE Plasma 6**).
- **`iso-minimal`**: Minimal command-line installer.

### Building the ISOs:

```bash
# Full Graphical Installer (GNOME / KDE Plasma 6 + Calamares)
nix build github:gmglbn-0/nixos-kait2en#iso-full

# Minimal CLI Installer
nix build github:gmglbn-0/nixos-kait2en#iso-minimal
```

The resulting ISO image will be in `./result/iso/nixos-t2-*.iso`.

### Flashing to USB:

```bash
sudo dd if=result/iso/*.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

---

## Installation Walkthrough

### 1. Prepare your Mac
1. Boot into **macOS Recovery** (`Command + R` at startup).
2. Open **Utilities → Startup Security Utility**.
3. Set **Secure Boot** to *"No Security"* (required to boot Linux).
4. Set **Allowed Boot Media** to *"Allow booting from external or removable media"*.
5. (Optional) Enforce Touch ID enrollment in macOS if you wish to use Touch ID in Linux.

### 2. Boot the Live USB
1. Insert the USB drive and power on your Mac while holding the **Option (Alt)** key.
2. Select **EFI Boot** with the yellow external drive icon.
3. Choose **NixOS Graphical Installer (GNOME or KDE Plasma)** or minimal mode.

### 3. Network Connection
- **Wi-Fi**: Works immediately via the embedded Broadcom firmware. Click the network icon in the top right to join your Wi-Fi.
- **Offline fallback**: If installing without Wi-Fi, you can connect your smartphone via a USB cable and enable **USB Tethering** (or use a USB-C Ethernet adapter).

### 4. Install NixOS
- **Graphical**: Launch the **Calamares** installer from the desktop and follow the guided wizard.
- **Manual (CLI)**: Use `disko` or standard `fdisk`/`nixos-generate-config`/`nixos-install`.

---

## Adding to Your Flake Configuration

Add `nixos-kait2en` to your system's `flake.nix`:

```nix
{
  description = "My MacBook Pro NixOS configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    kait2en = {
      url = "github:gmglbn-0/nixos-kait2en";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, kait2en, ... }: {
    nixosConfigurations.my-macbook = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./hardware-configuration.nix
        ./configuration.nix
        kait2en.nixosModules.default
      ];
    };
  };
}
```

In your `configuration.nix`:

```nix
{ config, pkgs, lib, ... }:

{
  # Enable Apple T2 hardware support
  hardware.apple-t2 = {
    enable = true;

    # Optional: set your DMI model name for model-scoped defaults
    # (automatically scopes graphics.mode, touchbar, touchid, battery, dsp).
    # Leave as "auto" for runtime DMI detection and portable configs.
    model = "MacBookPro16,1";

    # Fine-grained overrides (all derived automatically from `model` above):
    # graphics.mode = "hybrid";        # "hybrid", "discrete", or "integrated"
    # graphics.earlyAmdgpu = false;    # Set true to load amdgpu in stage-1 initrd
    # dsp.enable = true;
    # dsp.model = "auto";              # "auto" or profile like "16_1", "imac20_1"
    # touchbar.enable = true;
    # battery.enable = true;           # Disable automatically on desktop T2 Macs
    # ave.enable = false;              # T2 Video Encoder V4L2 driver (t2-ave)
    # keyboard.debounceMs = 40;        # Optional debounce for Butterfly keyboards

    # Broadcom Wi-Fi & Bluetooth Firmware (pinned GitHub release by default)
    firmware.enable = true;
    # firmware.path = ./firmware;      # Optional offline local firmware override

    # Touch ID (Apple Secure Enclave bridge for fprintd and PAM)
    touchid = {
      enable = true;
      # bindUser = "alice";            # Optional auto-binding (or null + fprintd-enroll)
      # macOsUid = "auto";             # "auto" or numeric macOS UID (e.g. 501)
    };
  };

  # PipeWire, WirePlumber, fprintd, and hardware.enableRedistributableFirmware
  # are enabled automatically via lib.mkDefault true when T2 modules are active.

  # Apple T2 UEFI Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
}
```

### Non-Flake Usage (`default.nix`)

If you are not using Flakes (for example, using the `/etc/nixos-kait2en` checkout embedded on the Live ISO), import `default.nix` directly in `/etc/nixos/configuration.nix`:

```nix
{
  imports = [
    ./hardware-configuration.nix
    (import /etc/nixos-kait2en).nixosModules.default
  ];

  hardware.apple-t2 = {
    enable = true;
    model = "auto";
  };
}
```

Individual sub-modules (`kernel`, `graphics`, `audio`, `touchbar`, `firmware`, `touchid`) are also self-contained and can be imported independently via `kait2en.nixosModules.<name>` or `(import ...).nixosModules.<name>`.

---

## (Optional) Manual Firmware Extraction

If you prefer to extract the firmware directly from your macOS partition instead of the automatic online download:

```bash
# In the live environment:
sudo mkdir -p /mnt/macos
sudo apfs-fuse -o allow_other /dev/nvme0n1p2 /mnt/macos

# Run the extraction tool:
nix run github:gmglbn-0/nixos-kait2en#extract-t2-firmware -- ./firmware /mnt/macos
```

Then set `hardware.apple-t2.firmware.path = ./firmware;` in your NixOS configuration.

---

## Verification & Health Check

After booting into your installed system:

- **AMD GPU Sleep State** (MacBook Pro 15" & 16"):
  ```bash
  cat /sys/class/drm/card*/device/power_state
  # Returns 'D3cold' or 'D3hot' when idle, 'D0' under load
  ```
- **Launch Application on dGPU**:
  ```bash
  DRI_PRIME=1 glxinfo | grep "OpenGL renderer"
  ```
- **Verify Audio DSP Pipeline & ALSA UCM2**:
  ```bash
  pw-cli list-objects Module | grep filter-chain
  cat /run/t2-dsp/pipewire.conf | head
  ```
- **Battery Charge Limit & SMC Telemetry (`t2smc`)**:
  ```bash
  # Set 80% battery charge cap (via SMC CHLS)
  echo 80 | sudo tee /sys/class/power_supply/BAT0/charge_control_end_threshold

  # Inspect t2smc hwmon sensors and fans
  HWMON="$(dirname "$(grep -l '^t2smc$' /sys/class/hwmon/hwmon*/name)")"
  cat "$HWMON"/fan*_input
  ```
- **Test Touch ID (after enrolling to macOS)**:
  ```bash
  fprintd-enroll
  fprintd-verify
  ```

---

## License

- Kernel modules & drivers: GPL-2.0.
- DSP profiles, configurations, and tools: GPL-3.0-or-later.

---

## Thanks

This project builds upon the work of many contributors and upstream projects across the Apple T2 Linux and NixOS communities:

- **[KaiT2en](https://github.com/kaiT2en/KaiT2en-Fedora) & André Eikmeyer** — For the modular Apple T2 kernel driver stack, `t2smc` ([t2-fancontrol](https://github.com/deqrocks/t2-fancontrol)), `t2-touchid`, calibrated speaker DSP profiles, and wireless / GPU runtime power-management kernel patches.
- **lemmyg** — For the pioneering [t2-apple-audio-dsp](https://github.com/lemmyg/t2-apple-audio-dsp) PipeWire DSP graphs that the T2 audio DSP module started from.
- **sharpenedblade** — For the udev / WirePlumber runtime DSP model-selection approach.
- **[t2linux](https://t2linux.org)** — For foundational Apple T2 Linux reverse-engineering, community documentation, and `linux-t2-patches` (`macsmc` / `applesmc`) groundwork.
