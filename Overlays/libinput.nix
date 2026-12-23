# Hotfix for palm detection issue,
# waiting for NixOS/nixpkgs#603775 to be merged
# to nixos-unstable
final: prev: {
  libinput = prev.libinput.overrideAttrs (finalAttrs: {
    version = "1.33.1";
    src = final.fetchFromGitLab {
      domain = "gitlab.freedesktop.org";
      owner = "libinput";
      repo = "libinput";
      tag = finalAttrs.version;
      hash = "sha256-LwAxnx+/nnWavsEXnmYxHkxHukm/wvupmS5enK2ShaA=";
    };
  });
}
