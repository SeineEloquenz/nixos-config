{ pkgs, ...}:

{
  services.ollama = {
    enable = true;
    package = pkgs.ollama-vulkan;

    syncModels = true;
    loadModels = [
      "qwen2.5-coder:14b"
    ];
  };
}
