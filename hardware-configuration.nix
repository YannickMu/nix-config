# ─── PLACEHOLDER ──────────────────────────────────────────────────────────
# This file describes *your* disk partitions and kernel modules — it cannot
# be guessed from another machine, so you must generate it on the laptop.
#
# 1. Boot the NixOS installer on the laptop
# 2. Run:  sudo nixos-generate-config --root /mnt
# 3. Copy /mnt/etc/nixos/hardware-configuration.nix over this file
#    (e.g. from the laptop:  scp it into this repo, or just edit in place)
#
# Until you do that, evaluating this flake fails with the error below.
throw ''
  hardware-configuration.nix is a placeholder.
  Boot the NixOS installer on your laptop and run:
    sudo nixos-generate-config --root /mnt
  Then copy /mnt/etc/nixos/hardware-configuration.nix into this repo
  (see README.md, "First install" step 4).
''
