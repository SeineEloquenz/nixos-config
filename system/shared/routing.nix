{ hostsInfo, ... }:

{
  networking.hosts = hostsInfo.routing;
}
