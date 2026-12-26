{
  pkgs,
  luciole,
  noctalia-greeter,
  ...
}:

let
  luciolePkg = luciole.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  imports = [ noctalia-greeter.nixosModules.default ];

  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };

  # Run Electron/Chromium apps natively on Wayland
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  services.xserver.enable = true;
  services.xserver.excludePackages = [ pkgs.xterm ];
  services.udisks2.enable = true;
  services.upower.enable = true; # battery levels of Bluetooth devices in Noctalia

  # ── Login screen: Noctalia Greeter on greetd (was SDDM) ─────────────────
  # Colours, wallpaper and font come from Noctalia: it syncs them to the
  # greeter whenever they change (shell.greeter_sync in noctalia.nix).
  # Session names for session.default: `noctalia-greeter sessions`.
  services.displayManager.noctalia-greeter = {
    enable = true;
    # the sync from Noctalia doesn't ask for a password
    passwordless-sync-users = [ "ado" ];
    settings = {
      session.default = "hyprland-uwsm";
      user.default = "ado"; # straight to the password field
      keyboard.layout = "us";
      keyboard.variant = "altgr-intl"; # same as the session
      cursor = {
        theme = "Adwaita";
        size = 24;
        path = pkgs.adwaita-icon-theme;
      };
    };
  };
  # services.xserver.enable would otherwise fall back to LightDM
  services.xserver.displayManager.lightdm.enable = false;

  # KWallet is unlocked with the login password, now at the greeter
  security.pam.services.greetd.kwallet = {
    enable = true;
    package = pkgs.kdePackages.kwallet-pam;
  };

  # Prebuilt Noctalia, Luciole and greeter (flake inputs on their cachix
  # branches). The first rebuild only knows the cache after this is active;
  # until then it builds from source.
  nix.settings = {
    extra-substituters = [ "https://noctalia.cachix.org" ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  # Luciole (home/desktops/hyprland/luciole.nix) needs GVfs for the trash and
  # network folders. Its thumbnails are its own, Thunar's tumbler is gone.
  programs.dconf.enable = true;
  services.gvfs.enable = true;

  # Qt apps take their colours from Noctalia through qt5ct/qt6ct (settings in
  # home/desktops/hyprland/noctalia-apps.nix); Qt 6 apps read qt6ct under
  # this name too
  qt = {
    enable = true;
    platformTheme = "qt5ct";
  };

  xdg.portal = {
    enable = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-gtk
      luciolePkg # Open/Save dialogs of other apps
    ];
    config = {
      common.default = [ "gtk" ];
      hyprland = {
        default = [
          "hyprland"
          "gtk"
        ];
        "org.freedesktop.impl.portal.FileChooser" = [
          "luciole"
          "gtk"
        ];
      };
    };
  };

  environment.systemPackages = with pkgs.kdePackages; [
    qtsvg
    kwallet
    kwallet-pam
    kwalletmanager
  ];
}
