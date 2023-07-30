{ pkgs, lib, ... }:

{
  programs.gnome-terminal.profile."b1dcc9dd-5262-4d8d-a863-c897e6d979b9".customCommand = "fish";

  programs.fish.enable = true;

  # Crude fix until tide supports declarative configuration
  programs.fish.interactiveShellInit = ''
    set fish_greeting # Disable greeting
    bind \b 'backward-kill-word'
    bind \e\[3\;5~ 'kill-word'
  '';

  programs.fish.plugins = with pkgs.fishPlugins; [
    { name = "tide"; src = tide; }
    { name = "sponge"; src = sponge; }
    { name = "done"; src = done; }
    { name = "grc"; src = grc; }
    {
      name = "tide-transient-prompt";
      src = pkgs.fetchFromGitHub {
        owner = "zzhaolei";
        repo = "transient.fish";
        rev = "a4a1998e26b78e109a49205b06fb1a67cc05c8be";
        hash = "sha256-xDBTOFr20wTqb4Y1nfRxOqSE/npQIrAVQGkh/nqeKQc=";
      };
    }
  ];

  home.activation = {
    configureTide = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      $DRY_RUN_CMD bash -c 'set -o pipefail | (timeout 5 echo 2 1 3 2 2 2 1 2 2 4 3 2 2 y | ${pkgs.fish}/bin/fish -c "tide configure" &> /dev/null) | exit 0'
    '';
  };

  home.packages = [ pkgs.grc ];
}
