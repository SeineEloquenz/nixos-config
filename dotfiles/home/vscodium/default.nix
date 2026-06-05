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

  programs.vscodium = {
    enable = true;

    profiles.default = {
      enableUpdateCheck = false;
      enableExtensionUpdateCheck = false;

      extensions = with pkgs.vscode-extensions; [
        github.copilot-chat
        fill-labs.dependi
        ms-python.python
        redhat.vscode-yaml
        ms-azuretools.vscode-docker
        jnoortheen.nix-ide
        rust-lang.rust-analyzer
      ] ++ extraExtensions;

      userSettings = {
        "redhat.telemetry.enabled" = false;
        "cwtools.cache.stellaris" = "${config.home.homeDirectory}/.steam/steam/steamapps/common/Stellaris";
        "git.autofetch" = true;
        "editor.renderWhitespace" = "all";
        "nix.enableLanguageServer" = true;
        "nix.serverPath" = "${pkgs.nil}/bin/nil";
        "window.titleBarStyle" = "native";
        "chat.disableAIFeatures" = false;
        "editor.formatOnSave" = true;
        "rust-analyzer.check.command" = "clippy";
        
        "github.copilot.enable" = {
          "*" = false;
        };

        "intellij-idea-keybindings.useCamelHumpsWords" = true;

        "terminal.integrated.fontLigatures.enable" = true;
        "terminal.integrated.allowChords" = false;
        "terminal.integrated.defaultProfile.linux" = "fish";
      };

      keybindings = ./keybindings.json;
    };
  };
}
