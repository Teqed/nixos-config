{
  config,
  options,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.teq.nixos.tailscale;
  authSecret = ../../../secrets/tailscale-${config.networking.hostName}.age;
  prefFlags = [
    "--accept-routes=${lib.boolToString cfg.acceptRoutes}"
    "--advertise-exit-node=${lib.boolToString cfg.exitNode}"
    "--operator=${cfg.operator}"
  ];
  routing =
    if cfg.exitNode && cfg.acceptRoutes then
      "both"
    else if cfg.exitNode then
      "server"
    else if cfg.acceptRoutes then
      "client"
    else
      "none";
  check = pkgs.writeShellApplication {
    name = "check-tailscale";
    runtimeInputs = [
      config.services.tailscale.package
      pkgs.jq
      pkgs.coreutils
    ];
    text = ''
      status=$(tailscale status --json --peers=false) || { echo "tailscaled not answering"; exit 2; }
      state=$(jq -r .BackendState <<<"$status")
      [ "$state" = Running ] || { echo "state $state"; exit 2; }
      control=$(tailscale debug prefs | jq -r .ControlURL)
      [ "$control" = ${lib.escapeShellArg cfg.loginServer} ] || { echo "enrolled with $control, declared ${cfg.loginServer}"; exit 1; }
      expiry=$(jq -r '.Self.KeyExpiry // empty' <<<"$status")
      if [ -z "$expiry" ]; then
        echo "running on $control, key does not expire"
        exit 0
      fi
      days=$(( ($(date -d "$expiry" +%s) - $(date +%s)) / 86400 ))
      echo "running on $control, key expires in $days days|key_days=$days;30;7"
      if [ "$days" -lt 7 ]; then exit 2; elif [ "$days" -lt 30 ]; then exit 1; fi
    '';
  };
in
{
  options.teq.nixos.tailscale = {
    loginServer = lib.mkOption {
      type = lib.types.str;
      default = "https://headscale.shatteredsky.net";
      description = "Headscale control server every host enrolls with.";
    };
    acceptRoutes = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Use subnet routes advertised by other nodes.";
    };
    exitNode = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Offer this host as an exit node.";
    };
    operator = lib.mkOption {
      type = lib.types.str;
      default = "teq";
      description = "Local user allowed to run tailscale commands without root.";
    };
  };

  config = lib.mkIf config.teq.nixos.enable (
    lib.mkMerge [
      {
        services.tailscale = {
          useRoutingFeatures = routing;
          extraUpFlags = [
            "--reset"
            "--login-server=${cfg.loginServer}"
          ]
          ++ prefFlags;
          extraSetFlags = prefFlags;
        };
        teq.nixos.health.checks."net.tailscale".command = [ (lib.getExe check) ];
      }
      (lib.optionalAttrs (options ? age) (
        lib.mkIf (builtins.pathExists authSecret) {
          age.secrets.tailscale-auth = {
            file = authSecret;
            mode = "0400";
          };
          services.tailscale.authKeyFile = config.age.secrets.tailscale-auth.path;
        }
      ))
    ]
  );
}
