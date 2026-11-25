{
  stdenv,
  lib,
  kernel,
  kernelModuleMakeFlags ? kernel.commonMakeFlags,
}:

{
  pname,
  version ? "1.0.0",
  src,
  sourceRoot ? null,
  extraMakeFlags ? [ ],
  postInstall ? "",
  meta ? { },
}:

let
  kernelBuild = "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build";
in
stdenv.mkDerivation (
  {
    inherit pname version src;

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
        "KERNEL_RELEASE=${kernel.modDirVersion}"
        "KERNEL_SRC=${kernelBuild}"
        "KDIR=${kernelBuild}"
        "KVER=${kernel.modDirVersion}"
        "KVERSION=${kernel.modDirVersion}"
      ]
      ++ extraMakeFlags;

    installFlags = [
      "DEPMOD=true"
      "INSTALL_MOD_PATH=${placeholder "out"}"
      "INSTALL_MOD_DIR=updates"
    ];

    buildPhase = ''
      runHook preBuild
      make -j"$NIX_BUILD_CORES" -C ${kernelBuild} M="$(pwd)" "''${makeFlags[@]}" modules
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      make -C ${kernelBuild} M="$(pwd)" \
        "''${makeFlags[@]}" "''${installFlags[@]}" modules_install
      ${postInstall}
      runHook postInstall
    '';

    meta = {
      description = "Apple T2 Linux kernel module: ${pname}";
      license = lib.licenses.gpl2Only;
      platforms = [ "x86_64-linux" ];
    }
    // meta;
  }
  // lib.optionalAttrs (sourceRoot != null) { inherit sourceRoot; }
)
