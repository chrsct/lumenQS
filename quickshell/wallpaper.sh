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

if command -v magick >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
  magick "$WALL" -resize 96x96! -colors 24 -unique-colors txt:- 2>/dev/null | python3 -c '
import sys, re, colorsys, json

best = None
best_score = -1.0
for line in sys.stdin:
    m = re.search(r"#([0-9A-Fa-f]{6})", line)
    if not m:
        continue
    hx = m.group(1)
    r, g, b = int(hx[0:2], 16)/255.0, int(hx[2:4], 16)/255.0, int(hx[4:6], 16)/255.0
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    score = s * (1.0 - abs(v - 0.65))
    if score > best_score and s > 0.15 and 0.18 < v < 0.95:
        best_score = score
        best = (h, s, v)

def hsl_hex(h, s, l):
    r, g, b = colorsys.hls_to_rgb(h, l, s)
    return "#{:02X}{:02X}{:02X}".format(int(r*255), int(g*255), int(b*255))

if best:
    h, s, v = best
    accent = hsl_hex(h, min(0.85, max(0.45, s)), 0.58)
    bg = hsl_hex(h, min(0.22, s * 0.35), 0.09)
    surf = hsl_hex(h, min(0.24, s * 0.35), 0.15)
    surf_high = hsl_hex(h, min(0.26, s * 0.35), 0.22)
    on_surf = hsl_hex(h, 0.12, 0.90)
    on_surf_var = hsl_hex(h, 0.10, 0.68)
    l_bg = hsl_hex(h, min(0.18, s * 0.28), 0.91)
    l_surf = hsl_hex(h, min(0.20, s * 0.30), 0.85)
    l_surf_high = hsl_hex(h, min(0.22, s * 0.32), 0.78)
    out = {
        "background": bg,
        "surface": surf,
        "surface_high": surf_high,
        "primary": accent,
        "on_surface": on_surf,
        "on_surface_variant": on_surf_var,
        "light_background": l_bg,
        "light_surface": l_surf,
        "light_surface_high": l_surf_high,
    }
    with open(sys.argv[1], "w") as f:
        json.dump(out, f, indent=2)
    sys.exit(0)
sys.exit(1)
' "$OUT" && exit 0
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
    exit 0
  fi
fi
