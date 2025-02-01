{ buildGoModule
, fetchFromGitHub
, lib
}:
buildGoModule rec {
  pname = "traderepublic-portfolio-downloader";
  version = "0.15.0";

  src = fetchFromGitHub {
    owner = "dhojayev";
    repo = "traderepublic-portfolio-downloader";
    rev = "v${version}";
    sha256 = "sha256-tlrIYAJu8RXcvESKbdtJw4bkB6I+/gtvwAfjho8Fpt0=";
  };

  vendorHash = "sha256-wZbqXDh+ugCaCP7U724bP/z2Hqxp0eN03TvsAs7sMLw=";

  postInstall = ''
    mv $out/bin/public $out/bin/traderepublic-portfolio-downloader
    rm $out/bin/dev
    rm $out/bin/example-generator
  '';

  meta = with lib; {
    description = "Downloads trade republic portfolio data";
    homepage = "https://github.com/dhojayev/traderepublic-portfolio-downloader";
    license = licenses.gpl3;
  };
}
