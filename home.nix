# Per-user setup, managed by Home Manager (wired up in configuration.nix,
# which also sets home.stateVersion): the zsh + starship shell and the config
# files placed in ~/.config. System packages and services stay in
# configuration.nix.
{ pkgs, lib, ... }:

let
  # Logo + preset shown when a shell starts and by `cls`
  # (on Arch this was /usr/share/fastfetch/presets/examples/13.jsonc)
  fastfetchCmd = "fastfetch -l small -c ${pkgs.fastfetch}/share/fastfetch/presets/examples/13.jsonc";
in
{
  # ─── Shell: zsh + oh-my-zsh ─────────────────────────────────────────────
  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;          # zsh-autosuggestions
    syntaxHighlighting.enable = true;      # zsh-syntax-highlighting
    historySubstringSearch.enable = true;  # zsh-history-substring-search (Up/Down)
    oh-my-zsh = {
      enable = true;
      theme = "";                          # starship draws the prompt
      plugins = [ "git" "sudo" "docker" ];
    };
    shellAliases = {
      ls = "eza --icons=auto";
      ll = "ls -lah";
      cat = "bat";
      cls = "clear && ${fastfetchCmd}";
      docker = "sudo docker";
      lzd = "sudo lazydocker";
    };
    initContent = fastfetchCmd; # end of ~/.zshrc: greet every new shell
  };

  # Ctrl-R history, Ctrl-T files, Alt-C directories (was the oh-my-zsh fzf plugin)
  programs.fzf.enable = true;

  # ─── Prompt: starship ───────────────────────────────────────────────────
  programs.starship = {
    enable = true;
    # Nerd Font symbols from config/starship.toml, compact layout on top
    settings = lib.recursiveUpdate (builtins.fromTOML (builtins.readFile ./config/starship.toml)) {
      add_newline = false;
      command_timeout = 1300;
      scan_timeout = 50;
      format = "$username$hostname$directory$git_branch$git_status$nix_shell$character";
      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
      };
      nix_shell = {
        symbol = " ";
        format = "[$symbol]($style)";
      };
    };
  };

  home.packages = with pkgs; [ 
    eza
    bat
    lazydocker
    signal-desktop
  ];
  home.sessionPath = [ "$HOME/.local/bin" ];

  # ─── Config files ───────────────────────────────────────────────────────
  # ~/.config/hypr/* become read-only links into the Nix store. Edit the files
  # in ./hypr/ and rebuild to apply. Hyprland and hyprlock read their files
  # on reload/start; hypridle needs `systemctl --user restart hypridle`.
  home.file.".vimrc".source = ./config/.vimrc;
  xdg.configFile = {
    "hypr/hyprland.lua".source = ./hypr/hyprland.lua;
    "hypr/hyprlock.conf".source = ./hypr/hyprlock.conf;
    "hypr/hypridle.conf".source = ./hypr/hypridle.conf;
    "ghostty/config.ghostty".source = ./ghostty/config.ghostty;
    "wallpaper/wallpaper.gif".source = ./wallpaper/wallpaper.gif;
  };
  xdg.configFile."Quickshell" = {
    source = ./quickshell;
    recursive = true;
  };
  xdg.configFile."wlogout" = {
    source = ./wlogout;
    recursive = true;
  };
}
