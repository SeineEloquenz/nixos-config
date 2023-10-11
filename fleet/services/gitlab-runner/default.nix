{ lib, ... }:
{
  deployment.keys.gitlab-runner = {
    name = "gitlab-runner.toml";
    destDir = "/etc";
    keyFile = lib.fleet.mkKeyFile "gitlab-runner.toml";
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
