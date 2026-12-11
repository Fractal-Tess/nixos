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
        extraSpecialArgs.username = "fractal-tess";
        modules = [
          ./home.nix
          { targets.genericLinux.enable = true; }
        ];
      };
    };
}
