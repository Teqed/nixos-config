{
  pkgs,
  lib,
  config,
  inputs,
  osConfig ? null,
  ...
}:
let
  agentEnabled = osConfig != null && (osConfig.teq.nixos.agent.enable or false);
  desktop = osConfig != null && (osConfig.teq.nixos.gui.enable or false);
  allowedSigners = pkgs.writeText "allowed-signers" (
    lib.concatMapStrings (key: "* namespaces=\"git\" ${key}\n") (
      lib.filter (lib.hasPrefix "ssh-") (
        map lib.fileContents (lib.filesystem.listFilesRecursive ../../../keys/teq)
      )
    )
  );
in
{
  config = lib.mkMerge [
    (lib.mkIf config.teq.home-manager.enable {
      home.packages = lib.optionals (desktop && !agentEnabled) [ pkgs.llm-agents.claude-code ];
      programs.gh.enable = lib.mkDefault true;
    })
    (lib.mkIf config.teq.home-manager.cli {
      home.packages = with pkgs; [
        lazygit
        jujutsu
        jjui
        lazyjj
        just
        tokei
        scc
        ast-grep
        inputs.tg.packages.${pkgs.stdenv.hostPlatform.system}.tg
      ];
      xdg.configFile."git/ignore".force = true;
      programs = {
        jq.enable = lib.mkDefault true;
        git = {
          enable = lib.mkDefault true;

          signing.format = null;
          ignores = [
            "AGENTS.md"
            "CLAUDE.md"
            ".agents/"
            ".claude/"
            ".albedo/"
            "*.pem"
            "*.key"
            "*.p12"
            "*.pfx"
            "*.jks"
            "*.keystore"
            "id_rsa*"
            "id_ed25519*"
            "id_ecdsa*"
            "id_mldsa*"
            ".netrc"
            ".env"
            ".env.*"
            "!.env.example"
            ".direnv/"
            "result"
            "result-*"
            ".tmp/"
            ".DS_Store"
            "Thumbs.db"
            "*~"
            "*.swp"
            ".idea/"
          ];
          settings = {
            init = {
              defaultBranch = lib.mkDefault "main";
            };
            gpg.ssh.allowedSignersFile = lib.mkDefault "${allowedSigners}";
            url = {
              "https://github.com/" = {
                insteadOf = lib.mkDefault [
                  "gh:"
                  "github:"
                ];
              };
              "https://tangled.org/" = {
                insteadOf = lib.mkDefault [
                  "t:"
                  "to:"
                  "tangled:"
                ];
              };
            };
          };
        };
      };
    })
    (lib.mkIf config.teq.home-manager.dev {
      home.packages = with pkgs; [
        grpcurl
        goaccess
      ];
    })
  ];
}
