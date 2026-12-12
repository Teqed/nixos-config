_:
let
  modulesPerFile = {
    gui_amd = import ./by-category/gui/amd.nix;
    gui_audio = import ./by-category/gui/audio.nix;
    gui_fonts = import ./by-category/gui/fonts.nix;
    gui_programs = import ./by-category/gui/programs.nix;
    gui_steam = import ./by-category/gui/steam.nix;
    programs_development = import ./by-category/development.nix;
    programs_dictionary = import ./by-category/dictionary.nix;
    programs_fhs = import ./by-category/fhs.nix;
    programs_hardware = import ./by-category/hardware.nix;
    programs_media = import ./by-category/media.nix;
    programs_misc = import ./by-category/misc.nix;
    programs_networking = import ./by-category/networking.nix;
    programs_security = import ./by-category/security.nix;
    build_server = import ./by-category/build-server.nix;
    cache_pull = import ./by-category/cache-pull.nix;
    health = import ./by-category/health.nix;
    agent = import ./by-category/agent.nix;
    tailscale = import ./by-category/tailscale.nix;
    headscale = import ./by-category/headscale.nix;
    ingress = import ./by-category/ingress.nix;
    dns = import ./by-category/dns.nix;
    age = import ./by-category/age.nix;
    tranquil = import ./by-category/tranquil.nix;
    atlogin = import ./by-category/atlogin.nix;
    foundry_relay = import ./by-category/foundry-relay.nix;
    notify = import ./by-category/notify.nix;
    pia = import ./by-category/pia.nix;
    workarounds = import ./by-category/workarounds.nix;
    boot = import ./boot.nix;
    impermanence = import ./impermanence.nix;
    nixcfg = import ./nixcfg.nix;
  };
  default = { ... }: {
    imports = builtins.attrValues modulesPerFile;
  };
in
modulesPerFile // { inherit default; }
