{ terraform-providers, buildGo127Module }:

(terraform-providers.mkProvider rec {
  owner = "timofurrer";
  repo = "terraform-provider-desec";
  version = "0.6.3";
  rev = "v${version}";
  hash = "sha256-+3Dh3GHSgGFLw0sGlex1Y7kxMfvR3K2bxcboXjWnDOs=";
  vendorHash = "sha256-peMRKmrFKClyWHTEYJlu05ho1VjF+B7hK1Sr7r+gqDc=";
  homepage = "https://registry.terraform.io/providers/timofurrer/desec";
  mkProviderGoModule = buildGo127Module;
}).overrideAttrs {
  patches = [ ./cache.patch ];
}
