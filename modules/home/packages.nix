{ pkgs, nixpkgs-unstable, ... }:

let
  # only for packages 26.05 doesn't have yet
  unstable = nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
in
{
  home.packages =
    (with pkgs; [
      vscodium
      fastfetch
      discord
      libreoffice
      anki
      ungoogled-chromium
      pdfarranger
      scrcpy
      android-tools
      nixfmt
      nixfmt-tree
    ])
    ++ (with unstable; [
      cadcraft
      photocraft
      wordcraft
      deckcraft
    ]);
}
