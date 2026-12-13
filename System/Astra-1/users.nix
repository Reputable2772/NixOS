{
  config,
  config',
  inputs,
  pkgs,
  lib,
  lib',
  sources,
  ...
}:
{
  users.mutableUsers = false;
  secretspec.config.profiles.${config.networking.hostName} = {
    ROOT_PASSWORD.description = "Hashed Password for root user";
    ASTRA_1_PASSWORD.description = "Hashed Password for ${config.networking.hostName} user";
  };

  users.users.root.hashedPasswordFile =
    config.secretspec.secrets.profiles.${config.networking.hostName}.ROOT_PASSWORD.plainPath;
  users.users.${config.networking.hostName} = {
    isNormalUser = true;
    home = "/home/${config.networking.hostName}";
    # Description of all users should container their folder name.
    description = "${config.networking.hostName}";
    # Fixes https://github.com/GPUOpen-Drivers/AMDVLK/issues/310
    extraGroups = [
      "wheel"
      "networkmanager"
      "input"
      "video"
      "render"

      # Needed for virtualisation, Misc/virtualisation.nix
      "kvm"
      "libvirtd"
    ];
    # shell = pkgs.zsh;
    hashedPasswordFile =
      config.secretspec.secrets.profiles.${config.networking.hostName}.ASTRA_1_PASSWORD.plainPath;
    linger = true;
    openssh.authorizedKeys.keys = [ config'.users.${config.networking.hostName}.secrets.ssh.key ];
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = lib.mkForce false;
    startAsUserService = true;
    backupFileExtension = "backup.backup.backup";
    backupCommand = "${pkgs.trash-cli}/bin/trash";
    verbose = true;
    sharedModules = [ ../../Modules/Home-Manager ];
    users = {
      ${config.networking.hostName} = {
        imports = [
          ../../Users/Astra-1/home.nix
          {
            home.stateVersion = "26.05";
            _module.args.config' = config'.users.${config.networking.hostName};
          }
        ];
      };
    };

    extraSpecialArgs = {
      inherit inputs lib' sources;
    };
  };

  imports = [
    inputs.home-manager.nixosModules.home-manager
  ];
}
