#!/usr/bin/env bash

WALLPAPER_DIR="$HOME/Pictures/wallpaper"
STATE_FILE="$HOME/.config/quickshell/lumenqs/last-wallpaper"
WALLPAPER_SCRIPT="$HOME/.config/quickshell/wallpaper.sh"

NEWEST=$(find "$WALLPAPER_DIR" -type f -printf '%T@ %p\n' 2>/dev/null | sort -rn | head -1 | cut -d' ' -f2-)

if [ -z "$NEWEST" ]; then
    exit 0
fi

LAST=$(cat "$STATE_FILE" 2>/dev/null || echo "")

if [ "$NEWEST" != "$LAST" ]; then
    "$WALLPAPER_SCRIPT" "$NEWEST"
    echo "$NEWEST" > "$STATE_FILE"
fi
