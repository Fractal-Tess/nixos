{ username, ... }:

{
  imports = [ ./packages.nix ];

  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.05"; # Don't change this
  };

  programs.home-manager.enable = true;
}
