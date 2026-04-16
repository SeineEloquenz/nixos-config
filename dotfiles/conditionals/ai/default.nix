{ pkgs, ...}:

{
  services.ollama = {
    enable = true;
    package = pkgs.ollama-vulkan;

    syncModels = true;
    loadModels = [
      "qwen3.5:9b"
    ];
  };
}
