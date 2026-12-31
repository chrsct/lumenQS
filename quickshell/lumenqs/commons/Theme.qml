pragma Singleton
import Quickshell 0.1
import Quickshell.Io
import QtQuick

QtObject {
    id: theme

    readonly property string font: ShellState.fontFamily
    readonly property string iconFont: "JetBrainsMono Nerd Font"
    readonly property int fontSize: ShellState.fontSize
    readonly property int barHeight: 40
    readonly property int pillHeight: 30
    readonly property bool isZen: ShellState.themeMode === "zen"

    property color wallFrameBg: "#11111B"
    property color wallSurface: "#1E1E2E"
    property color wallSurfaceHigh: "#313244"
    property color wallAccent: "#89B4FA"
    property color wallTextPrimary: "#CDD6F4"
    property color wallTextMuted: "#A6ADC8"
    property color wallLightFrameBg: "#ECE8E4"
    property color wallLightSurface: "#E0DAD4"
    property color wallLightSurfaceHigh: "#D2C9C1"

    readonly property color zenFrameBg: "#171916"
    readonly property color zenSurface: "#222520"
    readonly property color zenSurfaceHigh: "#2F332C"
    readonly property color zenAccent: "#9DB88F"
    readonly property color zenTextPrimary: "#E8EAE5"
    readonly property color zenTextMuted: "#9BA396"

    readonly property color cbFrameBg: "#0A0E17"
    readonly property color cbSurface: "#161E2E"
    readonly property color cbSurfaceHigh: "#243047"
    readonly property color cbAccent: "#E69F00"
    readonly property color cbTextPrimary: "#FFFFFF"
    readonly property color cbTextMuted: "#D1D9E6"

    readonly property color monoFrameBg: "#111111"
    readonly property color monoSurface: "#1F1F1F"
    readonly property color monoSurfaceHigh: "#2E2E2E"
    readonly property color monoAccent: "#F5F5F5"
    readonly property color monoTextPrimary: "#FFFFFF"
    readonly property color monoTextMuted: "#A3A3A3"

    readonly property color nordFrameBg: "#242933"
    readonly property color nordSurface: "#3b4252"
    readonly property color nordSurfaceHigh: "#434c5e"
    readonly property color nordAccent: "#88c0d0"
    readonly property color nordTextPrimary: "#eceff4"
    readonly property color nordTextMuted: "#4c566a"

    readonly property color tokyoFrameBg: "#1a1b26"
    readonly property color tokyoSurface: "#1a1b26"
    readonly property color tokyoSurfaceHigh: "#292d3e"
    readonly property color tokyoAccent: "#7aa2f7"
    readonly property color tokyoTextPrimary: "#c0caf5"
    readonly property color tokyoTextMuted: "#565f89"

    property color frameBg: rawFrameBg
    property color surface: rawSurface
    property color surfaceHigh: rawSurfaceHigh

    Behavior on frameBg { ColorAnimation { duration: 480; easing.type: Easing.OutQuint } }
    Behavior on surface { ColorAnimation { duration: 480; easing.type: Easing.OutQuint } }
    Behavior on surfaceHigh { ColorAnimation { duration: 480; easing.type: Easing.OutQuint } }
    Behavior on accent { ColorAnimation { duration: 480; easing.type: Easing.OutQuint } }
    Behavior on textPrimary { ColorAnimation { duration: 420; easing.type: Easing.OutQuint } }
    Behavior on textMuted { ColorAnimation { duration: 420; easing.type: Easing.OutQuint } }
    property color accent: {
        if (ShellState.lightMode) {
            if (ShellState.themeMode === "custom") return Qt.darker(ShellState.customAccent, 1.15)
            if (ShellState.themeMode === "zen") return "#4A6B4E"
            if (ShellState.themeMode === "mono" || ShellState.themeMode === "monochrome") return "#111111"
            if (ShellState.themeMode === "nord") return "#4C6E91"
            if (ShellState.themeMode === "colorblind") return "#0072B2"
            if (ShellState.themeMode === "tokyonight") return "#34548A"
            return Qt.darker(wallAccent, 1.35)
        }
        if (ShellState.themeMode === "custom") return ShellState.customAccent
        if (ShellState.themeMode === "zen") return zenAccent
        if (ShellState.themeMode === "colorblind") return cbAccent
        if (ShellState.themeMode === "mono" || ShellState.themeMode === "monochrome") return monoAccent
        if (ShellState.themeMode === "nord") return nordAccent
        if (ShellState.themeMode === "tokyonight") return tokyoAccent
        return wallAccent
    }
    readonly property color lightFrameBg: "#DCE0E8"
    readonly property color lightSurface: "#CFD5E0"
    readonly property color lightSurfaceHigh: "#BCC4D2"
    readonly property color lightTextPrimary: "#1E293B"
    readonly property color lightTextMuted: "#475569"

    readonly property color rawFrameBg: {
        if (ShellState.lightMode) {
            if (ShellState.themeMode === "auto") return wallLightFrameBg
            if (ShellState.themeMode === "zen") return "#EFECE6"
            if (ShellState.themeMode === "mono" || ShellState.themeMode === "monochrome") return "#ECECEC"
            if (ShellState.themeMode === "colorblind") return "#F8FAFC"
            return Qt.tint(lightFrameBg, Qt.rgba(accent.r, accent.g, accent.b, 0.16))
        }
        if (ShellState.themeMode === "custom") return ShellState.customBg
        if (ShellState.themeMode === "zen") return zenFrameBg
        if (ShellState.themeMode === "colorblind") return cbFrameBg
        if (ShellState.themeMode === "mono" || ShellState.themeMode === "monochrome") return monoFrameBg
        if (ShellState.themeMode === "nord") return nordFrameBg
        if (ShellState.themeMode === "tokyonight") return tokyoFrameBg
        return wallFrameBg
    }
    readonly property color rawSurface: {
        if (ShellState.lightMode) {
            if (ShellState.themeMode === "auto") return wallLightSurface
            if (ShellState.themeMode === "zen") return "#E3DFD7"
            if (ShellState.themeMode === "mono" || ShellState.themeMode === "monochrome") return "#DFDFDF"
            if (ShellState.themeMode === "colorblind") return "#E8EEF5"
            return Qt.tint(lightSurface, Qt.rgba(accent.r, accent.g, accent.b, 0.22))
        }
        if (ShellState.themeMode === "custom") return Qt.lighter(ShellState.customBg, 1.35)
        if (ShellState.themeMode === "zen") return zenSurface
        if (ShellState.themeMode === "colorblind") return cbSurface
        if (ShellState.themeMode === "mono" || ShellState.themeMode === "monochrome") return monoSurface
        if (ShellState.themeMode === "nord") return nordSurface
        if (ShellState.themeMode === "tokyonight") return tokyoSurface
        return wallSurface
    }
    readonly property color rawSurfaceHigh: {
        if (ShellState.lightMode) {
            if (ShellState.themeMode === "auto") return wallLightSurfaceHigh
            if (ShellState.themeMode === "zen") return "#D4CFC5"
            if (ShellState.themeMode === "mono" || ShellState.themeMode === "monochrome") return "#CFCFCF"
            if (ShellState.themeMode === "colorblind") return "#D4DFEC"
            return Qt.tint(lightSurfaceHigh, Qt.rgba(accent.r, accent.g, accent.b, 0.28))
        }
        if (ShellState.themeMode === "custom") return Qt.lighter(ShellState.customBg, 1.75)
        if (ShellState.themeMode === "zen") return zenSurfaceHigh
        if (ShellState.themeMode === "colorblind") return cbSurfaceHigh
        if (ShellState.themeMode === "mono" || ShellState.themeMode === "monochrome") return monoSurfaceHigh
        if (ShellState.themeMode === "nord") return nordSurfaceHigh
        if (ShellState.themeMode === "tokyonight") return tokyoSurfaceHigh
        return wallSurfaceHigh
    }

    property color textPrimary: {
        if (ShellState.lightMode) {
            if (ShellState.themeMode === "zen") return "#232822"
            if (ShellState.themeMode === "mono" || ShellState.themeMode === "monochrome") return "#0A0A0A"
            if (ShellState.themeMode === "colorblind") return "#0A0E17"
            return lightTextPrimary
        }
        if (ShellState.themeMode === "zen") return zenTextPrimary
        if (ShellState.themeMode === "colorblind") return cbTextPrimary
        if (ShellState.themeMode === "mono" || ShellState.themeMode === "monochrome") return monoTextPrimary
        if (ShellState.themeMode === "nord") return nordTextPrimary
        if (ShellState.themeMode === "tokyonight") return tokyoTextPrimary
        return wallTextPrimary
    }
    property color textMuted: {
        if (ShellState.lightMode) {
            if (ShellState.themeMode === "zen") return "#5A6257"
            if (ShellState.themeMode === "mono" || ShellState.themeMode === "monochrome") return "#4A4A4A"
            if (ShellState.themeMode === "colorblind") return "#243047"
            return lightTextMuted
        }
        if (ShellState.themeMode === "zen") return zenTextMuted
        if (ShellState.themeMode === "colorblind") return cbTextMuted
        if (ShellState.themeMode === "mono" || ShellState.themeMode === "monochrome") return monoTextMuted
        if (ShellState.themeMode === "nord") return nordTextMuted
        if (ShellState.themeMode === "tokyonight") return tokyoTextMuted
        return wallTextMuted
    }

    readonly property real frameAlpha: 0.72
    readonly property real surfaceAlpha: 0.60
    readonly property real surfaceHighAlpha: 0.78
    readonly property real controlAlpha: 0.86
    readonly property real baseFrameAlpha: 0.72
    readonly property real activeFrameAlpha: 0.72
    readonly property real activeSurfaceAlpha: 0.72
    readonly property real activeSurfaceHighAlpha: 0.72
    readonly property real activeControlAlpha: 0.72
    readonly property real popupAlpha: 0.90
    readonly property real popupPillAlpha: 0.80

    readonly property color frameTranslucent: withAlpha(frameBg, activeFrameAlpha)
    readonly property color surfaceTranslucent: withAlpha(surface, activeSurfaceAlpha)
    readonly property color surfaceHighTranslucent: withAlpha(surfaceHigh, activeSurfaceHighAlpha)
    readonly property color controlTranslucent: withAlpha(surface, activeControlAlpha)
    readonly property color popupFrameTranslucent: withAlpha(frameBg, popupAlpha)
    readonly property color popupSurfaceTranslucent: withAlpha(surface, popupAlpha)
    readonly property color popupSurfaceHighTranslucent: withAlpha(surfaceHigh, popupAlpha)
    readonly property color popupPillTranslucent: withAlpha(surfaceHigh, popupPillAlpha)
    readonly property color popupPillHoverTranslucent: withAlpha(surfaceHigh, popupPillAlpha * 1.25)
    readonly property color popupPillActiveTranslucent: withAlpha(accent, popupPillAlpha * 0.9)
    readonly property color popupFrame: popupFrameTranslucent
    readonly property color popupSurface: popupSurfaceTranslucent
    readonly property color popupSurfaceHigh: popupSurfaceHighTranslucent
    readonly property color popupPill: popupPillTranslucent
    readonly property color popupPillHover: popupPillHoverTranslucent
    readonly property color popupPillActive: popupPillActiveTranslucent
    readonly property color borderSubtle: Qt.rgba(1, 1, 1, 0.09)

    function withAlpha(col, alpha) {
        return Qt.rgba(col.r, col.g, col.b, Math.max(0, Math.min(1, alpha)))
    }

    function colorLuma(hex) {
        var c = Qt.color(hex)
        return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
    }

    function applyPaletteJson(raw) {
        var data = JSON.parse(raw)
        var dark = (data.colors && data.colors.dark) ? data.colors.dark : data

        var bg = data.background || dark.background
        var surf = data.surface || dark.surface_container_low || dark.surface
        var surfHigh = data.surface_high || dark.surface_container_high || dark.surface_container
        var prim = data.primary || dark.primary
        var onSurf = data.on_surface || dark.on_surface
        var onSurfVar = data.on_surface_variant || dark.on_surface_variant

        theme.wallFrameBg = (bg && colorLuma(bg) >= 0.03) ? bg : "#11111B"
        theme.wallSurface = (surf && colorLuma(surf) >= 0.08) ? surf : "#1E1E2E"
        theme.wallSurfaceHigh = (surfHigh && colorLuma(surfHigh) >= 0.14) ? surfHigh : "#313244"
        theme.wallAccent = (prim && colorLuma(prim) >= 0.22) ? prim : "#89B4FA"
        theme.wallTextPrimary = (onSurf && colorLuma(onSurf) >= 0.65) ? onSurf : "#CDD6F4"
        theme.wallTextMuted = (onSurfVar && colorLuma(onSurfVar) >= 0.35) ? onSurfVar : "#A6ADC8"
        if (data.light_background) theme.wallLightFrameBg = data.light_background
        if (data.light_surface) theme.wallLightSurface = data.light_surface
        if (data.light_surface_high) theme.wallLightSurfaceHigh = data.light_surface_high
    }

    property FileView colorsFile: FileView {
        id: colorsFile
        path: Quickshell.env("HOME") + "/.config/quickshell/lumenqs/colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                theme.applyPaletteJson(text())
            } catch (e) {}
        }
    }

    property Timer colorPoll: Timer {
        interval: 1500
        running: true
        repeat: true
        onTriggered: colorsFile.reload()
    }

    Component.onCompleted: kittySyncTimer.restart()
    onRawFrameBgChanged: kittySyncTimer.restart()
    onAccentChanged: kittySyncTimer.restart()
    onTextPrimaryChanged: kittySyncTimer.restart()

    property Timer kittySyncTimer: Timer {
        interval: 150
        repeat: false
        onTriggered: {
            var bg = theme.rawFrameBg.toString()
            var fg = theme.textPrimary.toString()
            var acc = theme.accent.toString()
            var sel = theme.rawSurfaceHigh.toString()
            var muted = theme.textMuted.toString()
            var dirCol = (ShellState.themeMode === "monochrome" || ShellState.themeMode === "mono") ? "#60A5FA" : acc
            var conf = "background " + bg + "\n"
                + "foreground " + fg + "\n"
                + "cursor " + acc + "\n"
                + "selection_background " + sel + "\n"
                + "selection_foreground " + fg + "\n"
                + "active_tab_background " + acc + "\n"
                + "active_tab_foreground " + bg + "\n"
                + "inactive_tab_background " + sel + "\n"
                + "inactive_tab_foreground " + muted + "\n"
                + "tab_bar_background " + bg + "\n"
                + "color2 #4ADE80\n"
                + "color10 #4ADE80\n"
                + "color4 " + dirCol + "\n"
                + "color12 " + dirCol + "\n"
            var scheme = ShellState.lightMode ? "prefer-light" : "prefer-dark"
            var gtkTheme = ShellState.lightMode ? "Adwaita" : "Adwaita-dark"
            var iconTheme = ShellState.lightMode ? "Papirus-Light" : "Papirus-Dark"
            var gtkCss = "@define-color accent_color " + acc + ";\n"
                + "@define-color accent_bg_color " + acc + ";\n"
                + "@define-color accent_fg_color " + theme.rawFrameBg.toString() + ";\n"
                + "@define-color window_bg_color " + theme.rawFrameBg.toString() + ";\n"
                + "@define-color window_fg_color " + fg + ";\n"
                + "@define-color view_bg_color " + theme.rawSurface.toString() + ";\n"
                + "@define-color view_fg_color " + fg + ";\n"
                + "@define-color headerbar_bg_color " + theme.rawFrameBg.toString() + ";\n"
                + "@define-color headerbar_fg_color " + fg + ";\n"
                + "@define-color sidebar_bg_color " + theme.rawFrameBg.toString() + ";\n"
                + "@define-color sidebar_fg_color " + fg + ";\n"
                + "@define-color card_bg_color " + sel + ";\n"
                + "@define-color card_fg_color " + fg + ";\n"
                + "@define-color popover_bg_color " + theme.rawSurface.toString() + ";\n"
                + "@define-color popover_fg_color " + fg + ";\n"
                + "@define-color dialog_bg_color " + theme.rawSurface.toString() + ";\n"
                + "@define-color dialog_fg_color " + fg + ";\n"
                + "headerbar { box-shadow: none; border-bottom: none; }\n"
                + "placessidebar list row { border-radius: 12px; margin: 2px 6px; }\n"
                + "placessidebar list row:selected { background-color: alpha(@accent_bg_color, 0.22); color: @accent_color; font-weight: 600; }\n"
                + ".nautilus-grid-view child, .nautilus-list-view row { border-radius: 14px; }\n"
                + ".nautilus-grid-view child:selected, .nautilus-list-view row:selected { background-color: alpha(@accent_bg_color, 0.24); }\n"
                + ".path-bar-box, entry, searchbar entry { border-radius: 999px; }\n"
                + "scrollbar slider { min-width: 5px; min-height: 5px; border-radius: 999px; }\n"
            Quickshell.execDetached(["sh", "-c", "mkdir -p \"$HOME/.config/kitty\" \"$HOME/.config/gtk-4.0\" && printf '%s' \"$1\" > \"$HOME/.config/kitty/lumenqs-theme.conf\" && printf '%s' \"$4\" > \"$HOME/.config/gtk-4.0/gtk.css\" && pkill -USR1 kitty 2>/dev/null || true; gsettings set org.gnome.desktop.interface color-scheme \"$2\" 2>/dev/null || true; gsettings set org.gnome.desktop.interface gtk-theme \"$3\" 2>/dev/null || true; gsettings set org.gnome.desktop.interface icon-theme \"$5\" 2>/dev/null || true", "_", conf, scheme, gtkTheme, gtkCss, iconTheme])
        }
    }
}