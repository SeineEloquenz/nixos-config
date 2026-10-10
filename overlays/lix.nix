# Build Nix tooling against Lix so CppNix stays out of the closure.
# nixd is the exception, it links CppNix's C++ libraries and has no Lix build.
final: prev: {
  # picked up by colmena
  inherit (prev.lixPackageSets.stable) nix-eval-jobs;

  # lixPackageSets derives these from the final package set, so taking them
  # from there would recurse
  nix-direnv = prev.nix-direnv.override { nix = final.lix; };
  comma = prev.comma.override { nix = final.lix; };
  nix-index = prev.nix-index.override { nix = final.lix; };
}
