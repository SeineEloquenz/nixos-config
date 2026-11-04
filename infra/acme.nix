{ node, ... }:
let
  id = builtins.replaceStrings [ "-" "." ] [ "_" "_" ];

  token = "acme_${id node.name}";
in
{
  resource.proxmox_acme_dns_plugin.dns = {
    plugin = "dns";
    api = "desec";
    data_wo.DEDYN_TOKEN = "\${desec_token.${token}.token}";
    data_wo_version = 3;
    validation_delay = 300;
    depends_on = [ "desec_token_policy.${token}_${id node.fqdn}" ];
  };

  resource.proxmox_acme_certificate.${node.name} = {
    node_name = node.name;
    account = "default";
    domains = [{ domain = node.fqdn; plugin = "\${proxmox_acme_dns_plugin.dns.plugin}"; }];
  };
}
