{ lib, hostsInfo, acmeDomains, dyndnsRecords, node, ... }:
let
  zones = [ "eloque.nz" "a-linder.de" ];

  id = builtins.replaceStrings [ "-" "." ] [ "_" "_" ];

  challenge = domain:
    let zone = lib.findFirst (z: domain == z || lib.hasSuffix ".${z}" domain) (throw "${domain} is in no known zone") zones;
    in {
      key = id domain;
      domain = zone;
      subname = lib.concatStringsSep "." ([ "_acme-challenge" ] ++ lib.optional (domain != zone) (lib.removeSuffix ".${zone}" domain));
      type = "TXT";
    };

  acme = holder: domains: secret: {
    name = "acme ${holder}";
    rrsets = map challenge domains;
    inherit secret;
  };

  tokens =
    lib.mapAttrs' (holder: domains: lib.nameValuePair "acme_${id holder}" (acme holder domains {
      file = "${holder}/desec-acme-token";
      content = token: "DESEC_TOKEN=${token}\n";
    })) acmeDomains
    // { "acme_${id node.name}" = acme node.name [ node.fqdn ] null; }
    // lib.mapAttrs' (holder: records: lib.nameValuePair "dyndns_${id holder}" {
      name = "dyndns ${holder}";
      rrsets = map (r: r // { key = id (lib.concatStringsSep "." (lib.filter (s: s != "") [ r.subname r.domain ])) + "_${r.type}"; }) records;
      secret = {
        file = "${holder}/desec-token";
        content = token: token;
      };
    }) dyndnsRecords;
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
        token_id = "\${desec_token.${key}.id}";
        perm_write = false;
      };
    } // lib.listToAttrs (map (r: lib.nameValuePair "${key}_${r.key}" {
      token_id = "\${desec_token.${key}.id}";
      inherit (r) domain subname type;
      perm_write = true;
      depends_on = [ "desec_token_policy.${key}_default" ];
    }) t.rrsets)
  ) tokens;

  output.desec_secrets = {
    value = lib.listToAttrs (lib.mapAttrsToList (key: t: lib.nameValuePair t.secret.file (t.secret.content "\${desec_token.${key}.token}"))
      (lib.filterAttrs (_: t: t.secret != null) tokens));
    sensitive = true;
  };
}
