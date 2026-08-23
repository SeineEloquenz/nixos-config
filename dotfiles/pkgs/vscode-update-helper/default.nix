{ lib
, pkgs
, stdenv
}:

let

  binPath = with pkgs; lib.makeBinPath [ bash jq unzip ];

  wrap = program: ''
    chmod +x $out/bin/${program}
    wrapProgram $out/bin/${program} \
       --prefix PATH : "${binPath}"
  '';

in stdenv.mkDerivation {
  name = "vscode-update-helper";

  src = ./.;

  buildInputs = with pkgs; [
    makeWrapper
  ];

  installPhase = ''
    mkdir -p $out/bin
    cp $src/update-vscode.sh $out/bin/vscode-check-update
    ${wrap "vscode-check-update"}
  '';

  meta = with lib; {
    mainProgram = "vscode-check-update";
    description = "VSCode extension update checker";
    platforms = platforms.unix;
  };
}
