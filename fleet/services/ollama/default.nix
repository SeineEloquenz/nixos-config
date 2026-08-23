{ pkgs
, ...}:

{
  services.ollama = {
    enable = true;
    host = "0.0.0.0";
    port = 11434;
    openFirewall = true;

    loadModels = [
      "deepseek-r1:1.5b"
    ];
  };

  services.open-webui = {
    enable = true;
    host = "0.0.0.0";
    port = 8080;
    openFirewall = true;

    environment = {
      WEBUI_AUTH = "False";
    };    
  };
}
