let
  key = file: builtins.head (builtins.split "\n" (builtins.readFile file));
  systems = {
    thoughtful = key ../keys/hosts/thoughtful-ed25519.pub;
    bubblegum = key ../keys/hosts/bubblegum-ed25519.pub;
    jupiter = key ../keys/hosts/jupiter-ed25519.pub;
  };

  users = {
    teq = key ../keys/teq/thoughtful-ed25519.pub;
  };

  pq = {
    teq = key ../keys/teq/thoughtful-age-pq.pub;
    jupiter = key ../keys/hosts/jupiter-age-pq.pub;
    thoughtful = key ../keys/hosts/thoughtful-age-pq.pub;
    bubblegum = key ../keys/hosts/bubblegum-age-pq.pub;
  };

  allUsers = builtins.attrValues users;
  allSystems = builtins.attrValues systems;
in
{
  "wg0.age".publicKeys = allUsers ++ [ systems.thoughtful ];
  "pia-credentials.age".publicKeys = allUsers ++ [ systems.thoughtful ];
  "gh.age".publicKeys = allUsers ++ allSystems;
  "washing-machien.age".publicKeys = allUsers ++ [ systems.thoughtful ];
  "gh-agent.age".publicKeys = allUsers ++ allSystems;
  "tailscale-auth.age".publicKeys = allUsers ++ allSystems;
  "tailscale-thoughtful.age".publicKeys = [
    pq.teq
    pq.thoughtful
  ];
  "tailscale-bubblegum.age".publicKeys = [
    pq.teq
    pq.bubblegum
  ];
  "tailscale-jupiter.age".publicKeys = [
    pq.teq
    pq.jupiter
  ];
  "cloudflare-ro.age".publicKeys = allUsers;
  "cloudflare-dns.age".publicKeys = allUsers ++ [ systems.jupiter ];
  "caddy-env.age".publicKeys = [
    pq.teq
    pq.jupiter
  ];
  "dnscontrol.age".publicKeys = [ pq.teq ];
  "dns-addresses.age".publicKeys = [ pq.teq ];
  "tranquil-env.age".publicKeys = allUsers ++ [ systems.jupiter ];
  "ratlogin-headscale.age".publicKeys = allUsers ++ [ systems.jupiter ];
  "jupiter-builder.age".publicKeys = allUsers ++ [ systems.jupiter ];
}
