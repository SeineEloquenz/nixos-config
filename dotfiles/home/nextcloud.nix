{ pkgs, ... }:

{
  services.nextcloud-client = {
    enable = true;
    startInBackground = true;
    homeSymlinks = [ "Documents" "Music" "Pictures" "Videos" ];
  };

  # Workaround for too early starting nextcloud service
  systemd.user.services.nextcloud-client-workaround = {
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.bash}/bin/bash -c '${pkgs.coreutils}/bin/sleep 30; ${pkgs.systemd}/bin/systemctl restart --user nextcloud-client'";
    };
    Install = { WantedBy = [ "default.target" ]; };
  };
}
