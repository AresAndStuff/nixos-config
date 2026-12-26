{ pkgs, theme, ... }:

let
  # Alt+` shows this in a floating popup; any key closes it.
  # Keep it in step with the bindings below.
  cheatsheet = pkgs.writeText "tmux-keys.txt" ''

        tmux-Tasten (Alt, ohne Prefix)

        Fenster   Alt+t              neues Fenster
                  Alt+w              Pane schließen
                  Alt+PgUp / PgDn    vorheriges / nächstes Fenster
                  Alt+,              Fenster umbenennen

        Panes     Alt+v / Alt+s      teilen: nebeneinander / untereinander
                  Alt+Pfeile         Pane wechseln
                  Alt+Shift+Pfeile   Größe ändern
                  Alt+z              maximieren (Tab zeigt 󰊓)

        Sessions  Alt+Space          Session-/Fensterbaum
                  Alt+d              detach

        Kopieren  Alt+[              Copy-Mode (oder hochscrollen)
                  Ctrl+v             markieren, nochmal: Zeile <-> Block
                  Ctrl+c             in die Zwischenablage
                  Esc                Copy-Mode verlassen

        Prefix    Ctrl+Space, dann z. B. ? für alle tmux-Tasten

        beliebige Taste schließt
  '';
in
{
  programs.tmux = {
    enable = true;

    prefix = "C-Space"; # C-b is backward-char in zsh; C-Space is free
    baseIndex = 1; # windows start at 1
    escapeTime = 0; # kill the 500ms lag after Esc
    historyLimit = 50000; # default 2000 is nothing
    keyMode = "vi";
    mouse = true;
    terminal = "tmux-256color";
    newSession = true; # `tmux` / `tmux attach` always lands somewhere

    plugins = with pkgs.tmuxPlugins; [
      {
        plugin = resurrect;
        extraConfig = ''
          set -g @resurrect-capture-pane-contents 'on'
        '';
      }
      {
        plugin = continuum;
        extraConfig = ''
          set -g @continuum-restore 'on'
          set -g @continuum-save-interval '10'
        '';
      }
    ];

    extraConfig = ''
      # ── behaviour ──────────────────────────────────────────────────
      set -g status-position top
      set -g renumber-windows on        # no holes after closing a window
      set -g detach-on-destroy off      # last window gone -> next session
      set -g set-clipboard on           # OSC52, also works over ssh
      set -g allow-passthrough on
      set -g focus-events on
      set -as terminal-features ",alacritty:RGB"
      setw -g automatic-rename on
      setw -g automatic-rename-format "#{b:pane_current_path}"

      # ── look ───────────────────────────────────────────────────────
      # bg=default keeps alacritty's opacity/blur showing through
      set -g status-style "bg=default,fg=${theme.subtext}"
      set -g status-left " #[fg=${theme.accent}]#{?client_prefix,●,○} #S  "
      set -g status-left-length 30
      set -g status-right ""
      set -g window-status-separator ""
      # 󰊓 after the name while a pane is zoomed (Alt+z)
      set -g window-status-format " #[fg=${theme.muted}]#I #W#{?window_zoomed_flag, 󰊓,} "
      set -g window-status-current-format " #[fg=${theme.accent},bold]#I #W#{?window_zoomed_flag, 󰊓,} "
      set -g pane-border-style "fg=${theme.surfaceAlt}"
      set -g pane-active-border-style "fg=${theme.accent}"
      set -g message-style "bg=${theme.surface},fg=${theme.text}"
      set -g mode-style "bg=${theme.surfaceAlt},fg=${theme.text}"
      set -g copy-mode-match-style "bg=${theme.accent},fg=${theme.bg}"

      # ── windows (Alt, no prefix) ───────────────────────────────────
      bind-key -n M-t new-window -c "#{pane_current_path}"
      bind-key -n M-w kill-pane              # last pane closes the window
      bind-key -n M-PPage previous-window    # Alt+PgUp
      bind-key -n M-NPage next-window        # Alt+PgDn
      bind-key -n M-, command-prompt -I "#W" "rename-window '%%'"

      # ── panes: arrows like Super+arrows in Hyprland ────────────────
      bind-key -n M-v split-window -h -c "#{pane_current_path}"
      bind-key -n M-s split-window -v -c "#{pane_current_path}"
      bind-key -n M-Left  select-pane -L
      bind-key -n M-Down  select-pane -D
      bind-key -n M-Up    select-pane -U
      bind-key -n M-Right select-pane -R
      bind-key -n M-S-Left  resize-pane -L 5
      bind-key -n M-S-Down  resize-pane -D 5
      bind-key -n M-S-Up    resize-pane -U 5
      bind-key -n M-S-Right resize-pane -R 5
      bind-key -n M-z resize-pane -Z         # zoom; the tab shows 󰊓 meanwhile

      # ── help ───────────────────────────────────────────────────────
      bind-key -n M-` display-popup -E -w 64 -h 34 -T " Tasten " \
        "${pkgs.bash}/bin/bash -c 'cat ${cheatsheet}; read -rsn1'"

      # ── sessions ───────────────────────────────────────────────────
      bind-key -n M-Space choose-tree -Zs
      bind-key -n M-d detach-client

      # ── copy mode ──────────────────────────────────────────────────
      # Alt+[ (or scroll up) enters it. Ctrl+v starts a selection, pressing
      # it again switches between line and block selection; Ctrl+c copies, Esc
      # leaves. Dragging with the mouse only selects, Ctrl+c copies.
      bind-key -n M-[ copy-mode
      unbind -T copy-mode-vi v
      bind-key -T copy-mode-vi C-v if-shell -F "#{selection_present}" \
        "send-keys -X rectangle-toggle" "send-keys -X begin-selection"
      bind-key -T copy-mode-vi C-c \
        send-keys -X copy-pipe-and-cancel "${pkgs.wl-clipboard}/bin/wl-copy"
      bind-key -T copy-mode-vi Escape send-keys -X cancel
      unbind -T copy-mode-vi MouseDragEnd1Pane

      # ── mouse ──────────────────────────────────────────────────────
      # wheel scrolling is tmux's default since 3.1, only the right-click
      # menus need killing
      unbind -n MouseDown3Pane
      unbind -n MouseDown3Status
      unbind -n MouseDown3StatusLeft
    '';
  };
}
