{ pkgs, ... }:

{
  home.packages = with pkgs.gnomeExtensions; [
    appindicator
    blur-my-shell
    caffeine
    gsconnect
    grand-theft-focus
    notification-timeout
    user-themes
    vitals
  ];

  dconf.settings = {
    "org/gnome/shell" = {
      enabled-extensions = [
        "blur-my-shell@aunetx"
        "caffeine@patapon.info"
        "Vitals@CoreCoding.com"
        "gsconnect@andyholmes.github.io"
        "grand-theft-focus@zalckos.github.com"
        "appindicatorsupport@rgcjonas.gmail.com"
        "notification-timeout@chlumskyvaclav.gmail.com"
        "user-theme@gnome-shell-extensions.gcampax.github.com"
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
