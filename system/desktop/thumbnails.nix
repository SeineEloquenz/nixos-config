{ pkgs, ... }:

{
  environment.pathsToLink = [
    "share/thumbnailers"
  ];


  environment.systemPackages = [
    pkgs.ffmpeg-headless
    pkgs.ffmpegthumbnailer
  ];
}
