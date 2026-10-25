# Breeze is Tela's last fallback after Adwaita and links against Qt, which would
# otherwise be the only Qt left on the clients.
final: prev: {
  tela-icon-theme = prev.tela-icon-theme.overrideAttrs (old: {
    propagatedBuildInputs = prev.lib.remove prev.kdePackages.breeze-icons old.propagatedBuildInputs;
  });
}
