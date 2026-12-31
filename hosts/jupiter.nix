{
  lib,
  modulesPath,
  pkgs,
  config,
  inputs,
  ...
}:
let
  currentStateVersion = "24.05";
  addr = config.teq.nixos.addresses;
  tailnetAddress = "100.64.0.4";
  apiDid = {
    "@context" = [
      "https://www.w3.org/ns/did/v1"
      "https://w3id.org/security/multikey/v1"
    ];
    id = "did:web:api.shatteredsky.net";
    verificationMethod = [
      {
        id = "did:web:api.shatteredsky.net#atproto";
        type = "Multikey";
        controller = "did:web:api.shatteredsky.net";
        publicKeyMultibase = "zDnaeeMziTrSvsWCZGef81WopE3fA7jqAgs3DCzA3NDj2utg9";
      }
    ];
    service = [
      {
        id = "#bsky_notif";
        type = "BskyNotificationService";
        serviceEndpoint = "https://api.shatteredsky.net";
      }
      {
        id = "#bsky_appview";
        type = "BskyAppView";
        serviceEndpoint = "https://api.shatteredsky.net";
      }
    ];
  };
  downloadUsers = [ "did:plc:ziw4csqx45stumkyfubudmpl" ];

  foundryUid = 999;
  glauxUid = 1501;
  noctuaeKey = lib.fileContents ../keys/noctuae/noctuae-ed25519.pub;
  glauxKey = lib.fileContents ../keys/glaux/joshpc-ed25519.pub;
  agentFoundries = [
    "jeimuzu"
    "noctuae"
  ];
  agentFoundryRules =
    name:
    let
      root = "/var/lib/nixos-containers/foundryvtt-${name}";
      uid = toString foundryUid;
    in
    map (p: "a+ ${root}${p} - - - - g:agents:--x") [
      ""
      "/var"
      "/var/lib"
      "/var/lib/foundryvtt"
    ]
    ++ [
      "A+ ${root}/var/lib/foundryvtt/Data - - - - g:agents:rwX,u:${uid}:rwX,d:g:agents:rwX,d:u:${uid}:rwX"
    ];

  mkFoundry =
    pkgs: attrs:
    (pkgs.callPackage "${inputs.foundryvtt}/pkgs/foundryvtt" { }).overrideAttrs (old: old // attrs);
in
{
  imports = [
    ./profiles/common.nix
    (modulesPath + "/installer/scan/not-detected.nix")
    (modulesPath + "/profiles/qemu-guest.nix")
  ];

  teq.nixos = {
    agent = {
      manageUnits = map (name: "container@foundryvtt-${name}.service") agentFoundries;
    };
    tranquil = {
      enable = true;
      hostname = "tran.quilling.dev";
      handleDomains = [ "shatteredsky.net" ];
      mail.fromAddress = "pds@shatteredsky.net";
    };
    dns = {
      siteAddress = addr.jupiter;
      names =
        lib.genAttrs
          [
            "files.shatteredsky.net"
            "about.shatteredsky.net"
            "openpgpkey.shatteredsky.net"
            "ntfy.shatteredsky.net"
            "spindle.shatteredsky.net"
            "plc-live.shatteredsky.net"
            "test-labeler-43512.shatteredsky.net"
            "joined-labeler.shatteredsky.net"
            "xn--oh8hv2c.shatteredsky.net"
            "xn--oh8h.shatteredsky.net"
            "xn--8r9a.shatteredsky.net"
            "xn--1ug3905pz5b.shatteredsky.net"
            "www.shatteredsky.net"
          ]
          (_: {
            proxied = true;
          })
        // {
          "ech.shatteredsky.net".address = addr.jupiter;
          "*.tran.quilling.dev".address = addr.jupiter;
          "albedo.shatteredsky.net".publish = false;
        };
    };
    ingress = {
      enable = true;
      environmentFile = config.age.secrets.caddy-env.path;
      echPublicName = "ech.shatteredsky.net";
    };
    headscale = {
      enable = true;
      domain = "hs.shatteredsky.net";
      extraRecords = [
        {
          name = "albedo.shatteredsky.net";
          type = "A";
          value = tailnetAddress;
        }
      ];
      policy = {
        groups."group:admin" = [ "https://ratlogin.shatteredsky.net/did:plc:ziw4csqx45stumkyfubudmpl@" ];
        tagOwners = lib.genAttrs [ "tag:server" "tag:ingress" "tag:exit" ] (_: [ "group:admin" ]);
        autoApprovers.exitNode = [
          "tag:exit"
          "group:admin"
        ];
        grants = [
          {
            src = [ "group:admin" ];
            dst = [
              "*"
              "autogroup:internet"
            ];
            ip = [ "*" ];
          }
          {
            src = [ "autogroup:tagged" ];
            dst = [
              "autogroup:tagged"
              "group:admin"
            ];
            ip = [ "*" ];
          }
        ];
        tests = [
          {
            src = "group:admin";
            accept = [
              "tag:server:22"
              "group:admin:22"
            ];
          }
          {
            src = "tag:ingress";
            accept = [
              "tag:server:443"
              "group:admin:5000"
            ];
          }
          {
            src = "tag:server";
            accept = [ "group:admin:22" ];
          }
        ];
      };
      oidc = {
        issuer = "https://ratlogin.shatteredsky.net";
        clientSecretPath = config.age.secrets.ratlogin-headscale.path;
        allowedGroups = [ "did:plc:ziw4csqx45stumkyfubudmpl" ];
        after = [ "ratlogin.service" ];
      };
    };
  };
  age.secrets = {
    jupiter-builder = {
      file = ../secrets/jupiter-builder.age;
      mode = "0400";
    };
    caddy-env.file = ../secrets/caddy-env.age;
    ratlogin-headscale = {
      file = ../secrets/ratlogin-headscale.age;
      group = "headscale";
      mode = "0440";
    };
  };
  nix = {
    distributedBuilds = true;
    settings.builders-use-substitutes = true;
    buildMachines = [
      {
        hostName = "thoughtful";
        systems = [ "x86_64-linux" ];
        protocol = "ssh-ng";
        sshUser = "nix-ssh";
        sshKey = config.age.secrets.jupiter-builder.path;
        maxJobs = 4;
        speedFactor = 4;
        supportedFeatures = [
          "big-parallel"
          "benchmark"
          "nixos-test"
        ];
      }
    ];
  };
  programs.ssh.knownHosts.thoughtful = {
    hostNames = [ "thoughtful" ];
    publicKey = lib.fileContents ../keys/hosts/thoughtful-ed25519.pub;
  };
  services = {
    smartd.enable = false;
    ratlogin = {
      enable = true;
      issuer = "https://ratlogin.shatteredsky.net";
      clientName = "Shattered Sky";
      trustProxyHeaders = true;
      clients = [
        {
          id = "headscale";
          secretFile = config.age.secrets.ratlogin-headscale.path;
          redirectUris = [ "https://hs.shatteredsky.net/oidc/callback" ];
        }
        {
          id = "downloads";
          redirectUris = [ "https://downloads.shatteredsky.net/oauth2/callback" ];
          allow = downloadUsers;
        }
      ];
    };
    oauth2-proxy = {
      enable = true;
      provider = "oidc";
      approvalPrompt = "auto";
      oidcIssuerUrl = "https://ratlogin.shatteredsky.net";
      clientID = "downloads";
      clientSecretFile = "/etc/ratlogin/clients/downloads";
      cookie.secretFile = "/var/lib/oauth2-proxy-cookie/secret";
      redirectURL = "https://downloads.shatteredsky.net/oauth2/callback";
      scope = "openid profile groups";
      email.domains = [ "*" ];
      upstream = [ "static://202" ];
      reverseProxy = true;
      trustedProxyIP = [ "127.0.0.1" ];
      setXauthrequest = true;
      extraConfig = {
        code-challenge-method = "S256";
        oidc-email-claim = "sub";
        insecure-oidc-allow-unverified-email = true;
        oidc-groups-claim = "groups";
        allowed-group = downloadUsers;
        skip-provider-button = true;
        provider-display-name = "Shattered Sky";
      };
    };
    caddy = {
      extraConfig = ''
        (dreamer_tls) {
          reverse_proxy https://dreamer {
            header_up Host {args[0]}
            transport http {
              tls_server_name {args[0]}
            }
          }
        }
        (media_headers) {
          encode gzip
          header {
            Strict-Transport-Security "max-age=31536000"
            X-Content-Type-Options nosniff
            X-Frame-Options DENY
            Referrer-Policy no-referrer-when-downgrade
          }
        }
      '';
      virtualHosts = {
        "ratlogin.shatteredsky.net".extraConfig = ''
          reverse_proxy 127.0.0.1:9411
        '';
        "srd.shatteredsky.net".extraConfig = ''
          reverse_proxy 127.0.0.1:3100
        '';
        "jupiter.shatteredsky.net".extraConfig = ''
          respond "jupiter"
        '';
        "foundry.shatteredsky.net".extraConfig = ''
          handle_path /jei* {
            redir https://foundry-jei.shatteredsky.net{uri} permanent
          }
          handle_path /noct* {
            redir https://foundry-noct.shatteredsky.net{uri} permanent
          }
          handle_path /spheres* {
            redir https://foundry-spheres.shatteredsky.net{uri} permanent
          }
          handle /krune* {
            import cache_media
            reverse_proxy dreamer:30004
          }
          handle /bloodlords* {
            import cache_media
            reverse_proxy dreamer:30003
          }
        '';
        "foundry-spheres.shatteredsky.net".extraConfig = ''
          import cache_media
          reverse_proxy 127.0.0.1:30000
        '';
        "foundry-noct.shatteredsky.net".extraConfig = ''
          import cache_media
          reverse_proxy 127.0.0.1:30001
        '';
        "foundry-jei.shatteredsky.net".extraConfig = ''
          import cache_media
          reverse_proxy 127.0.0.1:30002
        '';
        "fvtt-relay.shatteredsky.net".extraConfig = ''
          reverse_proxy thoughtful:3010
        '';
        "plex.shatteredsky.net".extraConfig = ''
          import media_headers
          reverse_proxy https://dreamer:32400 {
            transport http {
              tls_insecure_skip_verify
            }
          }
        '';
        "jellyfin.shatteredsky.net".extraConfig = ''
          import media_headers
          reverse_proxy dreamer:8096
        '';
        "cloud.shatteredsky.net".extraConfig = ''
          import dreamer_tls cloud.shatteredsky.net
        '';
        "files.shatteredsky.net".extraConfig = ''
          import rate_limit_strict
          basic_auth argon2id {
            {$FILES_USER} {$FILES_PASSWORD_HASH}
          }
          import dreamer_tls files.shatteredsky.net
        '';
        "downloads.shatteredsky.net".extraConfig = ''
          handle /oauth2/* {
            reverse_proxy 127.0.0.1:4180
          }
          handle {
            forward_auth 127.0.0.1:4180 {
              uri /oauth2/auth
              copy_headers X-Auth-Request-User
              @signin status 401
              handle_response @signin {
                rewrite * /oauth2/start
                reverse_proxy 127.0.0.1:4180 {
                  header_up X-Forwarded-Uri {http.request.orig_uri}
                }
              }
            }
            reverse_proxy https://dreamer {
              header_up Host files.shatteredsky.net
              transport http {
                tls_server_name files.shatteredsky.net
              }
            }
          }
        '';
        "about.shatteredsky.net".extraConfig = ''
          import dreamer_tls about.shatteredsky.net
        '';
        "openpgpkey.shatteredsky.net".extraConfig = ''
          import dreamer_tls openpgpkey.shatteredsky.net
        '';
        "www.shatteredsky.net".extraConfig = ''
          redir https://shatteredsky.net{uri} permanent
        '';
        "albedo.shatteredsky.net".extraConfig = ''
          @tailnet remote_ip 100.64.0.0/10 fd7a:115c:a1e0::/48
          handle @tailnet {
            reverse_proxy thoughtful:4317
          }
          respond 403
        '';
        "test-labeler-43512.shatteredsky.net" = {
          serverAliases = [ "joined-labeler.shatteredsky.net" ];
          extraConfig = ''
            reverse_proxy https://dreamer {
              header_up Host test-labeler-43512.shatteredsky.net
              header_up True-Client-IP {client_ip}
              transport http {
                tls_server_name test-labeler-43512.shatteredsky.net
              }
            }
          '';
        };
        "api.shatteredsky.net".extraConfig = ''
          header Access-Control-Expose-Headers "Link,atproto-accept-labelers,atproto-proxy,authorization"
          @preflight method OPTIONS
          handle @preflight {
            header {
              Access-Control-Allow-Headers "Content-Type,atproto-accept-labelers,atproto-proxy,authorization"
              Access-Control-Allow-Methods "GET, POST, PUT, PATCH, DELETE"
              Access-Control-Max-Age 3600
            }
            respond 204
          }
          handle /.well-known/atproto-did {
            respond "did:web:api.shatteredsky.net"
          }
          handle /.well-known/did.json {
            header Content-Type application/json
            respond `${builtins.toJSON apiDid}`
          }
          handle {
            reverse_proxy thoughtful:6000
          }
        '';
        "thoughtful.binarycache.shatteredsky.net".extraConfig = ''
          reverse_proxy thoughtful:5000
        '';
        "ntfy.shatteredsky.net".extraConfig = ''
          reverse_proxy thoughtful:2586
        '';
        "spindle.shatteredsky.net".extraConfig = ''
          reverse_proxy thoughtful:6555
        '';
        "plc-live.shatteredsky.net".extraConfig = ''
          reverse_proxy thoughtful:5115
        '';
        "xn--oh8hv2c.shatteredsky.net" = {
          serverAliases = [
            "xn--oh8h.shatteredsky.net"
            "xn--8r9a.shatteredsky.net"
            "xn--1ug3905pz5b.shatteredsky.net"
          ];
          extraConfig = ''
            respond "😶‍🌫"
          '';
        };
      };
    };
    postgresql = {
      enable = true;
      ensureDatabases = [ "wiki-js" ];
      ensureUsers = [
        {
          name = "wiki-js";
          ensureDBOwnership = true;
        }
      ];
    };
    wiki-js = {
      enable = true;
      package = pkgs.wiki-js;
      settings = {
        bindIP = "127.0.0.1";
        port = 3100;
        offline = true;
        db = {
          db = "wiki-js";
          host = "/run/postgresql";
          type = "postgres";
          user = "wiki-js";
        };
      };
    };
    openssh = {
      enable = true;
      settings.AllowUsers = [
        "noctuae"
        "glaux"
      ];
    };
  };
  networking = {
    hostName = "jupiter";
    useDHCP = lib.mkDefault true;
    firewall.allowedTCPPorts = [
      80
      443
    ];
  };
  systemd = {
    tmpfiles.rules = [
      "a+ /var/lib/nixos-containers - - - - g:agents:--x"
    ]
    ++ lib.concatMap agentFoundryRules agentFoundries;
    services.wiki-js = {
      requires = [ "postgresql.service" ];
      after = [ "postgresql.service" ];
    };
    slices."user-${toString glauxUid}".sliceConfig = {
      CPUWeight = config.teq.nixos.agent.slice.cpuWeight;
      MemoryHigh = config.teq.nixos.agent.slice.memoryHigh;
      MemoryMax = config.teq.nixos.agent.slice.memoryMax;
      IOWeight = config.teq.nixos.agent.slice.ioWeight;
      TasksMax = config.teq.nixos.agent.slice.tasksMax;
    };
  };

  systemd.services.oauth2-proxy-cookie-secret = {
    before = [ "oauth2-proxy.service" ];
    requiredBy = [ "oauth2-proxy.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      StateDirectory = "oauth2-proxy-cookie";
      StateDirectoryMode = "0700";
      UMask = "0077";
    };
    script = ''
      [ -s "$STATE_DIRECTORY/secret" ] || ${lib.getExe pkgs.openssl} rand -hex 16 > "$STATE_DIRECTORY/secret"
    '';
  };
  systemd.services.oauth2-proxy = {
    after = [ "ratlogin.service" ];
    wants = [ "ratlogin.service" ];
  };

  containers = {
    foundryvtt-spheres = {
      autoStart = true;
      config = { pkgs, ... }: {
        system.stateVersion = currentStateVersion;
        nixpkgs.config.allowUnfree = true;
        imports = [ inputs.foundryvtt.nixosModules.foundryvtt ];
        services.foundryvtt = {
          enable = true;
          hostName = "foundry-spheres.shatteredsky.net";
          minifyStaticFiles = true;

          proxyPort = 443;
          proxySSL = true;
          upnp = false;
          package = mkFoundry pkgs {
            majorVersion = "11";
            releaseType = "stable";
          };
        };
      };
    };
    foundryvtt-noctuae = {
      autoStart = true;
      config = { pkgs, ... }: {
        system.stateVersion = currentStateVersion;
        nixpkgs.config.allowUnfree = true;
        imports = [ inputs.foundryvtt.nixosModules.foundryvtt ];
        services.foundryvtt = {
          enable = true;
          hostName = "foundry-noct.shatteredsky.net";
          world = "test";
          minifyStaticFiles = true;
          port = 30001;
          proxyPort = 443;
          proxySSL = true;
          upnp = false;
          package = mkFoundry pkgs {
            majorVersion = "13";
            releaseType = "stable";
          };
        };
      };
    };
    foundryvtt-jeimuzu = {
      autoStart = true;
      config = { pkgs, ... }: {
        system.stateVersion = currentStateVersion;
        nixpkgs.config.allowUnfree = true;
        imports = [ inputs.foundryvtt.nixosModules.foundryvtt ];
        services.foundryvtt = {
          enable = true;
          hostName = "foundry-jei.shatteredsky.net";
          world = "krune";
          minifyStaticFiles = true;
          port = 30002;
          proxyPort = 443;
          proxySSL = true;
          upnp = false;
          package = mkFoundry pkgs {
            majorVersion = "13";
            releaseType = "stable";
          };
        };
      };
    };
  };

  users.users = lib.mkMerge (
    [
      { root.initialHashedPassword = "$2b$05$2ckfv7WhD4dCuDK9DZi1MuDT6lOLJI9xDVZEAze2/sjw0lODXYCh6"; }
    ]
    ++ lib.forEach config.userinfo.users (u: {
      "${u}".initialHashedPassword = "$2b$05$2ckfv7WhD4dCuDK9DZi1MuDT6lOLJI9xDVZEAze2/sjw0lODXYCh6";
    })
    ++ [
      {
        noctuae = {
          isNormalUser = true;
          description = "Noctuae";
          extraGroups = [ "agents" ] ++ config.teq.nixos.agent.extraGroups;
          openssh.authorizedKeys.keys = [ noctuaeKey ];
        };
        glaux = {
          isNormalUser = true;
          uid = glauxUid;
          group = "agents";
          inherit (config.teq.nixos.agent) extraGroups;
          home = "/var/lib/glaux";
          homeMode = "750";
          createHome = true;
          description = "Noctuae's agent";
          shell = pkgs.bashInteractive;
          hashedPassword = "!";
          linger = true;
          openssh.authorizedKeys.keys = [
            "no-agent-forwarding,no-X11-forwarding ${glauxKey}"
            noctuaeKey
          ];
        };
      }
    ]
  );
  nixpkgs = {
    config.allowUnsupportedSystem = true;
    hostPlatform = lib.mkForce "aarch64-linux";
  };
  boot = {
    loader = {
      grub = {
        enable = true;
        device = "nodev";
        efiSupport = true;
        efiInstallAsRemovable = true;
        configurationLimit = 1;
      };
      efi = {
        canTouchEfiVariables = false;
        efiSysMountPoint = "/boot/efi";
      };
    };
    initrd = {
      availableKernelModules = [
        "xhci_pci"
        "virtio_scsi"
      ];
    };
  };
  environment.systemPackages = map lib.lowPrio [
    pkgs.curl
    pkgs.gitMinimal
  ];
  zramSwap.enable = true;
  system.stateVersion = currentStateVersion;
  documentation.man.cache.enable = false;
  system.extraDependencies =
    let
      versions = builtins.fromJSON (
        builtins.readFile "${inputs.foundryvtt}/pkgs/foundryvtt/versions.json"
      );
      zip =
        v:
        pkgs.requireFile {
          name = "FoundryVTT${lib.optionalString (lib.versionAtLeast v "13.338") "-Linux"}-${v}.zip";
          inherit (versions.${v}) hash;
          url = "https://foundryvtt.com";
        };
    in
    map zip [
      "11.315"
      "12.343"
      "13.351"
    ];
  disko.devices = {
    disk = {
      main = {
        type = "disk";
        device = "/dev/sda";
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              priority = 1;
              name = "ESP";
              start = "1M";
              end = "128M";
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot/efi";
                mountOptions = [ "umask=0077" ];
              };
            };
            root = {
              size = "100%";
              content = {
                type = "btrfs";
                extraArgs = [ "-f" ];
                subvolumes = {
                  "/@" = {
                    mountOptions = [ "compress=zstd" ];
                    mountpoint = "/";
                  };
                  "/@home" = {
                    mountOptions = [ "compress=zstd" ];
                    mountpoint = "/home";
                  };
                  "/@nix" = {
                    mountOptions = [
                      "compress=zstd"
                      "noatime"
                    ];
                    mountpoint = "/nix";
                  };
                };
              };
            };
          };
        };
      };
    };
  };
}
