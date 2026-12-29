import Quickshell 0.1
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: powerWin

    visible: ShellState.powerMenuOpen || backdrop.opacity > 0 || bottomBar.height > 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    WlrLayershell.namespace: "lumenqs-power"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.powerMenuOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    Shortcut { sequence: "Escape"; enabled: ShellState.powerMenuOpen; onActivated: ShellState.powerMenuOpen = false }
    Shortcut { sequence: "Left"; enabled: ShellState.powerMenuOpen; onActivated: powerWin.selectedIndex = (powerWin.selectedIndex + 3) % 4 }
    Shortcut { sequence: "Right"; enabled: ShellState.powerMenuOpen; onActivated: powerWin.selectedIndex = (powerWin.selectedIndex + 1) % 4 }
    Shortcut { sequence: "Return"; enabled: ShellState.powerMenuOpen; onActivated: powerWin.triggerAction(powerWin.actionIds[powerWin.selectedIndex]) }
    Shortcut { sequence: "Enter"; enabled: ShellState.powerMenuOpen; onActivated: powerWin.triggerAction(powerWin.actionIds[powerWin.selectedIndex]) }

    property int selectedIndex: 0
    readonly property var actionIds: ["lock", "sleep", "reboot", "shutdown"]

    property bool buttonsReady: false
    property string hoveredLabel: ""
    property string osName: "Linux"
    property string osIcon: "󰌽"

    Process {
        id: osProc
        command: ["sh", "-c", ". /etc/os-release 2>/dev/null; printf '%s|%s\n' \"${ID:-linux}\" \"${PRETTY_NAME:-Linux}\""]
        running: true
        stdout: SplitParser {
            onRead: function(line) {
                var parts = line.trim().split("|")
                if (parts.length >= 2) {
                    var id = parts[0].toLowerCase()
                    powerWin.osName = parts[1]
                    if (id.indexOf("arch") !== -1 || id.indexOf("cachy") !== -1 || id.indexOf("endeavour") !== -1) powerWin.osIcon = "󰣇"
                    else if (id.indexOf("fedora") !== -1) powerWin.osIcon = "󰣛"
                    else if (id.indexOf("ubuntu") !== -1) powerWin.osIcon = "󰕈"
                    else if (id.indexOf("debian") !== -1) powerWin.osIcon = "󰣚"
                    else if (id.indexOf("nix") !== -1) powerWin.osIcon = "󱄅"
                    else powerWin.osIcon = "󰌽"
                }
            }
        }
    }

    Connections {
        target: ShellState
        function onPowerMenuOpenChanged() {
            if (ShellState.powerMenuOpen) {
                powerWin.buttonsReady = false
                btnDelayTimer.restart()
            } else {
                btnDelayTimer.stop()
                powerWin.buttonsReady = false
            }
        }
    }

    Timer {
        id: btnDelayTimer
        interval: 160
        repeat: false
        onTriggered: if (ShellState.powerMenuOpen) powerWin.buttonsReady = true
    }

    function triggerAction(id) {
        ShellState.powerMenuOpen = false
        if (id === "lock") {
            ShellState.locked = true
        } else if (id === "sleep") {
            ShellState.locked = true
            Quickshell.execDetached(["systemctl", "suspend"])
        } else if (id === "reboot") {
            Quickshell.execDetached(["systemctl", "reboot"])
        } else if (id === "shutdown") {
            Quickshell.execDetached(["systemctl", "poweroff"])
        }
    }

    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Theme.withAlpha(Theme.rawFrameBg, 0.42)
        opacity: ShellState.powerMenuOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: ShellState.powerMenuOpen ? 180 : 260; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            enabled: ShellState.powerMenuOpen
            onClicked: ShellState.powerMenuOpen = false
        }

        ColumnLayout {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -24
            spacing: 10
            opacity: ShellState.powerMenuOpen ? 1.0 : 0.0
            scale: ShellState.powerMenuOpen ? 1.0 : 0.92
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutQuint } }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: powerWin.osIcon
                color: Theme.accent
                font.family: Theme.iconFont
                font.pixelSize: 56
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: powerWin.osName
                color: Theme.textPrimary
                font.family: Theme.font
                font.pixelSize: 22
                font.weight: Font.DemiBold
            }
        }

        Rectangle {
            id: bottomBar
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: powerWin.buttonsReady ? 28 : 0
            }
            width: powerWin.buttonsReady ? 284 : parent.width
            height: ShellState.powerMenuOpen ? 76 : 0
            radius: powerWin.buttonsReady ? 38 : 0
            clip: true
            color: Theme.frameBg

            Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
            Behavior on width { NumberAnimation { duration: 340; easing.type: Easing.OutQuint } }
            Behavior on radius { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
            Behavior on anchors.bottomMargin { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }

            MouseArea {
                anchors.fill: parent
            }

            RowLayout {
                anchors.centerIn: parent
                spacing: 18
                opacity: powerWin.buttonsReady ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: powerWin.buttonsReady ? 200 : 120; easing.type: Easing.OutCubic } }

                Repeater {
                    model: [
                        { id: "lock", icon: "󰌾", label: "Lock" },
                        { id: "sleep", icon: "󰤄", label: "Sleep" },
                        { id: "reboot", icon: "󰜉", label: "Reboot" },
                        { id: "shutdown", icon: "󰐥", label: "Shutdown" }
                    ]

                    Rectangle {
                        required property var modelData
                        required property int index
                        property bool isDanger: modelData.id === "shutdown"
                        property bool isSelected: pmMouse.containsMouse || powerWin.selectedIndex === index
                        width: 52
                        height: 52
                        radius: !powerWin.buttonsReady ? 26 : (isSelected ? 16 : 26)
                        color: isSelected ? (isDanger ? "#F38BA8" : Theme.accent) : Theme.surface
                        scale: !powerWin.buttonsReady ? 0.5 : (pmMouse.pressed ? 0.92 : (isSelected ? 1.06 : 1.0))

                        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            anchors.centerIn: parent
                            text: modelData.icon
                            color: parent.isSelected ? Theme.frameBg : (parent.isDanger ? "#F38BA8" : Theme.textPrimary)
                            font.family: Theme.iconFont
                            font.pixelSize: 20
                        }

                        MouseArea {
                            id: pmMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: {
                                powerWin.selectedIndex = index
                                powerWin.hoveredLabel = modelData.label
                            }
                            onExited: if (powerWin.hoveredLabel === modelData.label) powerWin.hoveredLabel = ""
                            onClicked: powerWin.triggerAction(modelData.id)
                        }
                    }
                }
            }
        }
    }
}
