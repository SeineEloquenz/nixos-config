{ lib, hostsInfo, acmeDomains, ... }:
let
  node = "rack-0";
  nodeFqdn = "${node}.pve.${hostsInfo.internalDomain}";

  zones = [ "eloque.nz" "a-linder.de" ];

  holders = acmeDomains // { ${node} = [ nodeFqdn ]; };

  id = builtins.replaceStrings [ "-" "." ] [ "_" "_" ];

  token = holder: "desec_token.acme_${id holder}";

  challenge = domain:
    let zone = lib.findFirst (z: domain == z || lib.hasSuffix ".${z}" domain) (throw "${domain} is in no known zone") zones;
    in {
      inherit zone;
      subname = lib.concatStringsSep "." ([ "_acme-challenge" ] ++ lib.optional (domain != zone) (lib.removeSuffix ".${zone}" domain));
    };
in
{
  resource.desec_token = lib.mapAttrs' (holder: _: lib.nameValuePair "acme_${id holder}" {
    name = "acme ${holder}";
    perm_create_domain = false;
    perm_delete_domain = false;
    perm_manage_tokens = false;
  }) holders;

  resource.desec_token_policy = lib.concatMapAttrs (holder: domains:
    {
      # deSEC requires the default policy to exist before any specific one
      "acme_${id holder}_default" = {
        token_id = "\${${token holder}.id}";
        perm_write = false;
      };
    } // lib.listToAttrs (map (domain: lib.nameValuePair "acme_${id holder}_${id domain}" {
      token_id = "\${${token holder}.id}";
      domain = (challenge domain).zone;
      inherit (challenge domain) subname;
      type = "TXT";
      perm_write = true;
      depends_on = [ "desec_token_policy.acme_${id holder}_default" ];
    }) domains)
  ) holders;

  output.acme_tokens = {
    value = lib.mapAttrs (holder: _: "\${${token holder}.token}") acmeDomains;
    sensitive = true;
  };

  resource.proxmox_acme_dns_plugin.dns = {
    plugin = "dns";
    api = "desec";
    data_wo.DEDYN_TOKEN = "\${${token node}.token}";
    data_wo_version = 3;
    validation_delay = 300;
    depends_on = [ "desec_token_policy.acme_${id node}_${id nodeFqdn}" ];
  };

  resource.proxmox_acme_certificate.${node} = {
    node_name = node;
    account = "default";
    domains = [{ domain = nodeFqdn; plugin = "\${proxmox_acme_dns_plugin.dns.plugin}"; }];
  };
}
