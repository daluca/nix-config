{ self, inputs, ... }:

{
  flake.nixosModules.catppuccin = { config, ... }: {
    imports = with inputs; [
      catppuccin.nixosModules.catppuccin
    ];

    catppuccin = {
      enable = true;
      autoEnable = config.catppuccin.enable;
      flavor = "mocha";
    };

    home-manager.users.daluca.imports = with self.homeModules; [
      catppuccin
    ];
  };

  flake.homeModules.catppuccin = { config, osConfig, ... }: {
    imports = with inputs; [
      catppuccin.homeModules.catppuccin
    ];

    catppuccin = {
      enable = osConfig.catppuccin.enable;
      autoEnable = config.catppuccin.enable;
      flavor = "mocha";
    };
  };
}
