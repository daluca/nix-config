{ self, ... }:

{
  flake.nixosModules.tailscale =
    {
      config,
      secrets,
      ...
    }:
    {
      services.tailscale = {
        enable = true;
        openFirewall = true;
        authKeyFile = config.sops.secrets."tailscale/preauthkey".path;
        extraUpFlags = [
          "--login-server=https://headscale.${secrets.domains.cloud}"
          "--operator=${config.home-manager.users.daluca.home.username}"
          "--accept-routes"
          "--reset"
        ];
        extraDaemonFlags = [
          "--no-logs-no-support"
        ];
      };

      sops.secrets."tailscale/preauthkey" = {
        owner = config.home-manager.users.daluca.home.username;
      };

      networking.firewall.trustedInterfaces = [
        "tailscale0"
      ];

      systemd.services.tailscaled.serviceConfig.Environment = [
        "TS_DEBUG_FIREWALL_MODE=nftables"
      ];

      assertions = [
        {
          assertion = config.host.network.interface != null;
          message = "host.network.interface must be set for tailscale optimisations";
        }
      ];
    };

  flake.nixosModules.tailscale-server = {
    imports = with self.nixosModules; [
      tailscale
    ];

    services.tailscale = {
      useRoutingFeatures = "server";
      extraUpFlags = [
        "--advertise-exit-node"
        "--ssh"
      ];
    };
  };

  flake.nixosModules.tailscale-client = {
    imports = with self.nixosModules; [
      tailscale
    ];

    services.tailscale = {
      useRoutingFeatures = "client";
      extraUpFlags = [
        "--shields-up"
        # "--exit-node="
        # "--exit-node-allow-lan-access"
      ];
    };

    home-manager.users.daluca.imports = with self.homeModules; [
      tailscale-client
    ];
  };

  flake.homeModules.tailscale-client = {
    imports = with self.homeModules; [
      gnome-extensions-tailscale-qs
    ];

    services.tailscale-systray.enable = true;
  };

  flake.homeModules.gnome-extensions-tailscale-qs =
    {
      pkgs,
      lib,
      osConfig,
      ...
    }:
    with pkgs.gnomeExtensions;
    lib.mkIf osConfig.services.tailscale.enable {
      home.packages = [
        tailscale-qs
      ];

      dconf.settings."org/gnome/shell" = {
        enabled-extensions = [ tailscale-qs.extensionUuid ];
      };
    };
}
