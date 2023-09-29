{ ... }:
{
  services.gitlab-runner = {
    enable = true;
  };
  virtualisation.docker.enable = true;
}
