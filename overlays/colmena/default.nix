final: prev: {
  colmena = prev.colmena.overrideAttrs (old: {
    patches = [ ./0001-Change-spinner-style.patch ];
  });
}
