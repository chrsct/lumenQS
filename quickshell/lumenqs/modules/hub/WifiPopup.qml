import Quickshell 0.1
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Networking
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: popup

    visible: ShellState.wifiOpen || card.height > 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    readonly property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 18)

    WlrLayershell.namespace: "lumenqs-wifi"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.wifiOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    Shortcut { sequence: "Escape"; enabled: ShellState.wifiOpen; onActivated: ShellState.wifiOpen = false }

    property var wifiDevice: {
        var devs = Networking.devices.values
        for (var i = 0; i < devs.length; i++) {
            if (devs[i].type === DeviceType.Wifi) {
                return devs[i]
            }
        }
        return null
    }

    property bool powered: Networking.wifiEnabled
    property var passwordNetwork: null
    property string statusMessage: ""
    property bool isShown: ShellState.wifiOpen
    property bool showHiddenForm: false
    property bool showManagePanel: false
    property string infoIp: ""
    property string infoGateway: ""
    property string infoIface: ""
    property string qrPath: ""
    property int qrNonce: 0

    property string connectedSsid: {
        if (!wifiDevice || !wifiDevice.networks) return ""
        var list = wifiDevice.networks.values
        for (var i = 0; i < list.length; i++) {
            if (list[i].connected) return list[i].name
        }
        return ""
    }

    property var connectedNetObj: {
        if (!wifiDevice || !wifiDevice.networks) return null
        var list = wifiDevice.networks.values
        for (var i = 0; i < list.length; i++) {
            if (list[i].connected) return list[i]
        }
        return null
    }

    property var sortedNetworks: {
        if (!wifiDevice || !wifiDevice.networks) return []
        var list = wifiDevice.networks.values.slice()
        list.sort(function(a, b) {
            if (a.connected !== b.connected) return a.connected ? -1 : 1
            return b.signalStrength - a.signalStrength
        })
        return list
    }

    function openManage() {
        if (popup.connectedSsid === "") return
        popup.showHiddenForm = false
        popup.passwordNetwork = null
        popup.showManagePanel = !popup.showManagePanel
        if (popup.showManagePanel) {
            popup.infoIp = ""
            popup.infoGateway = ""
            popup.infoIface = ""
            popup.qrPath = ""
            infoProc.running = true
            qrProc.command = [
                "sh", "-c",
                "SSID=\"$1\"; " +
                "PASS=$(nmcli -s -g 802-11-wireless-security.psk connection show \"$SSID\" 2>/dev/null); " +
                "if [ -n \"$PASS\" ]; then PAYLOAD=\"WIFI:T:WPA;S:$SSID;P:$PASS;;\"; else PAYLOAD=\"WIFI:T:nopass;S:$SSID;;\"; fi; " +
                "OUT=/tmp/lumenqs_wifi_qr.png; " +
                "qrencode -s 6 -m 2 -o \"$OUT\" \"$PAYLOAD\" && echo \"$OUT\"",
                "sh",
                popup.connectedSsid
            ]
            qrProc.running = true
        }
    }

    Process {
        id: infoProc
        command: [
            "sh", "-c",
            "IFACE=$(nmcli -t -f DEVICE,TYPE dev | awk -F: '$2==\"wifi\"{print $1; exit}'); " +
            "echo \"IFACE:$IFACE\"; " +
            "if [ -n \"$IFACE\" ]; then " +
            "nmcli -t -f IP4.ADDRESS,IP4.GATEWAY dev show \"$IFACE\" | head -n 2; " +
            "fi"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                var t = line.trim()
                if (t.indexOf("IFACE:") === 0) {
                    popup.infoIface = t.slice(6)
                } else if (t.indexOf("IP4.ADDRESS") === 0) {
                    var idx = t.indexOf(":")
                    if (idx !== -1) popup.infoIp = t.slice(idx + 1).split("/")[0]
                } else if (t.indexOf("IP4.GATEWAY") === 0) {
                    var gIdx = t.indexOf(":")
                    if (gIdx !== -1) popup.infoGateway = t.slice(gIdx + 1)
                }
            }
        }
    }

    Process {
        id: qrProc
        stdout: SplitParser {
            onRead: function(line) {
                var p = line.trim()
                if (p !== "") {
                    popup.qrNonce++
                    popup.qrPath = "file://" + p + "?v=" + popup.qrNonce
                }
            }
        }
    }

    Process {
        id: hiddenProc
        onExited: function(exitCode) {
            if (exitCode === 0) {
                popup.showHiddenForm = false
                hiddenSsidInput.text = ""
                hiddenPassInput.text = ""
                popup.statusMessage = "Connected to hidden network"
            } else {
                popup.statusMessage = "Hidden connection failed"
            }
        }
    }

    Process {
        id: forgetProc
        onExited: function() {
            popup.showManagePanel = false
            popup.statusMessage = "Network forgotten"
        }
    }

    Process {
        id: pskProc
        property var targetNet: null
        onExited: function(exitCode) {
            if (exitCode === 0) {
                popup.statusMessage = "Connected!"
                popup.passwordNetwork = null
                pskProc.targetNet = null
            } else {
                popup.statusMessage = "Connection failed — check password"
                if (pskProc.targetNet) {
                    popup.passwordNetwork = pskProc.targetNet
                    passwordInput.forceActiveFocus()
                }
            }
        }
    }

    function connectWithPassword(net, pass) {
        if (!net || !pass) return
        var ssid = String(net.name || "")
        if (ssid === "") return
        popup.statusMessage = "Connecting to " + ssid + "..."
        pskProc.targetNet = net
        pskProc.command = ["sh", "-c", "nmcli connection delete \"$1\" >/dev/null 2>&1 || true; nmcli device wifi connect \"$1\" password \"$2\"", "_", ssid, pass]
        pskProc.running = true
    }

    Connections {
        target: ShellState
        function onWifiOpenChanged() {
            if (ShellState.wifiOpen) {
                popup.statusMessage = ""
                popup.passwordNetwork = null
                popup.showHiddenForm = false
                popup.showManagePanel = false
                if (popup.wifiDevice) {
                    popup.wifiDevice.scannerEnabled = true
                }
            } else {
                if (popup.wifiDevice) {
                    popup.wifiDevice.scannerEnabled = false
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: ShellState.wifiOpen
        onClicked: ShellState.closeAllPopups()
    }

    Item {
        id: wifiWrapper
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
            right: sideCard.left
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
        id: sideTopEar
        visible: sideCard.width > 0
        width: popup.radius
        height: popup.radius
        anchors {
            bottom: sideCard.top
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
        id: sideCard
        property bool isOpen: popup.isShown && popup.powered && (popup.showHiddenForm || (popup.showManagePanel && popup.connectedSsid !== "") || popup.passwordNetwork !== null)
        width: isOpen ? 280 : 0
        height: popup.showManagePanel ? 236 : (popup.showHiddenForm ? 168 : 136)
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
        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            visible: popup.showHiddenForm
            anchors {
                fill: parent
                margins: 16
            }
            spacing: 10

            Text {
                text: "Connect to Hidden Network"
                color: Theme.textPrimary
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.weight: Font.Bold
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                radius: 12
                color: Theme.surface

                TextInput {
                    id: hiddenSsidInput
                    anchors {
                        fill: parent
                        leftMargin: 12
                        rightMargin: 12
                    }
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.textPrimary
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                    clip: true
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Network name (SSID)"
                        color: Theme.textMuted
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                        visible: hiddenSsidInput.text === ""
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                radius: 12
                color: Theme.surface

                TextInput {
                    id: hiddenPassInput
                    anchors {
                        fill: parent
                        leftMargin: 12
                        rightMargin: 12
                    }
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.textPrimary
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                    echoMode: TextInput.Password
                    clip: true
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Password (optional)"
                        color: Theme.textMuted
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                        visible: hiddenPassInput.text === ""
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    height: 32
                    radius: 16
                    color: cancelHiddenMouse.containsMouse ? Theme.surfaceHigh : Theme.surface
                    Text {
                        anchors.centerIn: parent
                        text: "Cancel"
                        color: Theme.textMuted
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        id: cancelHiddenMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.showHiddenForm = false
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 32
                    radius: 16
                    color: hiddenJoinMouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
                    Text {
                        anchors.centerIn: parent
                        text: "Join"
                        color: Theme.frameBg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        id: hiddenJoinMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var s = hiddenSsidInput.text.trim()
                            var p = hiddenPassInput.text
                            if (s === "") return
                            popup.statusMessage = "Connecting to " + s + "..."
                            if (p.length > 0) {
                                hiddenProc.command = ["nmcli", "device", "wifi", "connect", s, "password", p, "hidden", "yes"]
                            } else {
                                hiddenProc.command = ["nmcli", "device", "wifi", "connect", s, "hidden", "yes"]
                            }
                            hiddenProc.running = true
                        }
                    }
                }
            }
        }

        ColumnLayout {
            visible: popup.showManagePanel && popup.connectedSsid !== ""
            anchors {
                fill: parent
                margins: 16
            }
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: popup.connectedSsid
                    color: Theme.accent
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
                Text {
                    text: "󰅖"
                    color: Theme.textMuted
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.fontSize
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.showManagePanel = false
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                Rectangle {
                    width: 112
                    height: 112
                    radius: 12
                    color: "#FFFFFF"
                    clip: true

                    Image {
                        anchors.fill: parent
                        anchors.margins: 4
                        source: popup.qrPath
                        fillMode: Image.PreserveAspectFit
                        smooth: false
                        cache: false
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        text: "IP: " + (popup.infoIp !== "" ? popup.infoIp : "...")
                        color: Theme.textPrimary
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 3
                    }
                    Text {
                        text: "GW: " + (popup.infoGateway !== "" ? popup.infoGateway : "...")
                        color: Theme.textMuted
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 3
                    }
                    Text {
                        text: "IF: " + (popup.infoIface !== "" ? popup.infoIface : "wlan0")
                        color: Theme.textMuted
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 3
                    }
                    Text {
                        text: popup.connectedNetObj ? ("Signal: " + Math.round((popup.connectedNetObj.signalStrength || 0) * 100) + "%") : ""
                        color: Theme.accent
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 3
                        font.bold: true
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    height: 32
                    radius: 16
                    color: forgetMouse.containsMouse ? "#F38BA8" : Theme.surface

                    Text {
                        anchors.centerIn: parent
                        text: "Forget"
                        color: forgetMouse.containsMouse ? Theme.frameBg : "#F38BA8"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: forgetMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            forgetProc.command = ["nmcli", "connection", "delete", popup.connectedSsid]
                            forgetProc.running = true
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 32
                    radius: 16
                    color: manageDisMouse.containsMouse ? Theme.accent : Theme.surface

                    Text {
                        anchors.centerIn: parent
                        text: "Disconnect"
                        color: manageDisMouse.containsMouse ? Theme.frameBg : Theme.textPrimary
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: manageDisMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (popup.connectedNetObj) popup.connectedNetObj.disconnect()
                            popup.showManagePanel = false
                        }
                    }
                }
            }
        }

        ColumnLayout {
            visible: popup.passwordNetwork !== null
            anchors {
                fill: parent
                margins: 16
            }
            spacing: 10

            Text {
                Layout.fillWidth: true
                text: popup.passwordNetwork ? ("Join " + popup.passwordNetwork.name) : ""
                color: Theme.textPrimary
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.weight: Font.Bold
                elide: Text.ElideRight
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                radius: 12
                color: Theme.surface

                TextInput {
                    id: passwordInput
                    anchors {
                        fill: parent
                        leftMargin: 12
                        rightMargin: 12
                    }
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.textPrimary
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                    echoMode: TextInput.Password
                    clip: true
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Enter password"
                        color: Theme.textMuted
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                        visible: passwordInput.text === ""
                    }
                    onAccepted: {
                        if (popup.passwordNetwork && text.length > 0) {
                            popup.connectWithPassword(popup.passwordNetwork, text)
                            text = ""
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    height: 32
                    radius: 16
                    color: cancelPassMouse.containsMouse ? Theme.surfaceHigh : Theme.surface
                    Text {
                        anchors.centerIn: parent
                        text: "Cancel"
                        color: Theme.textMuted
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        id: cancelPassMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            popup.passwordNetwork = null
                            passwordInput.text = ""
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 32
                    radius: 16
                    color: joinMouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
                    Text {
                        anchors.centerIn: parent
                        text: "Join"
                        color: Theme.frameBg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        id: joinMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (popup.passwordNetwork && passwordInput.text.length > 0) {
                                popup.connectWithPassword(popup.passwordNetwork, passwordInput.text)
                                passwordInput.text = ""
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: card
        width: popup.isShown ? 310 : 0
        height: popup.isShown ? 420 : 0
        anchors {
            bottom: parent.bottom
            right: parent.right
        }
        topLeftRadius: popup.radius
        topRightRadius: 0
        bottomLeftRadius: 0
        bottomRightRadius: 0
        color: Theme.frameBg
        border.width: 0
        clip: true
        focus: ShellState.wifiOpen
        Keys.onEscapePressed: ShellState.wifiOpen = false

        Behavior on width {
            NumberAnimation { duration: 300; easing.type: Easing.OutQuint }
        }
        Behavior on height {
            NumberAnimation { duration: 300; easing.type: Easing.OutQuint }
        }

        ColumnLayout {
            anchors {
                fill: parent
                margins: 16
            }
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: popup.powered ? "󰖩" : "󰖪"
                    color: popup.powered ? Theme.accent : Theme.textMuted
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.fontSize + 5
                }

                Column {
                    Layout.fillWidth: true
                    Text {
                        text: "Wi-Fi"
                        color: Theme.textPrimary
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 2
                        font.bold: true
                    }
                    Text {
                        text: !popup.wifiDevice ? "No Wi-Fi device" : (!popup.powered ? "Radio off" : (popup.connectedSsid !== "" ? popup.connectedSsid : "Not connected"))
                        color: popup.connectedSsid !== "" ? Theme.accent : Theme.textMuted
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 3
                        elide: Text.ElideRight
                        width: parent.width
                    }
                }

                Rectangle {
                    visible: popup.powered
                    width: 28
                    height: 28
                    radius: 14
                    color: popup.showHiddenForm ? Theme.accent : (hiddenBtnMouse.containsMouse ? Theme.surfaceHigh : Theme.surface)
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰐕"
                        color: popup.showHiddenForm ? Theme.frameBg : Theme.textPrimary
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.fontSize
                    }

                    MouseArea {
                        id: hiddenBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            popup.showManagePanel = false
                            popup.passwordNetwork = null
                            popup.showHiddenForm = !popup.showHiddenForm
                            if (popup.showHiddenForm) hiddenSsidInput.forceActiveFocus()
                        }
                    }
                }

                Rectangle {
                    visible: popup.powered
                    width: 28
                    height: 28
                    radius: 14
                    color: (popup.wifiDevice && popup.wifiDevice.scannerEnabled) ? Theme.accent : (scanMouse.containsMouse ? Theme.surfaceHigh : Theme.surface)
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰑐"
                        color: (popup.wifiDevice && popup.wifiDevice.scannerEnabled) ? Theme.frameBg : Theme.textPrimary
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.fontSize

                        RotationAnimation on rotation {
                            from: 0
                            to: 360
                            duration: 900
                            loops: Animation.Infinite
                            running: popup.wifiDevice !== null && popup.wifiDevice.scannerEnabled
                        }
                    }

                    Timer {
                        id: wifiScanAutoStop
                        interval: 8000
                        repeat: false
                        onTriggered: {
                            if (popup.wifiDevice) popup.wifiDevice.scannerEnabled = false
                        }
                    }

                    MouseArea {
                        id: scanMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (popup.wifiDevice && popup.powered) {
                                popup.wifiDevice.scannerEnabled = true
                                wifiScanAutoStop.restart()
                                popup.statusMessage = "Scanning..."
                            }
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
                            Networking.wifiEnabled = !Networking.wifiEnabled
                        }
                    }
                }
            }

            Text {
                visible: popup.statusMessage !== ""
                Layout.fillWidth: true
                text: popup.statusMessage
                color: Theme.accent
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 3
            }

            Text {
                visible: popup.sortedNetworks.length === 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                text: !popup.wifiDevice ? "No Wi-Fi device found" : (!popup.powered ? "Wi-Fi is turned off" : "No networks found")
                color: Theme.textMuted
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 2
                opacity: 0.7
            }

            ListView {
                id: netList
                visible: popup.sortedNetworks.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                model: popup.sortedNetworks

                delegate: Rectangle {
                    required property var modelData
                    property int sigPct: Math.round((modelData.signalStrength || 0) * 100)
                    property bool isOpen: modelData.security === WifiSecurityType.Open

                    width: netList.width
                    height: 50
                    radius: 12
                    color: modelData.connected ? Theme.surfaceHighTranslucent : (netMouse.containsMouse ? Theme.surfaceTranslucent : "transparent")
                    border.width: modelData.connected ? 1 : 0
                    border.color: Theme.accent

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 12
                            rightMargin: 12
                        }
                        spacing: 10

                        Text {
                            text: sigPct >= 75 ? "󰤨" : (sigPct >= 50 ? "󰤥" : (sigPct >= 25 ? "󰤢" : "󰤟"))
                            color: modelData.connected ? Theme.accent : Theme.textMuted
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize + 4
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: modelData.name
                                color: Theme.textPrimary
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                font.weight: modelData.connected ? Font.Bold : Font.Medium
                                elide: Text.ElideRight
                            }

                            Text {
                                text: (modelData.connected ? "Connected" : (isOpen ? "OPEN" : "SECURED")) + " · " + sigPct + "%"
                                color: modelData.connected ? Theme.accent : Theme.textMuted
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 4
                            }
                        }

                        Rectangle {
                            visible: modelData.known && !modelData.connected && !isOpen
                            width: 24
                            height: 24
                            radius: 12
                            color: rekeyMouse.containsMouse ? Theme.surfaceHigh : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "󰌋"
                                color: rekeyMouse.containsMouse ? Theme.accent : Theme.textMuted
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize - 1
                            }

                            MouseArea {
                                id: rekeyMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    popup.showManagePanel = false
                                    popup.showHiddenForm = false
                                    popup.passwordNetwork = modelData
                                    passwordInput.text = ""
                                    passwordInput.forceActiveFocus()
                                }
                            }
                        }

                        Text {
                            visible: !isOpen && !modelData.connected && !modelData.known
                            text: "󰌾"
                            color: Theme.textMuted
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize - 2
                        }

                        Rectangle {
                            visible: modelData.connected
                            width: 28
                            height: 28
                            radius: 8
                            color: manageBtnMouse.containsMouse ? Theme.accent : Theme.surfaceTranslucent

                            Text {
                                anchors.centerIn: parent
                                text: "󰒓"
                                color: manageBtnMouse.containsMouse ? Theme.frameBg : Theme.accent
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize
                            }

                            MouseArea {
                                id: manageBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: popup.openManage()
                            }
                        }
                    }

                    MouseArea {
                        id: netMouse
                        anchors.fill: parent
                        z: -1
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.connected) {
                                popup.openManage()
                                return
                            }
                            if (isOpen || modelData.known) {
                                popup.passwordNetwork = null
                                popup.statusMessage = "Connecting to " + modelData.name + "..."
                                modelData.connect()
                            } else {
                                popup.showManagePanel = false
                                popup.showHiddenForm = false
                                popup.passwordNetwork = modelData
                                passwordInput.text = ""
                                passwordInput.forceActiveFocus()
                            }
                        }
                    }
                }
            }
        }
        }
    }
}