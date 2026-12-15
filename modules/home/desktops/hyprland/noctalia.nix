{ noctalia, assets, ... }:

# Noctalia v5: bar, launcher, notifications, control center, OSD, lock screen,
# wallpaper, idle and polkit in one process. Replaces waybar, wofi, swaync,
# hyprlock, hypridle, hyprpaper and hyprpolkitagent.
#
# Started by Hyprland (exec-once in hyprland.nix), keybinds live there too.
# This file becomes ~/.config/noctalia/config.toml and is checked with
# `noctalia config validate` at build time, so a wrong key fails the rebuild.
#
# The Settings window writes to ~/.local/state/noctalia/settings.toml, which
# loads after this file and wins. To make a GUI change permanent, copy it
# here and remove it there; `noctalia config export full` shows everything.
{
  imports = [ noctalia.homeModules.default ];

  programs.noctalia = {
    enable = true;

    settings = {
      shell = {
        polkit_agent = true; # instead of hyprpolkitagent
      };

      theme = {
        mode = "dark";
        # Colors generated from the wallpaper. Try "builtin" with e.g.
        # builtin = "Gruvbox" for a fixed palette closer to theme.nix.
        source = "wallpaper";
      };

      wallpaper = {
        enabled = true;
        default.path = "${assets}/wallpaper.png";
      };

      # Same as waybar had: workspaces left, clock and the notification dot
      # in the middle, tray and quick settings right.
      bar.main = {
        start = [ "workspaces" ];
        center = [
          "clock"
          "notifications"
        ];
        end = [
          "media"
          "tray"
          "bluetooth"
          "volume"
          "control-center"
        ];
      };

      # As hypridle did: suspend after 30 minutes, locked on wake. Games and
      # video hold an idle inhibitor, which Noctalia respects.
      idle.behavior.suspend = {
        timeout = 1800; # seconds
        action = "lock_and_suspend";
      };
    };
  };
}
