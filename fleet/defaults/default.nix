{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./failure.nix
    ./nix.nix
    ./docs.nix
    ./pkgs.nix
  ];

  systemd.email-notify.enable = true;

  i18n.defaultLocale = "en_US.UTF-8";

  console.keyMap = "de";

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

  programs.htop.enable = true;
  programs.htop.settings = {
    show_program_path = false;
  };

  services.journald.extraConfig = ''
    "SystemMaxUse=512M"
  '';

  services.openssh.enable = true;
  services.openssh.startWhenNeeded = true;
  services.openssh.settings.PasswordAuthentication = false;

  networking.firewall.allowedTCPPorts = [ 22 ];
  services.fail2ban.enable = true;

  networking.firewall.enable = true;

  services.nginx = {
    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;
  };

  system.activationScripts.system-diff = {
    supportsDryActivation = true; # safe: only outputs to stdout
    text = ''
      if [ -e /run/current-system ]; then
        PATH=$PATH:${pkgs.nix}/bin ${pkgs.nvd}/bin/nvd diff /run/current-system $systemConfig
      fi
    '';
  };
}
