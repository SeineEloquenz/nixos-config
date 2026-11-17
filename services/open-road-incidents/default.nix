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
      concurrency = 2;
      regions = [
        "europe/finland"
        "europe/france"
        "europe/luxembourg"
        "europe/netherlands"
        "europe/belgium"
        "europe/spain"
        "europe/germany"
        "europe/austria"
        "europe/switzerland"
        "europe/denmark"
        "europe/lithuania"
        "europe/cyprus"
        "europe/iceland"
        "europe/united-kingdom/wales"
        "australia-oceania/new-zealand"
        "north-america/canada/british-columbia"
        "north-america/canada/quebec"
      ];
    };
  };
}
