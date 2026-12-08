# Remove once nixpkgs installs the gvisor-bin sidecars, runsc refuses to start a sandbox without them.
final: prev: {
  gvisor = prev.gvisor.overrideAttrs (old: {
    subPackages = old.subPackages ++ [
      "runsc/cmd/sentry"
      "runsc/cmd/netgofer"
      "runsc/cmd/metricserver"
      "runsc/checkpointgofer"
    ];

    postInstall = old.postInstall + ''
      bin=$out/bin/gvisor-bin
      mkdir $bin
      mv $out/bin/sentry $bin/gvisor_sentry
      mv $out/bin/netgofer $bin/runsc-netgofer
      mv $out/bin/metricserver $bin/runsc-metric-server
      mv $out/bin/checkpointgofer $bin/checkpointgofer

      # Freestanding programs with their own _start, so the wrapper's hardening must stay out.
      for c in prewarmer:gvisor-sentry-prewarmer fdparking:runsc-fd-parking procumounter:gvisor-proc-umounter; do
        NIX_HARDENING_ENABLE= $CC -O2 -static -nostdlib -ffreestanding -fno-stack-protector \
          -o $bin/''${c#*:} runsc/''${c%%:*}/''${c%%:*}.c
      done
    '';
  });
}
