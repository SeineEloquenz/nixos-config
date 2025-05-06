{ pkgs, ... }:

{
  boot.initrd.availableKernelModules = [
    "hid-multitouch"
    "hid-generic"
    "usbhid"

    "i2c-designware-core"
    "i2c-designware-platform"
    "i2c-hid-acpi"

    "usbtouchscreen"
    "evdev"
    "intel_lpss_pci"
    "elo"
    "wacom"
  ];

  boot.initrd.systemd = {
    storePaths = with pkgs; [
      libinput
      xkeyboard_config
      (lib.getExe' pkgs.buffybox "unl0kr")
      "${pkgs.buffybox}/libexec/unl0kr-agent"
    ];

    packages = [
      pkgs.buffybox
    ];

    paths.unl0kr-agent.wantedBy = [ "local-fs-pre.target" ];
  };
}
