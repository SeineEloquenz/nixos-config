{ config, lib, pkgs, ... }:

let

  cfg = config.programs.vscode;

  extraExtensions = pkgs.vscode-utils.extensionsFromVscodeMarketplace [
    {
      name = "sqltools";
      publisher = "mtxr";
      version = "0.28.1";
      sha256 = "0pdk7p4yl32w08dfpaisf8clv6m33g5kr92k63k8qy2qv8gxnc1z";
    }
    {
      name = "intellij-idea-keybindings";
      publisher = "k--kato";
      version = "1.6.0";
      sha256 = "0sq9ga1xnnkzrvvnw54a3lqb1cy45b78v86j5mrx3g8jmqqnr03n";
    }
  ];

in

{
  options = {
    programs.vscode = with lib; {
      zoom = mkOption {
        type = types.int;
        default = 0;
      };
    };
  };

  config = with lib; mkIf (elem "dev" config.profiles.apps) {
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
        serayuzgur.crates
        rust-lang.rust-analyzer
      ] ++ extraExtensions;

      userSettings = {
        "redhat.telemetry.enabled" = false;
        "cwtools.cache.stellaris" = "/home/alexa/.steam/steam/steamapps/common/Stellaris";
        "git.autofetch" = true;
        "editor.renderWhitespace" = "all";
        "window.zoomLevel" = cfg.zoom;
        "nix.enableLanguageServer" = true;
        "nix.serverPath" = "${pkgs.nil}/bin/nil";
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
