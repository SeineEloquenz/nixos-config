{ config, pkgs, ... }:

{
  imports = [
    ./drives.nix
    ./../../conditionals/gaming
  ];

  system.graphics.vendor = "amd";

  # Change uvcvideo quirks to account for buggy webcam driver
  boot.extraModprobeConfig = ''
    options uvcvideo quirks=1
  '';

  boot.initrd.luks.devices."luks-34b0b579-752b-42b4-80f6-785b31e71e62".bypassWorkqueues = true;

  # Enable swap on luks
  boot.initrd.luks.devices."luks-4e29a1ac-b2fe-44fd-956d-183e308be97e".device = "/dev/disk/by-uuid/4e29a1ac-b2fe-44fd-956d-183e308be97e";
  boot.initrd.luks.devices."luks-4e29a1ac-b2fe-44fd-956d-183e308be97e".keyFile = "/crypto_keyfile.bin";
}
