{
  description = "Personal NixOS configuration (lappy)";

  inputs = {
    # Unstable gives us recent versions of Ghostty, Zed and Hyprland options.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs, ... }@inputs: {
    # Rebuild with:  sudo nixos-rebuild switch --flake /etc/nix-config#lappy
    nixosConfigurations.lappy = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = inputs // { isVM = false; };
      modules = [
        ./configuration.nix
        ./hardware-configuration.nix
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
      ];
    };
  };
}
