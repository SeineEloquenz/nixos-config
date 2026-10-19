{ config, pkgs, ... }:

{
  imports = [
    ./../../conditionals/gaming
  ];

  system.graphics.vendor = "amd";

  services.hardware.openrgb = {
    enable = true;
    motherboard = "amd";
  };

  # CPU-only MoneroOcean benchmark (2026-10-18). Variants are derived like
  # xmrig-mo does after a benchmark, since it doesn't derive them on load.
  services.xmrig.settings.algo-perf = let
    measured = {
      "cn/r" = 1677.06;
      "cn-lite/1" = 4415.86;
      "cn-pico" = 27606.64;
      "cn/ccx" = 3842.84;
      "cn/gpu" = 325.66;
      "argon2/chukwav2" = 26523.15;
      "ghostrider" = 3895.80;
      "flex" = 3043.61;
      "cn-heavy/xhv" = 1309.44;
      "rx/0" = 13682.93;
      "rx/graft" = 13152.38;
      "rx/arq" = 58188.68;
      "panthera" = 11093.19;
    };
    cnr = measured."cn/r";
  in measured // {
    "cn/0" = measured."cn/ccx" / 2;
    "cn/1" = cnr;
    "cn/2" = cnr;
    "cn/rto" = cnr;
    "cn/xao" = cnr;
    "cn/fast" = cnr * 2;
    "cn/half" = cnr * 2;
    "cn/rwz" = cnr / 3 * 4;
    "cn/zls" = cnr / 3 * 4;
    "cn/double" = cnr / 2;
    "cn-lite/0" = measured."cn-lite/1";
    "cn-pico/tlo" = measured."cn-pico";
    "rx/sfx" = measured."rx/0";
  };

  boot.kernelParams = [
    "video=DP-1:e"
    "mt7921e.disable_aspm=1"
  ];

  # Additional drives

  # SData
  fileSystems."/run/media/alexa/SData" = {
    device = "/dev/mapper/luks-SData";
    fsType = "ext4";
  };

  boot.initrd.luks.devices."luks-SData" = {
    device = "/dev/disk/by-partlabel/luks-SData";
    bypassWorkqueues = true;
  };

  # IData
  fileSystems."/run/media/alexa/IData" = {
    device = "/dev/mapper/luks-IData";
    fsType = "ext4";
  };

  boot.initrd.luks.devices."luks-IData" = {
    device = "/dev/disk/by-partlabel/luks-IData";
    bypassWorkqueues = true;
  };
}
