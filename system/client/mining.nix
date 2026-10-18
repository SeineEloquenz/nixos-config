{ lib, ... }:

{
  imports = [ ../../services/xmrig ];

  systemd.services.xmrig.wantedBy = lib.mkForce [ ];
}
