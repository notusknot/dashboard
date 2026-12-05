# NixOS module for beacon. Imported from the flake as `nixosModules.default`;
# `self` supplies the default package.
self:
{ config, lib, pkgs, ... }:

let
  cfg = config.services.beacon;
  settingsFormat = pkgs.formats.toml { };
  configFile = settingsFormat.generate "beacon.toml" cfg.settings;

  # Checked links discovered from the rest of the NixOS config.
  # Lazy — only forced when discovery is enabled in the config block below.
  discovered = import ./discovery.nix { inherit config lib; cfg = cfg.discover; };
in
{
  options.services.beacon = {
    enable = lib.mkEnableOption "beacon, a self-hosted tailnet status dashboard";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
      defaultText = lib.literalExpression "beacon.packages.\${system}.default";
      description = "The beacon package to run.";
    };

    listenAddress = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      example = "100.64.0.7";
      description = ''
        Address to bind. Keep it off 0.0.0.0: bind the host's Tailscale IP,
        or keep localhost and expose via `tailscale serve`. There is no
        built-in auth — the tailnet is the trust boundary.
      '';
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8383;
      description = "Port to listen on.";
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Open the port in the firewall.";
    };

    extraPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      example = lib.literalExpression "[ pkgs.restic ]";
      description = ''
        Packages added to the service's PATH; the restic provider needs
        `pkgs.restic`, and `command` providers need whatever they invoke.
      '';
    };

    user = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "User to run as. Null uses systemd DynamicUser.";
    };

    group = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Group to run as. Null uses systemd DynamicUser.";
    };

    info = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Show the info button in the bottom-left corner: a small panel with
          host uptime, what's down, disk usage, the latest ntfy messages and
          restic status. It runs its own checks, independent of any cards.
        '';
      };

      mounts = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ "/" ];
        description = "Mount points shown as storage rows in the info panel.";
      };

      ntfy = lib.mkOption {
        type = lib.types.nullOr (lib.types.attrsOf lib.types.anything);
        default = null;
        example = { url = "https://ntfy.example.ts.net"; topic = "homelab-alerts"; };
        description = ''
          ntfy topic whose latest 3 messages the info panel shows. Takes the
          ntfy provider's keys (`url`, `topic`, optional `since`). Null
          falls back to an ntfy card, if any.
        '';
      };

      restic = lib.mkOption {
        type = lib.types.nullOr (lib.types.attrsOf lib.types.anything);
        default = null;
        example = { repository = "/srv/backup/restic"; passwordFile = "/run/credentials/beacon.service/restic-pw"; };
        description = ''
          restic repository whose status the info panel shows. Takes the
          restic provider's keys (`repository`, `passwordFile`, optional
          `staleAfter`, `extraArgs`); `pkgs.restic` is added to the service
          PATH. Null falls back to a restic card, if any.
        '';
      };
    };

    settings = lib.mkOption {
      type = settingsFormat.type;
      default = { };
      example = lib.literalExpression ''
        {
          server.staleAfter = "15m";
          providers = [
            {
              id = "backups";
              type = "restic";
              title = "Backups";
              interval = "15m";
              repository = "/srv/backup/restic";
              passwordFile = "/run/credentials/beacon.service/restic-pw";
              staleAfter = "26h";
            }
          ];
        }
      '';
      description = ''
        Rendered to beacon's TOML config file. `server.listen` is derived
        from {option}`listenAddress` and {option}`port`. Keys ending in
        `File` must be paths readable by the service at poll time — use
        systemd credentials (LoadCredential) so secrets stay out of the
        Nix store.
      '';
    };

    discover = {
      enable = lib.mkEnableOption ''
        auto-discovery: read enabled services from the rest of your NixOS
        config and add a link with an up/down check for each known one, so
        beacon tracks your services without hand-listing them. Discovered
        links are appended to {option}`settings`'';

      domain = lib.mkOption {
        type = lib.types.str;
        default = "";
        example = "start.example.ts.net";
        description = ''
          Base domain for discovered links. Each service links to
          `<scheme>://<subdomain>.<domain>` — its reverse-proxy hostname.
          Required when {option}`discover.enable` is set.
        '';
      };

      scheme = lib.mkOption {
        type = lib.types.str;
        default = "https";
        description = "URL scheme for discovered service links.";
      };

      healthTarget = lib.mkOption {
        type = lib.types.enum [ "local" "link" ];
        default = "local";
        description = ''
          Where a discovered link's up/down check connects. `local` dials
          `127.0.0.1:<port>` on this host — robust, and independent of the
          reverse proxy or any login redirect. `link` checks the public
          `<scheme>://<subdomain>.<domain>` URL instead.
        '';
      };

      exclude = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        example = [ "grafana" ];
        description = ''
          Catalog keys to skip — drop a discovered service, or resolve a
          collision with a hand-written `links`/`providers` entry.
        '';
      };

      extraServices = lib.mkOption {
        type = lib.types.listOf (lib.types.attrsOf lib.types.anything);
        default = [ ];
        example = lib.literalExpression ''
          [ { key = "octoprint"; title = "OctoPrint"; icon = "cpu"; port = 5000; } ]
        '';
        description = ''
          Extra catalog entries for services beacon doesn't ship, or
          third-party modules. Same shape as the built-in catalog: `key`
          (required — the default subdomain), `title`,
          `icon` (an existing dashboard icon name), `port` (for the local
          health check), and optional `enable` (default true), `subdomain`,
          `linkUrl`, `healthUrl`.
        '';
      };
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [{
      assertion = !cfg.discover.enable || cfg.discover.domain != "";
      message = "services.beacon.discover.domain must be set when discover.enable is true.";
    }];

    services.beacon.settings.server.listen =
      lib.mkDefault "${cfg.listenAddress}:${toString cfg.port}";
    services.beacon.settings.info = {
      enable = lib.mkDefault cfg.info.enable;
      mounts = lib.mkDefault cfg.info.mounts;
      ntfy = lib.mkIf (cfg.info.ntfy != null) cfg.info.ntfy;
      restic = lib.mkIf (cfg.info.restic != null) cfg.info.restic;
    };

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];

    # Auto-discovery: append generated links to the rendered config.
    # mkAfter places them after any hand-written entries; the TOML list type
    # concatenates the definitions.
    services.beacon.settings.links =
      lib.mkIf cfg.discover.enable (lib.mkAfter discovered.links);

    systemd.services.beacon = {
      description = "beacon status dashboard";
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      path = cfg.extraPackages ++ lib.optional (cfg.info.restic != null) pkgs.restic;

      # restic wants a cache directory; point HOME at our private cache.
      environment.HOME = "/var/cache/beacon";

      serviceConfig = {
        ExecStart = "${lib.getExe' cfg.package "beacon"} -config ${configFile}";
        Restart = "on-failure";
        RestartSec = 5;
        CacheDirectory = "beacon";

        DynamicUser = cfg.user == null;
        User = lib.mkIf (cfg.user != null) cfg.user;
        Group = lib.mkIf (cfg.group != null) cfg.group;

        # Hardening. Providers only need outbound network plus read access to
        # configured mounts and credential files.
        NoNewPrivileges = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        PrivateDevices = true;
        ProtectClock = true;
        ProtectControlGroups = true;
        ProtectHostname = true;
        ProtectKernelLogs = true;
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        ProtectProc = "invisible";
        ProcSubset = "pid";
        RestrictAddressFamilies = [ "AF_UNIX" "AF_INET" "AF_INET6" ];
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        LockPersonality = true;
        MemoryDenyWriteExecute = true;
        CapabilityBoundingSet = "";
        SystemCallArchitectures = "native";
        SystemCallFilter = [ "@system-service" "~@privileged" ];
        UMask = "0077";
      };
    };
  };
}
