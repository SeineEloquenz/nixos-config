{
  config,
  pkgs,
  lib,
  ...
}:

{
  options = {
    systemd.services = lib.mkOption {
      type =
        with lib.types;
        attrsOf (submodule {
          config.onFailure = [
            "notify-failure@%n.service"
          ];
        });
    };

    systemd.email-notify.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether service failure mail notifications should be enabled.";
    };
  };

  config = lib.mkIf config.systemd.email-notify.enable {
    deployment.keys."no-reply-pw" = {
      name = "no-reply-pw";
      destDir = "/etc";
      user = "root";
      keyCommand = lib.fleet.mkKey "no-reply-pw";
    };

    programs.msmtp = {
      enable = true;

      accounts.default = {
        host = "mail.eloque.nz";
        port = 465;
        auth = true;
        tls = true;
        tls_starttls = false;
        user = "no-reply@eloque.nz";
        passwordeval = "cat /etc/no-reply-pw";
        from = "no-reply@eloque.nz";
      };
    };

    systemd.services."notify-failure@" = {
      description = "Email notification for %i";

      serviceConfig = {
        Type = "oneshot";
        Restart = "no";

        PrivateTmp = true;
        ProtectSystem = "strict";
        ProtectHome = true;
      };

      scriptArgs = "%i";

      script = ''
              UNIT="$1"

              # Avoid recursion + noise
              case "$UNIT" in
                notify-failure@*) exit 0 ;;
                *.mount|*.slice|*.scope|*.automount|*.swap) exit 0 ;;
              esac

              STATUS="$(${pkgs.systemd}/bin/systemctl show "$UNIT" -p Result --value)"

              [ "$STATUS" = "failed" ] || exit 0

              HOST="$(hostname)"

              LOGS="$(${pkgs.systemd}/bin/journalctl -u "$UNIT" -n 10 --no-pager)"

              SUBJECT="🚨 $HOST: $UNIT failed"

              ${pkgs.msmtp}/bin/msmtp ops@eloque.nz <<EOF
        From: no-reply@eloque.nz
        To: ops@eloque.nz
        Subject: $SUBJECT
        Content-Type: text/plain; charset=UTF-8

        Service failure detected.

        Host: $HOST
        Unit: $UNIT
        Result: $STATUS

        Recent logs:
        $LOGS
        EOF
      '';
    };
  };
}
