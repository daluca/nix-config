{ self, ... }:

{
  flake.nixosModules.gaming = { pkgs, ... }: {
    boot.kernelPackages = pkgs.linuxPackages_latest;

    home-manager.sharedModules = with self.homeModules; [
      games
    ];
  };
}
