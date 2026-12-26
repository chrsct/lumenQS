#!/usr/bin/env bash
set -euo pipefail

echo "This will remove LumenQS from ~/.config/quickshell/lumenqs and restore your latest backups (if any)."
echo "Your wallpapers in ~/Pictures/wallpaper and installed packages will NOT be deleted."
read -rp "Continue? [y/N]: " CONFIRM
if [[ ! "$CONFIRM" =~ ^[Yy]$ ]]; then
  echo "Cancelled."
  exit 0
fi

pkill -f "quickshell.*lumenqs" 2>/dev/null || true

if [ -d "$HOME/.config/quickshell/lumenqs" ]; then
  rm -rf "$HOME/.config/quickshell/lumenqs"
  echo "Removed ~/.config/quickshell/lumenqs"
fi

if [ -f "$HOME/.config/quickshell/wallpaper.sh" ]; then
  rm -f "$HOME/.config/quickshell/wallpaper.sh"
fi

LATEST_QS_BAK="$(ls -dt "$HOME/.config/quickshell"/lumenqs.bak.* 2>/dev/null | head -n 1 || true)"
if [ -n "$LATEST_QS_BAK" ] && [ -d "$LATEST_QS_BAK" ]; then
  mv "$LATEST_QS_BAK" "$HOME/.config/quickshell/lumenqs"
  echo "Restored backup: $LATEST_QS_BAK"
fi

LATEST_HYPR_BAK="$(ls -t "$HOME/.config/hypr"/hyprland.lua.bak.* 2>/dev/null | head -n 1 || true)"
if [ -n "$LATEST_HYPR_BAK" ] && [ -f "$LATEST_HYPR_BAK" ]; then
  mv "$LATEST_HYPR_BAK" "$HOME/.config/hypr/hyprland.lua"
  echo "Restored backup: $LATEST_HYPR_BAK"
fi

LATEST_KITTY_BAK="$(ls -t "$HOME/.config/kitty"/kitty.conf.bak.* 2>/dev/null | head -n 1 || true)"
if [ -n "$LATEST_KITTY_BAK" ] && [ -f "$LATEST_KITTY_BAK" ]; then
  mv "$LATEST_KITTY_BAK" "$HOME/.config/kitty/kitty.conf"
  echo "Restored backup: $LATEST_KITTY_BAK"
fi

rm -f "$HOME/.config/kitty/lumenqs-theme.conf"

echo "Uninstall complete. Reboot or log out and back in."
