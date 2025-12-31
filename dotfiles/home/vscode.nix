{ config, lib, pkgs, ... }:

let
  extraExtensions = pkgs.vscode-utils.extensionsFromVscodeMarketplace [
    {
      name = "sqltools";
      publisher = "mtxr";
      version = "0.28.5";
      sha256 = "13za2a9s1jrl26rakfww4hf3pkvkvkkkqx76kji7flwdqr20366q";
    }
    {
      name = "intellij-idea-keybindings";
      publisher = "k--kato";
      version = "1.7.6";
      sha256 = "0xlsn9igy5bfk73ahizpfm0aqx5g0d4azb1nxisnmqp87y4phavr";
    }
  ];
in

{
  home.packages = with pkgs; [ vscode-update-helper ];

  programs.vscode = {
    enable = true;
    package = pkgs.vscodium;
    profiles.default = {
      enableUpdateCheck = false;
      enableExtensionUpdateCheck = false;

      extensions = with pkgs.vscode-extensions; [
        fill-labs.dependi
        ms-python.python
        dart-code.flutter
        redhat.vscode-yaml
        ms-azuretools.vscode-docker
        haskell.haskell
        jnoortheen.nix-ide
        rust-lang.rust-analyzer
        redhat.java
        vscjava.vscode-gradle
        vscjava.vscode-maven
        vscjava.vscode-java-test
        vscjava.vscode-java-debug
        vscjava.vscode-java-dependency
      ] ++ extraExtensions;

      userSettings = {
        "redhat.telemetry.enabled" = false;
        "cwtools.cache.stellaris" = "${config.home.homeDirectory}/.steam/steam/steamapps/common/Stellaris";
        "git.autofetch" = true;
        "editor.renderWhitespace" = "all";
        "nix.enableLanguageServer" = true;
        "nix.serverPath" = "${pkgs.nil}/bin/nil";
        "window.titleBarStyle" = "native";
      };
    };
  };
}
