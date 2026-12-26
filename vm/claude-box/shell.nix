# Claude Code inside the claude-box VM (Alpine + Nix). Nothing from the host
# is mounted in the VM; code gets in by `git clone` or scp.
#
#   nix-shell          then: claude
#
# nixpkgs is pinned, so the shell stays the same until you bump it:
#   git ls-remote https://github.com/NixOS/nixpkgs refs/heads/nixos-unstable
#   nix-prefetch-url --unpack https://github.com/NixOS/nixpkgs/archive/<rev>.tar.gz
{
  pkgs ? import (fetchTarball {
    # nixos-unstable, 2026-12-23
    url = "https://github.com/NixOS/nixpkgs/archive/23bf3288d87fd6d46b0f2ef6e7050b770839f5d6.tar.gz";
    sha256 = "0cggrqwjrvj94v1wdg914z9qcs055ikcm8wygdiv11gxyrvbh59p";
  }) {
    config.allowUnfree = true; # Claude Code is unfree
  },
}:

pkgs.mkShell {
  packages = with pkgs; [
    claude-code
    git
    ripgrep
    fd
    nodejs
    python3
  ];

  # Updates come from bumping the pin above, not from Claude Code itself
  DISABLE_AUTOUPDATER = "1";

  shellHook = ''
    echo "claude-box: run 'claude'. Work in ~/projects; the host's files are not here."
  '';
}
