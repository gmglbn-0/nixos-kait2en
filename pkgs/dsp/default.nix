{
  stdenv,
  lib,
  python3,
  coreutils,
}:

stdenv.mkDerivation {
  pname = "t2-dsp";
  version = "1.0.0";

  src = ../../src/dsp;

  nativeBuildInputs = [ python3 ];

  buildPhase = ''
    runHook preBuild
    python3 tools/build.py --output build --datadir $out/share
    substituteInPlace build/89-t2-dsp.rules \
      --replace-fail '/usr/bin/cat' '${coreutils}/bin/cat'
    runHook postBuild
  '';

  doCheck = true;

  checkPhase = ''
    runHook preCheck
    python3 - <<'EOF'
    import json
    from pathlib import Path

    build = Path("build")
    models = json.loads((build / "models.json").read_text())
    assert models, "models.json must not be empty"

    conf = json.loads((build / "51-t2-dsp.conf").read_text())
    assert conf["wireplumber.components"][0]["name"] == "t2-default-output.lua"

    rules = (build / "89-t2-dsp.rules").read_text()
    assert "/usr/bin/cat" not in rules, "unpatched /usr/bin/cat in udev rules"

    for profile in set(models.values()):
        pw_conf = json.loads((build / "pipewire" / f"{profile}.conf").read_text())
        assert pw_conf["context.modules"], f"missing modules for {profile}"
        for f in (build / "profiles" / profile).glob("*.json"):
            data = json.loads(f.read_text())
            text = json.dumps(data)
            assert "/usr/share/t2-linux-audio" not in text
            assert "/usr/share/kait2en/audio-dsp" not in text
    EOF
    runHook postCheck
  '';

  installPhase = ''
    runHook preInstall
    install -d $out/share/t2-dsp/profiles
    cp -r build/profiles/. $out/share/t2-dsp/profiles/

    install -d $out/share/t2-dsp/pipewire
    cp -r build/pipewire/. $out/share/t2-dsp/pipewire/

    install -m 0644 build/models.json $out/share/t2-dsp/models.json

    install -D -m 0644 build/51-t2-dsp.conf $out/share/wireplumber/wireplumber.conf.d/51-t2-dsp.conf
    if [ -f integration/wireplumber/t2-default-output.lua ]; then
      install -D -m 0644 integration/wireplumber/t2-default-output.lua $out/share/wireplumber/scripts/t2-default-output.lua
    fi

    install -D -m 0644 build/89-t2-dsp.rules $out/lib/udev/rules.d/89-t2-dsp.rules
    runHook postInstall
  '';

  meta = with lib; {
    description = "PipeWire/WirePlumber DSP graphs and udev rules for Apple T2 Mac speakers";
    license = licenses.gpl3Plus;
    platforms = platforms.linux;
  };
}
