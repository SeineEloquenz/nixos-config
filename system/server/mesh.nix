{ config, lib, hostsInfo, ... }:
{
  options.networking.mesh.needs = lib.mkOption {
    type = with lib.types; attrsOf (listOf port);
    default = { };
    example = { obs = [ 4317 ]; };
    description = "TCP ports on other hosts this host connects to. Guests only accept guest traffic declared here.";
  };

  config.assertions = map (host: {
    assertion = hostsInfo.hosts ? ${host};
    message = "networking.mesh.needs names ${host}, which is not a host in hosts.nix";
  }) (lib.attrNames config.networking.mesh.needs);
}
