{ lib
, python3Packages }:

python3Packages.buildPythonPackage rec {
  pname = "pytrpp";
  version = "0.4.2";

  pyproject = true;

  src = python3Packages.fetchPypi {
    inherit pname version;
    sha256 = "sha256-K+DQ3FVy1AQOviuPnGHym4wEreJiQ8cdi5tYisZn17w=";
  };

  build-system = with python3Packages; [
    setuptools
    wheel
  ];

  propagatedBuildInputs = with python3Packages; [
    numpy
    pandas
    certifi
    coloredlogs
    ecdsa
    pathvalidate
    pygments
    requests-futures
    shtab
    websockets
  ];
}
