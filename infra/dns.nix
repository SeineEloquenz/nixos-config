{ lib, hostsInfo, acmeDomains, ... }:
let
  mailIp = hostsInfo.hosts.mail.targetHost;

  publicNames = lib.filter (name: !lib.hasSuffix ".${hostsInfo.internalDomain}" name && !hostsInfo.internalSites ? ${name})
    (lib.unique (lib.concatLists (lib.attrValues acmeDomains)));

  sites = domain: rrsets:
    let
      taken = map (r: r.subname) (lib.attrValues rrsets);
      subnames = map (lib.removeSuffix ".${domain}") (lib.filter (lib.hasSuffix ".${domain}") publicNames);
    in
    lib.listToAttrs (map (subname: lib.nameValuePair "site_${builtins.replaceStrings [ "." ] [ "_" ] subname}" {
      inherit subname;
      type = "CNAME";
      rdata = [ "${domain}." ];
    }) (lib.subtractLists taken subnames));

  mailRecords = domain: {
    spf = { subname = ""; type = "TXT"; rdata = [ ''"v=spf1 mx a:mail.eloque.nz ~all"'' ]; };
    dmarc = {
      subname = "_dmarc";
      type = "TXT";
      rdata = [ ''"v=DMARC1; p=reject; rua=mailto:postmaster@${domain}; ruf=mailto:postmaster@${domain}; adkim=s; aspf=s"'' ];
    };
    imaps = { subname = "_imaps._tcp"; type = "SRV"; rdata = [ "1 1 993 mail.eloque.nz." ]; };
    submissions = { subname = "_submissions._tcp"; type = "SRV"; rdata = [ "1 1 465 mail.eloque.nz." ]; };
    mail = { subname = "mail"; type = "A"; rdata = [ mailIp ]; };
  };

  dkim = key: { subname = "mail._domainkey"; type = "TXT"; rdata = [ ''"v=DKIM1; k=rsa; p=${key}"'' ]; };

  zones = {
    "eloque.nz" = {
      onDesec = true;
      rrsets = mailRecords "eloque.nz" // {
        caa = { subname = ""; type = "CAA"; rdata = [ ''128 issue "letsencrypt.org"'' ]; };
        mx = { subname = ""; type = "MX"; rdata = [ "10 mail.eloque.nz." ]; };
        dkim = dkim "MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQDLrUdtAOEbLmfBVz6pgpwlRDZajoSHEen2KnnXGbVR/cBmndkJNgM36OoYG+qblPwxCZZw6/BrHOGqa2zU3QlcmyrnE1196vzzu2xvvvzOVxnLC6elEnzWdqxzlEXCCZUZW+S1RlifPX1a6Zop57t1fO/jG2gSF1HvxpIBohx5MwIDAQAB";
        mollysocket = { subname = "mollysocket"; type = "A"; rdata = [ mailIp ]; };
      };
    };

    "a-linder.de" = {
      onDesec = false;
      rrsets = mailRecords "a-linder.de" // {
        apex = { subname = ""; type = "A"; rdata = [ "46.38.243.234" ]; };
        www = { subname = "www"; type = "CNAME"; rdata = [ "a-linder.de." ]; };
        mx = { subname = ""; type = "MX"; rdata = [ "10 mail.a-linder.de." ]; };
        dkim = dkim "MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQDLUsnTVYuRHcAW8pezFrazC6k+a2iDkZx4rxpdDc/M8XvCJYr8RTstE+Q1kABVQ5sruHLEYTpAXMUj9/78iXXeIjAfogwhWQzxFhmArxAQgE7qZ5IwQ9b1XF5x1f2OP/wpMruCmpu3qEeikbWzNm2Nqae85xyJrB6ozMwkvED17QIDAQAB";
      };
    };
  };

  onDesec = lib.mapAttrs' (domain: zone: lib.nameValuePair (builtins.replaceStrings [ "." ] [ "_" ] domain) (zone // { inherit domain; }))
    (lib.filterAttrs (_: z: z.onDesec) zones);
in
{
  resource.desec_domain = lib.mapAttrs (_: zone: {
    name = zone.domain;
    lifecycle.prevent_destroy = true;
  }) onDesec;

  resource.desec_records = lib.mapAttrs (key: zone: {
    domain = "\${desec_domain.${key}.name}";
    rrsets = map (r: r // { ttl = 3600; }) (lib.attrValues (zone.rrsets // sites zone.domain zone.rrsets));
  }) onDesec;
}
