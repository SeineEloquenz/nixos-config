{ config, lib, pkgs, ... }:

let
  extraExtensions = pkgs.vscode-utils.extensionsFromVscodeMarketplace [
    {
      name = "sqltools";
      publisher = "mtxr";
      version = "0.28.3";
      hash = "sha256-bTrHAhj8uwzRIImziKsOizZf8+k3t+VrkOeZrFx7SH8=";
    }
    {
      name = "intellij-idea-keybindings";
      publisher = "k--kato";
      version = "1.7.2";
      hash = "sha256-1Pi5zJrMbgxQXHQz2KiXo5aHUbRY5s2HKOBbd3Te4YQ=";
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
      dart-code.flutter
      redhat.vscode-yaml
      ms-azuretools.vscode-docker
      haskell.haskell
      jnoortheen.nix-ide
      serayuzgur.crates
      rust-lang.rust-analyzer
      vscjava.vscode-java-pack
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
