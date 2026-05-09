{ config, pkgs, lib, ... }:

let cfg = config.programs.kubernetes;

  path = configName: "${config.home.homeDirectory}/.kube/configs/${configName}.yaml";

  createKubeconfig = configName: {
    name = "kubeconfig";
    value = {
      path = path configName;
      sopsFile = ./../../secrets/kubeconfig/${configName};
      format = "binary";
    };
  };

  buildKubeconfigVariable = configs: {
    KUBECONFIG = lib.concatMapStringsSep ":" path configs;
  };

  kubeConfigs = lib.listToAttrs (map createKubeconfig config.programs.kubernetes.clusters);
in {

  options.programs.kubernetes = with lib; {
    enable = mkOption {
      type = types.bool;
      default = false;
    };
    enable-helm = mkOption {
      type = types.bool;
      default = false;
    };
    clusters = mkOption {
      type = with types; listOf str;
      default = [];
    };
  };

  config = lib.mkIf cfg.enable {
    sops.secrets = kubeConfigs;

    home.sessionVariables = buildKubeconfigVariable cfg.clusters;

    programs.vscodium.profiles.default.extensions = if config.programs.vscodium.enable then [
      pkgs.vscode-extensions.ms-kubernetes-tools.vscode-kubernetes-tools
    ] else [];

    home.packages = with pkgs; [
      kubectl
    ] ++ (if cfg.enable-helm then [ kubernetes-helm helmfile ] else []);
  };
}
