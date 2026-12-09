{ inputs, ... }:

{
  flake.nixosModules.nogon = { config, lib, ... }: {
    imports = with inputs; [
      nogon.nixosModules.nogon
    ];

    services.nogon = {
      enable = true;
      port = 4433;
      dataDir = "/var/lib/nogon";
      environmentFile = config.sops.templates."nogon-secrets.env".path;
      settings = {
        app = {
          search_url = "https://kagi.com/search?q={query}";
          log_level = "debug";
          public = false;
        };
      };
    };

    sops.templates."nogon-secrets.env" = with config.services; {
      inherit (nogon) group;
      owner = nogon.user;
      restartUnits = [ "nogon.service" ];
      content = lib.generators.toKeyValue { } {
        NOGON__APP__ACCESS_TOKEN = config.sops.placeholder."nogon/access-token";
      };
    };

    sops.secrets."nogon/access-token" = { };

    environment.persistence.system.directories = [
      {
        inherit (config.services.nogon) user group;
        directory = config.services.nogon.dataDir;
        mode = "0750";
      }
    ];
  };
}
