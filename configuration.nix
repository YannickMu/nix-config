{ config, pkgs, lib, isVM, ... }:

let
  # ─── EDIT ME ────────────────────────────────────────────────────────────
  username = "smuely";      # your Linux user name
  passwordHash = "$6$Tbu0XAAjw98Fq.XH$yXUo1fAT0hvxY9Jd38.A1/OQMFkFxBDCHOo/W3XfoVAbL4IyC2mjWNFdfw5VxuU3BOgIzsr/Z5BDjG2EsEYNG";
  timezone = "Europe/Zurich"; # TODO: set your actual timezone
  consoleKeyMap = "de_CH-latin1"; # text console + LUKS passphrase prompt (kbd keymap name)
  xkbLayout = "ch";               # X11/xkb layout name (Swiss German); Hyprland needs kb_layout in hyprland.conf
  stateVersion = "26.11";         # NixOS release you first install with — never change afterwards
  # SSH public keys allowed to log in to lappy (key-only there), e.g.
  # "ssh-ed25519 AAAA... you@macbook"
  sshKeys = [ "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIN4ONG+2GoLiu6Yaeifod48yTGfnWmethmG8ayf4ivnoAAAABHNzaDo= ssh:" ];
in
{
  # ─── Boot ───────────────────────────────────────────────────────────────
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  # Old laptop + small SSD: keep only 5 generations around
  boot.loader.systemd-boot.configurationLimit = 5;

  # ─── Nix itself ─────────────────────────────────────────────────────────
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.auto-optimise-store = true; # hardlink duplicate store paths (saves disk)
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 16 * 1024; # megabytes (8 GiB)
    }
  ];
  virtualisation.docker.enable = true;
  services.upower = {
    enable = true;
    percentageLow = 20;
    percentageCritical = 5;
    percentageAction = 4;
    criticalPowerAction = "Hibernate";
  };

  # ─── Networking ─────────────────────────────────────────────────────────
  networking.hostName = "lappy";
  services.resolved = {
    enable = true;
    settings.Resolve.FallbackDNS = [ "1.1.1.1" ]; # configure cloudflare dns server as backup
  };
  networking.networkmanager.enable = true;
  services.tailscale.enable = true;
  networking.firewall = {
    enable = true;
    trustedInterfaces = [ config.services.tailscale.interfaceName ];
    allowedUDPPorts = [ config.services.tailscale.port ];
  };

  # ─── Locale / keyboard ──────────────────────────────────────────────────
  time.timeZone = timezone;
  i18n.defaultLocale = "en_GB.UTF-8";
  console.keyMap = consoleKeyMap;
  console.earlySetup = true; # load the keymap in initrd, i.e. at the LUKS passphrase prompt
  services.xserver.xkb.layout = xkbLayout;

  # ─── User ───────────────────────────────────────────────────────────────
  users.users.${username} = {
    isNormalUser = true;
    initialHashedPassword = "${passwordHash}";
    extraGroups = [ "wheel" "networkmanager" "audio" "video" ];
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = sshKeys;
  };
  security.sudo.wheelNeedsPassword = true;

  # ─── Shell: zsh (oh-my-zsh, plugins, starship, aliases: see home.nix) ───
  programs.zsh = {
    enable = true;                # still required: zsh is the login shell
    enableGlobalCompInit = false; # oh-my-zsh in home.nix runs compinit itself
  };
  # completions for system packages, as Home Manager's zsh module asks for
  environment.pathsToLink = [ "/share/zsh" ];

  # ─── Desktop: Hyprland ──────────────────────────────────────────────────
  programs.hyprland = {
    enable = true;
    withUWSM = true; # modern way to launch the session
  };
  # Screen lock + idle daemon (configs in ./hypr/, placed in ~/.config/hypr by home.nix)
  programs.hyprlock.enable = true;
  services.hypridle.enable = true;
  # hyprlock does fingerprint auth itself (auth { fingerprint:enabled } in
  # hyprlock.conf); keep pam_fprintd out of its PAM stack so they don't both
  # grab the reader and password unlock doesn't wait for a fingerprint timeout.
  security.pam.services.hyprlock.fprintAuth = false;
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  # ─── Home Manager: per-user dotfiles (see home.nix) ─────────────────────
  home-manager = {
    useGlobalPkgs = true;              # reuse this system's nixpkgs (incl. allowUnfree)
    useUserPackages = true;            # HM packages go to /etc/profiles/per-user
    backupFileExtension = "hm-backup"; # move existing files aside instead of failing
    users.${username} = {
      imports = [ ./home.nix ];
      home.stateVersion = stateVersion;
    };
  };

  # ─── Fonts ──────────────────────────────────────────────────────────────
  fonts.packages = [ pkgs.nerd-fonts.fira-code ]; # "FiraCode Nerd Font" (hyprlock labels)

  # ─── Bluetooth ──────────────────────────────────────────────────────────
  hardware.bluetooth.enable = true;
  services.blueman.enable = true; # blueman-manager + blueman-applet (started by hyprland.lua)

  # ─── File manager: Thunar ───────────────────────────────────────────────
  programs.thunar.enable = true;
  services.gvfs.enable = true;    # trash, USB/phone mounting in Thunar
  services.tumbler.enable = true; # thumbnails in Thunar

  # ─── Packages ───────────────────────────────────────────────────────────
  environment.systemPackages = with pkgs; [
    # Desktop utilities that pair well with Hyprland
    ghostty     # primary terminal (no NixOS module at this nixpkgs rev; install as package)
    kitty
    vim
    grim        # screenshots
    slurp       # region selection for screenshots
    wl-clipboard
    wofi        # app launcher
    awww        # wallpaper daemon (formerly swww): `awww-daemon`, then `awww img <file>`
    foot        # fallback terminal (Ghostty above is primary)
    swaynotificationcenter # notification daemon (`swaync`), shows notify-send messages
    libnotify   # provides the notify-send command itself
    wlogout     # power menu (SUPER+Esc)
    bibata-cursors # Bibata-Modern-Ice cursor theme
    brightnessctl  # brightness keys + hypridle dimming
    fastfetch
    obsidian
    keepassxc
    quickshell
    cava        # audio visualizer, feeds the Quickshell bars over the wallpaper
    htop
    nwg-displays
    cifs-utils

    # Music & media
    musescore    # MuseScore 4
    muse-sounds-manager # MuseSounds
    audacity
    ffmpeg

    # Communication (skipped in the VM — see flake.nix isVM flag)
  ] ++ lib.optionals (!isVM) [
    discord
  ] ++ [
    # Games (from our earlier chat 🙂)
    prismlauncher  # Minecraft

    # Essentials
    git
    wget

    zed-editor  # editor (no NixOS module at this nixpkgs rev; install as package)
  ];

  # ─── Terminals / editors ────────────────────────────────────────────────
  # Note: both programs.ghostty and programs.zed-editor (NixOS modules) were
  # removed from nixpkgs unstable at this rev, so both are installed as plain
  # packages in systemPackages above.
  # Ghostty reads its config from ~/.config/ghostty/config (XDG), per-user;
  # Zed reads ~/.config/zed/settings.json likewise.

  # ─── Browser ────────────────────────────────────────────────────────────
  programs.firefox.enable = true;

  programs.thunderbird = {
    enable = true;
    languagePacks = [ "de" "en-GB" ];
  };

  # ─── Music & media ──────────────────────────────────────────────────────
  # (MuseScore, Audacity, ffmpeg and Prism Launcher are in systemPackages above)

  # Audio: PipeWire (replaces PulseAudio/JACK, needed for a modern desktop)
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # --- SSH service --------------------------------------------------------
  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      # Passwords only in the VM; lappy is key-only (add keys to sshKeys above)
      PasswordAuthentication = isVM;
      KbdInteractiveAuthentication = isVM;
      PermitRootLogin = "no";
      AllowUsers = [ username ];
      MaxAuthTries = 3;
      PerSourcePenalties = "crash:3600s authfail:3600s max:86400s";
    };
  };

  # ─── Fingerprint (fprintd) ──────────────────────────────────────────────
  services.fprintd.enable = true;
  # NOTE: some laptop sensors (e.g. newer Goodix ones) need vendor drivers:
  # services.fprintd.tod.enable = true;
  # services.fprintd.tod.driver = pkgs.libfprint-2-tod1-goodix;

  security.pam.services = {
    sudo.fprintAuth = true;
    login.fprintAuth = true;
  };

  # ─── VPN (openvpn) ──────────────────────────────────────────────────────
  # Put your .ovpn file(s) at the path below, then:
  #   sudo systemctl start openvpn-<name>
  services.openvpn.servers = {
    # TODO: rename "personal" and point to your real .ovpn file
    personal = {
      config = '' config /etc/nixos/vpn/personal.ovpn '';
      updateResolvConf = true; # keep DNS in sync while the tunnel is up
      autoStart = !isVM; # the VM has no .ovpn file, so don't start it at boot there
    };
  };

  # ─── Misc system services ───────────────────────────────────────────────
  services.fwupd.enable = true;  # firmware updates
  # Wi-Fi/Bluetooth firmware blobs + CPU microcode (off by default; installer has it on)
  hardware.enableRedistributableFirmware = true;
  programs.gnupg.agent.enable = true;

  # Allow unfree packages (Discord, some codecs)
  nixpkgs.config.allowUnfree = true;

  system.stateVersion = stateVersion; # set in the EDIT ME block
}
