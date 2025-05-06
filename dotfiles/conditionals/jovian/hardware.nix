{
  system.graphics.vendor = "amd";

  boot = {
    # doesn't seem to be useful yet
    # extraModulePackages = with config.boot.kernelPackages; [ lenovo-legion-module ];
  };

  services.handheld-daemon = {
    enable = true;
    ui.enable = true;
    user = "alexa";
  };
}
