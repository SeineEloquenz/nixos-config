{ config, lib, pkgs, ... }:

{
  imports = [
    ./logging.nix
    ./nix.nix
  ];

  i18n.defaultLocale = "en_US.UTF-8";

  console.keyMap = "de";

  security.sudo.wheelNeedsPassword = false;

  users.users.alexa = {
    isNormalUser = true;
    description = "alexa";
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGHS8K7sWZiuwXDgrz1ffa+pOoZQ4Is3bjpJNl4t1Gas guests"
    ];
    extraGroups = [ "wheel" ];
  };

  programs.htop.enable = true;
  programs.htop.settings = {
    show_program_path = false;
  };

  services.openssh.enable = true;
  services.openssh.startWhenNeeded = true;

  # Workaround for CVE-2024-6387
  services.openssh.settings.LoginGraceTime = 0;

  networking.firewall.allowedTCPPorts = [ 22 ];
  services.fail2ban.enable = true;

  networking.firewall.enable = true;

  services.nginx.package = pkgs.nginxQuic;
}
