{ inputs, ... }:

{
  networking.hosts = inputs.self.hosts.routing;
}
