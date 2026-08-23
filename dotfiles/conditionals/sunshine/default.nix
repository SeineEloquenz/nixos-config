{
  config,
  lib,
  pkgs,
  ...
}: let
  # Helper utility for launching Steam games from Sunshine. This works around
  # issue where Sunshine's security wrapper prevents Steam from launching.
  # Examples:
  #   steam-run-url steam://rungameid/1086940  # Start Baldur's Gate 3
  #   steam-run-url steam://open/bigpicture    # Start Steam in Big Picture mode
  steam-run-url = pkgs.writeShellApplication {
    name = "steam-run-url";
    text = ''
      echo "$1" > "/run/user/$(id --user)/steam-run-url.fifo"
    '';
    runtimeInputs = [
      pkgs.coreutils # For `id` command
    ];
  };

  on_session_start = pkgs.writeShellScriptBin "on_session_start.sh" ''
    DUMMY="HDMI-2"
    MODE="3840x2160@60.000"
    echo "$(date): enabling $DUMMY at $MODE"

    ${lib.getExe pkgs.gnome-monitor-config} set -LpM "$DUMMY" -m "$MODE" -x 0 -y 0 -s 1
  '';
  on_session_end = pkgs.writeShellScriptBin "on_session_end.sh" ''
    UPPER="HDMI-1"
    UPPER_MODE="2560x1440@74.780"

    LEFT="DP-1"
    LEFT_MODE="3840x2160@144.050"

    RIGHT="DP-2"
    RIGHT_MODE="3840x2160@119.999"


    ${lib.getExe pkgs.gnome-monitor-config} set \
    -LpM "$LEFT" -m "$LEFT_MODE" -x 0 -y 1440 -t normal \
    -LM "$RIGHT" -m "$RIGHT_MODE" -x 3840 -y 1440 -t normal \
    -LM "$UPPER" -m "$UPPER_MODE" -x 3840 -y 0 -t normal
  '';
in {
  # Sunshine Service Configuration
  services.sunshine = {
    enable = true;
    capSysAdmin = true;
    openFirewall = true;
    settings = {
      # https://docs.lizardbyte.dev/projects/sunshine/master/md_docs_2configuration.html
      sunshine_name = "glados";
      output_name = 2;
      min_threads = 6;
      origin_web_ui_allowed = "pc";
    };
    applications = {
      apps = [
        {
          name = "Launch Steam";
          detached = [
            "steam-run-url steam://open/gamepadui"
          ];
          image-path = "steam.png";
          prep-cmd = [
            {
              do = "${on_session_start}/bin/on_session_start.sh";
              undo = "${on_session_end}/bin/on_session_end.sh";
            }
          ];
        }
      ];
    };
  };

  systemd.user.services.sunshine = {
    description = "Self-hosted game stream host for Moonlight";
    path = [steam-run-url]; # Allow running `steam-run-url` from Sunshine without knowing the script's
    wantedBy = ["graphical.target"];
    partOf = ["graphical.target"];
    wants = ["graphical.target"];
    after = ["graphical.target"];

    serviceConfig = {
      ExecStop = "${pkgs.procps}/bin/pkill -SIGTERM -f sunshine";
      ExecStopPost = "${pkgs.procps}/bin/pkill -SIGKILL -f sunshine";
      KillSignal = "SIGTERM";
      Restart = "on-failure";
      TimeoutStopSec = "10s";
      KillMode = "mixed";
      type = "simple";
    };
  };

  # Allow running `steam-run-url` from shell for testing purposes
  environment.systemPackages = [steam-run-url];

  # Service part for `steam-run-url`. This listens for Steam urls from a named
  # pipe (typically at path `/run/user/1000/steam-run-url.fifo`) and then
  # launches Steam, passing the url to it.
  systemd.user.services.steam-run-url-service = {
    enable = true;
    description = "Listen and starts steam games by id";
    wantedBy = ["default.target"];
    partOf = ["default.target"];
    wants = ["default.target"];
    after = ["default.target"];
    serviceConfig.Restart = "on-failure";
    environment = {
      DISPLAY = ":0";
    };
    script = toString (pkgs.writers.writePython3 "steam-run-url-service" {} ''
      import os
      from pathlib import Path
      import subprocess

      pipe_path = Path(f'/run/user/{os.getuid()}/steam-run-url.fifo')
      try:
          pipe_path.parent.mkdir(parents=True, exist_ok=True)
          pipe_path.unlink(missing_ok=True)
          os.mkfifo(pipe_path, 0o600)
          steam_env = os.environ.copy()
          steam_env["QT_QPA_PLATFORM"] = "wayland"
          while True:
              with pipe_path.open(encoding='utf-8') as pipe:
                  subprocess.Popen(['steam', pipe.read().strip()], env=steam_env)
      finally:
          pipe_path.unlink(missing_ok=True)
    '');

    path = [
      pkgs.steam
    ];
  };
}
