{ osConfig, lib, ... }:
{
  config = with lib; mkIf (length osConfig.profiles.gaming != 0) {
    programs.mangohud = {
      enable = true;
      settings = {
        time = true;
      };
    };
  };
}
