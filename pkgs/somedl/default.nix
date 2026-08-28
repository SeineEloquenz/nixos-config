{ lib
, python3
, fetchFromGitHub
}:

python3.pkgs.buildPythonApplication rec {
  pname = "somedl";
  version = "unstable-2026-03-02";

  src = fetchFromGitHub {
    owner = "ChemistryGull";
    repo = "SomeDL";
    rev = "v1.7.1";
    hash = "sha256-K+P+WOyptl5SE8NmTJI8vj+0cdQyaQPunDQWhs3IUOM=";
  };

  format = "pyproject"; # change to "setuptools" if no pyproject.toml

  nativeBuildInputs = with python3.pkgs; [
    setuptools
    wheel
  ];

  doCheck = false;

  propagatedBuildInputs = with python3.pkgs; [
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
