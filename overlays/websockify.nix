# Remove once websockify's symmetric JWS tests use a key long enough for jwcrypto 1.5.8.
final: prev: {
  pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
    (pyFinal: pyPrev: {
      websockify = pyPrev.websockify.overridePythonAttrs (old: {
        disabledTests = (old.disabledTests or [ ]) ++ [
          "test_symmetric_jws_token_plugin"
          "test_symmetric_jws_token_plugin_with_illigal_key_exception"
        ];
      });
    })
  ];
}
