{
  orca-slicer,
  symlinkJoin,
  makeWrapper,
}:

symlinkJoin {
  name = "orca-slicer-wrapped";

  paths = [ orca-slicer ];

  nativeBuildInputs = [ makeWrapper ];

  postBuild = ''
    rm $out/bin/orca-slicer
    makeWrapper ${orca-slicer}/bin/orca-slicer $out/bin/orca-slicer \
      --run 'mkdir -p "''${HOME}/Projects/slicer-settings"' \
      --add-flags '--datadir "''${HOME}/Projects/slicer-settings"'
  '';

  meta = orca-slicer.meta // {
    mainProgram = "orca-slicer";
  };
}
