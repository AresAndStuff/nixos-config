{ pkgs, ... }:

let
  playpause = pkgs.writeShellApplication {
    name = "playpause";
    runtimeInputs = with pkgs; [
      coreutils
      playerctl
      util-linux
    ];
    text = builtins.readFile ./scripts/playpause.sh;
  };

  # Noctalia's IPC (noctalia.nix)
  noctalia = cmd: "noctalia msg ${cmd}";

  # Bar, panels, notifications and OSD, for the layer rules below
  noctaliaLayers = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$";
in
{
  wayland.windowManager.hyprland = {
    enable = true;
    xwayland.enable = true;
    systemd.enable = false;
    configType = "hyprlang";

    settings = {
      exec-once = [
        "uwsm app -- noctalia"
        "${pkgs.kdePackages.kwallet-pam}/libexec/pam_kwallet_init"
      ];

      xwayland = {
        force_zero_scaling = true;
      };

      general = {
        gaps_in = 3;
        gaps_out = 5;
        allow_tearing = true;
      };

      dwindle = {
        preserve_split = true;
      };

      decoration = {
        active_opacity = 1.0;
        inactive_opacity = 0.8; # 0.0 to 1.0
      };

      input = {
        kb_layout = "us";
        kb_variant = "altgr-intl"; # umlauts on AltGr, see workstation/default.nix
        follow_mouse = 1;
      };

      bind = [
        "SUPER, T, exec, alacritty"
        "SUPER, Space, exec, ${noctalia "panel-toggle launcher"}"
        "SUPER, A, exec, ${noctalia "panel-toggle control-center"}"
        "SUPER SHIFT, V, exec, ${noctalia "panel-toggle clipboard"}"
        "SUPER, W, exec, ${noctalia "panel-toggle wallpaper"}"
        "SUPER, Escape, exec, ${noctalia "panel-toggle session"}"
        "SUPER, comma, exec, ${noctalia "settings-toggle"}"
        "SUPER, Q, killactive,"
        "SUPER, F, togglefloating,"
        "SUPER, M, exec, uwsm stop"
        "SUPER SHIFT, M, exec, hyprctl reload && hyprctl output remove sunshine"
        "SUPER, V, layoutmsg, togglesplit"
        "SUPER, L, exec, ${noctalia "session lock"}"
        "SUPER, E, exec, luciole"

        "SUPER, left, movefocus, l"
        "SUPER, right, movefocus, r"
        "SUPER, up, movefocus, u"
        "SUPER, down, movefocus, d"
        "SUPER, Z, fullscreen, 1" # maximize, bar stays; tertiary border meanwhile

        "SUPER, 1, workspace, 1"
        "SUPER, 2, workspace, 2"
        "SUPER, 3, workspace, 3"
        "SUPER, 4, workspace, 4"
        "SUPER, 5, workspace, 5"

        "SUPER SHIFT, 1, movetoworkspace, 1"
        "SUPER SHIFT, 2, movetoworkspace, 2"
        "SUPER SHIFT, 3, movetoworkspace, 3"
        "SUPER SHIFT, 4, movetoworkspace, 4"
        "SUPER SHIFT, 5, movetoworkspace, 5"

        "SUPER, Tab, cyclenext,"
        "SUPER, Tab, bringactivetotop,"

        # Window switcher: hold Alt, tap Tab
        "ALT, Tab, exec, ${noctalia "window-switcher hold"}"
        "ALT SHIFT, Tab, exec, ${noctalia "window-switcher hold reverse"}"

        "SUPER, S, exec, grim -g \"$(slurp)\" - | tee ~/Pictures/Screenshots/$(date +%F_%H-%M-%S).png | wl-copy && notify-send 'Region captured' -t 1000"
        "SUPER SHIFT, S, exec, grim - | tee ~/Pictures/Screenshots/$(date +%F_%H-%M-%S).png | wl-copy && notify-send 'Screen captured' -t 1000"
      ];

      # Super+Shift+arrows resize, like Alt+Shift+arrows for tmux panes
      binde = [
        "SUPER SHIFT, left, resizeactive, -40 0"
        "SUPER SHIFT, right, resizeactive, 40 0"
        "SUPER SHIFT, up, resizeactive, 0 -40"
        "SUPER SHIFT, down, resizeactive, 0 40"
      ];

      bindm = [
        "SUPER, mouse:272, movewindow"
        "SUPER, mouse:273, resizewindow"
      ];

      # through Noctalia, so the volume OSD shows
      bindel = [
        ", XF86AudioRaiseVolume, exec, ${noctalia "volume-up"}"
        ", XF86AudioLowerVolume, exec, ${noctalia "volume-down"}"
      ];

      bindl = [
        ", XF86AudioMute, exec, ${playpause}/bin/playpause"
        ", XF86AudioPlay, exec, ${pkgs.playerctl}/bin/playerctl -p mpd play-pause"
        ", XF86AudioNext, exec, ${pkgs.playerctl}/bin/playerctl -p mpd next"
        ", XF86AudioPrev, exec, ${pkgs.playerctl}/bin/playerctl -p mpd previous"
      ];
    };

    extraConfig = ''
      windowrule = match:class ^(steam)$, match:title ^$, stay_focused on
      windowrule = match:class ^(steam_app_\d+)$, no_blur on

      # Noctalia animates its own surfaces; Hyprland's layer animations on
      # top of that make panels tear when reopened while closing
      layerrule = match:namespace ${noctaliaLayers}, no_anim on
      layerrule = match:namespace ${noctaliaLayers}, blur on, blur_popups on, ignore_alpha 0.5
      windowrule = match:class ^(dev\.noctalia\.Noctalia)$, float on
    '';
  };

  # grim saves screenshots here and fails if the folder is missing
  home.file."Pictures/Screenshots/.keep".text = "";
}
