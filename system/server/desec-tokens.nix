{ lib, ... }:
let
  inherit (lib) mkOption types;
in
{
  options.infra.desecTokens = mkOption {
    description = "deSEC tokens infra issues for this host, keyed by purpose.";
    default = { };
    type = types.attrsOf (types.submodule {
      options = {
        records = mkOption {
          description = "Records the token may write, keyed by a stable identifier that names its tofu policy.";
          type = types.attrsOf (types.submodule {
            options = {
              name = mkOption { type = types.str; };
              type = mkOption { type = types.str; };
            };
          });
        };

        secret = {
          file = mkOption {
            description = "Path under secrets/ that infra secrets writes the token to.";
            type = types.str;
          };

          format = mkOption {
            description = "env writes DESEC_TOKEN=<token>, raw writes the bare token.";
            type = types.enum [ "env" "raw" ];
          };
        };
      };
    });
  };
}
