{
  flake.homeModules.bat = { pkgs, ... }: {
    programs.bat = {
      enable = true;
      package = pkgs.unstable.bat;
    };

    home.shellAliases = {
      cat = "bat";
    };

    catppuccin.bat.enable = true;
  };
}
