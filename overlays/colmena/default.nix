final: prev: {
  colmena = prev.colmena.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./0001-Change-spinner-style.patch ];
  });
}
