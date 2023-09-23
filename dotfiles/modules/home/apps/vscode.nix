{ config, lib, pkgs, ... }:

let

  cfg = config.programs.vscode;

  extraExtensions = pkgs.vscode-utils.extensionsFromVscodeMarketplace [
    {
      name = "sqltools";
      publisher = "mtxr";
      version = "0.27.1";
      sha256 = "01bha7xcbad55lacxcrvvqdn5vcvhcw2h4jcbz42plrb3imlyy75";
    }
  ];

in

{
  options = {
    programs.vscode = with lib; {
      zoom = mkOption {
        type = types.int;
        default = 1;
      };
    };
  };

  config = lib.mkIf config.profiles.apps.dev {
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
      ] ++ extraExtensions;

      userSettings = {
        "redhat.telemetry.enabled" = false;
        "cwtools.cache.stellaris" = "/home/alexa/.steam/steam/steamapps/common/Stellaris";
        "git.autofetch" = true;
        "editor.renderWhitespace" = "all";
        "window.zoomLevel" = cfg.zoom;
      };
    };

    home.file.".local/share/applications/codium.desktop".text = ''
      [Desktop Entry]
      Actions=new-empty-window
      Categories=Utility;TextEditor;Development;IDE
      Comment=Code Editing. Redefined.
      Exec=codium %F
      GenericName=Text Editor
      Icon=code
      Keywords=vscode
      MimeType=text/plain
      Name=VSCodium
      StartupNotify=true
      StartupWMClass=vscodium
      Type=Application
      Version=1.4
      [Desktop Action new-empty-window]
      Exec=codium --new-window %F
      Icon=code
      Name=New Empty Window
    '';
  };
}
