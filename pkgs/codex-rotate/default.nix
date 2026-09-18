{ lib
, stdenvNoCC
, fetchFromGitHub
, coreutils
, curl
, gnugrep
, gnused
, jq
, libnotify
, newt
, util-linux
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "codex-rotate";
  version = "1.3.1";

  src = fetchFromGitHub {
    owner = "vaskoyudha";
    repo = "CodexCLI-Rotate";
    rev = "v${finalAttrs.version}";
    hash = "sha256-sNDWs9PsmrVwfUP+MC169ntgRSFTnN+bDNIOy+0wXls=";
  };

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm755 bin/codex-rotate $out/bin/codex-rotate

    # The script re-execs itself via BASH_SOURCE for the daemon and lock
    # subprocesses, which would bypass a makeWrapper wrapper. Bake PATH in.
    sed -i '2i export PATH="${lib.makeBinPath [
      coreutils curl gnugrep gnused jq libnotify newt util-linux
    ]}:$PATH"' $out/bin/codex-rotate

    install -Dm644 completions/codex-rotate.bash $out/share/bash-completion/completions/codex-rotate
    install -Dm644 completions/codex-rotate.zsh $out/share/zsh/site-functions/_codex-rotate
    install -Dm644 completions/codex-rotate.fish $out/share/fish/vendor_completions.d/codex-rotate.fish

    runHook postInstall
  '';

  meta = {
    description = "Multi-account manager for Codex CLI with automatic rotation on rate limits";
    homepage = "https://github.com/vaskoyudha/CodexCLI-Rotate";
    license = lib.licenses.mit;
    mainProgram = "codex-rotate";
    platforms = lib.platforms.unix;
  };
})
