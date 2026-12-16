{ lib, hostsInfo, servers, certDomains, tfName, tf, ... }:
let
  mailIp = hostsInfo.hosts.mail.targetHost;

  publicNames = lib.filter (name: !lib.hasSuffix ".${hostsInfo.internalDomain}" name && !hostsInfo.internalSites ? ${name})
    certDomains;

  siteCnames = domain: rrsets:
    let
      taken = map (r: r.subname) (lib.attrValues rrsets);
      subnames = map (lib.removeSuffix ".${domain}") (lib.filter (lib.hasSuffix ".${domain}") publicNames);
    in
    lib.listToAttrs (map (subname: lib.nameValuePair "site ${subname}" {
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

  txtChunks = s:
    if lib.stringLength s <= 255 then [ s ]
    else [ (lib.substring 0 255 s) ] ++ txtChunks (lib.substring 255 (lib.stringLength s) s);

  dkimKeys = lib.foldl' lib.recursiveUpdate { } (map (host:
    lib.mapAttrs (_: domain: lib.filterAttrs (_: key: key != null) (lib.mapAttrs (_: s: s.publicKey) domain.selectors))
      (host.config.mailserver.dkim.domains or { })) (lib.attrValues servers));

  dkimRecords = domain: lib.mapAttrs' (selector: key: lib.nameValuePair "dkim ${selector}" {
    subname = "${selector}._domainkey";
    type = "TXT";
    rdata = [ (lib.concatMapStringsSep " " (s: ''"${s}"'') (txtChunks "v=DKIM1; k=rsa; p=${key}")) ];
  }) (dkimKeys.${domain} or { });

  zones = {
    "eloque.nz" = {
      rrsets = mailRecords "eloque.nz" // dkimRecords "eloque.nz" // {
        caa = { subname = ""; type = "CAA"; rdata = [ ''128 issue "letsencrypt.org"'' ]; };
        mx = { subname = ""; type = "MX"; rdata = [ "10 mail.eloque.nz." ]; };
        mollysocket = { subname = "mollysocket"; type = "A"; rdata = [ mailIp ]; };
      };
    };

    "a-linder.de" = {
      rrsets = mailRecords "a-linder.de" // dkimRecords "a-linder.de" // {
        apex = { subname = ""; type = "A"; rdata = [ "46.38.243.234" ]; };
        www = { subname = "www"; type = "CNAME"; rdata = [ "a-linder.de." ]; };
        mx = { subname = ""; type = "MX"; rdata = [ "10 mail.a-linder.de." ]; };
      };
    };
  };
in
{
  _module.args.desecZones = lib.attrNames zones;

  resource.desec_domain = lib.mapAttrs' (domain: _: lib.nameValuePair (tfName domain) {
    name = domain;
    lifecycle.prevent_destroy = true;
  }) zones;

  resource.desec_records = lib.mapAttrs' (domain: zone: lib.nameValuePair (tfName domain) {
    domain = tf "desec_domain.${tfName domain}.name";
    rrsets = map (r: r // { ttl = 3600; }) (lib.attrValues (zone.rrsets // siteCnames domain zone.rrsets));
  }) zones;
}
