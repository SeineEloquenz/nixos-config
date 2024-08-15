{
  mkProxy = locations: {
    inherit locations;

    kTLS = true;
    forceSSL = true;
    enableACME = true;
    quic = true;
    http3_hq = true;
    extraConfig = ''
      proxy_buffering off;
      add_header Strict-Transport-Security "max-age=31536000; includeSubdomains";
    '';
  };

  http = target: "http://${target}";
  httpWithReq = target: "http://${target}\$request_uri";
  redirect = target: "301 \$scheme://\$host/${target}";
}
