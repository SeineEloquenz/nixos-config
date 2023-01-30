{ pkgs, config, ... }:

{
  environment.systemPackages = [
    pkgs.vscodium
  ];

  home-manager.users.alexa = {
    programs.vscode = {
      enable = true;
      package = pkgs.vscodium;
      enableUpdateCheck = false;
      enableExtensionUpdateCheck = false;

      extensions = with pkgs.vscode-extensions; [
        redhat.vscode-yaml
        ms-azuretools.vscode-docker
        haskell.haskell
        jnoortheen.nix-ide
        arrterian.nix-env-selector
      ];

      userSettings = {
        "redhat.telemetry.enabled" = false;
        "cwtools.cache.stellaris" = "/home/alexa/.steam/steam/steamapps/common/Stellaris";
        "git.autofetch" = true;
        "editor.renderWhitespace" = "all";
      };
    };

  };
}
