//@ pragma UseQApplication
import Quickshell 0.1
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import QtQuick
import "./commons"
import "./modules/bar"
import "./modules/hub"

ShellRoot {
    SpecialIndicator {}
    ScreenFrame {}
    Bar {
        id: bar
    }
    MediaPopup {
        anchorX: bar.mediaCenterX
    }
    BatteryPopup {
        anchorX: bar.batteryCenterX
    }
    TrayMenuPopup {}
    QuickHubPopup {}
    ClockPopup {}
    NotificationPanel {}
    WallpaperPopup {}
    AppLauncher {}
    OsdPopup {
        id: osdPopup
    }
    LockScreen {}
    PowerMenu {}

    IpcHandler {
        target: "lumenqs"

        function showVolume() {
            if (ShellState.locked || ShellState.powerMenuOpen) return
            osdPopup.showVolume()
        }

        function showBrightness() {
            if (ShellState.locked || ShellState.powerMenuOpen) return
            osdPopup.showBrightness()
        }

        function lock() {
            ShellState.closeAllPopups()
            ShellState.powerMenuOpen = false
            ShellState.locked = true
        }

        function togglePower() {
            if (ShellState.locked) return
            ShellState.closeAllPopups()
            ShellState.powerMenuOpen = !ShellState.powerMenuOpen
        }

        function toggleLauncher() {
            if (ShellState.locked || ShellState.powerMenuOpen) return
            ShellState.notifOpen = false
            ShellState.launcherOpen = !ShellState.launcherOpen
        }

        function toggleMenu() {
            if (ShellState.locked || ShellState.powerMenuOpen) return
            ShellState.batteryOpen = false
            ShellState.perfOpen = false
            ShellState.trayMenuOpen = false
            ShellState.clockOpen = !ShellState.clockOpen
        }

        function toggleSettings() {
            if (ShellState.locked || ShellState.powerMenuOpen) return
            ShellState.settingsOpen = !ShellState.settingsOpen
        }

        function toggleWallpaper() {
            if (ShellState.locked || ShellState.powerMenuOpen) return
            ShellState.wallpaperOpen = !ShellState.wallpaperOpen
        }
    }

    WifiPopup {}
    BluetoothPopup {}
    PerfPopup {
        anchorX: bar.perfCenterX
        cpuSeries: bar.cpuHistory
        ramSeries: bar.ramHistory
        gpuSeries: bar.gpuHistory
        cpuNow: bar.cpuUsage
        ramNow: bar.ramUsage
        gpuNow: bar.gpuUsage
        ramDetail: bar.ramDetail
        gpuDetail: bar.gpuDetail
        uptimeText: bar.uptimeText
        tick: bar.historyNonce
    }
    SettingsPanel {}

    Component.onCompleted: {
        if (SettingsPersistence.loaded) {
            applyPersistedSettings()
        }
        ShellState.isFullscreen = Hyprland.focusedWorkspace ? Boolean(Hyprland.focusedWorkspace.hasFullscreen) : false
    }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            ShellState.closeAllPopups()
            ShellState.isFullscreen = Hyprland.focusedWorkspace ? Boolean(Hyprland.focusedWorkspace.hasFullscreen) : false
        }
        function onRawEvent(event) {
            if (event.name === "fullscreen") {
                ShellState.isFullscreen = (String(event.data || "").trim() === "1")
            } else if (event.name === "closewindow" || event.name === "activewindow" || event.name === "workspace") {
                ShellState.isFullscreen = Hyprland.focusedWorkspace ? Boolean(Hyprland.focusedWorkspace.hasFullscreen) : false
            }
        }
    }

    Connections {
        target: Hyprland.focusedWorkspace
        function onHasFullscreenChanged() {
            ShellState.isFullscreen = Hyprland.focusedWorkspace ? Boolean(Hyprland.focusedWorkspace.hasFullscreen) : false
        }
    }

    Connections {
        target: SettingsPersistence
        function onSettingsLoaded() {
            applyPersistedSettings()
        }
    }

    function applyPersistedSettings() {
        ShellState.themeMode = SettingsPersistence.get("themeMode", "auto")
        ShellState.lightMode = SettingsPersistence.get("lightMode", false)
        ShellState.use24h = SettingsPersistence.get("use24h", false)
        ShellState.clockFormat = SettingsPersistence.get("clockFormat", "12h_upper")
        ShellState.showSeconds = SettingsPersistence.get("showSeconds", false)
        ShellState.showDate = SettingsPersistence.get("showDate", true)
        ShellState.dateFormat = SettingsPersistence.get("dateFormat", "short")
        ShellState.timezone = SettingsPersistence.get("timezone", "Local")
        ShellState.customAccent = SettingsPersistence.get("customAccent", "#F43F5E")
        ShellState.customBg = SettingsPersistence.get("customBg", "#12121A")
        ShellState.fontFamily = SettingsPersistence.get("fontFamily", "Inter")
        ShellState.fontSize = SettingsPersistence.get("fontSize", 13)
        ShellState.powerProfile = SettingsPersistence.get("powerProfile", "balanced")
        ShellState.caffeineOn = SettingsPersistence.get("caffeineOn", false)
        ShellState.idleLockEnabled = SettingsPersistence.get("idleLockEnabled", true)
        ShellState.lockTimeoutMin = SettingsPersistence.get("lockTimeoutMin", 5)
        ShellState.autoSuspendEnabled = SettingsPersistence.get("autoSuspendEnabled", false)
        ShellState.suspendTimeoutMin = SettingsPersistence.get("suspendTimeoutMin", 15)
    }

    IdleMonitor {
        id: idleLockMonitor
        enabled: ShellState.idleLockEnabled && !ShellState.caffeineOn && !ShellState.locked
        timeout: Math.max(1, ShellState.lockTimeoutMin) * 60
        respectInhibitors: false
        onIsIdleChanged: {
            if (isIdle && enabled) {
                ShellState.closeAllPopups()
                ShellState.powerMenuOpen = false
                ShellState.locked = true
            }
        }
    }

    IdleMonitor {
        id: idleSuspendMonitor
        enabled: ShellState.autoSuspendEnabled && !ShellState.caffeineOn
        timeout: Math.max(1, ShellState.suspendTimeoutMin) * 60
        respectInhibitors: false
        onIsIdleChanged: {
            if (isIdle && enabled) {
                ShellState.closeAllPopups()
                ShellState.powerMenuOpen = false
                ShellState.locked = true
                Quickshell.execDetached(["systemctl", "suspend"])
            }
        }
    }

    property bool lowBat20Notified: false
    property bool lowBat10Notified: false

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: {
            var dev = UPower.displayDevice
            if (!dev || !dev.isLaptopBattery) return
            var pct = Math.round(dev.percentage * 100)
            if (!UPower.onBattery) {
                lowBat20Notified = false
                lowBat10Notified = false
                return
            }
            if (pct <= 10 && !lowBat10Notified) {
                lowBat10Notified = true
                Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Battery", "Critical Battery (" + pct + "%)", "Plug in your charger now."])
            } else if (pct <= 20 && !lowBat20Notified) {
                lowBat20Notified = true
                Quickshell.execDetached(["notify-send", "-u", "normal", "-a", "Battery", "Low Battery (" + pct + "%)", "Consider plugging in your charger."])
            }
        }
    }

    Timer {
        id: wallpaperWatchTimer
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: watcherProc.running = true
    }

    Process {
        id: watcherProc
        command: [Quickshell.env("HOME") + "/.config/quickshell/lumenqs/watch-wallpaper.sh"]
    }
}
