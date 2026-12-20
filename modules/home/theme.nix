{ lib, ... }:

let
  # fzf --color value, for the tmux-sessionizer and rmpc-discover pickers
  fzfColors = lib.concatStringsSep "," [
    "bg:${colors.bg}"
    "fg:${colors.text}"
    "hl:${colors.accent}"
    "header:${colors.subtext}"
    "bg+:${colors.surface}"
    "fg+:${colors.text}"
    "marker:${colors.accent}"
  ];

  colors = {
    bg = "#1a1a1a";
    surface = "#222222";
    surfaceAlt = "#2c2c2c";
    text = "#dddddd";
    subtext = "#999999";
    muted = "#555555";
    accent = "#a89984";
    red = "#ff5555";
    green = "#89b482";
  };
in
{
  _module.args = {
    theme = colors // {
      font = "JetBrainsMono Nerd Font";
      withAlpha = color: aa: "rgba(${lib.removePrefix "#" color}${aa})";

      inherit fzfColors;
      # The same, read when the picker starts: Noctalia's colours on the
      # desktop (noctalia-apps.nix writes the file), fzfColors elsewhere
      fzfColorsRuntime = ''$(cat "$HOME/.config/fzf/noctalia-colors" 2>/dev/null || echo '${fzfColors}')'';
    };
  };
}
