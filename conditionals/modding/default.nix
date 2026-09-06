{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    blender
    blender-pdx
    blender-mcp
  ];
}
