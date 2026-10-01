{ config, lib, pkgs, osConfig, ... }:

let
  flake = ''(builtins.getFlake "${osConfig.programs.nh.flake}")'';
  host = "${flake}.nixosConfigurations.${osConfig.networking.hostName}";

  extraExtensions = pkgs.vscode-utils.extensionsFromVscodeMarketplace [
    {
      name = "sqltools";
      publisher = "mtxr";
      version = "0.28.5";
      sha256 = "13za2a9s1jrl26rakfww4hf3pkvkvkkkqx76kji7flwdqr20366q";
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
        fill-labs.dependi
        ms-python.python
        redhat.vscode-yaml
        ms-azuretools.vscode-docker
        jnoortheen.nix-ide
        rust-lang.rust-analyzer
        k--kato.intellij-idea-keybindings
      ] ++ extraExtensions;

      userSettings = {
        "redhat.telemetry.enabled" = false;
        "cwtools.cache.stellaris" = "${config.home.homeDirectory}/.steam/steam/steamapps/common/Stellaris";
        "git.autofetch" = true;
        "editor.renderWhitespace" = "all";
        "nix.enableLanguageServer" = true;
        "nix.serverPath" = "${pkgs.nixd}/bin/nixd";
        "nix.serverSettings".nixd = {
          nixpkgs.expr = "import ${flake}.inputs.nixpkgs { }";
          options = {
            nixos.expr = "${host}.options";
            home-manager.expr = "${host}.options.home-manager.users.type.getSubOptions [ ]";
          };
        };
        "chat.titleBar.signIn.enabled" = false;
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
