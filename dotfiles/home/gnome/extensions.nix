{ pkgs, ... }:

{
  home.packages = with pkgs.gnomeExtensions; [
    espresso
    gsconnect
    grand-theft-focus
    vitals
    nothing-to-say
  ];

  dconf.settings = {
    "org/gnome/shell" = {
      enabled-extensions = [
        "user-theme@gnome-shell-extensions.gcampax.github.com"
        "Vitals@CoreCoding.com"
        "gsconnect@andyholmes.github.io"
        "grand-theft-focus@zalckos.github.com"
        "espresso@coadmunkee.github.com"
        "nothing-to-say@extensions.gnome.wouter.bolsterl.ee"
      ];
    };

    "org/gnome/shell/extensions/espresso" = {
      show-notifications = false;
    };

    "org/gnome/shell/extensions/nothing-to-say" = {
      keybinding-toggle-mute= [ "<Super>dead_acute" ];
    };
  };
}
