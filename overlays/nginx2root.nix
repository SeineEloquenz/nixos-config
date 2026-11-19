final: prev:
let
  bump = pkg: version: hash:
    pkg.overrideAttrs (old: {
      inherit version;
      src = final.fetchurl {
        url = "https://nginx.org/download/nginx-${version}.tar.gz";
        inherit hash;
      };
    });
in {
  nginxStable = bump prev.nginxStable "1.30.7" "sha256-JWW1yDcFDpWPcPsPc8SOK8pFQq00n9NW9G+wxyYQvG4=";
  nginxMainline = bump prev.nginxMainline "1.31.9" final.lib.fakeHash;
}
