{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  cfg = config.modules.services.sshd;

  # Shared fleet login banner, also deployed to the Debian/Ubuntu hosts.
  ftMotd = pkgs.writeShellApplication {
    name = "ft-motd";
    runtimeInputs = with pkgs; [
      coreutils
      gawk
      iproute2
    ];
    text = builtins.readFile ../../../../scripts/system/ft-motd;
  };
in
{
  options.modules.services.sshd = {
    enable = mkEnableOption "SSH daemon";
    ports = mkOption {
      type = types.listOf types.int;
      default = [ 22 ];
      description = "Ports to listen on.";
    };
    openFirewall = mkOption {
      type = types.bool;
      default = true;
      description = "Open firewall ports for SSH.";
    };
    settings = {
      PermitRootLogin = mkOption {
        type = types.str;
        default = "prohibit-password";
        description = "Permit root login.";
      };
      PasswordAuthentication = mkOption {
        type = types.bool;
        default = false;
        description = "Permit password authentication.";
      };
    };
    motd.enable = mkOption {
      type = types.bool;
      default = true;
      description = "Show the fractal-tess login banner (scripts/system/ft-motd) on SSH login.";
    };
  };

  config = mkIf cfg.enable {
    services.openssh = {
      enable = true;
      ports = cfg.ports;
      openFirewall = cfg.openFirewall;
      settings = {
        PermitRootLogin = cfg.settings.PermitRootLogin;
        PasswordAuthentication = cfg.settings.PasswordAuthentication;
      };
    };

    #==========================================================================
    # LOGIN BANNER
    #==========================================================================
    # pam_motd prints a static file, so a timer keeps it current every minute.
    users.motdFile = mkIf cfg.motd.enable "/var/lib/ft-motd/motd";
    security.pam.services.sshd.showMotd = mkIf cfg.motd.enable true;

    systemd.services.ft-motd = mkIf cfg.motd.enable {
      description = "Render the fractal-tess login banner";
      serviceConfig = {
        Type = "oneshot";
        StateDirectory = "ft-motd";
      };
      script = ''
        ${lib.getExe ftMotd} > /var/lib/ft-motd/motd.tmp
        mv /var/lib/ft-motd/motd.tmp /var/lib/ft-motd/motd
      '';
      # netbird comes from the system profile, if the host has it.
      path = [ "/run/current-system/sw" ];
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
    };

    systemd.timers.ft-motd = mkIf cfg.motd.enable {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "30s";
        OnUnitActiveSec = "1min";
      };
    };
  };
}
