lib:

{ name
, version
, composeFile
, env
, secretEnvFiles ? [ ]
, restartTriggers ? [ ] }:

{ config, ... }:
let
  docker = "${config.virtualisation.docker.package}/bin/docker";
  envFiles = [ "/etc/${name}/public.env" ] ++ secretEnvFiles;
  compose = "${docker} compose --ansi never ${lib.concatMapStrings (file: "--env-file ${file} ") envFiles}-f /etc/${name}/compose.yml";
in
{
  virtualisation.docker.enable = true;

  environment.etc."${name}/compose.yml".source = composeFile;
  environment.etc."${name}/public.env".text = env;

  systemd.services."${name}-compose" = {
    description = "${name} ${version} docker compose service";
    restartTriggers = [ composeFile config.environment.etc."${name}/public.env".source ] ++ restartTriggers;
    after = [ "network.target" "docker.service" ];
    requires = [ "docker.service" ];
    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      # compose relays container output; docker's log driver already shipped it
      StandardOutput = "null";
      Restart = "on-failure";
      RestartSec = 30;
      ExecStart = "${compose} up";
      ExecStop = "${compose} down";
    };
  };
}
