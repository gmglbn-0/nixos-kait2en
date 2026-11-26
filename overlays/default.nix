final: prev:

let
  kait2enPkgs = import ../pkgs { pkgs = final; };
in
{
  inherit (kait2enPkgs)
    t2-dsp
    t2bce-audio-alsa-ucm
    extract-t2-firmware
    t2-touchid
    ;

  tiny-dfr = prev.tiny-dfr.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      if ! grep -q '"amdgpu_bl"' src/backlight.rs; then
        substituteInPlace src/backlight.rs \
          --replace-fail '"apple-panel-bl",' '"apple-panel-bl", "amdgpu_bl",'
      fi
      if grep -q 'let display_bl_path = find_display_backlight().unwrap();' src/backlight.rs; then
        substituteInPlace src/backlight.rs \
          --replace-fail 'let display_bl_path = find_display_backlight().unwrap();' \
                         'let display_bl_path = find_display_backlight().unwrap_or_else(|_| bl_path.clone());'
      fi
    '';
  });

  linuxKernel = prev.linuxKernel // {
    packagesFor =
      kernel:
      (prev.linuxKernel.packagesFor kernel).extend (
        kfinal: kprev:
        import ../pkgs/kernel-modules {
          lib = final.lib;
          callPackage = kfinal.callPackage;
          kernel = kfinal.kernel;
          kernelModuleMakeFlags = kfinal.kernelModuleMakeFlags or kfinal.kernel.commonMakeFlags;
        }
      );
  };
}
