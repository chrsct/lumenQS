pragma Singleton
import Quickshell 0.1
import QtQuick

QtObject {
    property bool hubOpen: true
    property bool wifiOpen: false
    property bool btOpen: false
    property bool mediaOpen: false
    property bool batteryOpen: false
    property bool caffeineOn: false
    property bool eyeProtection: false
    property bool perfOpen: false
    property bool settingsOpen: false
    property bool clockOpen: false
    property bool notifOpen: false
    property int notifCount: 0
    property bool dndOn: false
    property string themeMode: "auto"
    property bool lightMode: false
    property bool use24h: false
    property string clockFormat: "12h_upper"
    property bool showSeconds: false
    property bool showDate: true
    property string dateFormat: "short"
    property string timezone: "Local"
    property string customAccent: "#F43F5E"
    property string customBg: "#12121A"
    property string fontFamily: "Inter"
    property int fontSize: 13
    property bool wallpaperOpen: false
    property bool launcherOpen: false
    property bool powerMenuOpen: false
    property bool locked: false
    property bool idleLockEnabled: true
    property int lockTimeoutMin: 5
    property bool autoSuspendEnabled: false
    property int suspendTimeoutMin: 15
    property string powerProfile: "balanced"
    property bool settingsFromHub: false
    property bool trayMenuOpen: false
    property var trayMenuHandle: null
    property string trayMenuTitle: ""
    property real trayMenuX: 0
    property bool isFullscreen: false
    readonly property int edgeMargin: isFullscreen ? 0 : 8

    function closeAllPopups() {
        mediaOpen = false
        batteryOpen = false
        perfOpen = false
        clockOpen = false
        notifOpen = false
        settingsOpen = false
        wallpaperOpen = false
        launcherOpen = false
        wifiOpen = false
        btOpen = false
        trayMenuOpen = false
    }
}
