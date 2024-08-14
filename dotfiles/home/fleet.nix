{ pkgs, config, ... }:
{
  sops.secrets.fleet = {
    sopsFile = ./../secrets/fleet;
    path = "${config.home.homeDirectory}/.config/fleet";
    format = "binary";
  };

  home.packages = with pkgs; [ colmena keepassxc ];
}
