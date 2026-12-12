{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.teq.nixos.ingress;
in
{
  options.teq.nixos.ingress = {
    enable = lib.mkEnableOption "the public Caddy front door";
    environmentFile = lib.mkOption {
      type = lib.types.path;
      description = "Environment file with CLOUDFLARE_API_TOKEN and the basic-auth credentials the sites use.";
    };
    echPublicName = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "ech.example.net";
      description = "Public name shown in place of each site name under Encrypted ClientHello.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.caddy = {
      enable = true;
      package = pkgs.caddy.withPlugins {
        plugins = [
          "github.com/caddy-dns/cloudflare@v0.2.4"
          "github.com/mholt/caddy-ratelimit@v0.1.0"
          "github.com/WeidiDeng/caddy-cloudflare-ip@v0.0.0-20231130002422-f53b62aa13cb"
        ];
        hash = "sha256-brKud7R2FnjcZ74fk6MURvqTpdGW6mY7CYsaPAcmkkI=";
      };
      inherit (cfg) environmentFile;
      globalConfig = ''
        key_type p384
        acme_dns cloudflare {env.CLOUDFLARE_API_TOKEN}
        dns cloudflare {env.CLOUDFLARE_API_TOKEN}
        order rate_limit before basic_auth
        servers {
          trusted_proxies cloudflare
          client_ip_headers CF-Connecting-IP
        }
      ''
      + lib.optionalString (cfg.echPublicName != null) ''
        ech ${cfg.echPublicName}
      '';
      extraConfig = ''
        (rate_limit_strict) {
          rate_limit {
            zone per_client {
              key {client_ip}
              events 100
              window 10s
            }
          }
        }
        (cache_media) {
          @media path_regexp media (?i)\.(png|jpe?g|webp|gif|svg|avif|ico|ogg|oga|mp3|wav|flac|m4a|webm|mp4|woff2?|ttf|otf)$
          header @media >Cache-Control "public, max-age=86400, stale-while-revalidate=604800"
        }
      '';
    };
    networking.firewall = {
      allowedTCPPorts = [
        80
        443
      ];
      allowedUDPPorts = [ 443 ];
    };
  };
}
