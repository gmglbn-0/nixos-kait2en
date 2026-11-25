{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.hardware.apple-t2;

  ncmUdevRules = pkgs.writeTextDir "lib/udev/rules.d/90-t2-services-ncm.rules" ''
    # Internal T2 CDC-NCM link (05ac:8233). NetworkManager leaves it unmanaged so
    # it stays up across sleep transitions while BridgeXPC services use IPv6 link-local.
    ACTION=="add", SUBSYSTEM=="net", ENV{ID_BUS}=="usb", ENV{ID_VENDOR_ID}=="05ac", ENV{ID_MODEL_ID}=="8233", ENV{ID_USB_DRIVER}=="cdc_ncm", RUN+="${pkgs.iproute2}/bin/ip link set dev $name addrgenmode eui64", RUN+="${pkgs.iproute2}/bin/ip link set dev $name up"
  '';
in
{
  imports = [ ./base.nix ];

  config = lib.mkIf cfg.enable {
    services.udev.packages = [ ncmUdevRules ];

    networking.networkmanager = lib.mkIf config.networking.networkmanager.enable {
      unmanaged = [ "mac:ac:de:48:00:11:22" ];
      settings.main.no-auto-default = lib.mkDefault "ac:de:48:00:11:22";
    };
  };
}
