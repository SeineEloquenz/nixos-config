{
  programs.nh = {
    enable = true;
    flake = "/home/alexa/Projects/nixos-config";

    clean = {
      enable = true;
      dates = "daily";
      extraArgs = "--keep 5 --keep-since 2d";
    };
  };
}
