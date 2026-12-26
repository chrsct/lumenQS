# LumenQS

A Hyprland shell built with [Quickshell](https://quickshell.outfoxxed.me/), featuring a wraparound screen frame and connected morphing drawers.

## Screenshots

| Desktop | Side Menu |
| :---: | :---: |
| ![Desktop](assets/desktop.png) | ![Menus](assets/menu.png) |

| App Launcher | Settings |
| :---: | :---: |
| ![App Launcher](assets/launcher.png) | ![Settings](assets/settings.png) |

| WiFi | Bluetooth |
| :---: | :---: |
| ![WiFi](assets/wifi.png) | ![Bluetooth](assets/bluetooth.png) |


<details>
<summary><strong>What's included</strong></summary>

| Component | Highlights |
| :--- | :--- |
| **Top Bar** | Workspaces, live media-visualizer, system tray, performance, battery, light/dark toggle, date & time |
| **Side Menu** | Theme swatches, volume & brightness sliders, power profiles, keep awake, eye care & calendar |
| **Quick Hub** | Wi-Fi & Bluetooth (BlueZ) drawers |
| **App Launcher** | 4-column app grid with search & arrow-key navigation |
| **Wallpaper** | `awww` animated transitions + `pywal` auto-theming |
| **Settings** | Custom theme maker, fonts, date/time formats, live Hyprland display controls, power |
| **System UI** | Grouped notifications, PAM lock screen, volume/brightness OSD |
| **Extras** | Matching `hyprland.lua`, `kitty`, and `fastfetch` configs |

</details>

<details>
<summary><strong>Keybinds</strong></summary>

| Keybind | Action |
| :--- | :--- |
| `Super` | App launcher |
| `Super + M` | Side menu |
| `Super + Shift + M` | Power menu (Lock / Sleep / Reboot / Shutdown) |
| `Super + ,` | Settings |
| `Super + L` | Wallpaper |
| `Super + Q` | Terminal (Kitty) |
| `Super + C` | Close window |
| `Super + E` | File manager |
| `Super + V` | Toggle floating |
| `Super + S` | Special workspace |
| `XF86Audio*` | Volume / Mute + OSD |
| `XF86MonBrightness*` | Brightness + OSD |

</details>

<details>
<summary><strong>Dependencies</strong></summary>

| Package | Used for |
| :--- | :--- |
| `quickshell-git` | Core shell framework (AUR) |
| `awww` | Animated wallpaper backend |
| `hyprsunset` | Eye care / night light |
| `cava` | Live audio visualizer in top bar |
| `networkmanager` | Wi-Fi drawer & controls |
| `bluez` / `bluez-utils` | Bluetooth drawer & controls |
| `wireplumber` | Volume slider & OSD (`wpctl`) |
| `brightnessctl` | Brightness slider & OSD |
| `power-profiles-daemon` | Power profile switcher |
| `libnotify` | System & settings notifications |
| `python-pywal` *(optional)* | Auto wallpaper color palette |
| `jq` | Palette JSON parsing |
| `ttf-jetbrains-mono-nerd`, `inter-font`, `noto-fonts` | UI & icon fonts |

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
