{ config, lib, pkgs, ... }:

let
  cfg = config.services.fleetDashboards;

  prom = { type = "prometheus"; uid = "prometheus"; };
  loki = { type = "loki"; uid = "loki"; };

  select = host: matchers: "{${lib.concatStringsSep ", " (lib.optional (host != null) ''host_name="${host}"'' ++ matchers)}}";
  fsTypes = ''type=~"ext4|vfat"'';

  fsUsedPct = host: "100 * sum by (host_name, mountpoint) (system_filesystem_usage_bytes${select host [ ''state="used"'' fsTypes ]}) / sum by (host_name, mountpoint) (system_filesystem_usage_bytes${select host [ fsTypes ]})";
  memUsedPct = host: "100 * sum by (host_name) (system_memory_usage_bytes${select host [ ''state="used"'' ]}) / sum by (host_name) (system_memory_usage_bytes${select host [ ]})";

  target = expr: {
    refId = "A";
    inherit expr;
    instant = true;
    datasource = prom;
  };

  neutral = { mode = "absolute"; steps = [ { color = "text"; value = null; } ]; };

  stat =
    {
      title,
      expr,
      x,
      y,
      w ? 6,
      h ? 4,
      unit ? "none",
      ds ? prom,
      decimals ? 0,
      mappings ? [ ],
      thresholds ? neutral,
    }:
    {
      type = "stat";
      inherit title;
      datasource = ds;
      gridPos = { inherit x y w h; };
      targets = [ ((target expr) // { datasource = ds; }) ];
      fieldConfig = {
        defaults = {
          inherit unit decimals mappings thresholds;
        };
        overrides = [ ];
      };
      options = {
        reduceOptions = { calcs = [ "lastNotNull" ]; };
        graphMode = "none";
      };
    };

  timeseries =
    {
      title,
      targets,
      x,
      y,
      w ? 12,
      h ? 8,
      unit ? "short",
      ds ? prom,
      stack ? false,
    }:
    {
      type = "timeseries";
      inherit title targets;
      datasource = ds;
      gridPos = { inherit x y w h; };
      fieldConfig = {
        defaults = {
          inherit unit;
          custom = {
            fillOpacity = if stack then 40 else 10;
            stacking.mode = if stack then "normal" else "none";
          };
        };
        overrides = [ ];
      };
      options.legend = {
        displayMode = "table";
        placement = "right";
        calcs = [ "lastNotNull" "max" ];
      };
    };


  table =
    {
      title,
      targets,
      x,
      y,
      w ? 12,
      h ? 8,
      ds ? prom,
      transformations ? [ ],
      overrides ? [ ],
    }:
    {
      type = "table";
      inherit title transformations;
      datasource = ds;
      gridPos = { inherit x y w h; };
      targets = map (t: t // { datasource = ds; }) targets;
      fieldConfig = {
        defaults.custom.align = "auto";
        inherit overrides;
      };
      options.cellHeight = "sm";
    };

  tableTarget = refId: expr: {
    inherit refId expr;
    instant = true;
    format = "table";
  };

  # reads unified-alerting state directly, so it needs no datasource query
  alertList =
    {
      title,
      x,
      y,
      w ? 24,
      h ? 6,
      labelFilter ? "",
    }:
    {
      type = "alertlist";
      inherit title;
      gridPos = { inherit x y w h; };
      options = {
        viewMode = "list";
        groupMode = "default";
        maxItems = 20;
        sortOrder = 3;
        alertInstanceLabelFilter = labelFilter;
        stateFilter = {
          firing = true;
          pending = true;
          error = true;
          noData = false;
          normal = false;
        };
      };
    };

  logs =
    {
      title ? "Logs",
      expr,
      x ? 0,
      y,
      w ? 24,
      h ? 12,
    }:
    {
      type = "logs";
      inherit title;
      datasource = loki;
      gridPos = { inherit x y w h; };
      targets = [ { refId = "A"; inherit expr; datasource = loki; } ];
      options = {
        showTime = true;
        sortOrder = "Descending";
        wrapLogMessage = true;
        enableLogDetails = true;
      };
    };

  promTarget = refId: expr: legend: {
    inherit refId expr;
    legendFormat = legend;
    datasource = prom;
  };
  lokiTarget = refId: expr: legend: {
    inherit refId expr;
    legendFormat = legend;
    datasource = loki;
  };

  dashboardDir = pkgs.runCommand "grafana-dashboards" { } (
    "mkdir -p $out\n"
    + lib.concatStringsSep "\n" (
      lib.mapAttrsToList (
        name: dash: "cp ${pkgs.writeText "${name}.json" (builtins.toJSON dash)} $out/${name}.json"
      ) cfg
    )
  );
in
{
  options.services.fleetDashboards = lib.mkOption {
    type = with lib.types; attrsOf anything;
    default = { };
    description = "Grafana dashboards to provision, keyed by file name.";
  };

  config = {
    # every dashboard in this directory is imported as a module by importAll, so the
    # panel helpers reach them as a module argument rather than a let-binding
    _module.args.dashboardLib = {
      inherit
        prom
        loki
        fsUsedPct
        memUsedPct
        stat
        timeseries
        alertList
        logs
        table
        tableTarget
        promTarget
        lokiTarget
        ;
    };

    services.grafana.settings.dashboards.default_home_dashboard_path = "${dashboardDir}/home.json";

    services.grafana.provision.dashboards.settings = {
      apiVersion = 1;
      providers = [
        {
          name = "fleet";
          orgId = 1;
          folder = "";
          type = "file";
          disableDeletion = true;
          allowUiUpdates = false;
          options.path = dashboardDir;
        }
      ];
    };
  };
}
