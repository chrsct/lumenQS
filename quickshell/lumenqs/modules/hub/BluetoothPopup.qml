import Quickshell 0.1
import Quickshell.Wayland
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: popup

    visible: ShellState.btOpen || card.opacity > 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    WlrLayershell.namespace: "lumenqs-bluetooth"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.btOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    Shortcut { sequence: "Escape"; enabled: ShellState.btOpen; onActivated: ShellState.btOpen = false }

    readonly property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 18)
    property var adapter: Bluetooth.defaultAdapter
    property bool powered: adapter ? adapter.enabled : false
    property bool discovering: adapter ? adapter.discovering : false

    MouseArea {
        anchors.fill: parent
        enabled: ShellState.btOpen
        onClicked: ShellState.closeAllPopups()
    }

    Item {
        id: btWrapper
        anchors {
            fill: parent
            bottomMargin: 8
            rightMargin: 8
        }

        Canvas {
            id: leftEar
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
            width: 310
            height: ShellState.btOpen ? 420 : 0
            anchors {
                bottom: parent.bottom
                right: parent.right
            }
            opacity: ShellState.btOpen ? 1.0 : 0.0
            topLeftRadius: popup.radius
            topRightRadius: 0
            bottomLeftRadius: 0
            bottomRightRadius: 0
            color: Theme.frameBg
            clip: true
            focus: ShellState.btOpen
            Keys.onEscapePressed: ShellState.btOpen = false

            Behavior on height { NumberAnimation { duration: 320; easing.type: Easing.OutQuint } }
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors {
                    fill: parent
                    margins: 16
                }
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: popup.powered ? "󰂯" : "󰂲"
                        color: popup.powered ? Theme.accent : Theme.textMuted
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.fontSize + 5
                    }

                    Text {
                        text: "Bluetooth"
                        color: Theme.textPrimary
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 2
                        font.weight: Font.Bold
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        visible: popup.powered
                        width: 28
                        height: 28
                        radius: 14
                        color: popup.discovering ? Theme.accent : (scanMouse.containsMouse ? Theme.surfaceHigh : Theme.surface)

                        Text {
                            anchors.centerIn: parent
                            text: "󰑐"
                            color: popup.discovering ? Theme.frameBg : Theme.textPrimary
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize
                        }

                        MouseArea {
                            id: scanMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (popup.adapter) popup.adapter.discovering = !popup.adapter.discovering
                            }
                        }
                    }

                    Rectangle {
                        width: 42
                        height: 24
                        radius: 12
                        color: popup.powered ? Theme.accent : Theme.surfaceHigh
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Rectangle {
                            width: 18
                            height: 18
                            radius: popup.powered ? 6 : 9
                            y: 3
                            x: popup.powered ? 21 : 3
                            color: Theme.frameBg
                            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }
                            Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (popup.adapter) popup.adapter.enabled = !popup.adapter.enabled
                            }
                        }
                    }

                    Rectangle {
                        width: 26
                        height: 26
                        radius: 13
                        color: closeBtMouse.containsMouse ? Theme.surfaceHigh : Theme.surface

                        Text {
                            anchors.centerIn: parent
                            text: "󰅀"
                            color: Theme.textPrimary
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize
                        }

                        MouseArea {
                            id: closeBtMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.btOpen = false
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        anchors.centerIn: parent
                        visible: !popup.powered || Bluetooth.devices.values.length === 0
                        text: !popup.adapter ? "No Bluetooth adapter" : (!popup.powered ? "Bluetooth is off" : "No devices found")
                        color: Theme.textMuted
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                    }

                    ListView {
                        anchors.fill: parent
                        visible: popup.powered && Bluetooth.devices.values.length > 0
                        clip: true
                        spacing: 6
                        model: Bluetooth.devices.values

                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: 48
                            radius: 14
                            color: devMouse.containsMouse ? Theme.surfaceHigh : Theme.surface
                            Behavior on color { ColorAnimation { duration: 130 } }

                            RowLayout {
                                anchors {
                                    fill: parent
                                    leftMargin: 12
                                    rightMargin: 12
                                }
                                spacing: 10

                                Text {
                                    text: modelData.connected ? "󰂱" : "󰂯"
                                    color: modelData.connected ? Theme.accent : Theme.textMuted
                                    font.family: Theme.iconFont
                                    font.pixelSize: Theme.fontSize + 2
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.name || modelData.address || "Unknown Device"
                                        color: modelData.connected ? Theme.accent : Theme.textPrimary
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 1
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: modelData.connected ? "Connected" : (modelData.paired ? "Paired" : "Available")
                                        color: Theme.textMuted
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 3
                                    }
                                }
                            }

                            MouseArea {
                                id: devMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.connected) {
                                        modelData.disconnect()
                                    } else {
                                        modelData.connect()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
