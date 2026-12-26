#!/usr/bin/env bash

WALL="$1"
OUT="$HOME/.config/quickshell/lumenqs/colors.json"

if [ -z "$WALL" ]; then
  echo "Usage: $0 <wallpaper-path>" >&2
  exit 1
fi

if command -v hyprctl >/dev/null 2>&1; then
  hyprctl hyprpaper preload "$WALL" 2>/dev/null || true
  hyprctl hyprpaper wallpaper ",$WALL" 2>/dev/null || true
fi
if command -v awww >/dev/null 2>&1; then
  pgrep -x awww-daemon >/dev/null 2>&1 || (awww-daemon >/dev/null 2>&1 & sleep 0.3)
  awww img "$WALL" --transition-type grow --transition-pos center --transition-duration 1.8 --transition-bezier .22,1,.36,1 --transition-fps 60 2>/dev/null || true
elif command -v swww >/dev/null 2>&1; then
  swww img "$WALL" --transition-type grow --transition-pos center --transition-duration 0.9 --transition-bezier .05,.9,.1,1.0 --transition-fps 60 2>/dev/null || true
fi

if command -v wal >/dev/null 2>&1; then
  wal -i "$WALL" -q >/dev/null 2>&1
  if [ -f "$HOME/.cache/wal/colors.json" ]; then
    jq '{
        background: .special.background,
        surface: .colors.color0,
        surface_high: .colors.color8,
        primary: .colors.color4,
        on_surface: .special.foreground,
        on_surface_variant: .colors.color7
    }' "$HOME/.cache/wal/colors.json" > "$OUT"
    echo "Theme updated from $WALL (pywal)"
    exit 0
  fi
fi

if command -v matugen >/dev/null 2>&1; then
  CACHE="$HOME/.config/quickshell/lumenqs/wallpaper-colors.json"
  if matugen image "$WALL" --json hex --prefer=lightness > "$CACHE" 2>/dev/null; then
    jq '{
        background: .colors.background.dark.color,
        surface: .colors.surface_container_low.dark.color,
        surface_high: .colors.surface_container_high.dark.color,
        primary: .colors.primary.dark.color,
        on_surface: .colors.on_surface.dark.color,
        on_surface_variant: .colors.on_surface_variant.dark.color
    }' "$CACHE" > "$OUT"
    echo "Theme updated from $WALL (matugen)"
    exit 0
  fi
fi

echo "No color generator found (install python-pywal or matugen)" >&2
exit 1
