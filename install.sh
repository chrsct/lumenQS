#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$SCRIPT_DIR/quickshell"
TARGET_DIR="$HOME/.config/quickshell"

echo "==> Detecting system..."
if command -v pacman >/dev/null 2>&1; then
  echo "==> Arch-based system detected (pacman)"
  sudo pacman -S --needed \
    hyprland nautilus awww hyprsunset cava networkmanager bluez bluez-utils brightnessctl \
    wireplumber power-profiles-daemon jq libnotify \
    zsh-autosuggestions ttf-jetbrains-mono-nerd inter-font noto-fonts papirus-icon-theme
  sudo systemctl enable --now NetworkManager.service 2>/dev/null || true
  sudo systemctl enable --now bluetooth.service 2>/dev/null || true
  if command -v yay >/dev/null 2>&1; then
    yay -S --needed --noconfirm quickshell-git
    yay -S --needed --noconfirm otf-geist ttf-space-grotesk || true
    command -v wal >/dev/null 2>&1 || yay -S --needed --noconfirm pywal-git || true
  elif command -v paru >/dev/null 2>&1; then
    paru -S --needed --noconfirm quickshell-git
    paru -S --needed --noconfirm otf-geist ttf-space-grotesk || true
    command -v wal >/dev/null 2>&1 || paru -S --needed --noconfirm pywal-git || true
  else
    echo "Note: Install quickshell-git, pywal-git, otf-geist, and ttf-space-grotesk via yay/paru."
  fi
  fc-cache -f 2>/dev/null || true
elif command -v dnf >/dev/null 2>&1; then
  echo "==> Fedora-based system detected (dnf)"
  sudo dnf install -y \
    hyprland nautilus cava bluez brightnessctl wireplumber power-profiles-daemon \
    jq libnotify zsh-autosuggestions google-noto-sans-fonts papirus-icon-theme
  echo "Note: Install quickshell, awww, and hyprsunset from COPR or source on Fedora."
elif command -v apt >/dev/null 2>&1; then
  echo "==> Debian/Ubuntu-based system detected (apt)"
  sudo apt update
  sudo apt install -y \
    hyprland nautilus cava bluez brightnessctl wireplumber power-profiles-daemon \
    jq libnotify-bin zsh-autosuggestions fonts-inter fonts-noto papirus-icon-theme
  echo "Note: Install quickshell, awww, and hyprsunset from source on Debian/Ubuntu."
else
  echo "Warning: Unsupported package manager. Install dependencies manually."
fi

echo "==> Disabling dunst so LumenQS handles notifications..."
pkill -x dunst 2>/dev/null || true
systemctl --user disable --now dunst.service 2>/dev/null || true
systemctl --user mask dunst.service 2>/dev/null || true

echo "==> Installing LumenQS to $TARGET_DIR..."
mkdir -p "$TARGET_DIR" "$HOME/Pictures/wallpaper" "$HOME/.config/hypr" "$HOME/.config/kitty" "$HOME/.config/fastfetch"

if [ -d "$TARGET_DIR/lumenqs" ]; then
  mv "$TARGET_DIR/lumenqs" "$TARGET_DIR/lumenqs.bak.$(date +%Y%m%d%H%M%S)"
fi
cp -r "$SRC_DIR/lumenqs" "$TARGET_DIR/"
[ -f "$SRC_DIR/wallpaper.sh" ] && cp "$SRC_DIR/wallpaper.sh" "$TARGET_DIR/" && chmod +x "$TARGET_DIR/wallpaper.sh"
[ -f "$TARGET_DIR/lumenqs/watch-wallpaper.sh" ] && chmod +x "$TARGET_DIR/lumenqs/watch-wallpaper.sh"

if [ -f "$SCRIPT_DIR/extras/hyprland/hypr/hyprland.lua" ]; then
  [ -f "$HOME/.config/hypr/hyprland.lua" ] && cp "$HOME/.config/hypr/hyprland.lua" "$HOME/.config/hypr/hyprland.lua.bak.$(date +%Y%m%d%H%M%S)"
  cp "$SCRIPT_DIR/extras/hyprland/hypr/hyprland.lua" "$HOME/.config/hypr/hyprland.lua"
fi

if [ -f "$SCRIPT_DIR/extras/kitty/kitty.conf" ]; then
  [ -f "$HOME/.config/kitty/kitty.conf" ] && cp "$HOME/.config/kitty/kitty.conf" "$HOME/.config/kitty/kitty.conf.bak.$(date +%Y%m%d%H%M%S)"
  cp "$SCRIPT_DIR/extras/kitty/kitty.conf" "$HOME/.config/kitty/kitty.conf"
fi

if [ -f "$SCRIPT_DIR/extras/fastfetch/config.jsonc" ]; then
  cp "$SCRIPT_DIR/extras/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
fi

if [ -f "$SCRIPT_DIR/extras/wallpaper/default.jpeg" ] && [ ! -f "$HOME/Pictures/wallpaper/default.jpeg" ]; then
  cp "$SCRIPT_DIR/extras/wallpaper/default.jpeg" "$HOME/Pictures/wallpaper/default.jpeg"
fi

echo "==> Configuring Nautilus defaults..."
gsettings set org.gnome.nautilus.preferences default-folder-viewer 'icon-view' 2>/dev/null || true
gsettings set org.gnome.nautilus.icon-view default-zoom-level 'small' 2>/dev/null || true
gsettings set org.gnome.nautilus.preferences show-hidden-files false 2>/dev/null || true
gsettings set org.gnome.nautilus.preferences show-delete-permanently true 2>/dev/null || true
gsettings set org.gtk.gtk4.Settings.FileChooser sort-directories-first true 2>/dev/null || true
gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' 2>/dev/null || true

echo "==> Done! Reboot or log out and back in to start LumenQS."
