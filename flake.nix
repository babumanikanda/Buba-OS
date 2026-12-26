{
  description = "Buba OS: a bootable Linux system with the Buba glass desktop, built on NixOS";

  # One fixed nixpkgs snapshot: the versions this was tested with.
  inputs.nixpkgs.url = "https://releases.nixos.org/nixos/unstable/nixos-27.05pre1151249.cdaea047fcab/nixexprs.tar.xz";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      make = modules: nixpkgs.lib.nixosSystem { inherit system; modules = [ ./nixos/common.nix ] ++ modules; };
      installed = make [ ./nixos/installed.nix ];
      live = extra: make ([ ./nixos/live.nix { buba.installedSystem = installed.config.system.build.toplevel; } ] ++ extra);
    in {
      nixosConfigurations.buba = installed;
      nixosConfigurations.live = live [ ];
      packages.${system} = {
        iso = (live [ ]).config.system.build.isoImage;
        default = self.packages.${system}.iso;
      };
    };
}
