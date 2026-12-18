{
  services.open-road-incidents = {
    enable = true;
    virtualHost = "ori.eloque.nz";
    userAgent = "OpenRoadIncidents/0.1 (+https://ori.eloque.nz)";
    valhalla = {
      threads = 2;
      logRequests = false;
      settings.logging.color = false;
    };
    graph = {
      enable = true;
      source = "download";
      # openmaps-data starts its build Monday 06:00 UTC and publishes the graph later that day.
      schedule = "Tue *-*-* 04:00:00";
    };
  };
}
