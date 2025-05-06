{ lib
, config
, pkgs
, inputs
, system
, ... }:

{
  imports = [
    ../gaming
    inputs.jovian.nixosModules.default
  ];

  jovian.steam = {
    user = "alexa";
    enable = true;
    autoStart = true;
  };

  jovian.decky-loader = {
    user = "alexa";
    enable = true;
  };
}
