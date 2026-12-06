{
  lib,
  callPackage,
  kernel,
  kernelModuleMakeFlags ? kernel.commonMakeFlags,
}:

let
  mkKmod = callPackage ./mk-kmod.nix {
    inherit kernel kernelModuleMakeFlags;
  };
in
{
  apple-t2-bridge = mkKmod {
    pname = "apple-t2-bridge";
    version = "0.1";
    src = ../../src/modules/apple-t2-bridge;
    meta.description = "Apple T2 Bridge Controller, VHCI, Audio, AVE, and Sidecar driver stack";
  };

  t2smc = mkKmod {
    pname = "t2smc";
    version = "0.0.4";
    src = ../../src/modules/t2smc;
    meta.description = "Apple T2 System Management Controller (SMC) driver";
  };

  t2gmux = mkKmod {
    pname = "t2gmux";
    version = "0.8";
    src = ../../src/modules/t2gmux;
    meta.description = "Apple GMUX dual-GPU switching driver";
  };

  t2bdrm = mkKmod {
    pname = "t2bdrm";
    version = "1.0.0";
    src = ../../src/modules/t2bdrm;
    meta.description = "Apple T2 Touch Bar DRM display driver";
  };

  t2touchbar = mkKmod {
    pname = "t2touchbar";
    version = "1.0.0";
    src = ../../src/modules/t2touchbar;
    extraMakeFlags = [ "ccflags-y=-I$(srctree)/drivers/hid" ];
    meta.description = "Apple T2 Touch Bar input, backlight, and HID quirks drivers";
  };

  t2_precision_trackpad = mkKmod {
    pname = "t2_precision_trackpad";
    version = "0.01";
    src = ../../src/modules/t2_precision_trackpad;
    meta.description = "Apple T2 Force Touch Precision Trackpad driver";
  };

  t2_trackpad_actuator = mkKmod {
    pname = "t2_trackpad_actuator";
    version = "0.01";
    src = ../../src/modules/t2_trackpad_actuator;
    meta.description = "Apple T2 Trackpad Haptic Actuator driver";
  };

  hid_t2magicmouse = mkKmod {
    pname = "hid_t2magicmouse";
    version = "1.0.0";
    src = ../../src/modules/hid_t2magicmouse;
    meta.description = "Apple T2 Magic Mouse and multi-touch trackpad protocol driver";
  };

  t2thunderbolt = mkKmod {
    pname = "t2thunderbolt";
    version = "0.6";
    src = ../../src/modules/t2thunderbolt;
    meta.description = "Apple T2 Thunderbolt Titan Ridge and Ice Lake power management driver";
  };

  t2smp = mkKmod {
    pname = "t2smp";
    version = "0.1";
    src = ../../src/modules/t2smp;
    meta.description = "Apple T2 System Management Protocol and sleep driver";
  };

  t2sbs = mkKmod {
    pname = "t2sbs";
    version = "1.0.0";
    src = ../../src/modules/t2sbs;
    meta.description = "Apple T2 Smart Battery System driver";
  };

  t2mfi_fastcharge = mkKmod {
    pname = "t2mfi_fastcharge";
    version = "1.0.0";
    src = ../../src/modules/t2mfi_fastcharge;
    meta.description = "Apple T2 MFi Fast Charge driver";
  };

  t2sep = mkKmod {
    pname = "t2sep";
    version = "0.1.0";
    src = ../../src/modules/t2sep;
    meta.description = "Apple T2 Secure Enclave Processor (SEP) mailbox transport driver (manual load only)";
  };
}
