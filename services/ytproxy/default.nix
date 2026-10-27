{ lib, pkgs, ... }:
let
  domain = "yt.eloque.nz";
  allowedHost = "home.eloque.nz";
  allowFile = "/var/lib/ytproxy/allow.conf";

  # youtube.com/tv only serves the TV app to Cobalt
  userAgent = "Mozilla/5.0 (Linux armeabi-v7a; Android 9) Cobalt/25.lts.30.1034943-gold (unlike Gecko) v8/8.8.278.17-jit gles Starboard/15, Hisense_TV_2023/V0000.09.60A (Hisense, U8, Wired)";

  tizentube = pkgs.runCommand "tizentube-userscript-1.15.2" {
    src = pkgs.fetchurl {
      url = "https://registry.npmjs.org/@foxreis/tizentube/-/tizentube-1.15.2.tgz";
      hash = "sha512-0nUrGh0TFV4PkE5nX9ZT6uZ3KwSqN4gxCVqlqnOoBUtcj+Wtnv66w4f5K2WEX83VQovVMR7H6weFO+D7dZR70w==";
    };
  } "tar -xzOf $src package/dist/userScript.js > $out";

  shim = pkgs.replaceVars ./shim.js { inherit userAgent; };

  upstreamTls = ''
    proxy_ssl_server_name on;
    proxy_ssl_verify on;
    proxy_ssl_trusted_certificate /etc/ssl/certs/ca-certificates.crt;
    proxy_http_version 1.1;
    proxy_buffering off;
    proxy_buffer_size 64k;
    proxy_buffers 8 64k;
    proxy_busy_buffers_size 128k;
    proxy_set_header User-Agent "${userAgent}";
    proxy_set_header X-Forwarded-For "";
    proxy_hide_header Alt-Svc;
  '';

  script = file: {
    alias = file;
    extraConfig = ''
      include ${allowFile};
      default_type application/javascript;
    '';
  };
in
{
  # nginx refuses to start when an include is missing, which would take down every site on this host
  systemd.tmpfiles.rules = [ "f ${allowFile} 0644 root root - deny all;" ];

  systemd.services.ytproxy-allow = {
    description = "Allow ${domain} only from the current address of ${allowedHost}";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    path = [ pkgs.getent pkgs.gawk pkgs.diffutils pkgs.systemd ];
    serviceConfig.Type = "oneshot";
    script = ''
      ip=$(getent ahostsv4 ${allowedHost} | awk 'NR == 1 { print $1 }')
      [ -n "$ip" ] || exit 0
      printf 'allow %s;\ndeny all;\n' "$ip" > ${allowFile}.new
      if cmp -s ${allowFile}.new ${allowFile}; then
        rm ${allowFile}.new
      else
        mv ${allowFile}.new ${allowFile}
        systemctl reload nginx
      fi
    '';
  };

  systemd.timers.ytproxy-allow = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "1m";
      OnUnitActiveSec = "1m";
    };
  };

  services.nginx.virtualHosts.${domain} = {
    extraConfig = ''
      resolver ${lib.mine.hostIp "dns"} valid=300s;
      add_header Strict-Transport-Security "max-age=31536000; includeSubdomains";
    '';

    locations = {
      "= /".extraConfig = ''
        include ${allowFile};
        return 302 /tv;
      '';

      "= /__shim.js" = script shim;
      "= /__tizentube.js" = script tizentube;

      "~ ^/__gv/(?<gvhost>[a-z0-9-]+(\\.[a-z0-9-]+)*\\.googlevideo\\.com)(?<gvpath>/.*)$" = {
        recommendedProxySettings = false;
        extraConfig = ''
          include ${allowFile};
          ${upstreamTls}
          proxy_pass https://$gvhost$gvpath$is_args$args;
          proxy_ssl_name $gvhost;
          proxy_set_header Host $gvhost;
          proxy_set_header Origin https://www.youtube.com;
          proxy_set_header Referer https://www.youtube.com/;
          proxy_hide_header Access-Control-Allow-Origin;
        '';
      };

      "/" = {
        recommendedProxySettings = false;
        extraConfig = ''
          include ${allowFile};
          ${upstreamTls}
          set $upstream www.youtube.com;
          proxy_pass https://$upstream;
          proxy_ssl_name www.youtube.com;
          proxy_set_header Host www.youtube.com;
          proxy_set_header Origin https://www.youtube.com;
          proxy_set_header Referer https://www.youtube.com/tv;
          proxy_set_header Accept-Encoding "";

          proxy_hide_header Content-Security-Policy;
          proxy_hide_header Content-Security-Policy-Report-Only;
          proxy_hide_header Strict-Transport-Security;
          proxy_cookie_domain .youtube.com $host;
          proxy_cookie_domain youtube.com $host;
          proxy_redirect https://www.youtube.com/ /;

          sub_filter_once on;
          sub_filter '<head>' '<head><script src="/__shim.js"></script><script src="/__tizentube.js" defer></script>';
        '';
      };
    };
  };
}
