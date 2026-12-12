{
  config,
  lib,
  ...
}:
let
  cfg = config.teq.nixos.dns;
  address = lib.types.submodule {
    options = {
      ipv4 = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
      };
      ipv6 = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
      };
      secret = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Key in secrets/dns-addresses.age holding the IPv4 address.";
      };
    };
  };
  inZone = name: lib.any (zone: name == zone || lib.hasSuffix ".${zone}" name) cfg.zones;
  siteNames = lib.filter (name: inZone name && !lib.hasInfix "*" name) (
    lib.concatLists (
      lib.mapAttrsToList (name: site: [ name ] ++ site.serverAliases) config.services.caddy.virtualHosts
    )
  );
in
{
  options.teq.nixos = {
    addresses = lib.mkOption {
      type = lib.types.attrsOf address;
      default = (import ../../../dns/zones.nix).addresses;
      description = "Public addresses of the fleet, by name.";
    };
    dns = {
      zones = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = (import ../../../dns/zones.nix).zones;
        description = "DNS zones managed from this repository.";
      };
      siteAddress = lib.mkOption {
        type = lib.types.nullOr address;
        default = null;
        description = "Address published for every Caddy site of this host within the managed zones.";
      };
      names = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              address = lib.mkOption { type = address; };
              proxied = lib.mkOption {
                type = lib.types.bool;
                default = false;
              };
              publish = lib.mkOption {
                type = lib.types.bool;
                default = true;
                description = "Publish this name in the managed zone.";
              };
            };
          }
        );
        default = { };
        description = "Names this host publishes, with their address and Cloudflare proxying.";
      };
    };
  };

  config.teq.nixos.dns.names = lib.mkIf (cfg.siteAddress != null) (
    lib.genAttrs siteNames (_: {
      address = lib.mkDefault cfg.siteAddress;
    })
  );
}
