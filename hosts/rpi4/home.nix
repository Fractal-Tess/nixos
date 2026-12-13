{ username, ... }:

{
  imports = [
    ./flaresolverr.nix
    ./packages.nix
    ./rustfs.nix
    ./vaultwarden.nix
  ];

  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.05"; # Don't change this
  };

  xdg.configFile."fish/config.fish".source = ./fish/config.fish;

  programs = {
    home-manager.enable = true;

    bat = {
      enable = true;
      config = {
        map-syntax = [
          "*.jenkinsfile:Groovy"
          "*.props:Java Properties"
        ];
        pager = "less -FR";
        theme = "TwoDark";
      };
    };

    direnv = {
      enable = true;
      nix-direnv.enable = true;
      silent = true;
    };

    git = {
      enable = true;
      settings = {
        init.defaultBranch = "main";
        user = {
          name = "Fractal-Tess";
          email = "vgfractal@gmail.com";
        };
      };
    };
  };
}
