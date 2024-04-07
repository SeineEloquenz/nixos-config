{ pkgs, ... }:

{
  home.packages = with pkgs.gnomeExtensions; [
    appindicator
    espresso
    gsconnect
    grand-theft-focus
    vitals
  ];

  dconf.settings = {
    "org/gnome/shell" = {
      enabled-extensions = [
        "user-theme@gnome-shell-extensions.gcampax.github.com"
        "Vitals@CoreCoding.com"
        "gsconnect@andyholmes.github.io"
        "grand-theft-focus@zalckos.github.com"
        "espresso@coadmunkee.github.com"
        "appindicatorsupport@rgcjonas.gmail.com"
      ];
    };

    "org/gnome/shell/extensions/espresso" = {
      show-notifications = false;
    };
  };
}
