{ pkgs, ...}:

{
  services.ollama = {
    enable = true;
    package = pkgs.ollama-rocm;

    environmentVariables = {
      OLLAMA_CONTEXT_LENGTH = "128000";
    };

    syncModels = true;
    loadModels = [
      "qwen3.5:9b"
      "gemma4:26b"
    ];
  };
}
