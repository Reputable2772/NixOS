let
  libinput = import ./libinput.nix;
  # rtl8821ce = import ./rtl8821ce.nix;
  prismlauncher = import ./prismlauncher.nix;
in
[
  libinput
  # rtl8821ce
  prismlauncher
]
