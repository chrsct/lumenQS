import Quickshell 0.1
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: indicator

    property string rawSpecialName: {
        var mon = Hyprland.focusedMonitor
        if (mon && mon.lastIpcObject && mon.lastIpcObject.specialWorkspace) {
            var sn = String(mon.lastIpcObject.specialWorkspace.name || "")
            if (sn !== "") return sn
        }
        var ws = Hyprland.focusedWorkspace
        if (ws && (String(ws.name || "").indexOf("special:") === 0 || ws.id < 0)) {
            return String(ws.name || "special")
        }
        return ""
    }

    property bool inSpecial: rawSpecialName !== ""

    property bool isEmpty: {
        if (!inSpecial) return false
        var list = Hyprland.toplevels.values
        for (var i = 0; i < list.length; i++) {
            var t = list[i]
            if (t && t.workspace && String(t.workspace.name || "") === rawSpecialName) {
                return false
            }
        }
        return true
    }

    property bool showOverlay: inSpecial && isEmpty

    visible: showOverlay || backdrop.opacity > 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    mask: Region {}

    WlrLayershell.namespace: "lumenqs-special"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.exclusiveZone: -1

    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Theme.withAlpha(Theme.rawFrameBg, 0.45)
        opacity: indicator.showOverlay ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 10
            scale: indicator.showOverlay ? 1.0 : 0.94
            Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutQuint } }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "󰘥"
                color: Theme.accent
                font.family: Theme.iconFont
                font.pixelSize: 32
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Special Workspace"
                color: Theme.textPrimary
                font.family: Theme.font
                font.pixelSize: 24
                font.weight: Font.DemiBold
            }
        }
    }
}
