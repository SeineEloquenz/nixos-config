{ pkgs, lib, config, ... }:
{
  systemd.globalEnvironment.NO_COLOR = "1";

  security.sudo.wheelNeedsPassword = false;

  users.mutableUsers = false;
  users.users.alexa = {
    isNormalUser = true;
    description = "alexa";
    hashedPassword = "$y$jFT$1TWCQJIFvMWR7.6GTNMxF.$AerpuTbQl0VBgRiRIEcwYjro.JFb0kN5Pa6HDuYHaT7";
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGHS8K7sWZiuwXDgrz1ffa+pOoZQ4Is3bjpJNl4t1Gas guests"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOmjCm8R6ih1kXzjUxiUFTwOeF4kkdcMWX24EO1fB7Sf connectbot"
    ];
    extraGroups = [ "wheel" ];
  };

  services.journald.settings.Journal = {
    SystemMaxUse = "512M";
  };

  services.openssh.startWhenNeeded = true;
  services.openssh.settings.PasswordAuthentication = false;

  networking.firewall.allowedTCPPorts = [ 22 ];
  services.fail2ban.enable = true;
  networking.firewall.enable = true;

  security.acme = {
    acceptTerms = true;
    defaults.email = "seine@eloque.nz";
    # defaults.server = "https://acme-staging-v02.api.letsencrypt.org/directory";
  };

  services.nginx = lib.mkIf config.services.nginx.enable {
    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;
  };
}
