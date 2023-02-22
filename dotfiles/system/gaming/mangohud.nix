{ pkgs, ... }:
{
  environment = {
    systemPackages = [ pkgs.mangohud ];
    etc."MangoHud.conf".text = ''
      time
      fps
    '';
    sessionVariables = {
      MANGOHUD_CONFIGFILE = "/etc/MangoHud.conf";
    };
  };
}
