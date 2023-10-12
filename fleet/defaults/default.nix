{ config, pkgs, ... }:

{
  imports = [
    ./logging.nix
    ./nix.nix
  ];

  i18n.defaultLocale = "en_US.UTF-8";

  console.keyMap = "de";

  security.sudo.wheelNeedsPassword = false;

  users.users.alexa = {
    isNormalUser = true;
    description = "alexa";
    openssh.authorizedKeys.keys = [
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCzloMPPwrWcLT3XyC65U5lSFNDJBsPQmukb67FgJjvCo+NXuuLfZ5tQd3EMiSTTFFvWkZ+awI+9+uDBhUyRy91aglmmDycZ1DzMVwPzDGO8QGg7d0NvK1mZaeFRjyvNOGy4L9xbsl9L2FLiGHIP0ddazxqp2xjzMYqOO2n8vPVicGWrftfLV5IAg3bnC9xMxAhiBjX1MUHcPy9qZAuLz3aAPBskWXLU3A7wsVMZAAHAGuqS8MgVxPcIDyvFoelBSkLX4vY2W0taU6SZxcbBlxNlq2fCz5MFDYsmtlXs5JE7q3FQ1ssAikSe1mB+trTnUuWVT1rOpUQch6ncGHG9ccyKoXmZEijYQ3xMuGtjeZ2N6V3JeqMHJ/r9045zE8qf5YDh5ptAYtSJP/FwTRH4+rFG3wWnMmV5VojRt+kxaNlhpIfkdU63rlmCWU46KXVitrPNTKkd50OtkRySvcTqXsT1eTlu0PQePet869hNDlKI+gDCdA1DNNxBVygk3OkQHPhDU+vxCH+b3PTamicS6jX+sdAWM8pKwTCHCLq0FVYXw6tikTHSuQLMrdjHeE6hHE949emATsFyMMsWemfUGNCaodhkQxTt+l/LckcVWyn6OKqwFD6FtDr9XdI0LoJf7BVG+RkUsNoPBRZFc5FvaQ4Sj7IVURaimosV2fkeB60LQ== alexa"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGHS8K7sWZiuwXDgrz1ffa+pOoZQ4Is3bjpJNl4t1Gas guests"
    ];
    extraGroups = [ "wheel" ];
  };

  programs.htop.enable = true;
  programs.htop.settings = {
    show_program_path = false;
  };

  services.openssh.enable = true;
  services.fail2ban.enable = true;

  networking.firewall.enable = true;
}
