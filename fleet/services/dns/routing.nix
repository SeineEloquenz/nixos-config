{ domain
, subnet
, routing
, pkgs
, lib
, ... }:

let
  mkEntry = subdomain: host: "local-data: \"${subdomain}.${domain} A ${subnet}.${toString host}\"";
  entries = lib.mapAttrsToList mkEntry routing;
  text = lib.concatStringsSep "\n" entries;

in pkgs.writeText "routing" text
