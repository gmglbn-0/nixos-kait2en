{
  lib,
  rustPlatform,
  pkg-config,
  makeWrapper,
  libinput,
  systemd,
  iproute2,
  iputils,
  fprintd,
}:

rustPlatform.buildRustPackage {
  pname = "t2-touchid";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ../../src/services;
    fileset = lib.fileset.unions [
      ../../src/services/t2-touchid
      ../../src/services/shared/protocols/t2-bridgexpc
    ];
  };
  sourceRoot = "source/t2-touchid";

  cargoLock = {
    lockFile = ../../src/services/t2-touchid/Cargo.lock;
  };

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];

  buildInputs = [
    libinput
    systemd
  ];

  postInstall = ''
    # Install D-Bus policy
    install -D -m 0644 integration/dbus/org.kait2en.TouchId.conf $out/share/dbus-1/system.d/org.kait2en.TouchId.conf

    # Provide runtime utilities (ip, ping, fprintd-enroll) used by t2-bridgexpc and bind_missing
    wrapProgram $out/bin/t2-touchid \
      --prefix PATH : ${
        lib.makeBinPath [
          iproute2
          iputils
          fprintd
        ]
      }
  '';

  meta = with lib; {
    description = "Apple T2 Touch ID bridge daemon for fprintd";
    homepage = "https://github.com/kaiT2en/KaiT2en-Fedora";
    license = licenses.gpl3Plus;
    platforms = [ "x86_64-linux" ];
    mainProgram = "t2-touchid";
  };
}
