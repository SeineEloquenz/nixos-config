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
      records = [ "${domain}." ];
    }) (lib.subtractLists taken subnames));

  mailRecords = domain: {
    spf = { subname = ""; type = "TXT"; records = [ ''"v=spf1 mx a:mail.eloque.nz ~all"'' ]; };
    dmarc = {
      subname = "_dmarc";
      type = "TXT";
      records = [ ''"v=DMARC1; p=reject; rua=mailto:postmaster@${domain}; ruf=mailto:postmaster@${domain}; adkim=s; aspf=s"'' ];
    };
    imaps = { subname = "_imaps._tcp"; type = "SRV"; records = [ "1 1 993 mail.eloque.nz." ]; };
    submissions = { subname = "_submissions._tcp"; type = "SRV"; records = [ "1 1 465 mail.eloque.nz." ]; };
    mail = { subname = "mail"; type = "A"; records = [ mailIp ]; };
  };

  dkim = key: { subname = "mail._domainkey"; type = "TXT"; records = [ ''"v=DKIM1; k=rsa; p=${key}"'' ]; };

  zones = {
    "eloque.nz" = {
      onDesec = true;
      rrsets = mailRecords "eloque.nz" // {
        caa = { subname = ""; type = "CAA"; records = [ ''128 issue "letsencrypt.org"'' ]; };
        mx = { subname = ""; type = "MX"; records = [ "10 mail.eloque.nz." ]; };
        dkim = dkim "MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQDLrUdtAOEbLmfBVz6pgpwlRDZajoSHEen2KnnXGbVR/cBmndkJNgM36OoYG+qblPwxCZZw6/BrHOGqa2zU3QlcmyrnE1196vzzu2xvvvzOVxnLC6elEnzWdqxzlEXCCZUZW+S1RlifPX1a6Zop57t1fO/jG2gSF1HvxpIBohx5MwIDAQAB";
        mollysocket = { subname = "mollysocket"; type = "A"; records = [ mailIp ]; };
      };
    };

    "a-linder.de" = {
      onDesec = false;
      rrsets = mailRecords "a-linder.de" // {
        apex = { subname = ""; type = "A"; records = [ "46.38.243.234" ]; };
        www = { subname = "www"; type = "CNAME"; records = [ "a-linder.de." ]; };
        mx = { subname = ""; type = "MX"; records = [ "10 mail.a-linder.de." ]; };
        dkim = dkim "MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQDLUsnTVYuRHcAW8pezFrazC6k+a2iDkZx4rxpdDc/M8XvCJYr8RTstE+Q1kABVQ5sruHLEYTpAXMUj9/78iXXeIjAfogwhWQzxFhmArxAQgE7qZ5IwQ9b1XF5x1f2OP/wpMruCmpu3qEeikbWzNm2Nqae85xyJrB6ozMwkvED17QIDAQAB";
      };
    };
  };

  resourceName = domain: name: "${builtins.replaceStrings [ "." ] [ "_" ] domain}_${name}";
in
{
  # deSEC throttles record writes, and an apply touching many records hits that within seconds
  provider.desec.retry_max = 30;

  resource.desec_rrset = lib.concatMapAttrs (domain: zone:
    lib.mapAttrs' (name: r: lib.nameValuePair (resourceName domain name) (r // { inherit domain; ttl = 3600; }))
      (zone.rrsets // sites domain zone.rrsets)
  ) (lib.filterAttrs (_: z: z.onDesec) zones);
}
