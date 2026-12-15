{ pkgs, ... }:

let
  # Modrinth App draws its UI with WebKitGTK, which is known to misbehave on
  # NVIDIA + Wayland. Leave this empty while it works. If it breaks, add one
  # variable at a time, in this order (the earlier ones cost less):
  #   __NV_DISABLE_EXPLICIT_SYNC = "1";      # "Error 71 (Protocol error)" and it closes
  #   WEBKIT_DISABLE_DMABUF_RENDERER = "1";  # blank/white window; can make the UI laggy
  #   WEBKIT_DISABLE_COMPOSITING_MODE = "1"; # last resort, crashes on resize
  # Test first from a terminal, e.g. `__NV_DISABLE_EXPLICIT_SYNC=1 ModrinthApp`.
  modrinthEnv = {
    __NV_DISABLE_EXPLICIT_SYNC = "1";
  };

  # The game gets its libraries from the wrapper's LD_LIBRARY_PATH, which has
  # libGL but not Vulkan or Wayland (Prism Launcher's wrapper has both). Without
  # them, newer Minecraft stops with "No supported graphics backend was found".
  modrinthBase = pkgs.modrinth-app.overrideAttrs (old: {
    runtimeDependencies =
      old.runtimeDependencies
      + ":"
      + pkgs.lib.makeLibraryPath (
        with pkgs;
        [
          vulkan-loader
          wayland
          libxkbcommon
          libGL
          libdecor
          xorg.libX11
          xorg.libXext
          xorg.libXcursor
          xorg.libXi
          xorg.libXfixes
          xorg.libXrandr
          xorg.libXrender
          xorg.libXScrnSaver
        ]
      )
      + ":${pkgs.addDriverRunpath.driverLink}/lib";
  });

  modrinth-app =
    if modrinthEnv == { } then
      modrinthBase
    else
      pkgs.symlinkJoin {
        name = "modrinth-app-wrapped";
        paths = [ modrinthBase ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/ModrinthApp ${
            pkgs.lib.concatStringsSep " " (
              pkgs.lib.mapAttrsToList (n: v: "--set ${n} ${pkgs.lib.escapeShellArg v}") modrinthEnv
            )
          }

          for f in $out/share/applications/*.desktop; do
            target=$(readlink -f "$f")
            rm "$f"
            sed "s|${modrinthBase}/bin/|$out/bin/|g" "$target" > "$f"
          done
        '';
      };
in
{
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
    protontricks.enable = true;

    # GE-Proton, declaratively. Shows up in the game's compatibility dropdown.
    extraCompatPackages = with pkgs; [ proton-ge-bin ];

    # Steam Input on Wayland: translates X11 input events to uinput.
    # Only enable if you use a controller and it misbehaves.
    # extest.enable = true;
  };

  programs.gamescope = {
    enable = true;
    capSysNice = true;
  };

  programs.gamemode.enable = true;

  services.sunshine = {
    enable = true;
    autoStart = false;
    capSysAdmin = true; # needed for KMS capture
    openFirewall = true;
  };

  environment.systemPackages = with pkgs; [
    mangohud
    protonup-qt # optional, for pulling GE versions Nixpkgs hasn't updated to yet

    lutris
    wineWow64Packages.stable
    winetricks
    umu-launcher # Lutris uses to run Proton
    prismlauncher
    modrinth-app # from the let above; Java 8/17/21/25 are bundled in its wrapper
  ];
}
