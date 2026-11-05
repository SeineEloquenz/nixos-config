{ hypervisor, tfName, tf, ... }:
let
  token = "acme_${tfName hypervisor.name}";
in
{
  resource.proxmox_acme_dns_plugin.dns = {
    plugin = "dns";
    api = "desec";
    data_wo.DEDYN_TOKEN = tf "desec_token.${token}.token";
    validation_delay = 300;
    depends_on = [ "desec_token_policy.${token}_${tfName hypervisor.fqdn}" ];
    lifecycle.replace_triggered_by = [ "desec_token.${token}" ];
  };

  resource.proxmox_acme_certificate.${hypervisor.name} = {
    node_name = hypervisor.name;
    account = "default";
    domains = [{ domain = hypervisor.fqdn; plugin = tf "proxmox_acme_dns_plugin.dns.plugin"; }];
  };
}
