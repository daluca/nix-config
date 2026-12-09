{
  flake.nixosModules.immich = { config, secrets, ... }: {
    services.immich = {
      enable = true;
      host = "127.0.0.1";
      settings = {
        server.externalDomain = "https://immich.${secrets.domains.general}";
      };
    };

    services.nginx.virtualHosts."immich.${secrets.domains.general}" = {
      locations."/" = with config.services.immich; {
        proxyPass = "http://${host}:${toString port}/";
        proxyWebsockets = true;
      };
      extraConfig = /* nginx */ ''
        client_max_body_size 50000M;
        proxy_request_buffering off;
        client_body_buffer_size 1024k;
      '';
    };
  };
}
