{ config, pkgs, ... }:

let
  # Virtual screen for Sunshine: created when Moonlight connects, removed when it disconnects.
  hyprctl = "${config.programs.hyprland.package}/bin/hyprctl -i 0";
  streamStart = pkgs.writeShellScript "sunshine-screen-on" ''
    W=''${SUNSHINE_CLIENT_WIDTH:-1920}
    H=''${SUNSHINE_CLIENT_HEIGHT:-1080}
    FPS=''${SUNSHINE_CLIENT_FPS:-60}
    ${hyprctl} keyword monitor "sunshine,''${W}x''${H}@''${FPS},auto,1"
    ${hyprctl} output create headless sunshine
    sleep 1
    # turn off the real monitors so everything lands on the virtual one
    for m in $(${hyprctl} -j monitors | ${pkgs.jq}/bin/jq -r '.[] | select(.name != "sunshine") | .name'); do
      ${hyprctl} keyword monitor "$m,disable"
    done
  '';
  streamStop = pkgs.writeShellScript "sunshine-screen-off" ''
    ${hyprctl} reload   # brings back the real monitors from your config
    sleep 1
    ${hyprctl} output remove sunshine
  '';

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
          libX11
          libXext
          libXcursor
          libXi
          libXfixes
          libXrandr
          libXrender
          libXScrnSaver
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
    extest.enable = true;
  };

  programs.gamescope = {
    enable = true;
    capSysNice = true;
  };

  programs.gamemode.enable = true;

  home-manager.users.ado.programs.mangohud = {
    enable = true;
    settings = {
      fps = true;
      frametime = true;
      cpu_stats = true;
      cpu_temp = true;
      gpu_stats = true;
      gpu_temp = true;
      ram = true;
      vram = true;
      position = "top-left";
      toggle_hud = "Shift_R+F12"; # show/hide in game
    };
  };

  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = true;
    package = pkgs.sunshine.override { cudaSupport = true; };
    settings = {
      capture = "wlr"; # KMS only sees real monitors, not the virtual one
      encoder = "nvenc";
      output_name = 0; # the virtual screen is the only one left on
      global_prep_cmd = builtins.toJSON [
        {
          do = "${streamStart}";
          undo = "${streamStop}";
        }
      ];
    };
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
