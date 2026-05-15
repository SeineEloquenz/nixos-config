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
    rev = "v1.4.0";
    hash = "sha256-wGIYb+PFmvV4W02wP9oREz68zi/5wGz8lT8OwiL9Hfo=";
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
  ];

  meta = with lib; {
    description = "CLI tool to download songs from YouTube with metadata";
    homepage = "https://github.com/ChemistryGull/SomeDL";
    license = licenses.mit; # adjust if different
    maintainers = [];
    mainProgram = "somedl";
  };
}
