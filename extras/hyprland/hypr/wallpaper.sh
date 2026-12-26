#!/usr/bin/env bash
WALLPAPER_PATH="$1"

if [ -z "$WALLPAPER_PATH" ]; then
    echo "No wallpaper path provided."
    exit 1
fi

killall swaybg 2>/dev/null

swaybg -i "$WALLPAPER_PATH" -m fill &

echo "$WALLPAPER_PATH" > ~/.config/hypr/current_wallpaper
killall exodus 
