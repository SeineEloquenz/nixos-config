{ pkgs, ... }:
{
  nix = {
    package = pkgs.lix;

    channel.enable = false;

    buildLogRetention = "7d";

    settings = {
      experimental-features = [ "nix-command" "flakes" ];

      min-free = 1024 * 1024 * 1024;
      max-free = 3 * 1024 * 1024 * 1024;

      narinfo-cache-positive-ttl = 60;
      narinfo-cache-negative-ttl = 60;
      connect-timeout = 5;
    };
  };
}
