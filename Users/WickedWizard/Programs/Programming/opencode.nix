{ pkgs, ... }: {
  programs.opencode = {
    enable = true;
    extraPackages = with pkgs; [
      nodejs_22
    ];
  };
}
