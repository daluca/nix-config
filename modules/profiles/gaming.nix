{ self, ... }:

{
  flake.nixosModules.gaming = { pkgs, ... }: {
    boot.kernelPackages = pkgs.linuxPackages_latest;

    home-manager.users.daluca.imports = with self.homeModules; [
      games
    ];
  };
}
