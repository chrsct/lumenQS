import Quickshell 0.1
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../commons"

PanelWindow {
    id: popup

    property bool shown: !ShellState.isFullscreen
    visible: popup.shown || card.width > 0 || card.height > 0

    anchors {
        bottom: true
        right: true
    }

    margins {
        bottom: 8
        right: 8
    }

    implicitWidth: 220
    implicitHeight: 90
    color: "transparent"
    mask: Region { item: card }

    WlrLayershell.namespace: "lumenqs-quickhub"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 18)

    property bool wifiEnabled: Networking.wifiEnabled
    property var wifiDevice: {
        var devs = Networking.devices.values
        for (var i = 0; i < devs.length; i++) {
            if (devs[i].type === DeviceType.Wifi) return devs[i]
        }
        return null
    }
    property string wifiSsid: {
        if (!wifiDevice || !wifiDevice.networks) return ""
        var list = wifiDevice.networks.values
        for (var i = 0; i < list.length; i++) {
            if (list[i].connected) return list[i].name
        }
        return ""
    }

    property var btAdapter: Bluetooth.defaultAdapter
    property bool btEnabled: btAdapter ? btAdapter.enabled : false

    Item {
        id: hubWrapper
        anchors.fill: parent

        Canvas {
            id: leftEar
            visible: card.width > 0 && card.height > 0
            width: popup.radius
            height: popup.radius
            anchors {
                bottom: card.bottom
                right: card.left
            }
            property color fillCol: Theme.frameBg
            onFillColChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                var r = Math.min(width, height)
                ctx.fillStyle = fillCol
                ctx.beginPath()
                ctx.moveTo(0, r)
                ctx.lineTo(r, r)
                ctx.lineTo(r, 0)
                ctx.arc(0, 0, r, 0, Math.PI / 2, false)
                ctx.closePath()
                ctx.fill()
            }
        }

        Canvas {
            id: topEar
            visible: card.width > 0 && card.height > 0
            width: popup.radius
            height: popup.radius
            anchors {
                bottom: card.top
                right: card.right
            }
            property color fillCol: Theme.frameBg
            onFillColChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                var r = Math.min(width, height)
                ctx.fillStyle = fillCol
                ctx.beginPath()
                ctx.moveTo(r, 0)
                ctx.lineTo(r, r)
                ctx.lineTo(0, r)
                ctx.arc(0, 0, r, Math.PI / 2, 0, true)
                ctx.closePath()
                ctx.fill()
            }
        }

        Rectangle {
            id: card
            width: popup.shown ? (ShellState.hubOpen ? (buttonRow.implicitWidth + 24) : 44) : 0
            height: popup.shown ? (ShellState.hubOpen ? (buttonRow.implicitHeight + 16) : 34) : 0
            anchors {
                bottom: parent.bottom
                right: parent.right
            }
            color: Theme.frameBg
            topLeftRadius: popup.radius
            topRightRadius: 0
            bottomLeftRadius: 0
            bottomRightRadius: 0
            clip: true

            Behavior on width { NumberAnimation { duration: 340; easing.type: Easing.OutQuint } }
            Behavior on height { NumberAnimation { duration: 340; easing.type: Easing.OutQuint } }

            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

        Item {
            anchors.fill: parent
            visible: !ShellState.hubOpen
            opacity: ShellState.hubOpen ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 150 } }

            Text {
                anchors.centerIn: parent
                text: "󰅃"
                color: openHubMouse.containsMouse ? Theme.accent : Theme.textMuted
                font.family: Theme.iconFont
                font.pixelSize: Theme.fontSize + 3
            }

            MouseArea {
                id: openHubMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.hubOpen = true
            }
        }

        RowLayout {
            id: buttonRow
            anchors.centerIn: parent
            spacing: 8
            visible: ShellState.hubOpen
            opacity: ShellState.hubOpen ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180 } }

            Rectangle {
                width: 28
                height: 36
                radius: 14
                color: closeHubMouse.containsMouse ? Theme.surfaceHigh : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "󰅀"
                    color: closeHubMouse.containsMouse ? Theme.accent : Theme.textMuted
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.fontSize + 2
                }

                MouseArea {
                    id: closeHubMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.hubOpen = false
                }
            }

            Rectangle {
                id: wifiPill
                width: 54
                height: 36
                radius: 18
                color: popup.wifiEnabled
                    ? (wifiMouse.containsMouse || chevronMouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent)
                    : (wifiMouse.containsMouse || chevronMouse.containsMouse ? Theme.surfaceHigh : Theme.surface)

                Behavior on color { ColorAnimation { duration: 150 } }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: popup.wifiEnabled ? "󰖩" : "󰖪"
                        color: popup.wifiEnabled ? Theme.frameBg : Theme.textMuted
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.fontSize + 3
                    }

                    Text {
                        text: "󰅀"
                        color: popup.wifiEnabled
                            ? Theme.frameBg
                            : (chevronMouse.containsMouse || ShellState.wifiOpen ? Theme.accent : Theme.textMuted)
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.fontSize - 2
                    }
                }

                MouseArea {
                    id: wifiMouse
                    anchors {
                        left: parent.left
                        top: parent.top
                        bottom: parent.bottom
                        right: chevronArea.left
                    }
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function(mouse) {
                        if (mouse.button === Qt.RightButton) {
                            ShellState.wifiOpen = !ShellState.wifiOpen
                        } else {
                            Networking.wifiEnabled = !Networking.wifiEnabled
                        }
                    }
                }

                Item {
                    id: chevronArea
                    width: 20
                    anchors {
                        right: parent.right
                        top: parent.top
                        bottom: parent.bottom
                    }

                    MouseArea {
                        id: chevronMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.wifiOpen = !ShellState.wifiOpen
                    }
                }

                ToolTip {
                    id: wifiTip
                    visible: wifiMouse.containsMouse || chevronMouse.containsMouse
                    delay: 650
                    timeout: 4000
                    text: chevronMouse.containsMouse
                        ? "Open Wi-Fi networks"
                        : (!popup.wifiEnabled ? "Wi-Fi: Off (Right-click for networks)" : (popup.wifiSsid !== "" ? "Wi-Fi: " + popup.wifiSsid : "Wi-Fi: Disconnected"))
                    background: Rectangle {
                        color: Theme.surfaceHigh
                        radius: 6
                    }
                    contentItem: Text {
                        text: wifiTip.text
                        color: Theme.textPrimary
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                    }
                }
            }

            Rectangle {
                id: btPill
                width: 54
                height: 36
                radius: 18
                color: popup.btEnabled
                    ? (btMouse.containsMouse || btChevronMouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent)
                    : (btMouse.containsMouse || btChevronMouse.containsMouse ? Theme.surfaceHigh : Theme.surface)

                Behavior on color { ColorAnimation { duration: 150 } }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: popup.btEnabled ? "󰂯" : "󰂲"
                        color: popup.btEnabled ? Theme.frameBg : Theme.textMuted
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.fontSize + 3
                    }

                    Text {
                        text: "󰅀"
                        color: popup.btEnabled
                            ? Theme.frameBg
                            : (btChevronMouse.containsMouse ? Theme.accent : Theme.textMuted)
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.fontSize - 2
                    }
                }

                MouseArea {
                    id: btMouse
                    anchors {
                        left: parent.left
                        top: parent.top
                        bottom: parent.bottom
                        right: btChevronArea.left
                    }
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function(mouse) {
                        if (mouse.button === Qt.RightButton) {
                            ShellState.wifiOpen = false
                            ShellState.btOpen = !ShellState.btOpen
                        } else if (popup.btAdapter) {
                            popup.btAdapter.enabled = !popup.btAdapter.enabled
                        }
                    }
                }

                Item {
                    id: btChevronArea
                    width: 20
                    anchors {
                        right: parent.right
                        top: parent.top
                        bottom: parent.bottom
                    }

                    MouseArea {
                        id: btChevronMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ShellState.wifiOpen = false
                            ShellState.btOpen = !ShellState.btOpen
                        }
                    }
                }

                ToolTip {
                    id: btTip
                    visible: btMouse.containsMouse || btChevronMouse.containsMouse
                    delay: 650
                    timeout: 4000
                    text: btChevronMouse.containsMouse
                        ? "Open Bluetooth devices"
                        : (!popup.btAdapter ? "Bluetooth: Unavailable" : (popup.btEnabled ? "Bluetooth: On" : "Bluetooth: Off"))
                    background: Rectangle {
                        color: Theme.surfaceHigh
                        radius: 6
                    }
                    contentItem: Text {
                        text: btTip.text
                        color: Theme.textPrimary
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                    }
                }
            }
        }
        }
    }
}
