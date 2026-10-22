{ config, pkgs, ... } : {
  environment.systemPackages = [ pkgs.sops ];

  sops.defaultSopsFile = ../../secrets/secrets.yaml;
  sops.age.keyFile = "/root/keys.txt";
}
