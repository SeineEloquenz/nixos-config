{ lib, acmeDomains, dyndnsRecords, hypervisor, tfName, tf, desecZones, ... }:
let
  zoneOf = domain: lib.findFirst (zone: domain == zone || lib.hasSuffix ".${zone}" domain)
    (throw "${domain} is in no zone on deSEC") desecZones;

  challenge = name:
    let zone = zoneOf name;
    in {
      key = tfName name;
      domain = zone;
      subname = lib.removeSuffix ".${zone}" "_acme-challenge.${name}";
      type = "TXT";
    };

  hostAcmeTokens = lib.mapAttrs' (holder: domains: lib.nameValuePair "acme_${tfName holder}" {
    name = "acme ${holder}";
    rrsets = map challenge domains;
    secret = { file = "${holder}/desec-acme-token"; format = "env"; };
  }) acmeDomains;

  hypervisorAcmeToken."acme_${tfName hypervisor.name}" = {
    name = "acme ${hypervisor.name}";
    rrsets = [ (challenge hypervisor.fqdn) ];
    secret = null;
  };

  recordName = r: if r.subname == "" then r.domain else "${r.subname}.${r.domain}";

  dyndnsTokens = lib.mapAttrs' (holder: records: lib.nameValuePair "dyndns_${tfName holder}" {
    name = "dyndns ${holder}";
    rrsets = map (r: r // { key = "${tfName (recordName r)}_${r.type}"; }) records;
    secret = { file = "${holder}/desec-token"; format = "raw"; };
  }) dyndnsRecords;

  tokens = hostAcmeTokens // hypervisorAcmeToken // dyndnsTokens;

  secretValue = key: format:
    let token = tf "desec_token.${key}.token";
    in if format == "env" then "DESEC_TOKEN=${token}\n" else token;
in
{
  resource.desec_token = lib.mapAttrs (_: t: {
    inherit (t) name;
    perm_create_domain = false;
    perm_delete_domain = false;
    perm_manage_tokens = false;
  }) tokens;

  resource.desec_token_policy = lib.concatMapAttrs (key: t:
    {
      # deSEC requires the default policy to exist before any specific one
      "${key}_default" = {
        token_id = tf "desec_token.${key}.id";
        perm_write = false;
      };
    } // lib.listToAttrs (map (r: lib.nameValuePair "${key}_${r.key}" {
      token_id = tf "desec_token.${key}.id";
      inherit (r) domain subname type;
      perm_write = true;
      depends_on = [ "desec_token_policy.${key}_default" ];
    }) t.rrsets)
  ) tokens;

  output.desec_secrets = {
    value = lib.mapAttrs' (key: t: lib.nameValuePair t.secret.file (secretValue key t.secret.format))
      (lib.filterAttrs (_: t: t.secret != null) tokens);
    sensitive = true;
  };
}
