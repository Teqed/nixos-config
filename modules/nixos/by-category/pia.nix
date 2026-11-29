{
  config,
  lib,
  options,
  pkgs,
  ...
}:
let
  cfg = config.teq.nixos.pia;
  ca = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/pia-foss/manual-connections/645377e87238a52596c004f760d238e3faea68d1/ca.rsa.4096.crt";
    hash = "sha256-Mumx0UM+qXYU8qFMbjWOP1fAVwzJ9rLugSaZumlsZqs=";
  };
  configFile = "/var/lib/pia/wg0.conf";
  generate = pkgs.writeShellApplication {
    name = "pia-wg-config";
    runtimeInputs = with pkgs; [
      coreutils
      curl
      iputils
      jq
      wireguard-tools
    ];
    text = ''
      fallback() {
        if [ -s ${configFile} ]; then
          echo "$1; keeping the existing config" >&2
          exit 0
        fi
        echo "$1" >&2
        exit 1
      }
      quote() {
        local value=''${1//\\/\\\\}
        printf '"%s"' "''${value//\"/\\\"}"
      }

      user="" pass=""
      while IFS='=' read -r key value; do
        case "$key" in
          PIA_USER) user=$value ;;
          PIA_PASS) pass=$value ;;
        esac
      done < "$CREDENTIALS_DIRECTORY/credentials"
      if [ -z "$user" ] || [ -z "$pass" ]; then
        fallback "PIA_USER or PIA_PASS missing from the credentials"
      fi

      token=$(
        printf 'form-string = %s\nform-string = %s\n' "$(quote "username=$user")" "$(quote "password=$pass")" |
          curl -fsS --max-time 30 -K - https://www.privateinternetaccess.com/api/client/v2/token |
          jq -r '.token // empty'
      ) || fallback "PIA token request failed"
      [ -n "$token" ] || fallback "PIA returned no token"

      list=$(curl -fsS --max-time 30 https://serverlist.piaservers.net/vpninfo/servers/v6) ||
        fallback "PIA server list request failed"
      servers=$(jq -r --arg region ${lib.escapeShellArg cfg.region} \
        '.regions[] | select(.id == $region) | .servers.wg[]? | "\(.ip) \(.cn)"' <<< "''${list%%$'\n'*}") ||
        fallback "PIA server list is not valid JSON"

      ip="" cn=""
      while read -r candidate name; do
        if ping -c 1 -W 2 "$candidate" > /dev/null 2>&1; then
          ip=$candidate cn=$name
          break
        fi
      done <<< "$servers"
      [ -n "$ip" ] || fallback "no WireGuard server in ${cfg.region} answers"

      private=$(wg genkey)
      reply=$(
        printf 'data-urlencode = %s\ndata-urlencode = %s\n' "$(quote "pt=$token")" "$(quote "pubkey=$(wg pubkey <<< "$private")")" |
          curl -fsS --max-time 30 -G -K - --connect-to "$cn::$ip:" --cacert ${ca} "https://$cn:1337/addKey"
      ) || fallback "addKey on $cn failed"
      [ "$(jq -r .status <<< "$reply")" = OK ] || fallback "addKey on $cn refused: $reply"

      umask 077
      temporary=$(mktemp ${configFile}.XXXXXX)
      jq -r --arg private "$private" '
        "[Interface]",
        "Address = \(.peer_ip)",
        "PrivateKey = \($private)",
        "DNS = \(.dns_servers[0])",
        "",
        "[Peer]",
        "PersistentKeepalive = 25",
        "PublicKey = \(.server_key)",
        "AllowedIPs = 0.0.0.0/0",
        "Endpoint = \(.server_ip):\(.server_port)"
      ' <<< "$reply" > "$temporary"
      mv "$temporary" ${configFile}
      echo "registered with $cn ($ip)"
    '';
  };
in
{
  options.teq.nixos.pia = {
    enable = lib.mkEnableOption "a PIA WireGuard config generated before each start of a VPN namespace";
    region = lib.mkOption {
      type = lib.types.str;
      default = "ca_toronto";
      description = "Region id from serverlist.piaservers.net.";
    };
    namespace = lib.mkOption {
      type = lib.types.str;
      default = "wg";
      description = "VPN-Confinement namespace that uses the generated config.";
    };
  };

  config = lib.mkIf cfg.enable (
    {
      assertions = [
        {
          assertion = options ? age && options ? vpnNamespaces;
          message = "teq.nixos.pia needs agenix and VPN-Confinement.";
        }
      ];
      systemd.services.pia-wg-config = {
        description = "Register a WireGuard key with PIA and write ${configFile}";
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        before = [ "${cfg.namespace}.service" ];
        requiredBy = [ "${cfg.namespace}.service" ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe generate;
          LoadCredential = "credentials:${config.age.secrets.pia-credentials.path}";
          StateDirectory = "pia";
          StateDirectoryMode = "0700";
        };
      };
    }
    // lib.optionalAttrs (options ? age) {
      age.secrets.pia-credentials.file = ../../../secrets/pia-credentials.age;
    }
    // lib.optionalAttrs (options ? vpnNamespaces) {
      vpnNamespaces.${cfg.namespace}.wireguardConfigFile = configFile;
    }
  );
}
