{
  description = "Nix Flakes for my System.";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # nixpkgs.follows = "nixos-cosmic/nixpkgs";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-24.11";
    nixos-cosmic.url = "github:lilyinstarlight/nixos-cosmic";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hyprpanel.url = "github:Jas-SinghFSU/HyprPanel";
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    nur.url = "github:nix-community/NUR";
    stylix.url = "github:danth/stylix";
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix4vscode = {
      url = "github:nix-community/nix4vscode";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    impermanence.url = "github:nix-community/impermanence";
    nix-index-database.url = "github:nix-community/nix-index-database";
    devshell = {
      url = "github:numtide/devshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-parts.url = "github:hercules-ci/flake-parts";
    systems.url = "github:nix-systems/default";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";
    devour-flake = {
      url = "github:srid/devour-flake";
      flake = false;
    };
    antigravity.url = "github:jacopone/antigravity-nix";

    # Require manual updates, nix flake update will not work.
    # We don't really want it to work either.
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      devshell,
      flake-parts,
      git-hooks,
      systems,
      self,
      ...
    }@inputs:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        devshell.flakeModule
        git-hooks.flakeModule
      ];

      systems = import systems;

      flake.nixosConfigurations =
        let
          system = "x86_64-linux";
          pkgs = nixpkgs.legacyPackages.${system};
          armSystem = "aarch64-linux";
          armPkgs = nixpkgs.legacyPackages.${armSystem};

          _specialArgs = _pkgs: sys: {
            inherit inputs;
            lib' = import ./lib { pkgs = _pkgs; };
            sources = import ./_sources/${sys}/generated.nix {
              inherit (_pkgs)
                fetchurl
                fetchgit
                fetchFromGitHub
                dockerTools
                ;
            };
          };

          configUserMapper =
            { config, lib, ... }:
            {
              _module.args.config' = import ./Config/config.nix {
                _home = lib.attrsets.mapAttrs (n: v: v.home.homeDirectory) config.home-manager.users;
              };
            };
        in
        {
          "lenovo-laptop" = nixpkgs.lib.nixosSystem {
            inherit system;
            specialArgs = _specialArgs pkgs system;
            modules = [
              ./Modules/System
              ./System/Common
              ./System/Lenovo-Laptop
              configUserMapper
            ];
          };

          "hp-laptop" = nixpkgs.lib.nixosSystem {
            inherit system;
            specialArgs = _specialArgs pkgs system;
            modules = [
              ./Modules/System
              ./System/Common
              ./System/HP-Laptop
              configUserMapper
            ];
          };

          "astra-1" = nixpkgs.lib.nixosSystem {
            inherit system;
            specialArgs = _specialArgs pkgs system;
            modules = [
              ./Modules/System
              ./System/Common
              ./System/Astra-1
              configUserMapper
            ];
          };

          "astra-2" = nixpkgs.lib.nixosSystem {
            inherit system;
            specialArgs = _specialArgs pkgs system;
            modules = [
              ./Modules/System
              ./System/Common
              ./System/Astra-2
              configUserMapper
            ];
          };

          "rescue" = nixpkgs.lib.nixosSystem {
            inherit system;
            specialArgs = {
              inherit inputs;
              lib' = import ./lib { inherit pkgs; };
              config' = import ./Config/config.nix { };
            };
            modules = [
              ./System/Common
              ./System/Rescue
            ];
          };
        };

      perSystem =
        {
          config,
          pkgs,
          self',
          ...
        }:
        let
          inherit (pkgs) lib;
          inherit (lib.lists) concatLists foldl';
          inherit (lib.attrsets)
            attrValues
            filterAttrs
            mapAttrs
            ;
          inherit (lib.strings) hasSuffix;
          lib' = import ./lib { inherit pkgs; };

          currentSystems = filterAttrs (
            name: sys: sys.pkgs.stdenv.hostPlatform.system == pkgs.stdenv.hostPlatform.system
          ) self.nixosConfigurations;
          currentShells = self'.devShells;
        in
        {
          # Taken from https://github.com/NixOS/nixfmt/issues/273#issuecomment-2563424097
          formatter = pkgs.writeShellApplication {
            name = "nixfmt-wrapper";

            runtimeInputs = [
              pkgs.fd
              pkgs.nixfmt
            ];

            text = ''
              fd "$@" -t f -e nix -x nixfmt '{}'
            '';
          };

          packages = {
            deploy = pkgs.writeText "deploy.json" (
              builtins.toJSON {
                agents = (
                  mapAttrs (n: v: v.config.system.build.toplevel) (
                    filterAttrs (n: v: v.config.services.cachix-agent.enable) currentSystems
                  )
                );
              }
            );

            container-builds =
              let
                paths =
                  currentSystems
                  # If a system has hm, it will evaluate to false. Yes, false.
                  # Only suboptions, e.g. home-manager.users will evaluate to true.
                  |> filterAttrs (n: v: !(v.options.home-manager ? _type) && (v.config.home-manager.users != { }))
                  |> mapAttrs (
                    n: v:
                    v.config.home-manager.users
                    |> filterAttrs (userName: userVal: userVal.programs.quadlets.enable)
                    |> mapAttrs (userName: userVal: userVal.programs.quadlets.buildQuadlets)
                    |> attrValues
                  )
                  |> attrValues
                  |> concatLists;
              in
              # Merge to a single output directory, so that it can be built simultaneously.
              # This will fail in case of collisions (same filename, but different contents).
              # buildEnv is used rather than symlinkJoin explicitly for this purpose.
              # E.g. If caddy-image.build on wickedwizard & astra-1 diverge.
              # Potential solution: Join each user under their own subdirectory.
              pkgs.buildEnv {
                inherit paths;
                name = "quadlets-dir";
              };

            nvfetcher = pkgs.writers.writeTOML "nvfetcher.toml" (
              (currentSystems // currentShells)
              |> filterAttrs (n: v: v.config.programs.nvfetcher.enable or false)
              |> mapAttrs (n: v: v.config.programs.nvfetcher.config or { })
              |> attrValues
              |> foldl' (acc: elem: lib'.deepMerge acc elem) { }
            );
          };

          # Installation hooks need to setup manually in each devshell.
          pre-commit.check.enable = true;
          # Waiting on NixOS/nixpkgs#607918
          pre-commit.settings.hooks = {
            commitizen = {
              enable = true;
              package = pkgs.commitizen.overrideAttrs (finalAttrs: {
                version = "4.21.1";
                src = pkgs.fetchFromGitHub {
                  owner = "commitizen-tools";
                  repo = "commitizen";
                  tag = "v${finalAttrs.version}";
                  hash = "sha256-idk5NFoft05KewH3+OJJ0E6CYALdlBLrwBb/ptKcbsM=";
                };

                disabledTests = finalAttrs.disabledTests ++ [
                  "test_breaking_change_content_v1_beta"
                ];

                postPatch = ''
                  substituteInPlace pyproject.toml \
                    --replace-fail "uv_build >= 0.9.17, < 0.15" "uv-build"
                '';
              });
            };
            nixfmt.enable = true;
          };

          devshells = mapAttrs (
            name: value:
            import value {
              inherit config inputs pkgs;
              sources = import ./_sources/${pkgs.stdenv.hostPlatform.system}/generated.nix {
                inherit (pkgs)
                  fetchurl
                  fetchgit
                  fetchFromGitHub
                  dockerTools
                  ;
              };
            }
          ) (filterAttrs (n: v: hasSuffix "nix" v) (lib'.readDirectory ./Shells false));
        };
    };
}
