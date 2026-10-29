{ ... }:
let
  profile = "5dd07dee6034c19a166d3b9d6ae37459";
in
{
  dconf.settings = {
    "org/gnome/Ptyxis" = {
      audible-bell = false;
      scrollbar-policy = "always";
      default-profile-uuid = profile;
      profile-uuids = [ profile ];
    };

    "org/gnome/Ptyxis/Profiles/${profile}" = {
      scroll-on-output = true;
    };

    "org/gnome/Ptyxis/Shortcuts" = {
      primary-menu = "";
      move-tab-left = "<Control><Shift>Left";
      move-tab-right = "<Control><Shift>Right";
      move-next-tab = "<Shift>Right";
      move-previous-tab = "<Shift>Left";
    };
  };

  xdg.configFile."xdg-terminals.list".text = ''
    org.gnome.Ptyxis.desktop
  '';
}
