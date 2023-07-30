{ ... }:
{
  programs.gnome-terminal.enable = true;
  programs.gnome-terminal.profile."b1dcc9dd-5262-4d8d-a863-c897e6d979b9" = {
    default = true;
    visibleName = "Default";
    audibleBell = false;
    backspaceBinding = "auto";
    deleteBinding = "auto";
  };
}
