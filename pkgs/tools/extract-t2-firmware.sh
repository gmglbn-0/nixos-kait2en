#!/usr/bin/env bash
# Extract Apple Broadcom Wi-Fi and Bluetooth firmware from a macOS partition or USB copy
set -euo pipefail

TARGET_DIR="${1:-./firmware}"
SOURCE_DIR="${2:-}"

echo "=== Apple T2 Firmware Extractor for NixOS ==="

if [[ -z "$SOURCE_DIR" ]]; then
  # Search common mount points and directories
  for candidate in /mnt/macos /mnt /run/media/*/* /Volumes/* /boot/EFI/apple-firmware /boot/efi/apple-firmware ./apple-firmware; do
    if [[ -d "$candidate/usr/share/firmware/wifi" || -d "$candidate/wifi" ]]; then
      SOURCE_DIR="$candidate"
      break
    fi
  done
fi

if [[ -z "$SOURCE_DIR" || ! -d "$SOURCE_DIR" ]]; then
  echo "Error: Could not locate macOS firmware files in standard locations."
  echo ""
  echo "Usage: $0 [OUTPUT_DIRECTORY] [SOURCE_DIRECTORY]"
  echo ""
  echo "Ways to supply firmware:"
  echo "  1) Copy 'wifi' and 'bluetooth' from macOS (/usr/share/firmware/{wifi,bluetooth}):"
  echo "     $0 ./firmware /path/to/copied/firmware"
  echo ""
  echo "  2) Mount an unencrypted macOS APFS partition with apfs-fuse:"
  echo "     sudo mkdir -p /mnt/macos"
  echo "     sudo apfs-fuse -o allow_other /dev/nvme0n1p2 /mnt/macos"
  echo "     $0 ./firmware /mnt/macos"
  echo ""
  echo "Then reference the extracted directory in your NixOS configuration:"
  echo "  hardware.apple-t2.firmware.path = ./firmware;"
  exit 1
fi

echo "Found firmware source at: $SOURCE_DIR"
mkdir -p "$TARGET_DIR"

# 1. Wi-Fi Firmware (BCM4355 / BCM4364 / BCM4377 / BCM4387)
WIFI_SRC=""
if [[ -d "$SOURCE_DIR/usr/share/firmware/wifi" ]]; then
  WIFI_SRC="$SOURCE_DIR/usr/share/firmware/wifi"
elif [[ -d "$SOURCE_DIR/wifi" ]]; then
  WIFI_SRC="$SOURCE_DIR/wifi"
fi

if [[ -n "$WIFI_SRC" && -d "$WIFI_SRC" ]]; then
  echo "Extracting Wi-Fi firmware from $WIFI_SRC..."
  while IFS= read -r -d '' f; do
    base=$(basename "$f")
    cp -v "$f" "$TARGET_DIR/$base"
  done < <(
    find "$WIFI_SRC" -type f \( \
      -name "C-4355*.*" -o -name "*4355*.*" -o \
      -name "C-4364*.*" -o -name "*4364*.*" -o \
      -name "C-4377*.*" -o -name "*4377*.*" -o \
      -name "brcmfmac*" \
    \) -print0
  )
fi

# 2. Bluetooth Firmware (.hcd files)
BT_SRC=""
if [[ -d "$SOURCE_DIR/usr/share/firmware/bluetooth" ]]; then
  BT_SRC="$SOURCE_DIR/usr/share/firmware/bluetooth"
elif [[ -d "$SOURCE_DIR/bluetooth" ]]; then
  BT_SRC="$SOURCE_DIR/bluetooth"
fi

if [[ -n "$BT_SRC" && -d "$BT_SRC" ]]; then
  echo "Extracting Bluetooth firmware from $BT_SRC..."
  while IFS= read -r -d '' f; do
    base=$(basename "$f")
    cp -v "$f" "$TARGET_DIR/$base"
  done < <(
    find "$BT_SRC" -type f \( \
      -name "*4355*.hcd" -o -name "*4364*.hcd" -o -name "*4377*.hcd" -o -name "BCM*.hcd" \
    \) -print0
  )
fi

echo "Extraction complete! Files placed in: $TARGET_DIR"
echo "To use these files declaratively on NixOS, set:"
echo "  hardware.apple-t2.firmware.path = $TARGET_DIR;"
