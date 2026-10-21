# Remove once https://github.com/NixOS/nixpkgs/pull/576636 is merged.
final: prev: {
  pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
    (pyFinal: pyPrev: {
      requests-hardened = pyPrev.requests-hardened.overridePythonAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace pyproject.toml --replace-fail '"uv_build>=0.11.0,<0.12.0"' '"uv_build"'
        '';
      });
    })
  ];
}
