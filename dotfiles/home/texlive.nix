{ pkgs, ...}:
{
  programs.texlive = {
    enable = true;
    extraPackages = tpkgs: {
      inherit (tpkgs) scheme-full;
      juso-motion-template.pkgs = [ pkgs.juso-motion-template ];
    };
  };
}
