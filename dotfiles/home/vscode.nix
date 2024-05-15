{ config, lib, pkgs, ... }:

let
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
  home.packages = with pkgs; [ vscode-update-helper ];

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
      "cwtools.cache.stellaris" = "${config.home.homeDirectory}/.steam/steam/steamapps/common/Stellaris";
      "git.autofetch" = true;
      "editor.renderWhitespace" = "all";
      "nix.enableLanguageServer" = true;
      "nix.serverPath" = "${pkgs.nil}/bin/nil";
    };
  };
}
