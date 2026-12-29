import Quickshell 0.1
import Quickshell.Wayland
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: popup

    visible: ShellState.btOpen || card.height > 0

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
    WlrLayershell.keyboardFocus: ShellState.btOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    Shortcut { sequence: "Escape"; enabled: ShellState.btOpen; onActivated: ShellState.btOpen = false }

    readonly property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 18)
    property var adapter: Bluetooth.defaultAdapter
    property bool powered: adapter ? adapter.enabled : false
    property bool discovering: adapter ? adapter.discovering : false
    property var pendingPairDevice: null
    property string busyAddress: ""
    property string busyLabel: ""

    Connections {
        target: ShellState
        function onBtOpenChanged() {
            if (!ShellState.btOpen) {
                popup.pendingPairDevice = null
            } else if (popup.adapter && popup.adapter.enabled) {
                popup.adapter.pairable = true
            }
        }
    }

    function pairAndConnect(dev) {
        if (!dev) return
        var addr = String(dev.address || "")
        if (addr === "") return
        var devName = String(dev.name || addr)
        popup.pendingPairDevice = null
        popup.busyAddress = addr
        popup.busyLabel = "Pairing..."
        if (popup.adapter) {
            popup.adapter.discovering = false
            popup.adapter.pairable = true
        }
        dev.trusted = true
        var script = "{ echo 'agent NoInputNoOutput'; echo 'default-agent'; echo 'scan off'; echo 'pairable on'; echo 'pair " + addr + "'; sleep 5; echo 'trust " + addr + "'; sleep 1; echo 'connect " + addr + "'; sleep 3; echo 'quit'; } | bluetoothctl"
        Quickshell.execDetached(["sh", "-c", script])
        Quickshell.execDetached(["notify-send", "-r", "9998", "-a", "Bluetooth", "Pairing " + devName, "Connecting via Bluetooth..."])
        busyResetTimer.restart()
    }

    Timer {
        id: busyResetTimer
        interval: 8000
        repeat: false
        onTriggered: {
            popup.busyAddress = ""
            popup.busyLabel = ""
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: ShellState.btOpen
        onClicked: ShellState.closeAllPopups()
    }

    Item {
        id: btWrapper
        anchors {
            fill: parent
            bottomMargin: ShellState.edgeMargin
            rightMargin: ShellState.edgeMargin
        }

        Canvas {
            id: leftEar
            width: popup.radius
            height: popup.radius
            anchors {
                bottom: card.bottom
                right: pairCard.left
                rightMargin: -1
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

        Canvas {
            id: pairTopEar
            visible: pairCard.width > 0
            width: popup.radius
            height: popup.radius
            anchors {
                bottom: pairCard.top
                right: card.left
                rightMargin: -1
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
            id: pairCard
            width: (ShellState.btOpen && popup.pendingPairDevice !== null && popup.powered) ? 260 : 0
            height: 136
            anchors {
                bottom: parent.bottom
                right: card.left
                rightMargin: -1
            }
            topLeftRadius: popup.radius
            topRightRadius: 0
            bottomLeftRadius: 0
            bottomRightRadius: 0
            color: Theme.frameBg
            clip: true

            Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors {
                    fill: parent
                    margins: 16
                }
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text {
                        text: "󰂯"
                        color: Theme.accent
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.fontSize + 3
                    }
                    Text {
                        Layout.fillWidth: true
                        text: popup.pendingPairDevice ? (popup.pendingPairDevice.name || popup.pendingPairDevice.address) : ""
                        color: Theme.textPrimary
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "Pair and connect this device?"
                    color: Theme.textMuted
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: 17
                        color: cancelPairMouse.containsMouse ? Theme.surfaceHigh : Theme.surface
                        Text {
                            anchors.centerIn: parent
                            text: "Cancel"
                            color: Theme.textMuted
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            font.weight: Font.DemiBold
                        }
                        MouseArea {
                            id: cancelPairMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: popup.pendingPairDevice = null
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: 17
                        color: acceptPairMouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
                        Text {
                            anchors.centerIn: parent
                            text: "Pair & Connect"
                            color: Theme.frameBg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            font.weight: Font.DemiBold
                        }
                        MouseArea {
                            id: acceptPairMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: popup.pairAndConnect(popup.pendingPairDevice)
                        }
                    }
                }
            }
        }

        Rectangle {
            id: card
            width: ShellState.btOpen ? 310 : 0
            height: ShellState.btOpen ? 420 : 0
            anchors {
                bottom: parent.bottom
                right: parent.right
            }
            topLeftRadius: popup.radius
            topRightRadius: 0
            bottomLeftRadius: 0
            bottomRightRadius: 0
            color: Theme.frameBg
            clip: true
            focus: ShellState.btOpen
            Keys.onEscapePressed: ShellState.btOpen = false

            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
            Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }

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
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            id: scanIcon
                            anchors.centerIn: parent
                            text: "󰑐"
                            color: popup.discovering ? Theme.frameBg : Theme.textPrimary
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize

                            RotationAnimation on rotation {
                                from: 0
                                to: 360
                                duration: 900
                                loops: Animation.Infinite
                                running: popup.discovering
                            }
                        }

                        Timer {
                            id: scanAutoStop
                            interval: 10000
                            repeat: false
                            onTriggered: {
                                if (popup.adapter) popup.adapter.discovering = false
                            }
                        }

                        MouseArea {
                            id: scanMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!popup.adapter || !popup.powered) return
                                if (!popup.adapter.discovering) popup.adapter.discovering = true
                                scanAutoStop.restart()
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
                                        text: popup.busyAddress === modelData.address
                                            ? popup.busyLabel
                                            : (modelData.connected ? "Connected" : (modelData.paired ? (modelData.trusted ? "Paired · Trusted" : "Paired") : "Tap to pair"))
                                        color: popup.busyAddress === modelData.address ? Theme.accent : Theme.textMuted
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 3
                                    }
                                }

                                Rectangle {
                                    visible: modelData.paired
                                    width: 24
                                    height: 24
                                    radius: 12
                                    color: forgetMouse.containsMouse ? Theme.frameBg : "transparent"
                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰆴"
                                        color: forgetMouse.containsMouse ? Theme.accent : Theme.textMuted
                                        font.family: Theme.iconFont
                                        font.pixelSize: Theme.fontSize - 1
                                    }
                                    MouseArea {
                                        id: forgetMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            modelData.forget()
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: devMouse
                                anchors.fill: parent
                                anchors.rightMargin: modelData.paired ? 36 : 0
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.connected) {
                                        modelData.disconnect()
                                    } else if (modelData.paired) {
                                        popup.busyAddress = String(modelData.address || "")
                                        popup.busyLabel = "Connecting..."
                                        modelData.connect()
                                        busyResetTimer.restart()
                                    } else {
                                        popup.pendingPairDevice = modelData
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
