{
  description = "NixOS configuration with Home Manager";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";

    # Desktop shell (desktop host). The cachix branch only moves to commits
    # that are already in noctalia.cachix.org; no `follows`, or the cache
    # stops matching.
    noctalia.url = "github:noctalia-dev/noctalia/cachix";

    # Noctalia's file manager and login screen (desktop host), on their
    # cachix branches for the same reason
    luciole.url = "github:noctalia-dev/luciole/cachix";
    noctalia-greeter.url = "github:noctalia-dev/noctalia-greeter/cachix";
    # Noctalia's community templates, read at build time (tmux in noctalia-apps.nix)
    noctalia-templates = {
      url = "github:noctalia-dev/community-templates";
      flake = false;
    };

    mysecrets = {
      # git+file only sees committed files: commit new .age files in the
      # secrets repo first, then run `nix flake update mysecrets`.
      url = "git+file:///home/ado/nix-secrets";
      flake = false;
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      # Extra module arguments, for every host and for Home Manager
      args = inputs // {
        assets = ./assets;
        lan = import ./lan.nix;
      };

      mkHost =
        host:
        nixpkgs.lib.nixosSystem {
          specialArgs = args;
          modules = [
            ./hosts/${host}/configuration.nix

            home-manager.nixosModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                extraSpecialArgs = args;
                backupFileExtension = "bak";
                users.ado = import ./hosts/${host}/home.nix;
              };
            }
          ];
        };

      mkServer =
        host:
        nixpkgs.lib.nixosSystem {
          specialArgs = args;
          modules = [ ./hosts/${host}/configuration.nix ];
        };
    in
    {
      nixosConfigurations = {
        nix-desktop = mkHost "desktop";
        nix-laptop = mkHost "laptop";
        nix-hs = mkServer "hs";
      };
    };
}
