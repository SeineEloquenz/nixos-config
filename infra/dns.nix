{ lib, hostsInfo, ... }:
let
  domain = "eloque.nz";

  mail = hostsInfo.hosts.mail;
  mailHost = "mail.${domain}.";

  rrsets = {
    wildcard = { subname = "*"; type = "CNAME"; records = [ "${domain}." ]; };
    caa = { subname = ""; type = "CAA"; records = [ ''128 issue "letsencrypt.org"'' ]; };
    mx = { subname = ""; type = "MX"; records = [ "10 ${mailHost}" ]; };
    spf = { subname = ""; type = "TXT"; records = [ ''"v=spf1 mx a:mail.${domain} ~all"'' ]; };
    dmarc = {
      subname = "_dmarc";
      type = "TXT";
      records = [ ''"v=DMARC1; p=reject; rua=mailto:postmaster@${domain}; ruf=mailto:postmaster@${domain}; adkim=s; aspf=s"'' ];
    };
    dkim = {
      subname = "mail._domainkey";
      type = "TXT";
      records = [ ''"v=DKIM1; k=rsa; p=MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQDLrUdtAOEbLmfBVz6pgpwlRDZajoSHEen2KnnXGbVR/cBmndkJNgM36OoYG+qblPwxCZZw6/BrHOGqa2zU3QlcmyrnE1196vzzu2xvvvzOVxnLC6elEnzWdqxzlEXCCZUZW+S1RlifPX1a6Zop57t1fO/jG2gSF1HvxpIBohx5MwIDAQAB"'' ];
    };
    imaps = { subname = "_imaps._tcp"; type = "SRV"; records = [ "1 1 993 ${mailHost}" ]; };
    submissions = { subname = "_submissions._tcp"; type = "SRV"; records = [ "1 1 465 ${mailHost}" ]; };
    mail = { subname = "mail"; type = "A"; records = [ mail.targetHost ]; };
    mollysocket = { subname = "mollysocket"; type = "A"; records = [ mail.targetHost ]; };
    # an existing node at i stops the wildcard from answering for names under the internal domain
    internal = { subname = lib.removeSuffix ".${domain}" hostsInfo.internalDomain; type = "TXT"; records = [ ''"internal"'' ]; };
  };
in
{
  resource.desec_rrset = lib.mapAttrs (_: r: r // { inherit domain; ttl = 3600; }) rrsets;
}
