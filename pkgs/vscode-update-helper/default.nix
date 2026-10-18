{ lib
, writeShellApplication
, curl
, jq
, unzip
}:

writeShellApplication {
  name = "vscode-check-update";

  runtimeInputs = [ curl jq unzip ];

  text = builtins.readFile ./update-vscode.sh;

  meta = {
    description = "VSCode extension update checker";
    platforms = lib.platforms.unix;
  };
}
