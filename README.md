# Personal NixOS config

Flake-based NixOS configuration for the personal laptop.

```
nix-config/
├── flake.nix                  # entry point — defines "lappy" + "vm-mac-nex" hosts
├── configuration.nix          # everything declarative lives here
├── home.nix                   # Home Manager: links hypr/ configs into ~/.config/hypr
├── hypr/                      # hyprland.lua, hyprlock.conf, hypridle.conf
├── hardware-configuration.nix # generated on the laptop (placeholder for now!)
├── vm-hardware.nix            # disk layout for the VM test host
└── README.md
```

## What's enabled

- **Hyprland** (Wayland compositor) + wofi launcher, grim/slurp screenshots
- **hyprlock** screen lock + **hypridle** idle daemon
- **awww** wallpaper daemon (animated GIFs supported; formerly `swww`)
- **Quickshell** bar + music pop-out, plus a **cava** visualizer over the
  wallpaper while music plays (not YouTube or tracks without an artist; rules
  in `quickshell/modules/singletons/Music.qml`)
- **swaync** notifications (`notify-send` via libnotify), **wlogout** power menu
- **Bibata** cursor, **FiraCode Nerd Font**
- **Bluetooth** + **blueman**
- **Thunar** file manager (with trash/USB mounting + thumbnails)
- **Ghostty** terminal, **zsh** + **oh-my-zsh** + **starship** prompt (in `home.nix`), **fastfetch**
- **Zed** editor, **Firefox**
- **MuseScore 4**, **Audacity**, **ffmpeg**
- **Discord** (laptop only)
- **fprintd** (fingerprint login)
- **openvpn** as a systemd service
- PipeWire audio (with JACK support for future music work)
- Minecraft via **Prism Launcher**
- **Home Manager** for per-user dotfiles (the `hypr/` configs)
- Store-garbage collection + 5-generation boot limit (small SSD friendly)

## Try it in a VM first (optional)

Before touching the laptop, you can rehearse the whole install in a VM on your
Mac. The flake has a dedicated `vm-mac-nex` host (`nixosConfigurations.vm-mac-nex`)
for this —
it's aarch64 so it runs natively on Apple Silicon, with a fixed virtual disk
layout, so **no `nixos-generate-config` needed**.

What this proves: your flake evaluates and builds, the install commands work
end to end, and NixOS boots to a working system.
What it can't prove: Hyprland GPU acceleration (likely poor in a VM), fprintd,
PipeWire latency, real Wi-Fi — those are bare-metal-only answers.

### 1. Set up the VM

```bash
brew install --cask utm
```

Download the **NixOS minimal ISO (aarch64)** from [nixos.org/download](https://nixos.org/download),
then in UTM: **Virtualize → Linux** → boot from the ISO.

- 4 GB RAM, 2 CPUs, ~40 GB virtual disk
- Networking: default "Shared" mode (NAT — internet just works)

### 2. Boot the ISO and prepare

In the VM console:

```bash
sudo -i
passwd          # set a root password (needed for scp in step 4)
```

### 3. Partition the virtual disk (labels must match `vm-hardware.nix`)

```bash
parted /dev/vda -- mklabel gpt
parted /dev/vda -- mkpart ESP fat32 1MiB 512MiB
parted /dev/vda -- set 1 esp on
parted /dev/vda -- mkpart primary 512MiB 100%
mkfs.fat -F 32 -n BOOT /dev/vda1
mkfs.ext4 -L nixos /dev/vda2
mount /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/boot
mount /dev/disk/by-label/BOOT /mnt/boot
```

### 4. Copy the config in from your Mac and install

In the VM, create the target's parent directory (`/mnt/etc` doesn't exist yet,
so scp would fail), start sshd and find the IP:

```bash
mkdir -p /mnt/etc
rm -rf /mnt/etc/nix-config   # only if retrying — otherwise scp nests a second copy inside
systemctl start sshd
ip a
```

On the Mac:

```bash
scp -r ~/nix-config root@<vm-ip>:/mnt/etc/nix-config
```

Back in the VM, check that `flake.nix` sits directly in that folder (not in
`/mnt/etc/nix-config/nix-config/`), then install:

```bash
ls /mnt/etc/nix-config/flake.nix
nixos-install --flake /mnt/etc/nix-config#vm-mac-nex
reboot   # eject the ISO in UTM first
```

After reboot, log in as root and run `passwd <your-username>` (the one from the
`EDIT ME` block) so you can log in as your user.

## First install (on the laptop)

### 1. Boot the installer and set the keyboard layout

Boot the [NixOS ISO](https://nixos.org/download) in **UEFI mode** (systemd-boot
is UEFI-only). Pick the release that matches `stateVersion` in the `EDIT ME`
block (currently `26.11`). The **Graphical ISO** has the easier network setup;
on the minimal ISO use `nmtui` to join Wi-Fi.

Switch the installer to the Swiss keyboard layout **before** doing anything
else:

```bash
sudo loadkeys de_CH-latin1
```

This matters for the disk encryption in step 2: the installer uses a US layout
by default, but the installed system asks for the LUKS passphrase with the
Swiss layout (`consoleKeyMap` + `console.earlySetup` in `configuration.nix`).
If you type the passphrase under a different layout than at boot, keys like
`y`/`z` and most symbols won't match and you can't unlock the disk. If you
ever change `consoleKeyMap`, keep this command in sync.

### 2. Partition, encrypt, and mount

The example below assumes the laptop has `/dev/nvme0n1` as its only disk. Replace
it with the correct name shown by `lsblk` before running these commands.

This layout uses a normal EFI System Partition (`/boot`) and a LUKS2-encrypted
root filesystem:

```bash
lsblk                              # verify the disk and partition names
sudo parted /dev/nvme0n1 -- mklabel gpt
sudo parted /dev/nvme0n1 -- mkpart ESP fat32 1MiB 512MiB
sudo parted /dev/nvme0n1 -- set 1 esp on
sudo parted /dev/nvme0n1 -- mkpart primary 512MiB 100%

# make sure you ran `loadkeys de_CH-latin1` (step 1) before typing the passphrase
sudo cryptsetup luksFormat /dev/nvme0n1p2
sudo cryptsetup open /dev/nvme0n1p2 cryptroot

sudo mkfs.fat -F 32 -n BOOT /dev/nvme0n1p1
sudo mkfs.ext4 -L nixos /dev/mapper/cryptroot

sudo mount /dev/mapper/cryptroot /mnt
sudo mkdir -p /mnt/boot
sudo mount /dev/disk/by-label/BOOT /mnt/boot
```

The passphrase asked for by `luksFormat` is required whenever the laptop boots.
Write it down using a recovery-safe method and keep a separate backup of the
LUKS header for the disk where possible:

```bash
sudo cryptsetup luksHeaderBackup /dev/nvme0n1p2 \
  --header-backup-file ~/luks-header-backup.img
```

Copy that backup off the machine (USB stick or scp to your Mac) — the live
installer's home directory is wiped on reboot.

### 3. Copy this config onto the new system

Put the config at `/mnt/etc/nix-config`, i.e. on the freshly mounted disk —
anything left in the live installer's home directory is gone after reboot.

In the installer:

```bash
sudo mkdir -p /mnt/etc
sudo passwd root          # needed for scp
sudo systemctl start sshd
ip a                      # note the laptop's IP
```

On the Mac:

```bash
scp -r ~/nix-config root@<laptop-ip>:/mnt/etc/nix-config
```

(Or copy the folder from a USB stick: `sudo cp -r /path/to/usb/nix-config /mnt/etc/nix-config`.)
Check that `/mnt/etc/nix-config/flake.nix` exists — not nested one level deeper.

### 4. Generate the hardware config

With the LUKS mapper still open:

```bash
sudo nixos-generate-config --root /mnt
sudo cp /mnt/etc/nixos/hardware-configuration.nix /mnt/etc/nix-config/hardware-configuration.nix
```

`nixos-generate-config` should add a `boot.initrd.luks.devices` entry for
`cryptroot` and a root filesystem entry for `/dev/mapper/cryptroot`. This replaces
the placeholder — don't hand-edit it later unless you change disks.

For TPM2/PIN-based unattended unlock after the initial NixOS setup, configure
`boot.initrd.systemd.enable = true` and enroll the key separately with
`systemd-cryptenroll`; do not enable this until you have confirmed the normal
passphrase unlock works.

### 5. Personalize `configuration.nix`

Edit the `EDIT ME` block at the top of `/mnt/etc/nix-config/configuration.nix`:

- `username`
- `timezone`
- `consoleKeyMap` — text console + LUKS prompt (kbd name, e.g. `de_CH-latin1`)
- `xkbLayout` — X11/xkb name (e.g. `ch`); Hyprland has its own setting, see
  "After the first login" below
- `stateVersion` — the NixOS release of the ISO you install with (e.g. `26.11`).
  Never change it after the install: it isn't the NixOS version you run (that
  comes from the flake's nixpkgs), it pins defaults for stateful data.
- `sshKeys` — your SSH public key(s), e.g. the contents of `~/.ssh/id_ed25519.pub`
  on your Mac. SSH on `lappy` is key-only; with an empty list you can't log in
  over SSH at all. (The VM still allows passwords.)

### 6. VPN config (optional at install time)

Place your OpenVPN profile at `/etc/nixos/vpn/personal.ovpn` on the new system
(or adjust the path in `services.openvpn.servers`). On `lappy` the tunnel starts
automatically at boot; until the file exists, `openvpn-personal` just shows up as
a failed unit — add the file after the first boot and rebuild. (In the VM it
never starts on its own.)

### 7. Install

```bash
sudo nixos-install --flake /mnt/etc/nix-config#lappy
reboot
```

`nixos-install` asks for a root password at the end. After reboot, log in as
root and run `passwd <your-username>` so you can log in as your user.

## After the first login (Hyprland)

The Hyprland, hyprlock and hypridle configs live in this repo under `hypr/`
(adapted from [yannickmu/configs](https://github.com/yannickmu/configs)) and
Home Manager (`home.nix`) links them into `~/.config/hypr/`. They're read-only
links into the Nix store — edit the files in `hypr/`, rebuild, then
`hyprctl reload` (hypridle: `systemctl --user restart hypridle`).

Hyprland 0.57 only reads `hyprland.lua` (not `hyprland.conf`). The Swiss
keyboard layout is already set there (`kb_layout = "ch"`).

Files the configs expect in your home directory (not managed by Nix):

- `~/wallpaper/wallpaper.gif` — desktop wallpaper, set by **awww** at startup
  (to change it live: `awww img <file>`)
- `~/wallpaper/LockScreen.png` — hyprlock background
- `~/Bilder/Screenshots/` — created automatically by the SUPER+C screenshot bind

Fingerprint unlock in hyprlock needs an enrolled finger: `fprintd-enroll`.

Lock manually with SUPER+L or `loginctl lock-session`; hypridle dims after
~15 min, locks at 15 min, suspends at 20 min, and always locks before suspend.
hypridle runs as a systemd user service (enabled by `programs.hyprlock`), so
don't also start it from `hyprland.lua` — you'd get two instances.

## Everyday usage

```bash
# rebuild after editing configuration.nix (the config lives in /etc/nix-config)
sudo nixos-rebuild switch --flake /etc/nix-config#lappy

# update package versions
nix flake update

# free disk space manually (besides the weekly auto-GC)
sudo nix-collect-garbage -d

# bring the VPN up/down (on lappy it also starts automatically at boot)
sudo systemctl start openvpn-personal
sudo systemctl stop openvpn-personal
```

Boot into an older generation from the systemd-boot menu if anything ever
breaks — that's your safety net.

## Notes / caveats

- **`flake.lock` and Home Manager**: the lock file doesn't pin the
  `home-manager` input yet. The first `nixos-install` / `nixos-rebuild` adds it
  automatically (Nix prints `updating lock file … Added input 'home-manager'`).
  Copy the updated `flake.lock` back into this repo so the VM and the laptop
  build the same versions.
- **Git and flakes**: this folder is a git repository (and `scp -r` copies
  `.git` along), so Nix only sees files tracked by git. `git add` new files
  before building; changes to tracked files — like the generated
  `hardware-configuration.nix` — are picked up without committing.
- **fprintd**: if your fingerprint reader isn't detected (`fprintd-enroll`
  fails with "No devices available"), your sensor likely needs a vendor TOD
  driver — see the commented block in `configuration.nix` under fprintd.
- **MuseScore on Wayland**: if it renders oddly under Hyprland, it runs fine
  under XWayland (default behavior).
- **`stateVersion`** (in the `EDIT ME` block, default `26.11`): set it to the
  NixOS release of the ISO you install with and never change it afterwards.
  It's not the version you run — upgrades come from `nix flake update`; it only
  pins defaults for stateful data (databases, state directories, …), so changing
  it on an installed system can break those. The VM uses the same value, which
  is fine for a throwaway install.
