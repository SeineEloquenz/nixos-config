{ inputs, ... }:

{
  networking.hosts = inputs.fleet.fleet.routing;
}
