{ self, ... }:

{
  flake.nixosModules.gaming = { pkgs, ... }: {
    imports = with self.nixosModules; [
      steam
    ];

    boot.kernelPackages = pkgs.linuxPackages_latest;

    home-manager.sharedModules = with self.homeModules; [
      games
      mangohud
      heroic
      itch
      faugus-launcher
    ];
  };
}
