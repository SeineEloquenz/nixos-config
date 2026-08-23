{ lib, ... }:
{
  sops.secrets.gitlab-runner = {
    sopsFile = lib.fleet.secretFile "gitlab-runner.toml";
    format = "binary";
    path = "/etc/gitlab-runner.toml";
  };

  services.gitlab-runner = {
    enable = true;
    configFile = "/etc/gitlab-runner.toml";
  };
  virtualisation.docker = {
    enable = true;
    autoPrune.enable = true;
    autoPrune.dates = "daily";
  };
}
