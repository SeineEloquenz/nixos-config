{ lib
, python3
, fetchFromGitHub
}:

python3.pkgs.buildPythonApplication rec {
  pname = "somedl";
  version = "1.7.1";

  src = fetchFromGitHub {
    owner = "ChemistryGull";
    repo = "SomeDL";
    rev = "v${version}";
    hash = "sha256-K+P+WOyptl5SE8NmTJI8vj+0cdQyaQPunDQWhs3IUOM=";
  };

  pyproject = true;

  build-system = with python3.pkgs; [ setuptools ];

  doCheck = false;

  dependencies = with python3.pkgs; [
    yt-dlp
    requests
    mutagen
    rich
    ytmusicapi
    tomlkit
    flask
    waitress
  ];

  meta = with lib; {
    description = "CLI tool to download songs from YouTube with metadata";
    homepage = "https://github.com/ChemistryGull/SomeDL";
    license = licenses.mit; # adjust if different
    maintainers = [];
    mainProgram = "somedl";
  };
}
