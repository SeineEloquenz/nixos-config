{ pkgs, ...}:
{
  programs.texlive = {
    enable = true;
    extraTexPackages = with pkgs; [
      juso-motion-template
    ];
  };
}
