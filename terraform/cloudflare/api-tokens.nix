{ lib, ... }:
let
  secrets = fromTOML (builtins.readFile ../../secrets/secrets.toml);
  primary = {
    domain = secrets.domains.general;
    zone_id = "d05e5c424280a2487da182227416054a";
  };
  secondary = {
    domain = secrets.domains.parents;
    zone_id = "3f430919cbd93b622966d4ae31e3c207";
  };
  api-tokens = {
    bravo = {
      inherit (primary) domain zone_id;
      id = "6430f7e8e3415e73f5080266060391e7";
    };
    charlie = {
      inherit (primary) domain zone_id;
      id = "32094bdd191df09d4cfcf6f0b336b588";
    };
    delta = {
      inherit (primary) domain zone_id;
      id = "e86569a1513e4e1d15d60e14f1062dcf";
    };
    unifi = {
      inherit (secondary) domain zone_id;
      id = "6297cc058bfab24488161438dab5b0fe";
    };
    shodan = {
      inherit (primary) domain zone_id;
      id = "214e8358c2ca967b163690c3aecb987c";
    };
    dalaran = {
      inherit (primary) domain zone_id;
      id = "de514821e98ca09351d5720fd984a087";
    };
  };
  permission-groups = {
    zone_read = "c8fed203ed3043cba015a93ad1616f1f";
    dns_write = "4755a26eedb94da69e1066d98aa820be";
  };
  cidrV4 = ipv4: "${ipv4}/32";
  cidrV6 = ipv6: "${ipv6}/64";
in
{
  import = lib.mkMerge [
    (lib.mapAttrsToList (name: data: {
      inherit (data) id;
      to = "cloudflare_api_token.${name}";
    }) api-tokens)
  ];

  resource.cloudflare_api_token = lib.mkMerge [
    (lib.mapAttrs (name: data: {
      name = "daluca/nix-config/${name}";
      policies = [
        {
          effect = "allow";
          permission_groups = with permission-groups; [
            { id = zone_read; }
            { id = dns_write; }
          ];
          resources = builtins.toJSON {
            "com.cloudflare.api.account.zone.${data.zone_id}" = "*";
          };
        }
      ];
      condition.request_ip = {
        "in" = [
          (cidrV4 secrets.hosts.${name}.ipv4-address)
        ]
        ++ lib.optionals (builtins.hasAttr "ipv6-address" secrets.hosts.${name}) [
          (cidrV6 secrets.hosts.${name}.ipv6-address)
        ];
      };
      expires_on = "2027-12-12T00:00:00Z";
      not_before = "2026-12-12T00:00:00Z";
    }) api-tokens)
  ];

  output = lib.mapAttrs' (
    name: _data:
    lib.nameValuePair (name + "_cloudflare_api_token") {
      value = lib.tf.ref "cloudflare_api_token.${name}.value";
      description = "Cloudflare API token for Letsencrypt DNS-01 challenges on ${name}";
      sensitive = true;
    }
  ) api-tokens;
}
