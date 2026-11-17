# Remove once cockroachdb/swiss, a dependency of the contrib collector, builds with Go 1.27.
final: prev: {
  opentelemetry-collector-releases = prev.opentelemetry-collector-releases.override {
    buildGoModule = final.buildGo126Module;
    go = final.go_1_26;
  };
}
