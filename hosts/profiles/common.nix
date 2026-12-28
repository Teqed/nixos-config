{
  lib,
  config,
  pkgs,
  ...
}:
let
  userinfo.users = [ "teq" ];
  userinfo.service_users = [ "media" ];
  inherit (lib) mkDefault mkForce;
  teqAuthorizedKeys = lib.filter (lib.hasPrefix "ssh-") (
    map lib.fileContents (lib.filesystem.listFilesRecursive ../../keys/teq)
  );
in
{
  options = {
    userinfo = {
      users = lib.mkOption {
        type = with lib.types; listOf str;
        default = userinfo.users;
        description = "List of users to create.";
      };
      service_users = lib.mkOption {
        type = with lib.types; listOf str;
        default = userinfo.service_users;
        description = "List of service users to create.";
      };
    };
  };
  config = {
    teq.nixos.enable = true;
    programs.fish.enable = true;

    home-manager = {
      users.teq.teq.home-manager.enable = true;
      backupFileExtension = "backup-hm";
      useGlobalPkgs = lib.mkDefault true;
      useUserPackages = lib.mkDefault true;
    };
    users.users = lib.mkMerge (
      [
        {
          root.openssh.authorizedKeys.keys = mkForce [
            (lib.fileContents ../../keys/teq/thoughtful-ed25519.pub)
          ];
          teq = {
            isNormalUser = mkForce true;
            description = mkForce "Teq";
            shell = pkgs.fish;
            extraGroups = [
              "networkmanager"
              "wheel"
              "audio"
              "docker"
              "input"
              "dialout"
            ];
            openssh.authorizedKeys.keys = teqAuthorizedKeys;
          };
        }
      ]
      ++ lib.forEach config.userinfo.users (u: {
        "${u}" = {
          isNormalUser = mkDefault true;
          description = mkDefault u;
          extraGroups = mkDefault [
            "networkmanager"
            "wheel"
            "audio"
            "docker"
          ];
        };
      })
      ++ lib.forEach config.userinfo.service_users (u: {
        "${u}" = {
          isSystemUser = mkDefault true;
          description = mkDefault u;
          group = mkDefault u;
          createHome = mkForce true;
          homeMode = mkForce "775";
          home = mkForce "/home/${u}";
        };
      })
    );
    users.groups = lib.mkMerge (
      lib.forEach config.userinfo.service_users (u: {
        "${u}" = {
          members = mkDefault [ u ];
        };
      })
    );
  };
}
