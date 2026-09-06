{ lib
, python3Packages
, fetchPypi
}:

python3Packages.buildPythonApplication rec {
  pname = "blender-mcp";
  version = "1.9.1";
  pyproject = true;

  src = fetchPypi {
    pname = "blender_mcp";
    inherit version;
    hash = "sha256-EIu5TXRUllajUtl+m+54TPgQ2J526c7YdPM3KQHx3hU=";
  };

  build-system = with python3Packages; [ setuptools ];

  dependencies = with python3Packages; [
    mcp
    httpx
  ];

  doCheck = false;

  pythonImportsCheck = [ "blender_mcp" ];

  postInstall = ''
    install -Dm644 src/blender_mcp/bundled/addon.py \
      $out/share/blender/addons/blender_mcp.py
  '';

  meta = {
    description = "Model Context Protocol server driving Blender over a socket";
    homepage = "https://github.com/ahujasid/blender-mcp";
    license = lib.licenses.mit;
    mainProgram = "blender-mcp";
    platforms = lib.platforms.all;
  };
}
