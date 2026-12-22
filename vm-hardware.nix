# Disk layout for the VM test host (`nixosConfigurations.vm-mac-nex`).
# Matches the partition commands in README.md → "Try it in a VM first".
# The real laptop uses its own generated hardware-configuration.nix instead.
{ lib, ... }:

{
  # configuration.nix sets "lappy"; the VM host gets its own name
  networking.hostName = lib.mkForce "vm-mac-nex";
  hardware.graphics.enable = true;

  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "virtio_pci"
    "virtio_blk"
    "sr_mod"
    "usbhid"
    "sd_mod"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ ];
  boot.extraModulePackages = [ ];

  # Partitioned with filesystem labels (BOOT = ESP, nixos = root), so the
  # device paths don't depend on how QEMU names the disk.
  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/BOOT";
    fsType = "vfat";
    options = [ "fmask=0077" "dmask=0077" ];
  };

  swapDevices = [ ]; # no swap — it's a throwaway test VM
}
