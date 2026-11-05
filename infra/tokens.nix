{ lib, servers, hypervisor, tfName, tf, desecZones, ... }:
let
  zoneOf = name: lib.findFirst (zone: name == zone || lib.hasSuffix ".${zone}" name)
    (throw "${name} is in no zone on deSEC") desecZones;

  policy = record:
    let zone = zoneOf record.name;
    in {
      domain = zone;
      subname = if record.name == zone then "" else lib.removeSuffix ".${zone}" record.name;
      inherit (record) type;
    };

  hostTokens = lib.concatMapAttrs (host: system: lib.mapAttrs' (purpose: token:
    lib.nameValuePair "${purpose}_${tfName host}" (token // { name = "${purpose} ${host}"; }))
    system.config.infra.desecTokens) servers;

  hypervisorToken."acme_${tfName hypervisor.name}" = {
    name = "acme ${hypervisor.name}";
    records.${hypervisor.fqdn} = { name = "_acme-challenge.${hypervisor.fqdn}"; type = "TXT"; };
    secret = null;
  };

  tokens = hostTokens // hypervisorToken;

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
    } // lib.mapAttrs' (id: record: lib.nameValuePair "${key}_${tfName id}" (policy record // {
      token_id = tf "desec_token.${key}.id";
      perm_write = true;
      depends_on = [ "desec_token_policy.${key}_default" ];
    })) t.records
  ) tokens;

  output.desec_secrets = {
    value = lib.mapAttrs' (key: t: lib.nameValuePair t.secret.file (secretValue key t.secret.format))
      (lib.filterAttrs (_: t: t.secret != null) tokens);
    sensitive = true;
  };
}
