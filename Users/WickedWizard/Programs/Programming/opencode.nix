{
  sources,
  pkgs,
  lib,
  ...
}:
{
  programs.nvfetcher.config.anthropic-skills = {
    fetch.git = "https://github.com/anthropics/skills.git";
    src.git = "https://github.com/anthropics/skills.git";
  };

  programs.opencode = {
    enable = true;
    extraPackages = with pkgs; [
      nodejs
      python3
    ];
    skills = lib.genAttrs [ "frontend-design" "skill-creator" ] (
      skill: "${sources.anthropic-skills.src}/skills/${skill}"
    );
  };
}
