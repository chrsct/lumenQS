# LumenQS

A minimal Hyprland shell built with [Quickshell](https://quickshell.outfoxxed.me/).

<details>
<summary><strong>What's included</strong></summary>

| Component | Highlights |
| :--- | :--- |
| **Top Bar** | Workspaces, live `cava` media pill, system tray, 3-bar perf pill, battery wave, light/dark toggle, clock |
| **Side Menu** | Theme swatches, volume & brightness sliders, power profiles, keep awake, eye care, calendar |
| **Quick Hub** | Bottom-right Wi-Fi & Bluetooth (BlueZ) drawers |
| **App Launcher** | 4-column app grid with search & arrow-key navigation |
| **Wallpaper Picker** | `awww` animated transitions + `pywal` auto-theming |
| **Settings** | Custom theme maker, fonts, date/time formats, live Hyprland display controls, power |
| **System UI** | Grouped notifications, PAM lock screen, volume/brightness OSD |
| **Extras** | Matching `hyprland.lua`, `kitty`, and `fastfetch` configs |

</details>

<details>
<summary><strong>Keybinds</strong></summary>

| Keybind | Action |
| :--- | :--- |
| `Super` (tap) | App launcher |
| `Super + M` | Side menu |
| `Super + ,` | Settings |
| `Super + L` | Wallpaper picker |
| `Super + Q` | Terminal (Kitty) |
| `Super + C` | Close window |
| `Super + E` | File manager |
| `Super + V` | Toggle floating |
| `Super + S` | Special workspace |
| `XF86Audio*` | Volume / Mute + OSD |
| `XF86MonBrightness*` | Brightness + OSD |

</details>

## Install

```bash
git clone https://github.com/chrsct/lumenQS.git ~/lumenQS
cd ~/lumenQS
./install.sh
```

Reboot or log out and back in when it finishes.

## Uninstall

```bash
~/lumenQS/uninstall.sh
```

Restores your previous backups without deleting wallpapers or packages.

## Supported Systems

| System | Status | Notes |
| :--- | :--- | :--- |
| **Arch-based** (Arch, CachyOS, EndeavourOS) | Supported | Full auto-install |
| **Fedora-based** | Partial | Needs `quickshell`, `awww`, `hyprsunset` via COPR/source |
| **Debian / Ubuntu-based** | Partial | Needs `quickshell`, `awww`, `hyprsunset` from source |
| **Void (xbps) / NixOS / Gentoo** | Not supported | Manual setup |

## License

[LICENSE](LICENSE)
