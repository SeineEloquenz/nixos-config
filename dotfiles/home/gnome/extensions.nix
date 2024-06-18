{ pkgs, ... }:

{
  home.packages = with pkgs.gnomeExtensions; [
    appindicator
    blur-my-shell
    espresso
    gsconnect
    grand-theft-focus
    notification-timeout
    vitals
  ];

  dconf.settings = {
    "org/gnome/shell" = {
      enabled-extensions = [
        "blur-my-shell@aunetx"
        "user-theme@gnome-shell-extensions.gcampax.github.com"
        "Vitals@CoreCoding.com"
        "gsconnect@andyholmes.github.io"
        "grand-theft-focus@zalckos.github.com"
        "espresso@coadmunkee.github.com"
        "appindicatorsupport@rgcjonas.gmail.com"
        "notification-timeout@chlumskyvaclav.gmail.com"
      ];
    };

    "org/gnome/shell/extensions/espresso" = {
      show-notifications = false;
    };

    "org/gnome/shell/extensions/blur-my-shell/panel" = {
      override-background = false;
    };
  };
}
