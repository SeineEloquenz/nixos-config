{ inputs, ... }:

{
  networking.hosts = inputs.self.fleet.routing;
}
