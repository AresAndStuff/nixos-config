{ noctalia, assets, ... }:

# Noctalia v5: bar, launcher, notifications, control center, OSD, lock screen,
# wallpaper, idle and polkit in one process. Login screen and file manager
# are its siblings: noctalia-greeter (nixos/desktops/hyprland.nix), luciole.nix. Replaces waybar, wofi, swaync,
# hyprlock, hypridle, hyprpaper and hyprpolkitagent.
#
# The layout follows the old setup, built from Noctalia's own options:
#   bar        flat full-width strip; workspaces as dots with a wide active
#              pill (GNOME style); date + notification dot in the middle;
#              tray and one "system" group on the right that opens the
#              control center (was waybar)
#   panels     control center drops down under the click (was swaync),
#              plain launcher in the middle of the screen (was wofi)
#   fonts      Inter bold in the bar, JetBrains Mono everywhere else
# Colours come from the wallpaper (theme below), not from theme.nix.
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

        # Copy wallpaper, colours and font to the login screen whenever they
        # change (no password: passwordless-sync-users in the NixOS module)
        greeter_sync.auto_sync = true;
        font_family = "JetBrainsMono Nerd Font"; # as swaync, wofi and hyprlock had

        panel = {
          # Control center as a dropdown under the bar button that opened it
          control_center_placement = "floating";
          open_near_click_control_center = true;
          # Launcher floats in the middle of the screen, like wofi
          launcher_placement = "floating";
          launcher_position = "center";
        };

        # wofi: one search field and a list of apps, nothing else
        launcher = {
          layout = "simple";
          categories = false;
        };
      };

      theme = {
        mode = "dark";
        # Colors generated from the wallpaper. For the old black bar, add
        # pure_black_dark = true; for a fixed palette use source = "builtin".
        source = "wallpaper";

        # Noctalia's colours for the rest of the family: Luciole reads
        # ~/.config/luciole/colors.toml, which this keeps up to date
        templates = {
          enable_builtin_templates = true;
          builtin_ids = [ "luciole" ];
        };
      };

      wallpaper = {
        enabled = true;
        default.path = "${assets}/wallpaper.png";
      };

      # ── Bar (was waybar) ───────────────────────────────────────────────
      bar.main = {
        position = "top";
        thickness = 32;
        # full width, flush with the screen edge, square corners, no shadow
        margin_ends = 0;
        margin_edge = 0;
        radius = 0;
        concave_edge_corners = false;
        shadow = false;
        background_opacity = 1.0;

        font_family = "Inter";
        font_weight = 700;

        start = [ "workspaces" ];
        center = [ "group:datetime" ];
        end = [
          "tray"
          "group:system"
        ];

        # The two pills from waybar. Transparent like before, the hovered
        # widget lights up; raise opacity (e.g. 1.0) for visible pills.
        capsule_group = [
          {
            id = "datetime";
            members = [
              "clock"
              "notifications"
            ];
            opacity = 0.0;
            widget_spacing = 8;
          }
          {
            id = "system";
            members = [
              "bluetooth"
              "volume"
              "control-center"
            ];
            opacity = 0.0;
            widget_spacing = 14;
          }
        ];
      };

      widget = {
        # GNOME's indicator: small dots, the active workspace a wide pill
        workspaces = {
          style = "regular";
          show_labels = false;
          pill_scale = 0.45;
          active_pill_size = 4.0;
          inactive_pill_size = 1.0;
          focused_color = "on_surface";
          occupied_color = "outline_variant";
          empty_color = "outline_variant";
        };

        clock = {
          format = "{:%b %d   %H:%M}";
          show_tooltip = false;
        };

        # Only there while something is unread (the dot next to the clock)
        notifications.hide_when_no_unread = true;

        # Only there while a device is connected
        bluetooth.hide_when_no_connected_device = true;

        volume.show_label = false; # icon only, scroll to change

        # The power icon at the far right, opens the control center
        control-center.glyph = "power";
      };

      # Quick settings like swaync had: Wi-Fi, Bluetooth, Do Not Disturb,
      # and the session menu (lock, suspend, restart, power off, log out)
      control_center.shortcuts = [
        { type = "wifi"; }
        { type = "bluetooth"; }
        { type = "notification"; }
        { type = "session"; }
      ];

      # ── Lock screen (was hyprlock) ─────────────────────────────────────
      lockscreen = {
        blur_intensity = 0.6;
        # hyprlock locked instantly; a short fade instead of the effect show
        transition = [ "fade" ];
        transition_duration = 300;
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
