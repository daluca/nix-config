{
  flake.nixosModules.jellyfin = { config, pkgs, ... }: {
    services.jellyfin = {
      enable = true;
      # NOTE: Revert to stable once NixOS 26.11 releases
      package = pkgs.unstable.jellyfin;
    };

    users.users.jellyfin.extraGroups = [
      "render"
    ];

    systemd.tmpfiles.rules = [
      "d /storage/media 0775 root starr -"
      "d /storage/media/tv 0775 root starr -"
      "d /storage/media/movies 0775 root starr -"
    ];

    environment.persistence.system.directories = with config.services; [
      {
        inherit (jellyfin) user group;
        directory = jellyfin.dataDir;
        mode = "0700";
      }
      {
        inherit (jellyfin) user group;
        directory = jellyfin.cacheDir;
        mode = "0700";
      }
    ];
  };
}
