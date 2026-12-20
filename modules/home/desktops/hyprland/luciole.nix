{ luciole, ... }:

# Luciole: Noctalia's file manager (was Thunar). Also the Open/Save dialog of
# other apps, through the portal in modules/nixos/desktops/hyprland.nix.
# Its colours come from Noctalia (the "luciole" template in noctalia.nix),
# which writes ~/.config/luciole/colors.toml; don't manage that file here.
#
# Settings go in programs.luciole.settings, like Noctalia's; keys:
# https://github.com/noctalia-dev/luciole/blob/main/docs/user/configuration.md
# As with Noctalia, changes made in its Settings window override these.
{
  imports = [ luciole.homeModules.default ];

  programs.luciole.enable = true;

  # Folders open in Luciole (Super+E, "show in folder", downloads, …)
  xdg.mimeApps.defaultApplications."inode/directory" = "dev.noctalia.luciole.desktop";
}
