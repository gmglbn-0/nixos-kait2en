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
in
{
  imports = [ ./base.nix ];

  options.hardware.apple-t2.touchbar = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = modelCaps.touchbar;
      defaultText = lib.literalExpression "model-dependent (true for Touch Bar MacBook Pros/auto, false otherwise)";
      description = "Touch Bar support using t2bdrm/t2touchbar and tiny-dfr";
    };

    mediaLayerDefault = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Show media controls (volume, brightness, playback) by default instead of F1-F12";
    };
  };

  config = lib.mkIf (cfg.enable && cfg.touchbar.enable) {
    # Enable Touch Bar userspace display daemon (package patched via overlays/default.nix)
    hardware.apple.touchBar = {
      enable = lib.mkDefault true;
      settings = {
        MediaLayerDefault = lib.mkDefault cfg.touchbar.mediaLayerDefault;
      };
    };

    # Supplement tiny-dfr's upstream udev rules for KaiT2en driver names (t2bdrm, t2touchbar_bl) and amdgpu_bl*
    services.udev.extraRules = ''
      # Isolate Touch Bar DRM display to seat-touchbar so Mutter/KDE does not use it as a desktop monitor
      SUBSYSTEM=="drm", KERNEL=="card*", DRIVERS=="t2bdrm", TAG-="master-of-seat", ENV{ID_SEAT}="seat-touchbar"

      # Systemd device alias for tiny-dfr display binding (BindsTo=dev-tiny_dfr_display.device)
      SUBSYSTEM=="drm", KERNEL=="card[0-9]*", DRIVERS=="t2bdrm", TAG+="systemd", ENV{SYSTEMD_ALIAS}="/dev/tiny_dfr_display", ENV{SYSTEMD_WANTS}="tiny-dfr.service"

      # Systemd device alias for t2touchbar_bl backlight (upstream tiny-dfr rules match DRIVERS=="hid-appletb-bl")
      SUBSYSTEM=="backlight", KERNEL=="appletb_backlight", DRIVERS=="t2touchbar_bl", TAG+="systemd", ENV{SYSTEMD_ALIAS}="/dev/tiny_dfr_backlight"

      # Display backlight alias fallback for discrete AMD graphics (MacBook Pro 15,1 / 16,1)
      SUBSYSTEM=="backlight", KERNEL=="amdgpu_bl*", TAG+="systemd", ENV{SYSTEMD_ALIAS}="/dev/tiny_dfr_display_backlight"

      # Touch Bar USB HID input fallback (binds tiny-dfr when input device appears)
      SUBSYSTEM=="input", ATTRS{idVendor}=="05ac", ATTRS{idProduct}=="8302", TAG+="systemd", ENV{ID_SEAT}="seat-touchbar", ENV{SYSTEMD_WANTS}="tiny-dfr.service"
    '';

    # Suspend/resume fix: restart tiny-dfr across sleep transitions when Touch Bar hardware is present
    systemd.services.touchbar-sleep-fix = {
      description = "Restart tiny-dfr around sleep to refresh DRM descriptors";
      before = [ "sleep.target" ];
      wantedBy = [ "sleep.target" ];
      unitConfig = {
        StopWhenUnneeded = true;
        ConditionPathExists = "/sys/class/backlight/appletb_backlight";
      };
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${pkgs.systemd}/bin/systemctl --no-block stop tiny-dfr.service";
        ExecStop = "${pkgs.systemd}/bin/systemctl --no-block restart tiny-dfr.service";
      };
    };
  };
}
