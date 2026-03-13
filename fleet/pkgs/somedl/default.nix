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
    rev = "6bfb128a408526adb53cb53dcfbd88540f314eee"; # replace with commit hash
    hash = "sha256-m4ezrkknRisMPmO6xlZU8hUPJNbRIONp7hNrF84gIrU=";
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
