{ stdenv, lib }:

stdenv.mkDerivation {
  pname = "apple-t2-alsa-ucm";
  version = "1.0.0";

  src = ../../src/modules/apple-t2-alsa-ucm-conf;

  installPhase = ''
    runHook preInstall
    install -d $out/share/alsa/ucm2
    cp -r ucm2/* $out/share/alsa/ucm2/
    runHook postInstall
  '';

  meta = with lib; {
    description = "ALSA Use Case Manager (UCM2) configuration for Apple T2 Audio";
    license = licenses.gpl2Only;
    platforms = platforms.linux;
  };
}
