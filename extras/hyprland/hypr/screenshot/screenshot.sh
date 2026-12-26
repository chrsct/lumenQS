#!/bin/bash

LOCK_FILE="/tmp/screenshot.lock"
SCREENSHOT_DIR="$HOME/Pictures/Screenshots"

mkdir -p "$SCREENSHOT_DIR"
if [ -e "$LOCK_FILE" ]; then
    exit 1
fi

touch "$LOCK_FILE"
trap 'rm -f "$LOCK_FILE"' EXIT

FILENAME="$(date +%s_grim.png)"
FULL_PATH="$SCREENSHOT_DIR/$FILENAME"

if grim -g "$(slurp)" "$FULL_PATH"; then
    wl-copy < "$FULL_PATH"
    notify-send -a "Screenshot" "Screenshot Saved" "Copied to clipboard ($FILENAME)"
else
    notify-send -a "Screenshot" "Screenshot Cancelled" "No region selected"
fi

rm "$LOCK_FILE"
