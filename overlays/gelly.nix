final: prev: {
  gelly = prev.gelly.overrideAttrs (old: {
    buildInputs = old.buildInputs ++ [ prev.aws-lc ];
  });
}
