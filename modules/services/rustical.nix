{
  flake.nixosModules.rustical = { config, secrets, ... }: {
    services.rustical = {
      enable = true;
      settings = {
        nextcloud_login.enabled = true;
        http.bind = "127.0.0.1:4000";
      };
    };

    services.nginx.virtualHosts."rustical.${secrets.domains.general}" = {
      locations."/" = {
        proxyPass = "http://${config.services.rustical.settings.http.bind}";
      };
    };

    environment.persistence.system.directories = [
      {
        directory = "/var/lib/private/rustical";
        mode = "0700";
        defaultPerms.mode = "0700";
      }
    ];
  };
}
