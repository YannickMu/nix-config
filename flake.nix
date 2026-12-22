{
  description = "Personal NixOS configuration (lappy)";

  inputs = {
    # Unstable gives us recent versions of Ghostty, Zed and Hyprland options.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Per-user dotfiles (home.nix). master tracks nixos-unstable.
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, ... }@inputs: {
    # Rebuild with:  sudo nixos-rebuild switch --flake /etc/nix-config#lappy
    nixosConfigurations.lappy = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = inputs // { isVM = false; };
      modules = [
        ./configuration.nix
        ./hardware-configuration.nix
        home-manager.nixosModules.home-manager
      ];
    };

    # VM test host (UTM/QEMU on a Mac — see README "Try it in a VM first").
    # aarch64 so it runs under native virtualization on Apple Silicon.
    nixosConfigurations.vm-mac-nex = nixpkgs.lib.nixosSystem {
      system = "aarch64-linux";
      # isVM lets configuration.nix skip laptop-only bits (Discord) in the VM
      specialArgs = inputs // { isVM = true; };
      modules = [
        ./configuration.nix
        ./vm-hardware.nix
        home-manager.nixosModules.home-manager
      ];
    };
  };
}
