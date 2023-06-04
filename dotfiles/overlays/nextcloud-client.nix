final: prev: {
  nextcloud-client = prev.nextcloud-client.overrideAttrs (old: {
    buildInputs = prev.lib.lists.subtractLists [ prev.plasma5Packages.kio ] old.buildInputs ++ [ prev.libsForQt5.karchive ]; 
  });
}
