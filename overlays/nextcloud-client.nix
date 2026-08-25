final: prev: {
  nextcloud-client = prev.nextcloud-client.overrideAttrs (old: {
    buildInputs = prev.lib.lists.subtractLists [ prev.kdePackages.kio prev.qt6Packages.qtwebengine ] old.buildInputs ++ [ prev.kdePackages.karchive ];
  });
}
