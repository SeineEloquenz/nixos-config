{ ghostfolio }:

ghostfolio.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [
    ./manual-asset-symbol-mapping.patch
    ./trade-republic-import.patch
  ];
})
