{ self, ... }:

{
  flake.nixosModules.media-server = {
    imports = with self.nixosModules; [
      users-starr
      nginx
      jellyfin
      seerr
      sonarr
      radarr
      prowlarr
      configarr
      sabnzbd
      qbittorrent
      tunarr
    ];

    deploy.tags = [
      "media-server"
    ];
  };
}
