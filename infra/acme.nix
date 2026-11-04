{ hostsInfo, ... }:
let
  node = "rack-0";
  fqdn = "${node}.pve.${hostsInfo.internalDomain}";
  zone = "eloque.nz";
in
{
  resource.desec_token.acme_rack_0 = {
    name = "acme ${fqdn}";
    perm_create_domain = false;
    perm_delete_domain = false;
    perm_manage_tokens = false;
  };

  # deSEC requires the default policy to exist before any specific one
  resource.desec_token_policy.acme_rack_0_default = {
    token_id = "\${desec_token.acme_rack_0.id}";
    perm_write = false;
  };

  resource.desec_token_policy.acme_rack_0_challenge = {
    token_id = "\${desec_token.acme_rack_0.id}";
    domain = zone;
    subname = "_acme-challenge.${builtins.replaceStrings [ ".${zone}" ] [ "" ] fqdn}";
    type = "TXT";
    perm_write = true;
    depends_on = [ "desec_token_policy.acme_rack_0_default" ];
  };

  resource.proxmox_acme_dns_plugin.dns = {
    plugin = "dns";
    api = "desec";
    data_wo.DEDYN_TOKEN = "\${desec_token.acme_rack_0.token}";
    data_wo_version = 3;
    validation_delay = 300;
    depends_on = [ "desec_token_policy.acme_rack_0_challenge" ];
  };

  resource.proxmox_acme_certificate.${node} = {
    node_name = node;
    account = "default";
    domains = [{ domain = fqdn; plugin = "\${proxmox_acme_dns_plugin.dns.plugin}"; }];
  };
}
