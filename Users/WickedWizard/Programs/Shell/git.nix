{
  config,
  config',
  pkgs,
  lib,
  ...
}:
let
  signFile =
    (pkgs.writeText "signingkey-${config.home.username}" config'.git.secrets.signing.key).outPath;
in
{
  programs.git = {
    enable = true;
    settings = {
      user.email = config'.git.email;
      user.name = config'.git.username;
      core = {
        autocrlf = "input";
      };
      gpg = {
        ssh.allowedSignersFile = signFile;
      };
      user.signingkey = config'.git.secrets.signing.key;
    };
    signing.signByDefault = lib.mkIf (config'.git.secrets.signing ? key) true;
    signing.key = null;
    signing.format = "ssh";
  };

  systemd.user.tmpfiles.rules =
    lib.optional (config'.git.secrets.authentication ? pkeyfile)
      "C+ ${config.home.homeDirectory}/.ssh/config 0600 - - - ${pkgs.writeText "${config.home.username}-ssh-config" ''
        Host github.com
          IdentityFile ${config'.git.secrets.authentication.pkeyfile}
      ''}";
}
