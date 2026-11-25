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

  t2TouchId = pkgs.t2-touchid or (pkgs.callPackage ../pkgs/touchid { });

  bindUserArg =
    if cfg.touchid.bindUser == null || cfg.touchid.bindUser == "" then "none" else cfg.touchid.bindUser;

  macOsUidArg = toString cfg.touchid.macOsUid;

  hasTouchIdCheck = pkgs.writeShellScript "t2-touchid-check-model" ''
    [ -r /sys/class/dmi/id/product_name ] || exit 1
    model=$(tr -d '\0\r\n' < /sys/class/dmi/id/product_name)
    case "$model" in
      MacBookPro*|MacBookAir*) exit 0 ;;
      *) exit 1 ;;
    esac
  '';
in
{
  imports = [
    ./base.nix
    ./cdc-ncm.nix
  ];

  options.hardware.apple-t2.touchid = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = modelCaps.touchid;
      defaultText = lib.literalExpression "model-dependent (true for MacBooks/auto, false for desktops)";
      description = ''
        Enable Apple T2 Touch ID bridge for fprintd, allowing macOS-enrolled fingerprints
        to unlock the lockscreen, GDM/SDDM, and authenticate sudo.
      '';
    };

    bindUser = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "alice";
      description = ''
        Linux username that the macOS-enrolled fingers are bound to automatically.
        If null (or "none"), enrollment can be performed manually with `fprintd-enroll`.
      '';
    };

    macOsUid = lib.mkOption {
      type = lib.types.either lib.types.str lib.types.ints.unsigned;
      default = "auto";
      example = 501;
      description = ''
        macOS UID whose enrolled fingers to verify against. "auto" looks for the first
        macOS UID (501+) with enrolled fingers.
      '';
    };
  };

  config = lib.mkIf (cfg.enable && cfg.touchid.enable) {
    # Enable fprintd and PAM fingerprint authentication
    services.fprintd.enable = lib.mkDefault true;

    # KaiT2en Touch ID bridge daemon
    systemd.services.kait2en-t2-touchid = {
      description = "KaiT2en Touch ID bridge for fprintd";
      after = [
        "dbus.service"
        "systemd-udevd.service"
      ];
      wants = [ "dbus.service" ];
      wantedBy = [ "multi-user.target" ];

      path = [
        pkgs.iproute2
        pkgs.iputils
        pkgs.fprintd
      ];

      serviceConfig = {
        Type = "simple";
        ExecCondition = lib.mkIf (cfg.model == "auto") hasTouchIdCheck;
        ExecStart = "${lib.getExe t2TouchId} --socket /run/t2-touchid/fprint.sock --uid ${lib.escapeShellArg macOsUidArg} --flags 0 --bind-user ${lib.escapeShellArg bindUserArg}";
        Restart = "on-failure";
        RestartSec = 5;

        RuntimeDirectory = "t2-touchid";
        RuntimeDirectoryMode = "0700";
        RuntimeDirectoryPreserve = true;
        NoNewPrivileges = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
      };
    };

    # Direct fprintd to communicate with the virtual storage socket driven by t2-touchid
    systemd.services.fprintd = {
      requires = [ "kait2en-t2-touchid.service" ];
      after = [ "kait2en-t2-touchid.service" ];
      environment = {
        FP_VIRTUAL_DEVICE_STORAGE = "/run/t2-touchid/fprint.sock";
      };
      serviceConfig = {
        ExecCondition = lib.mkIf (cfg.model == "auto") hasTouchIdCheck;
        ReadWritePaths = [ "/run/t2-touchid" ];
        RuntimeDirectory = "t2-touchid";
        RuntimeDirectoryMode = "0700";
        RuntimeDirectoryPreserve = true;
      };
    };

    # Install D-Bus policies and binary
    services.dbus.packages = [ t2TouchId ];
    environment.systemPackages = [ t2TouchId ];
  };
}
