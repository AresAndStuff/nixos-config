{
  config,
  lib,
  pkgs,
  theme,
  ...
}:

# Noctalia's colours for the other apps ("templates"). Whenever the palette
# changes (new wallpaper, light/dark), Noctalia rewrites one small file per
# app, and the app's own config includes that file.
#
# Noctalia's own scripts would add those includes by editing the app's
# config, but Home Manager keeps those files read-only. So every include is
# added here instead, and the scripts find it already there and change
# nothing. Desktop only: the laptop (GNOME) keeps its look.
#
#   built-in   Luciole, Alacritty, btop, GTK 3/4, Qt, Hyprland borders
#   community  bat, eza, Zathura, Obsidian, GNOME Text Editor,
#              Prism Launcher, VSCodium, Ungoogled Chromium
#   own        tmux, fzf pickers, rmpc, LibreWolf's window (below)
#
# Plain terminal programs (starship, git, fzf's Ctrl+T, …) use the
# terminal's colours, so they follow through the Alacritty template.
let
  home = config.home.homeDirectory;
  cfgDir = config.xdg.configHome;
  librewolfChrome = ".librewolf/${config.programs.librewolf.profiles.default.path}/chrome";
  obsidianVault = "${home}/${config.programs.obsidian.vaults.notes.target}";

  # Template syntax: {{ colors.<role>.default.hex }}, roles as in Noctalia's
  # palette (primary, surface, on_surface, outline, …)
  c = role: "{{ colors.${role}.default.hex }}";

  # ── own templates ──────────────────────────────────────────────────────

  # tmux: only the colours, the layout stays in tmux.nix
  tmuxTemplate = pkgs.writeText "tmux-noctalia.conf" ''
    # Written by Noctalia (noctalia-apps.nix): colours for tmux.nix's layout
    set -g status-style "bg=default,fg=${c "on_surface_variant"}"
    set -g status-left " #[fg=${c "primary"}]#{?client_prefix,●,○} #S  "
    set -g window-status-format " #[fg=${c "outline"}]#I #W "
    set -g window-status-current-format " #[fg=${c "primary"},bold]#I #W "
    set -g pane-border-style "fg=${c "outline_variant"}"
    set -g pane-active-border-style "fg=${c "primary"}"
    set -g message-style "bg=${c "surface_container"},fg=${c "on_surface"}"
    set -g mode-style "bg=${c "surface_container_high"},fg=${c "on_surface"}"
    set -g copy-mode-match-style "bg=${c "primary"},fg=${c "on_primary"}"
  '';

  # fzf --color value for tmux-sessionizer and rmpc-discover (theme.nix
  # reads it, with the old colours as fallback)
  fzfTemplate = pkgs.writeText "fzf-noctalia-colors" (
    lib.concatStringsSep "," [
      "bg:${c "terminal_background"}"
      "fg:${c "on_surface"}"
      "hl:${c "primary"}"
      "header:${c "on_surface_variant"}"
      "bg+:${c "surface_container_high"}"
      "fg+:${c "on_surface"}"
      "marker:${c "primary"}"
    ]
  );

  # LibreWolf's window (userChrome) and new-tab background; librewolf.nix
  # uses these variables, with the old colours as fallback
  librewolfTemplate = pkgs.writeText "librewolf-noctalia.css" ''
    /* Written by Noctalia (noctalia-apps.nix) */
    :root {
      --noctalia-bg: ${c "surface"};
      --noctalia-fg: ${c "on_surface"};
    }
  '';

  # Obsidian: the community snippet sets the finished accent colours, but
  # Obsidian derives most accent shades (toggles, checkboxes, highlights)
  # from three numbers it keeps on <body>. This sets those from Noctalia's
  # primary colour; !important beats an accent picked in Obsidian's settings.
  obsidianAccentTemplate = pkgs.writeText "obsidian-noctalia-accent.css" ''
    /* Written by Noctalia (noctalia-apps.nix) */
    body.theme-dark {
      --accent-h: {{ colors.primary.default.hue }} !important;
      --accent-s: {{ colors.primary.default.saturation }}% !important;
      --accent-l: {{ colors.primary.default.lightness }}% !important;
    }
    body.theme-light {
      --accent-h: {{ colors.primary.light.hue }} !important;
      --accent-s: {{ colors.primary.light.saturation }}% !important;
      --accent-l: {{ colors.primary.light.lightness }}% !important;
    }
  '';

  # rmpc: its theme from rmpc.nix (themes/nix.ron), with theme.nix's colours
  # swapped for Noctalia's. Built from Home Manager's copy so the layout and
  # icons stay in one place.
  rmpcTheme = config.xdg.configFile."rmpc/themes/nix.ron".text or null;
  rmpcTemplate = pkgs.writeText "rmpc-noctalia.ron" (
    builtins.replaceStrings
      [
        theme.bg
        theme.text
        theme.surface
        theme.surfaceAlt
        theme.subtext
        theme.muted
        theme.accent
      ]
      [
        (c "terminal_background")
        (c "on_surface")
        (c "surface_container")
        (c "outline_variant")
        (c "on_surface_variant")
        (c "outline")
        (c "primary")
      ]
      rmpcTheme
  );

  # Qt apps (Anki, VLC, Prism Launcher, …): qt5ct/qt6ct with Noctalia's
  # colour file. Fusion is the Qt style that follows the colours fully.
  qtctConf =
    version: fontSpec:
    lib.generators.toINI { } {
      Appearance = {
        color_scheme_path = "${cfgDir}/${version}/colors/noctalia.conf";
        custom_palette = true;
        icon_theme = "Papirus-Dark";
        style = "Fusion";
        standard_dialogs = "xdgdesktopportal"; # Open/Save through Luciole
      };
      Fonts = {
        general = ''"Inter,${fontSpec}"'';
        fixed = ''"JetBrainsMono Nerd Font,${fontSpec}"'';
      };
    };
in
{
  programs.noctalia.settings.theme.templates = {
    enable_builtin_templates = true;
    builtin_ids = [
      "luciole"
      "alacritty"
      "btop"
      "gtk3"
      "gtk4"
      "qt"
      "hyprland"
    ];

    # Downloaded from api.noctalia.dev on first use
    enable_community_templates = true;
    community_ids = [
      "bat"
      "eza"
      "zathura"
      "obsidian"
      "gnome-text-editor"
      "prismlauncher" # once: Settings -> Appearance -> Theme "Matugen"
      "vscode" # once: install the "NoctaliaTheme" extension and select it
      "ungoogled-chromium" # once: chrome://extensions -> Load unpacked (path in its log line)
    ];

    user = {
      tmux = {
        input_path = "${tmuxTemplate}";
        output_path = "$XDG_CONFIG_HOME/tmux/noctalia.conf";
        post_hook = ''tmux source-file -q "$HOME/.config/tmux/noctalia.conf" 2>/dev/null || true'';
      };
      fzf = {
        input_path = "${fzfTemplate}";
        output_path = "$XDG_CONFIG_HOME/fzf/noctalia-colors";
      };
      librewolf = {
        input_path = "${librewolfTemplate}";
        output_path = "${home}/${librewolfChrome}/noctalia.css";
      };
      obsidian-accent = {
        input_path = "${obsidianAccentTemplate}";
        output_path = "${obsidianVault}/.obsidian/snippets/noctalia-accent.css";
      };
    }
    # only where rmpc is set up (modules/home/music)
    // lib.optionalAttrs (rmpcTheme != null) {
      rmpc = {
        input_path = "${rmpcTemplate}";
        output_path = "$XDG_CONFIG_HOME/rmpc/themes/noctalia.ron";
      };
    };
  };

  # ── where each app picks its file up ───────────────────────────────────

  # Alacritty (and with it every terminal program)
  programs.alacritty.settings.general.import = [ "~/.config/alacritty/themes/noctalia.toml" ];

  # GTK 3/4 apps. Home Manager writes gtk.css because of the GTK theme in
  # gtk.nix, so the import goes in there.
  gtk.gtk3.extraCss = ''@import url("file://${cfgDir}/gtk-3.0/noctalia.css");'';
  gtk.gtk4.extraCss = ''@import url("file://${cfgDir}/gtk-4.0/noctalia.css");'';

  # Qt apps (QT_QPA_PLATFORMTHEME=qt5ct, set in nixos/desktops/hyprland.nix;
  # Qt 6 apps read qt6ct under that name too)
  xdg.configFile."qt5ct/qt5ct.conf".text = qtctConf "qt5ct" "10,-1,5,50,0,0,0,0,0";
  xdg.configFile."qt6ct/qt6ct.conf".text = qtctConf "qt6ct" "10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";

  # Hyprland window borders
  wayland.windowManager.hyprland.extraConfig = lib.mkAfter ''
    source = ~/.config/hypr/noctalia.conf
  '';

  # tmux: after the layout in tmux.nix, so these colours win
  programs.tmux.extraConfig = lib.mkAfter ''
    source-file -q ~/.config/tmux/noctalia.conf
  '';

  # Zathura reads noctaliarc next to its zathurarc
  programs.zathura.extraConfig = "include noctaliarc";

  # Obsidian: Noctalia writes the snippet into the vault, this switches it on
  programs.obsidian.vaults.notes.settings.appearance.enabledCssSnippets = [
    "noctalia"
    "noctalia-accent" # own template above
  ];

  # LibreWolf: the import has to come first in the file
  programs.librewolf.profiles.default.userChrome = lib.mkBefore ''@import url("noctalia.css");'';
  programs.librewolf.profiles.default.userContent = lib.mkBefore ''@import url("noctalia.css");'';

  # GNOME Text Editor: Noctalia's syntax colours
  dconf.settings."org/gnome/TextEditor" = {
    style-scheme = "noctalia";
    style-variant = "dark";
  };
}
