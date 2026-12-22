# Per-user dotfiles, managed by Home Manager (wired up in configuration.nix,
# which also sets home.stateVersion). Packages and services stay in
# configuration.nix; this file only places config files in ~/.config.
{ ... }:

{
  # ~/.config/hypr/* become read-only links into the Nix store. Edit the files
  # in ./hypr/ and rebuild to apply. Hyprland and hyprlock read their files
  # on reload/start; hypridle needs `systemctl --user restart hypridle`.
  xdg.configFile = {
    "hypr/hyprland.lua".source = ./hypr/hyprland.lua;
    "hypr/hyprlock.conf".source = ./hypr/hyprlock.conf;
    "hypr/hypridle.conf".source = ./hypr/hypridle.conf;
    "ghostty/config.ghostty".source = ./ghostty/config.ghostty;
    "wallpaper/wallpaper.gif".source = ./wallpaper/wallpaper.gif;
    "./starship.toml".source = ./config/starship.toml;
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
