{
  description = "NixOS hardware support for Apple T2 Macs using KaiT2en modules, patches, and DSP profiles";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      t2Systems = [ "x86_64-linux" ];
      toolSystems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      exports = import ./default.nix;
    in
    {
      inherit (exports) nixosModules overlays;

      packages = nixpkgs.lib.genAttrs t2Systems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        (import ./pkgs { inherit pkgs; })
        // {
          iso-minimal = self.nixosConfigurations.iso-minimal.config.system.build.isoImage;
          iso-full = self.nixosConfigurations.iso-full.config.system.build.isoImage;
          # aliases
          minimal = self.packages.${system}.iso-minimal;
          full = self.packages.${system}.iso-full;
        }
      );

      devShells = nixpkgs.lib.genAttrs toolSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              nixfmt
              python3
              shellcheck
              cargo
              rustc
            ];
          };
        }
      );

      formatter = nixpkgs.lib.genAttrs toolSystems (system: nixpkgs.legacyPackages.${system}.nixfmt);

      nixosConfigurations = {
        iso-minimal = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [
            self.nixosModules.default
            ./iso/minimal.nix
          ];
        };

        iso-full = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [
            self.nixosModules.default
            ./iso/full.nix
          ];
        };
      };
    };
}
