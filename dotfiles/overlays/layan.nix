final: prev: {
  layan-kde = prev.layan-kde.overrideAttrs (old: {
    propagatedUserEnvPkgs = [];
  });
}
