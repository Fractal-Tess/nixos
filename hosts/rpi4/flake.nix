{
  description = "Home Manager configuration for rpi4 on Debian";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/c555305170f8bdcc9d420912c04cdf3d6d61d08c";
    home-manager = {
      url = "github:nix-community/home-manager/b477e688fdb29844e805cc87dd2417875fbdb853";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, home-manager, ... }:
    let
      pkgs = nixpkgs.legacyPackages.aarch64-linux;
    in
    {
      homeConfigurations.rpi4 = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [
          {
            home.username = "fractal-tess";
            home.homeDirectory = "/home/fractal-tess";
            home.stateVersion = "26.05";
            home.packages = with pkgs; [
              bat
              btop
              bun
              curl
              direnv
              eza
              fd
              fzf
              git
              jq
              neovim
              nodejs_22
              ripgrep
              tmux
              uv
              yt-dlp
              zellij
              zoxide
            ];
            programs.home-manager.enable = true;
            targets.genericLinux.enable = true;
          }
        ];
      };
    };
}
