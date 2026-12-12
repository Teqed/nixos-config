{
  config,
  options,
  lib,
  ...
}:
let
  root = lib.optionalString config.teq.nixos.impermanence.enable "/persist";
in
{
  config = lib.optionalAttrs (options ? age) {
    age.identityPaths = [
      "${root}/etc/age/host-pq.key"
      "${root}/etc/ssh/ssh_host_ed25519_key"
    ];
  };
}
