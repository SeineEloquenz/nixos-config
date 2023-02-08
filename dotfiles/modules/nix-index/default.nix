{ config, pkgs, lib, inputs, ... }:

let

  cfg = config.programs.nix-index;

  nix-index-database = pkgs.runCommandLocal "nix-index-database" {} ''
    mkdir -p $out
    ln -s ${inputs.nix-index-db.legacyPackages.${pkgs.system}.database} $out/files
  '';

  nix-locate = pkgs.writeShellScriptBin "nix-locate" ''
    exec ${pkgs.nix-index}/bin/nix-locate "$@"
  '';

  # Modified version of command-not-found.sh that makes the output a bit less noisy and adds color!
  command-not-found = pkgs.runCommandLocal "command-not-found.sh" { } ''
    mkdir -p $out/etc/profile.d
    substitute ${./command-not-found.sh}                  \
      $out/etc/profile.d/command-not-found.sh             \
      --replace @nix-locate@ ${nix-locate}/bin/nix-locate \
      --replace @tput@ ${pkgs.ncurses}/bin/tput
  '';

  nix-index = pkgs.symlinkJoin {
    name = "nix-index";
    # Don't provide 'bin/nix-index', since the index is updated automatically
    # and it is easy to forget that. It can always be run manually with
    # 'nix run nixpkgs#nix-index' if necessary.
    paths = [ nix-locate command-not-found ];
  };

in

{

  options.programs.nix-index = with lib; {
    user = mkOption {
      type = types.str;
    };
  };

  config = lib.mkIf cfg.enable {

    
    programs.nix-index = {
      package = nix-index;
      enableBashIntegration = false;
      enableZshIntegration = false;
      enableFishIntegration = false;
    };

    home-manager.users.${cfg.user} = {
      home.file.".cache/nix-index".source = nix-index-database;

      programs.nix-index = {
        enable = true;
        package = nix-index;
      };
    };
  };
}
