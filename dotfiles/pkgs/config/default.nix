{ lib
, pkgs
}:

let

  lib = ./lib;

  dependencies = with pkgs; [ bash git nix ];

  pkgname = "config";
  
in pkgs.symlinkJoin rec {
  name = pkgname;
  paths = [ ./config lib ] ++ dependencies;
  buildInputs = [ pkgs.makeWrapper ];
  postBuild = "wrapProgram $out/bin/${pkgname} --prefix PATH : $out/bin";

  meta = with lib; {
    mainProgram = "config";
    description = "NixOS configuration manager";
    platforms = platforms.unix;
  };
}
