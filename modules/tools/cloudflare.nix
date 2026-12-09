{
  flake.homeModules.cloudflare = { lib, pkgs, ... }: {
    home.packages = with pkgs; [
      cf
    ];

    programs.zsh.initContent = /* zsh */ ''
      eval "$( ${lib.getExe pkgs.cf} complete zsh )"
    '';

    home.persistence.home.directories = [
      ".config/cloudflare"
    ];
  };
}
