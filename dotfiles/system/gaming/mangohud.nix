{ pkgs, ... }:
{
  environment = {
    systemPackages = [ pkgs.mangohud ];
    etc."MangoHud.conf".text = ''
      time
      fps
    '';
    variables = {
      MANGOHUD_CONFIGFILE = "/etc/MangoHud.conf";
    };
  };
}
