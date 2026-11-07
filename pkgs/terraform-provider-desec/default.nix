{ terraform-providers, buildGo127Module }:

(terraform-providers.mkProvider rec {
  owner = "timofurrer";
  repo = "terraform-provider-desec";
  version = "0.6.4";
  rev = "v${version}";
  hash = "sha256-ko04UMXGzholQhTQ4y/kKp0m+Y94TKPRxDSCZUcmllY=";
  vendorHash = "sha256-Qgm97rmsDVz7nxHSoJtUeUkKLBsuJtO8Bz1eNfDgpPw=";
  homepage = "https://registry.terraform.io/providers/timofurrer/desec";
  mkProviderGoModule = buildGo127Module;
}).overrideAttrs {
  patches = [ ./cache.patch ];
}
