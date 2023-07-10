{ pkgs, lib, ... }:

let

  domain = "internal.mondcarion.group";
  subnet = "192.168.178";

  routing = {
    bridge = 59;
    climate = 27;
    cloud = 253;
    core = 1;
    dns = 24;
    docker = 120;
    fancontrol-0 = 103;
    freeepic = 251;
    gate = 100;
    ha = 31;
    idrac-0 = 61;
    matrix = 124;
    mcgmobile = 32;
    navidrome = 122;
    nix-cache = 126;
    pc = 20;
    phone = 25;
    print = 28;
    "rack-0.pve" = 62;
    switch = 60;
    vault = 252;
    zenbook = 21;
  };

  mkEntry = subdomain: host: "local-data: \"${subdomain}.${domain} A ${subnet}.${toString host}\"";
  entries = lib.mapAttrsToList mkEntry routing;
  text = lib.concatStringsSep "\n" entries;

in pkgs.writeText "routing" text
