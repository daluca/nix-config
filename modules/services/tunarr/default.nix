{ self, withSystem, ... }:

{
  perSystem = { lib, pkgs, ... }: {
    packages.tunarr =
      with pkgs;
      let
        pnpm = pnpm_11;
      in
      stdenv.mkDerivation rec {
        pname = "tunarr";
        version = "2026.11.3";

        src = fetchFromGitHub {
          owner = "chrisbenincasa";
          repo = "tunarr";
          tag = "v${version}";
          hash = "sha256-V33r1Bky1uCNe4KZuSQ+gUYD4byIcPlaNT7i8yJ1HU8=";
        };

        pnpmDeps = fetchPnpmDeps {
          inherit pname version src;
          inherit pnpm;
          fetcherVersion = 4;
          hash = "sha256-1Wwm9Fkkdb284anS0AF3ChRJy3yHOZIA0EW9Zd0LMcI=";
        };

        strictDeps = true;

        patches = [
          ./cli-update.patch
        ];

        nativeBuildInputs = [
          makeWrapper
          nodejs_22
          pnpmConfigHook
          pnpm
          (node-gyp.override { nodejs = nodejs_22; })
          python3
        ];

        buildInputs = [ nodejs_22 ];

        env = {
          TUNARR_VERSION = version;
          TUNARR_EDGE_BUILD = "false";
          TURBO_CONCURRENCY = "1";
          TURBO_TELEMETRY_DISABLED = "1";
          npm_config_nodedir = "${nodejs_22}";
          npm_config_build_from_source = "true";
        };

        buildPhase = ''
          runHook preBuild

          for d in . server web; do
            printf 'TUNARR_VERSION=%s\nTUNARR_BUILD=\nTUNARR_EDGE_BUILD=false\n' "${version}" > "$d/.env"
          done

          ( cd node_modules/.pnpm/better-sqlite3@*/node_modules/better-sqlite3
            node-gyp rebuild --release )

          pnpm exec turbo run bundle

          cp -r web/dist server/dist/web
          cp -r server/src/migration/db/sql server/dist/sql

          runHook postBuild
        '';

        installPhase = ''
          runHook preInstall

          mkdir -p $out/lib/ $out/bin/
          mv server/dist/ $out/lib/tunarr/

          makeWrapper ${lib.getExe nodejs_22} $out/bin/tunarr \
            --add-flags $out/lib/tunarr/bundle.cjs \
            --prefix PATH : ${lib.makeBinPath [ ffmpeg ]} \
            --set-default TUNARR_MEILISEARCH_PATH ${lib.getExe unstable.meilisearch} \
            --set-default NODE_ENV production

          runHook postInstall
        '';

        doCheck = false;

        passthru = {
          inherit ffmpeg;
          # NOTE: Revert to stable version when 26.11 is released
          inherit (unstable) meilisearch;
        };

        meta = with lib; {
          description = "Create classic TV channels from personal media libraries";
          homepage = "https://tunarr.com";
          license = licenses.zlib;
          mainProgram = "tunarr";
          platforms = platforms.linux;
        };
      };
  };

  flake.overlays.tunarr =
    _final: prev:
    withSystem prev.stdenv.hostPlatform.system (
      { self', ... }: {
        inherit (self'.packages) tunarr;
      }
    );

  flake.nixosModules.tunarr-options =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.services.tunarr;
    in
    with lib;
    {
      options.services.tunarr = {
        enable = lib.mkEnableOption "Tunarr";

        package = lib.mkPackageOption pkgs "tunarr" { };

        user = lib.mkOption {
          type = types.str;
          default = "tunarr";
          description = "User account under which Tunarr runs.";
        };

        group = mkOption {
          type = types.str;
          default = "tunarr";
          description = "Group under which Tunarr runs.";
        };

        port = lib.mkOption {
          type = types.port;
          default = 8000;
          description = "WebUI port for Tunarr";
        };

        dataDir = lib.mkOption {
          type = types.str;
          default = "/var/lib/tunarr";
          description = "Appdata location for database and settings files";
        };

        hardwareAcceleration = {
          enable = mkEnableOption "hardware acceleration for video streams";

          device = mkOption {
            type = types.nullOr types.path;
            default = null;
            example = "/dev/dri/renderD128";
            description = "Path to the hardware acceleration device that Tunarr should use";
          };
        };
      };

      config = lib.mkIf cfg.enable {
        systemd.services.tunarr = {
          description = "Create a classic TV experience using your own media - IPTV backed by Plex/Jellyfin/Emby";
          wants = [ "network.target" ];
          after = [ "network.target" ];
          wantedBy = [ "multi-user.target" ];

          serviceConfig = {
            Type = "simple";
            User = cfg.user;
            Group = cfg.group;
            UMask = "0077";
            WorkingDirectory = cfg.dataDir;
            ExecStop = "${lib.getExe' pkgs.procps "pkill"} -INT ${lib.getExe cfg.package}";
            KillMode = "process";
            PermissionsStartOnly = false;
            DeviceAllow = lib.mkIf cfg.hardwareAcceleration.enable [ "${cfg.hardwareAcceleration.device} rw" ];
            ExecStartPre =
              let
                preStartScript = pkgs.writeScript "tunarr-pre-start" /* bash */ ''
                  #!${pkgs.runtimeShell}

                  # Create data directory if it doesn't exist
                  if ! test -d ${cfg.dataDir}; then
                    echo "Creating initial Tunarr data directory in: ${cfg.dataDir}"
                    mkdir -pv ${cfg.dataDir}
                  fi

                  ${lib.getExe cfg.package} settings update --hide_banner --database ${cfg.dataDir} \
                    --settings.ffmpeg.ffmpegExecutablePath=${lib.getExe' cfg.package.ffmpeg "ffmpeg"} \
                    --settings.ffmpeg.ffprobeExecutablePath=${lib.getExe' cfg.package.ffmpeg "ffprobe"}
                '';
              in
              preStartScript;
            ExecStart = "${lib.getExe cfg.package} server --hide_banner --database ${cfg.dataDir} --port ${toString cfg.port}";
            Restart = "on-failure";
            TimeoutSec = 15;
            CapabilityBoundingSet = [
              ""
            ];
            NoNewPrivileges = true;
            SystemCallArchitectures = "native";
            RestrictNamespaces = true;
          };
        };

        users.users = lib.mkIf (cfg.user == "tunarr") {
          tunarr = {
            inherit (cfg) group;
            isSystemUser = true;
          };
        };

        users.groups = lib.mkIf (cfg.group == "tunarr") {
          tunarr = { };
        };
      };
    };

  flake.nixosModules.tunarr =
    { config, secrets, ... }:
    {
      imports = with self.nixosModules; [
        tunarr-options
      ];

      services.tunarr.enable = true;

      services.nginx.virtualHosts."tunarr.${secrets.domains.primary}" = {
        forceSSL = true;
        useACMEHost = secrets.domains.primary;
        locations."/" = {
          proxyPass = "http://127.0.0.1:${toString config.services.tunarr.port}/";
        };
      };

      environment.persistence.system.directories = with config.services; [
        {
          inherit (tunarr) user group;
          directory = tunarr.dataDir;
          mode = "0700";
        }
      ];
    };
}
