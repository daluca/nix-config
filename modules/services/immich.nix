{
  flake.overlays.immich = _final: prev: {
    # NOTE: Remove once upstream fix has been merged
    # https://github.com/NixOS/nixpkgs/issues/599382
    # Work-around is to remove checks on pillow-jxl-plugin python package
    pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
      (_finalPython: prevPython: {
        pillow-jxl-plugin = prevPython.pillow-jxl-plugin.overridePythonAttrs {
          doCheck = false;
        };
      })
    ];
  };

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
