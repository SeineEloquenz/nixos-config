with (import <nixpkgs> {});

mkShell {
  buildInputs = [
    rbw
    pinentry
  ];
}
