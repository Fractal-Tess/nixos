{
  config,
  lib,
  pkgs,
  ...
}:

let
  mountPoint = "/mnt/backup";
  diskUuid = "afc07c5c-4ae0-41c5-8c28-4ac771e222ba";
  data = "${mountPoint}/vaultwarden";
in
{
  systemd.user.services.vaultwarden = {
    Unit = {
      Description = "Vaultwarden on the rpi4 hard drive";
      StartLimitIntervalSec = 0;
    };

    Service = {
      ExecStartPre = "${lib.getExe' pkgs.util-linux "findmnt"} --mountpoint ${mountPoint} --source UUID=${diskUuid} --noheadings";
      ExecStart = lib.getExe pkgs.vaultwarden;
      WorkingDirectory = data;
      EnvironmentFile = "${config.xdg.configHome}/vaultwarden/environment";
      Environment = [
        "DATA_FOLDER=${data}"
        "WEB_VAULT_FOLDER=${pkgs.vaultwarden-webvault}/share/vaultwarden/vault"
        "DOMAIN=http://localhost:8222"
        "ROCKET_ADDRESS=127.0.0.1"
        "ROCKET_PORT=8222"
        "SIGNUPS_ALLOWED=false"
        "INVITATIONS_ALLOWED=true"
        "SHOW_PASSWORD_HINT=false"
      ];
      Restart = "on-failure";
      RestartSec = "15s";
      UMask = "0077";
    };

    Install.WantedBy = [ "default.target" ];
  };
}
