{
  config,
  pkgs,
  agenix,
  ...
}:

let
  # The first terminal attaches to the session "main" (or creates it); any
  # further terminal gets a session of its own instead of mirroring main,
  # which goes away when that terminal is closed.
  tmuxStart = pkgs.writeShellScript "alacritty-tmux" ''
    tmux=${config.programs.tmux.package}/bin/tmux
    if ! $tmux has-session -t main 2>/dev/null; then
      exec $tmux new-session -s main
    elif [ "$($tmux display-message -p -t main '#{session_attached}')" = 0 ]; then
      exec $tmux attach-session -t main
    else
      exec $tmux new-session \; set-option destroy-unattached on
    fi
  '';

  # cbox: start the claude-box VM if needed, wait for SSH (5 x 3 s), then
  # straight into its nix-shell
  cbox = pkgs.writeShellScriptBin "cbox" ''
    virsh() { ${pkgs.libvirt}/bin/virsh -c qemu:///system "$@"; }

    virsh start claude-box >/dev/null 2>&1 || true   # already running is fine

    for i in 1 2 3 4 5; do
      ip=$(virsh domifaddr claude-box | ${pkgs.gawk}/bin/awk '/ipv4/ { sub(/\/.*/, "", $4); print $4 }')
      if [ -n "$ip" ] && timeout 3 ${pkgs.bash}/bin/bash -c "</dev/tcp/$ip/22" 2>/dev/null; then
        # login shell, so ~/.profile puts Nix on the PATH
        exec ${pkgs.openssh}/bin/ssh -t "claude@$ip" "sh -lc 'cd ~/claude-box && exec nix-shell'"
      fi
      echo "waiting for claude-box ($i/5) ..."
      sleep 3
    done

    echo "claude-box doesn't answer on SSH; is it running? virsh -c qemu:///system list --all" >&2
    exit 1
  '';
in
{
  # agenix from the flake input, same version as on the hosts
  home.packages = [
    agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
    cbox
  ];

  programs.zoxide.enable = true; # Smarter 'cd'
  programs.bat.enable = true; # Modern 'cat'
  programs.fd.enable = true; # Modern 'find'
  programs.ripgrep.enable = true; # Modern 'grep'

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    config.global.hide_env_diff = true; # no long list of variables on every cd
  };

  programs.starship = {
    # Modern prompt
    enable = true;
    enableZshIntegration = true;
    settings = {
      add_newline = false;
      format = "$directory$git_branch$git_status$character";
    };
  };

  programs.fzf = {
    # Fuzzy finder
    enable = true;
    enableZshIntegration = true;
    # pressing Ctrl+T adds live 'bat' preview pane on the right
    fileWidgetOptions = [
      "--preview 'bat --color=always --style=numbers --line-range :500 {}'"
    ];
  };

  programs.eza = {
    # Modern 'ls'
    enable = true;
    icons = "auto";
    git = true;
  };

  home.sessionVariables = {
    # Environment Variables
    PAGER = "bat";
    MANPAGER = "sh -c 'col -bx | bat -l man -p'";
    FLAKE = "${config.home.homeDirectory}/nixos-config";
  };

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    autocd = true;

    history = {
      size = 100000;
      save = 100000;
      ignoreDups = true;
      share = true;
      ignoreSpace = true;
    };

    shellAliases = {
      vage = "EDITOR=nano agenix -i ~/.ssh/id_ed25519_agenix -e";
      cat = "bat";
      find = "fd";
      grep = "rg";
      ls = "eza";
      ll = "eza -lh";
      la = "eza -lah";
      tree = "eza --tree";
      nrs = "sudo nixos-rebuild switch --flake $FLAKE";
      nrt = "sudo nixos-rebuild test --flake $FLAKE";
      #server
      hrs = "nixos-rebuild switch --flake $FLAKE#nix-hs --target-host hs --sudo --ask-sudo-password";
      hrt = "nixos-rebuild test   --flake $FLAKE#nix-hs --target-host hs --sudo --ask-sudo-password";
      # claude-box VM
      cbox-stop = "virsh -c qemu:///system shutdown claude-box";
    };

    initContent = ''
      # Load the history search widgets
      autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
      zle -N up-line-or-beginning-search
      zle -N down-line-or-beginning-search

      # Bind both normal and application mode arrow keys for Alacritty
      bindkey '^[[A' up-line-or-beginning-search
      bindkey '^[OA' up-line-or-beginning-search
      bindkey '^[[B' down-line-or-beginning-search
      bindkey '^[OB' down-line-or-beginning-search

      # Ctrl + Left/Right arrow to jump whole words
      bindkey '^[[1;5D' backward-word
      bindkey '^[[1;5C' forward-word
    '';
  };

  programs.alacritty = {
    enable = true;
    settings = {
      # every Alacritty window starts in tmux (tmuxStart above);
      # `alacritty -e zsh` gives a plain shell
      terminal.shell.program = "${tmuxStart}";
      window = {
        opacity = 0.80;
        blur = true;
        padding = {
          x = 12;
          y = 12;
        };
        decorations = "None";
      };
      font = {
        normal = {
          family = "monospace";
          style = "Regular";
        };
      };
      keyboard = {
        bindings = [
          {
            key = "N";
            mods = "Alt";
            action = "SpawnNewInstance";
          }
        ];
      };
    };
  };
}
