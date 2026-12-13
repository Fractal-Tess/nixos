{ lib, pkgs, ... }:

{
  systemd.user.services.flaresolverr = {
    Unit.Description = "FlareSolverr";

    Service = {
      ExecStart = lib.getExe pkgs.flaresolverr;
      Environment = [
        # RPI4's NetBird address on wt0.
        "HOST=100.91.32.26"
        "PORT=8191"
        "TEST_URL=https://example.com/"
      ];
      Restart = "on-failure";
      RestartSec = "15s";
    };

    Install.WantedBy = [ "default.target" ];
  };
}
