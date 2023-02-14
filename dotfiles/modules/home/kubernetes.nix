{ config, pkgs, lib, ... }:

let cfg = config.programs.kubernetes;

  path = configName: "/home/${config.home.username}/.kube/configs/${configName}.yaml";

  createKubeconfig = configName: {
    name = "kubeconfig";
    value = {
      path = path configName;
      sopsFile = ./../../secrets/kubeconfig/${configName};
      format = "binary";
    };
  };

  buildKubeconfigVariable = configs: {
    KUBECONFIG = lib.fold (first: second: first + ":" + second) "" (map path configs);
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

    programs = {
      bash.sessionVariables = buildKubeconfigVariable cfg.clusters;
      zsh.sessionVariables = buildKubeconfigVariable cfg.clusters;
      vscode.extensions = (if config.programs.vscode.enable then [
        pkgs.vscode-extensions.ms-kubernetes-tools.vscode-kubernetes-tools
      ] else []);
    };

    home.packages = with pkgs; [
      kubectl
    ] ++ (if cfg.enable-helm then [ kubernetes-helm helmfile ] else []);
  };
}
