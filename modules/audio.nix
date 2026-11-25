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

  t2Dsp = pkgs.t2-dsp or (pkgs.callPackage ../pkgs/dsp { });
  t2AlsaUcm = pkgs.t2bce-audio-alsa-ucm or (pkgs.callPackage ../pkgs/alsa-ucm { });

  # Merge upstream alsa-ucm-conf with AppleT2 profiles so relative includes
  # such as "/common/pcm/split.conf" resolve under ALSA_CONFIG_UCM2.
  mergedAlsaUcm = pkgs.symlinkJoin {
    name = "alsa-ucm-conf-t2";
    paths = [
      pkgs.alsa-ucm-conf
      t2AlsaUcm
    ];
  };
  ucm2Dir = "${mergedAlsaUcm}/share/alsa/ucm2";

  t2DspPipewireConfig =
    pkgs.runCommand "t2-dsp-pipewire-config"
      {
        passthru.requiredLv2Packages = [
          pkgs.bankstown-lv2
          pkgs.lsp-plugins
        ];
      }
      ''
        mkdir -p $out/share/pipewire/pipewire.conf.d
        ln -s /run/t2-dsp/pipewire.conf $out/share/pipewire/pipewire.conf.d/51-t2-dsp.conf
      '';

  setupScript = pkgs.writeShellScript "t2-audio-dsp-setup" ''
    set -euo pipefail
    mkdir -p /run/t2-dsp

    MODEL="${cfg.dsp.model}"
    if [ "$MODEL" = "auto" ] || [ -z "$MODEL" ]; then
      if [ -r /sys/class/dmi/id/product_name ]; then
        DMI=$(tr -d '\0\r\n' < /sys/class/dmi/id/product_name)
        DETECTED=$(${pkgs.jq}/bin/jq -r --arg dmi "$DMI" '.[$dmi] // empty' "${t2Dsp}/share/t2-dsp/models.json")
        if [ -n "$DETECTED" ]; then
          MODEL="$DETECTED"
        fi
      fi
    fi

    TMP=$(mktemp /run/t2-dsp/pipewire.conf.XXXXXX)
    if [ -f "${t2Dsp}/share/t2-dsp/pipewire/$MODEL.conf" ]; then
      cp -f "${t2Dsp}/share/t2-dsp/pipewire/$MODEL.conf" "$TMP"
    else
      echo "{}" > "$TMP"
    fi
    chmod 644 "$TMP"
    mv -f "$TMP" /run/t2-dsp/pipewire.conf
  '';
in
{
  imports = [ ./base.nix ];

  options.hardware.apple-t2.dsp = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = if cfg.model == "auto" then true else modelCaps.dspProfile != null;
      defaultText = lib.literalExpression "model-dependent (true unless model has no DSP profile)";
      description = "Enable KaiT2en audio DSP profiles and speaker protection filters for Apple T2 Macs";
    };
    model = lib.mkOption {
      type = lib.types.str;
      default = if modelCaps.dspProfile != null then modelCaps.dspProfile else "auto";
      defaultText = lib.literalExpression "derived from hardware.apple-t2.model, or \"auto\"";
      example = "16_1";
      description = "Apple T2 hardware model profile for DSP filters ('auto' to detect via DMI product name, or explicit profile like 16_1, 15_1, etc.)";
    };
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      # Always provide AppleT2 ALSA UCM2 profiles for PipeWire / WirePlumber / alsaucm
      {
        services.pipewire = {
          enable = lib.mkDefault true;
          alsa.enable = lib.mkDefault true;
          pulse.enable = lib.mkDefault true;
          wireplumber.enable = lib.mkDefault true;
        };

        environment.variables.ALSA_CONFIG_UCM2 = ucm2Dir;
        environment.sessionVariables.ALSA_CONFIG_UCM2 = ucm2Dir;

        systemd.user.services = lib.mkIf config.services.pipewire.enable {
          pipewire.environment.ALSA_CONFIG_UCM2 = ucm2Dir;
          wireplumber.environment.ALSA_CONFIG_UCM2 = ucm2Dir;
        };

        systemd.services =
          lib.mkIf (config.services.pipewire.enable && config.services.pipewire.systemWide)
            {
              pipewire.environment.ALSA_CONFIG_UCM2 = ucm2Dir;
              wireplumber.environment.ALSA_CONFIG_UCM2 = ucm2Dir;
            };
      }

      # Calibrated speaker/mic DSP pipeline and udev card naming
      (lib.mkIf cfg.dsp.enable {
        services.pipewire = {
          configPackages = [ t2DspPipewireConfig ];
          wireplumber.configPackages = [ t2Dsp ];
          extraLv2Packages = [
            pkgs.bankstown-lv2
            pkgs.lsp-plugins
          ];
        };

        # Install DSP udev rules (sets card ID t2-<profile> from DMI)
        services.udev.packages = [ t2Dsp ];

        # Early runtime generator for model-matched PipeWire filter chain
        systemd.tmpfiles.rules = [
          "d /run/t2-dsp 0755 root root -"
        ];

        system.activationScripts.t2DspSetup = ''
          ${setupScript}
        '';

        systemd.services.t2-audio-dsp-setup = {
          description = "Apple T2 Audio DSP PipeWire Configuration Generator";
          wantedBy = [ "basic.target" ];
          before = [
            "systemd-user-sessions.service"
            "pipewire.service"
            "sound.target"
          ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = setupScript;
          };
        };

        # Expose DSP profiles and LV2 plugins to system
        environment.systemPackages = [
          t2Dsp
          pkgs.lsp-plugins
          pkgs.bankstown-lv2
        ];
      })
    ]
  );
}
