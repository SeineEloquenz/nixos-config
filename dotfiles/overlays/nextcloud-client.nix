final: prev: {
  nextcloud-client = prev.nextcloud-client.overrideAttrs (old: {
    buildInputs = prev.lib.lists.subtractLists [ prev.kdePackages.kio ] old.buildInputs ++ [ prev.kdePackages.karchive ]; 
  });
}
