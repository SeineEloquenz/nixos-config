{ osConfig, lib, ... }:
{
  config = lib.mkIf osConfig.profiles.gaming.enable {
    programs.mangohud = {
      enable = true;
      settings = {
        time = true;
      };
    };
  };
}
