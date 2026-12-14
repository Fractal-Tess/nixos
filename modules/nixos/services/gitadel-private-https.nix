{
  config,
  lib,
  pkgs,
  ...
}:
let
  isVd = config.networking.hostName == "vd";
in
{
  networking.hosts = {
    "100.91.0.2" = [ "vd.gitadel.fractal-tess.xyz" ];
    "100.91.32.26" = [ "rpi4.gitadel.fractal-tess.xyz" ];
  };
  networking.firewall.interfaces.wt0.allowedTCPPorts = lib.mkIf isVd [ 3443 ];

  environment.etc."gitadel-private-https/ca.crt".source =
    ../../../config/certs/gitadel-private-root.crt;
  environment.systemPackages = [ pkgs.nssTools ];

  systemd.services.gitadel-private-https = lib.mkIf isVd {
    description = "Private HTTPS for Gitadel";
    wantedBy = [ "multi-user.target" ];
    after = [
      "netbird.service"
      "gitadel.service"
    ];
    wants = [ "netbird.service" ];
    serviceConfig = {
      DynamicUser = true;
      StateDirectory = "gitadel-private-https";
      ProtectHome = true;
      ProtectSystem = "strict";
      NoNewPrivileges = true;
      LoadCredential = [
        "leaf.crt:/etc/gitadel-private-https/vd.crt"
        "leaf.key:/etc/gitadel-private-https/vd.key"
      ];
      ExecStart = "${pkgs.caddy}/bin/caddy run --config /etc/gitadel-private-https/Caddyfile --adapter caddyfile";
      Restart = "on-failure";
      RestartSec = "5s";
    };
  };
}
