{
  pkgs,
  nixosConfigurations,
}:
let
  inherit (pkgs) lib;
  zone = import ./zones.nix;
  inherit (zone) zones;

  owned =
    owner: names:
    lib.mapAttrs (_: name: name // { inherit owner; }) (
      lib.filterAttrs (_: name: name.publish or true) names
    );
  sources =
    lib.mapAttrsToList (host: system: owned host system.config.teq.nixos.dns.names) nixosConfigurations
    ++ [ (owned "dns/zones.nix" zone.names) ];
  claim =
    acc: name: value:
    if acc ? ${name} then
      throw "dns: ${name} is published by both ${acc.${name}.owner} and ${value.owner}"
    else
      acc // { ${name} = value; };
  names = lib.foldl (acc: lib.foldlAttrs claim acc) { } sources;

  workerClaims = lib.filter (name: names ? ${name}) zone.workers;

  zoneOf =
    name:
    lib.findFirst (
      z: name == z || lib.hasSuffix ".${z}" name
    ) (throw "dns: ${name} is outside the managed zones") zones;
  relative =
    record:
    let
      z = zoneOf record.name;
    in
    record
    // {
      zone = z;
      name = if record.name == z then "@" else lib.removeSuffix ".${z}" record.name;
    };

  addressRecords = lib.concatLists (
    lib.mapAttrsToList (
      name: entry:
      let
        proxied = entry.proxied or false;
      in
      lib.optional ((entry.address.ipv4 or null) != null) {
        inherit name proxied;
        type = "A";
        target = entry.address.ipv4;
      }
      ++ lib.optional ((entry.address.secret or null) != null) {
        inherit name proxied;
        type = "A";
        inherit (entry.address) secret;
      }
      ++ lib.optional ((entry.address.ipv6 or null) != null) {
        inherit name proxied;
        type = "AAAA";
        target = entry.address.ipv6;
      }
    ) names
  );

  secretNames = lib.unique (lib.concatMap (r: lib.optional (r ? secret) r.secret) addressRecords);
  placeholders = pkgs.writeText "secrets.json" (
    builtins.toJSON (lib.genAttrs secretNames (_: "192.0.2.1"))
  );

  records = pkgs.writeText "records.json" (
    builtins.toJSON {
      inherit zones;
      records = map relative (addressRecords ++ zone.records);
    }
  );
in
if workerClaims != [ ] then
  throw "dns: ${lib.concatStringsSep ", " workerClaims} belong to Cloudflare Workers"
else
  pkgs.runCommand "dns" { } ''
    mkdir $out
    cp ${./dnsconfig.js} $out/dnsconfig.js
    cp ${records} $out/records.json
    cp ${placeholders} $out/secrets.json
  ''
