{
  config,
  lib,
  pkgs,
  ...
}:

let
  mountPoint = "/mnt/backup";
  diskUuid = "afc07c5c-4ae0-41c5-8c28-4ac771e222ba";
  storage = "${mountPoint}/rustfs";
  credentials = "${config.xdg.configHome}/rustfs";
  address = "100.91.32.26";
in
{
  systemd.user.services.rustfs = {
    Unit = {
      Description = "RustFS object storage on the rpi4 hard drive";
      StartLimitIntervalSec = 0;
    };

    Service = {
      ExecStartPre = [
        "${lib.getExe' pkgs.util-linux "findmnt"} --mountpoint ${mountPoint} --source UUID=${diskUuid} --noheadings"
        "${lib.getExe' pkgs.coreutils "test"} -s ${credentials}/access-key"
        "${lib.getExe' pkgs.coreutils "test"} -s ${credentials}/secret-key"
      ];
      ExecStart = "${lib.getExe pkgs.rustfs} ${storage}/data";
      WorkingDirectory = storage;
      Environment = [
        "RUSTFS_ADDRESS=${address}:9000"
        "RUSTFS_CONSOLE_ADDRESS=${address}:9001"
        "RUSTFS_CONSOLE_ENABLE=true"
        "RUSTFS_ACCESS_KEY_FILE=${credentials}/access-key"
        "RUSTFS_SECRET_KEY_FILE=${credentials}/secret-key"
        "RUSTFS_OBS_LOG_DIRECTORY=${storage}/logs"
        "RUSTFS_OBS_LOGGER_LEVEL=warn"
      ];
      Restart = "on-failure";
      RestartSec = "15s";
      UMask = "0077";
    };

    Install.WantedBy = [ "default.target" ];
  };
}
