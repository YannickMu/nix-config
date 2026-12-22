{ pkgs, ... }:

let
  # ─── EDIT ME ────────────────────────────────────────────────────────────
  username = "smuely";      # your Linux user name
  timezone = "Europe/Zurich"; # TODO: set your actual timezone
  consoleKeyMap = "de_CH-latin1"; # text console + LUKS passphrase prompt (kbd keymap name)
  xkbLayout = "ch";               # X11/xkb layout name (Swiss German); Hyprland needs kb_layout in hyprland.conf
  stateVersion = "26.11";         # NixOS release you first install with — never change afterwards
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

  # ─── Networking ─────────────────────────────────────────────────────────
  networking.hostName = "lappy";
  networking.networkmanager.enable = true;

  # ─── Locale / keyboard ──────────────────────────────────────────────────
  time.timeZone = timezone;
  i18n.defaultLocale = "en_GB.UTF-8";
  console.keyMap = consoleKeyMap;
  console.earlySetup = true; # load the keymap in initrd, i.e. at the LUKS passphrase prompt
  services.xserver.xkb.layout = xkbLayout;

  # ─── User ───────────────────────────────────────────────────────────────
  users.users.${username} = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "audio" "video" ];
    shell = pkgs.zsh;
  };
  security.sudo.wheelNeedsPassword = true;

  # ─── Shell: zsh + oh-my-zsh ─────────────────────────────────────────────
  programs.zsh = {
    enable = true;
    autosuggestions.enable = true;
    syntaxHighlighting.enable = true;
    ohMyZsh = {
      enable = true;
      theme = "robbyrussell";
      plugins = [ "git" "sudo" "command-not-found" ];
    };
  };

  # ─── Desktop: Hyprland ──────────────────────────────────────────────────
  programs.hyprland = {
    enable = true;
    withUWSM = true; # modern way to launch the session
  };
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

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
    foot        # fallback terminal (Ghostty above is primary)

    # Essentials
    git
    wget
  ];

  # Audio: PipeWire (replaces PulseAudio/JACK, needed for a modern desktop)
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true; # useful if you ever go beyond notation into DAWs
  };

  system.stateVersion = stateVersion; # set in the EDIT ME block
}
