import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../commons"

PanelWindow {
    id: hub

    visible: ShellState.hubOpen || container.opacity > 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    margins {
        top: Theme.barHeight
    }

    color: "transparent"

    WlrLayershell.namespace: "lumenqs-hub"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.hubOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    Shortcut {
        sequence: "Escape"
        enabled: ShellState.hubOpen
        onActivated: {
            ShellState.hubOpen = false
            ShellState.perfOpen = false
            ShellState.wifiOpen = false
            ShellState.settingsOpen = false
        }
    }

    property real brightness: 1.0
    property var cavaBars: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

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

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }

    NotificationServer {
        id: notifServer
        bodySupported: true
        actionsSupported: true
        onNotification: function(notification) {
            notification.tracked = true
        }
    }

    SystemClock {
        id: calClock
        precision: SystemClock.Minutes
    }

    Process {
        id: cavaProc
        command: ["sh", "-c", "cava -p /dev/stdin <<'EOF'\n[general]\nbars = 16\nframerate = 30\n[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 100\nEOF"]
        running: ShellState.hubOpen
        stdout: SplitParser {
            onRead: function(line) {
                var parts = line.trim().split(";").filter(function(p) { return p.length > 0 })
                if (parts.length > 0) {
                    var arr = []
                    for (var i = 0; i < 16; i++) {
                        var v = i < parts.length ? parseInt(parts[i]) : 0
                        arr.push(isNaN(v) ? 0 : Math.max(0, Math.min(100, v)))
                    }
                    hub.cavaBars = arr
                }
            }
        }
    }

    Process {
        id: brightGetProc
        command: ["sh", "-c", "brightnessctl -m | cut -d, -f4 | tr -d '%'"]
        stdout: SplitParser {
            onRead: function(line) {
                var val = parseInt(line.trim())
                if (!isNaN(val)) {
                    hub.brightness = Math.max(0.05, Math.min(1.0, val / 100.0))
                }
            }
        }
    }

    Timer {
        interval: 2000
        running: ShellState.hubOpen
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            brightGetProc.running = true
        }
    }

    Timer {
        interval: 1000
        running: ShellState.hubOpen && mediaCard.player !== null && mediaCard.player.isPlaying
        repeat: true
        onTriggered: {
            if (mediaCard.player) {
                mediaCard.pos = mediaCard.player.position
                mediaCard.len = mediaCard.player.length
            }
        }
    }

    Rectangle {
        id: container
        width: 720
        height: 700
        anchors {
            right: parent.right
            top: parent.top
            rightMargin: ShellState.hubOpen ? 0 : -width
            topMargin: ShellState.hubOpen ? 10 : -18
        }
        scale: ShellState.hubOpen ? 1.0 : 0.95
        opacity: ShellState.hubOpen ? 1.0 : 0.0
        color: Theme.popupFrame
        border.width: 1
        border.color: Theme.borderSubtle
        radius: 18
        transformOrigin: Item.Right
        clip: true

        Behavior on anchors.rightMargin {
            NumberAnimation { duration: 350; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        }
        Behavior on anchors.topMargin {
            NumberAnimation { duration: 300; easing.type: Easing.OutQuint }
        }
        Behavior on scale {
            NumberAnimation { duration: 280; easing.type: Easing.OutQuint }
        }
        Behavior on opacity {
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

        MouseArea {
            anchors.fill: parent
        }

        Flickable {
            id: scroller
            anchors.fill: parent
            contentWidth: width
            contentHeight: col.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: true

            ColumnLayout {
                id: col
                anchors {
                    fill: parent
                    margins: 0
                }
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 16
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.bottomMargin: 16

                    Text {
                        text: Quickshell.env("USER") || "user"
                        color: Theme.textPrimary
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 3
                        font.bold: true
                    }

                    Item { Layout.fillWidth: true }

                    Row {
                        spacing: 8

                        SurfaceCard {
                            paddingX: 8
                            elevated: lockMouse.containsMouse
                            width: Theme.pillHeight

                            Text {
                                anchors.centerIn: parent
                                text: "󰌾"
                                color: lockMouse.containsMouse ? Theme.accent : Theme.textMuted
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize + 1
                                Behavior on color { ColorAnimation { duration: 140 } }
                            }

                            MouseArea {
                                id: lockMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ShellState.hubOpen = false
                                    ShellState.perfOpen = false
                                    ShellState.settingsOpen = false
                                    Quickshell.execDetached(["loginctl", "lock-session"])
                                }
                            }
                        }

                        SurfaceCard {
                            paddingX: 8
                            elevated: sleepMouse.containsMouse
                            width: Theme.pillHeight

                            Text {
                                anchors.centerIn: parent
                                text: "󰤄"
                                color: sleepMouse.containsMouse ? Theme.accent : Theme.textMuted
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize + 1
                                Behavior on color { ColorAnimation { duration: 140 } }
                            }

                            MouseArea {
                                id: sleepMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ShellState.hubOpen = false
                                    ShellState.perfOpen = false
                                    ShellState.settingsOpen = false
                                    Quickshell.execDetached(["systemctl", "suspend"])
                                }
                            }
                        }

                        SurfaceCard {
                            paddingX: 8
                            elevated: rebootMouse.containsMouse
                            width: Theme.pillHeight

                            Text {
                                anchors.centerIn: parent
                                text: "󰜉"
                                color: rebootMouse.containsMouse ? Theme.accent : Theme.textMuted
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize + 1
                                Behavior on color { ColorAnimation { duration: 140 } }
                            }

                            MouseArea {
                                id: rebootMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ShellState.hubOpen = false
                                    ShellState.perfOpen = false
                                    ShellState.settingsOpen = false
                                    Quickshell.execDetached(["systemctl", "reboot"])
                                }
                            }
                        }

                        SurfaceCard {
                            paddingX: 8
                            elevated: powerMouse.containsMouse
                            width: Theme.pillHeight

                            Text {
                                anchors.centerIn: parent
                                text: "󰐥"
                                color: powerMouse.containsMouse ? "#F38BA8" : Theme.textMuted
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize + 1
                                Behavior on color { ColorAnimation { duration: 140 } }
                            }

                            MouseArea {
                                id: powerMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ShellState.hubOpen = false
                                    ShellState.perfOpen = false
                                    ShellState.settingsOpen = false
                                    Quickshell.execDetached(["systemctl", "poweroff"])
                                }
                            }
                        }

                        SurfaceCard {
                            paddingX: 8
                            elevated: settingsBtnMouse.containsMouse || ShellState.settingsOpen
                            width: Theme.pillHeight
                            scale: settingsBtnMouse.pressed ? 0.90 : (settingsBtnMouse.containsMouse ? 1.06 : 1.0)
                            Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

                            Rectangle {
                                anchors.fill: parent
                                radius: height / 2
                                color: ShellState.settingsOpen ? Theme.surfaceHighTranslucent : "transparent"
                                border.width: ShellState.settingsOpen ? 1 : 0
                                border.color: Theme.accent
                                Behavior on color { ColorAnimation { duration: 140 } }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "󰒓"
                                color: settingsBtnMouse.containsMouse || ShellState.settingsOpen ? Theme.accent : Theme.textMuted
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize + 1
                                Behavior on color { ColorAnimation { duration: 140 } }
                            }

                            MouseArea {
                                id: settingsBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ShellState.perfOpen = false
                                    ShellState.wifiOpen = false
                                    if (!ShellState.settingsOpen) {
                                        ShellState.settingsFromHub = true
                                        ShellState.hubOpen = false
                                    }
                                    ShellState.settingsOpen = !ShellState.settingsOpen
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.borderSubtle
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Rectangle {
                        id: wifiRow
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        color: wifiRowMouse.containsMouse ? Theme.popupPillHover : "transparent"
                        radius: 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                text: hub.wifiEnabled ? "󰖩" : "󰖪"
                                color: hub.wifiEnabled && hub.wifiSsid !== "" ? Theme.accent : Theme.textPrimary
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize + 4
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    text: "Wi-Fi"
                                    color: Theme.textPrimary
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 1
                                    font.bold: true
                                }
                                Text {
                                    text: !hub.wifiEnabled ? "Off" : (hub.wifiSsid !== "" ? hub.wifiSsid : "Disconnected")
                                    color: hub.wifiEnabled && hub.wifiSsid !== "" ? Theme.accent : Theme.textMuted
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 3
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        MouseArea {
                            id: wifiRowMouse
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.RightButton) {
                                    Networking.wifiEnabled = !Networking.wifiEnabled
                                } else {
                                    ShellState.wifiOpen = !ShellState.wifiOpen
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: btRow
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        color: btRowMouse.containsMouse ? Theme.popupPillHover : "transparent"
                        radius: 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                text: "󰂯"
                                color: Theme.accent
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize + 4
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    text: "Bluetooth"
                                    color: Theme.textPrimary
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 1
                                    font.bold: true
                                }
                                Text {
                                    text: "Ready"
                                    color: Theme.textMuted
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 3
                                }
                            }
                        }

                        MouseArea {
                            id: btRowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                        }
                    }

                    Rectangle {
                        id: caffRow
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        color: ShellState.caffeineOn ? Theme.accent : (caffRowMouse.containsMouse ? Theme.popupPillHover : "transparent")
                        radius: 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                text: ShellState.caffeineOn ? "󰅶" : "󰛊"
                                color: ShellState.caffeineOn ? Theme.frameBg : Theme.accent
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize + 4
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    text: "Keep Awake"
                                    color: ShellState.caffeineOn ? Theme.frameBg : Theme.textPrimary
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 1
                                    font.bold: true
                                }
                                Text {
                                    text: ShellState.caffeineOn ? "On" : "Off"
                                    color: ShellState.caffeineOn ? Theme.frameBg : Theme.textMuted
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 3
                                }
                            }
                        }

                        MouseArea {
                            id: caffRowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.caffeineOn = !ShellState.caffeineOn
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.borderSubtle
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                }

                Rectangle {
                    id: mediaCard
                    property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
                    property real pos: player ? player.position : 0
                    property real len: player ? player.length : 0

                    Layout.fillWidth: true
                    Layout.preferredHeight: 120
                    radius: 0
                    color: Theme.popupSurface
                    clip: true

                    Rectangle {
                        id: artMask
                        anchors.fill: parent
                        radius: 14
                        visible: false
                        layer.enabled: true
                    }

                    Image {
                        id: artImg
                        anchors.fill: parent
                        source: mediaCard.player && mediaCard.player.trackArtUrl ? mediaCard.player.trackArtUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        visible: false
                        smooth: true
                        layer.enabled: true
                    }

                    MultiEffect {
                        anchors.fill: parent
                        source: artImg
                        maskEnabled: true
                        maskSource: artMask
                        visible: artImg.status === Image.Ready
                        opacity: 0.45
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: 14
                        visible: artImg.status === Image.Ready
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "#55141218" }
                            GradientStop { position: 1.0; color: "#CC141218" }
                        }
                    }

                    ColumnLayout {
                        anchors {
                            fill: parent
                            margins: 14
                        }
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 20
                            Layout.minimumHeight: 20
                            Layout.maximumHeight: 20

                            Text {
                                text: mediaCard.player ? "Now Playing" : "Nothing Playing"
                                color: Theme.accent
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 2
                                font.bold: true
                                Layout.alignment: Qt.AlignVCenter
                            }

                            Item { Layout.fillWidth: true }

                            Item {
                                Layout.preferredWidth: 16 * 6 - 3
                                Layout.preferredHeight: 18
                                Layout.minimumHeight: 18
                                Layout.maximumHeight: 18
                                Layout.alignment: Qt.AlignVCenter
                                visible: mediaCard.player !== null

                                Row {
                                    anchors.bottom: parent.bottom
                                    anchors.right: parent.right
                                    spacing: 3

                                    Repeater {
                                        model: 16
                                        Item {
                                            required property int index
                                            property int val: hub.cavaBars[index] || 0
                                            width: 3
                                            height: 18

                                            Rectangle {
                                                width: 3
                                                height: Math.max(3, Math.round((parent.val / 100.0) * 18))
                                                radius: 2
                                                color: Theme.accent
                                                opacity: 0.85
                                                anchors.bottom: parent.bottom

                                                Behavior on height {
                                                    NumberAnimation { duration: 60; easing.type: Easing.OutCubic }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        Text {
                            Layout.fillWidth: true
                            text: mediaCard.player ? (mediaCard.player.trackTitle || "Unknown Track") : "Play some music"
                            color: Theme.textPrimary
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + 1
                            font.bold: true
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        Text {
                            Layout.fillWidth: true
                            text: mediaCard.player ? (mediaCard.player.trackArtist || "") : ""
                            color: Theme.textMuted
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            height: 4
                            radius: 2
                            color: "#44FFFFFF"
                            visible: mediaCard.player !== null && mediaCard.len > 0

                            Rectangle {
                                width: mediaCard.len > 0 ? Math.max(0, Math.min(parent.width, parent.width * (mediaCard.pos / mediaCard.len))) : 0
                                height: parent.height
                                radius: 2
                                color: Theme.accent

                                Behavior on width {
                                    NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                                }
                            }
                        }

                        Row {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 4
                            spacing: 22

                            Text {
                                text: "󰒮"
                                color: mediaCard.player ? Theme.textPrimary : Theme.textMuted
                                font.family: Theme.iconFont
                                font.pixelSize: 18
                                scale: prevTrkMouse.pressed ? 0.85 : (prevTrkMouse.containsMouse ? 1.15 : 1.0)
                                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                                MouseArea {
                                    id: prevTrkMouse
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (mediaCard.player) mediaCard.player.previous()
                                }
                            }

                            Text {
                                text: mediaCard.player && mediaCard.player.isPlaying ? "󰏤" : "󰐊"
                                color: Theme.accent
                                font.family: Theme.iconFont
                                font.pixelSize: 22
                                scale: playTrkMouse.pressed ? 0.85 : (playTrkMouse.containsMouse ? 1.15 : 1.0)
                                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                                MouseArea {
                                    id: playTrkMouse
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (mediaCard.player) mediaCard.player.togglePlaying()
                                }
                            }

                            Text {
                                text: "󰒭"
                                color: mediaCard.player ? Theme.textPrimary : Theme.textMuted
                                font.family: Theme.iconFont
                                font.pixelSize: 18
                                scale: nextTrkMouse.pressed ? 0.85 : (nextTrkMouse.containsMouse ? 1.15 : 1.0)
                                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                                MouseArea {
                                    id: nextTrkMouse
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (mediaCard.player) mediaCard.player.next()
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.borderSubtle
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Rectangle {
                        id: volRow
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        color: volRowMouse.containsMouse ? Theme.popupPillHover : "transparent"
                        radius: 0

                        property var sink: Pipewire.defaultAudioSink
                        property real vol: sink && sink.audio ? sink.audio.volume : 0
                        property bool muted: sink && sink.audio ? sink.audio.muted : false
                        property int pct: Math.round(vol * 100)

                        Rectangle {
                            width: volRow.muted ? 0 : Math.max(0, Math.min(parent.width, parent.width * volRow.vol))
                            height: parent.height
                            radius: 0
                            color: Theme.accent
                            opacity: 0.9
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 10

                            Text {
                                text: volRow.muted ? "󰝟" : (volRow.pct > 66 ? "󰕾" : (volRow.pct > 33 ? "󰖀" : "󰕿"))
                                color: volRow.muted || volRow.pct < 12 ? Theme.textPrimary : Theme.frameBg
                                font.family: Theme.iconFont
                                font.pixelSize: 18
                            }

                            Text {
                                text: "Volume"
                                color: volRow.muted || volRow.pct < 30 ? Theme.textPrimary : Theme.frameBg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                font.weight: Font.DemiBold
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: volRow.muted ? "Muted" : volRow.pct + "%"
                                color: volRow.pct > 86 && !volRow.muted ? Theme.frameBg : Theme.textPrimary
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                font.bold: true
                            }
                        }

                        MouseArea {
                            id: volRowMouse
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(mouse) {
                                if (volRow.sink && volRow.sink.audio) {
                                    if (mouse.button === Qt.RightButton) {
                                        volRow.sink.audio.muted = !volRow.sink.audio.muted
                                    } else {
                                        volRow.sink.audio.volume = Math.max(0, Math.min(1.0, mouse.x / width))
                                    }
                                }
                            }
                            onPositionChanged: function(mouse) {
                                if (pressed && volRow.sink && volRow.sink.audio) {
                                    volRow.sink.audio.volume = Math.max(0, Math.min(1.0, mouse.x / width))
                                }
                            }
                            onWheel: function(wheel) {
                                if (volRow.sink && volRow.sink.audio) {
                                    var step = wheel.angleDelta.y > 0 ? 0.05 : -0.05
                                    volRow.sink.audio.volume = Math.max(0, Math.min(1.0, volRow.sink.audio.volume + step))
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: brightRow
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        color: brightRowMouse.containsMouse ? Theme.popupPillHover : "transparent"
                        radius: 0

                        property int pct: Math.round(hub.brightness * 100)

                        Rectangle {
                            width: Math.max(0, Math.min(parent.width, parent.width * hub.brightness))
                            height: parent.height
                            radius: 0
                            color: Theme.accent
                            opacity: 0.9
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 10

                            Text {
                                text: brightRow.pct > 66 ? "󰃠" : (brightRow.pct > 33 ? "󰃟" : "󰃞")
                                color: brightRow.pct < 12 ? Theme.textPrimary : Theme.frameBg
                                font.family: Theme.iconFont
                                font.pixelSize: 18
                            }

                            Text {
                                text: "Brightness"
                                color: brightRow.pct < 34 ? Theme.textPrimary : Theme.frameBg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                font.weight: Font.DemiBold
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: brightRow.pct + "%"
                                color: brightRow.pct > 86 ? Theme.frameBg : Theme.textPrimary
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                font.bold: true
                            }
                        }

                        MouseArea {
                            id: brightRowMouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(mouse) {
                                var b = Math.max(0.05, Math.min(1.0, mouse.x / width))
                                hub.brightness = b
                                Quickshell.execDetached(["brightnessctl", "set", Math.round(b * 100) + "%"])
                            }
                            onPositionChanged: function(mouse) {
                                if (pressed) {
                                    var b = Math.max(0.05, Math.min(1.0, mouse.x / width))
                                    hub.brightness = b
                                    Quickshell.execDetached(["brightnessctl", "set", Math.round(b * 100) + "%"])
                                }
                            }
                            onWheel: function(wheel) {
                                var step = wheel.angleDelta.y > 0 ? 0.05 : -0.05
                                var b = Math.max(0.05, Math.min(1.0, hub.brightness + step))
                                hub.brightness = b
                                Quickshell.execDetached(["brightnessctl", "set", Math.round(b * 100) + "%"])
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.borderSubtle
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                }

                Rectangle {
                    id: notifCard
                    Layout.fillWidth: true
                    Layout.preferredHeight: 120
                    radius: 0
                    color: Theme.popupSurface
                    clip: true

                    ColumnLayout {
                        anchors {
                            fill: parent
                            margins: 12
                        }
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "Notifications"
                                color: Theme.textMuted
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                font.bold: true
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                visible: notifServer.trackedNotifications.values.length > 0
                                text: "Clear"
                                color: clearMouse.containsMouse ? Theme.accent : Theme.textMuted
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 2
                                Behavior on color { ColorAnimation { duration: 130 } }

                                MouseArea {
                                    id: clearMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        var list = notifServer.trackedNotifications.values.slice()
                                        for (var i = 0; i < list.length; i++) {
                                            list[i].dismiss()
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            visible: notifServer.trackedNotifications.values.length === 0
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignHCenter
                            text: "All caught up"
                            color: Theme.textMuted
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            opacity: 0.6
                        }

                        ListView {
                            id: notifList
                            visible: notifServer.trackedNotifications.values.length > 0
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            model: notifServer.trackedNotifications

                            delegate: Rectangle {
                                required property var modelData
                                width: notifList.width
                                implicitHeight: notifCol.implicitHeight + 12
                                radius: 8
                                color: Theme.popupFrame

                                ColumnLayout {
                                    id: notifCol
                                    anchors {
                                        fill: parent
                                        margins: 6
                                    }
                                    spacing: 2

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.summary || modelData.appName || "Notification"
                                            color: Theme.textPrimary
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize - 2
                                            font.bold: true
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            text: "󰅖"
                                            color: Theme.textMuted
                                            font.family: Theme.iconFont
                                            font.pixelSize: Theme.fontSize - 2
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: modelData.dismiss()
                                            }
                                        }
                                    }

                                    Text {
                                        visible: modelData.body !== ""
                                        Layout.fillWidth: true
                                        text: modelData.body
                                        color: Theme.textMuted
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 3
                                        elide: Text.ElideRight
                                        maximumLineCount: 2
                                        wrapMode: Text.WordWrap
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    id: calCard
                    property date now: calClock.date
                    property int monthOffset: 0
                    property date viewDate: new Date(now.getFullYear(), now.getMonth() + monthOffset, 1)
                    property int curYear: viewDate.getFullYear()
                    property int curMonth: viewDate.getMonth()
                    property int firstDay: new Date(curYear, curMonth, 1).getDay()
                    property int daysInMonth: new Date(curYear, curMonth + 1, 0).getDate()
                    property int selectedDay: now.getDate()
                    property int selectedMonth: now.getMonth()
                    property int selectedYear: now.getFullYear()

                    Layout.fillWidth: true
                    Layout.preferredHeight: 230
                    radius: 0
                    color: Theme.popupSurface

                    ColumnLayout {
                        anchors {
                            fill: parent
                            margins: 12
                        }
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "󰅁"
                                color: prevMonthMouse.containsMouse ? Theme.accent : Theme.textMuted
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize + 2
                                Behavior on color { ColorAnimation { duration: 130 } }
                                MouseArea {
                                    id: prevMonthMouse
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: calCard.monthOffset--
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: Qt.formatDateTime(calCard.viewDate, "MMMM yyyy")
                                color: Theme.accent
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                font.bold: true
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        calCard.monthOffset = 0
                                        calCard.selectedDay = calCard.now.getDate()
                                        calCard.selectedMonth = calCard.now.getMonth()
                                        calCard.selectedYear = calCard.now.getFullYear()
                                    }
                                }
                            }

                            Text {
                                text: "󰅂"
                                color: nextMonthMouse.containsMouse ? Theme.accent : Theme.textMuted
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize + 2
                                Behavior on color { ColorAnimation { duration: 130 } }
                                MouseArea {
                                    id: nextMonthMouse
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: calCard.monthOffset++
                                }
                            }
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 7
                            rowSpacing: 2
                            columnSpacing: 2

                            Repeater {
                                model: ["S", "M", "T", "W", "T", "F", "S"]
                                Text {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData
                                    color: Theme.textMuted
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 3
                                    font.bold: true
                                }
                            }

                            Repeater {
                                model: 42
                                Item {
                                    id: dayCell
                                    required property int index
                                    property int dayNum: index - calCard.firstDay + 1
                                    property bool isValid: dayNum >= 1 && dayNum <= calCard.daysInMonth
                                    property bool isToday: isValid && dayNum === calCard.now.getDate() && calCard.curMonth === calCard.now.getMonth() && calCard.curYear === calCard.now.getFullYear()
                                    property bool isSelected: isValid && dayNum === calCard.selectedDay && calCard.curMonth === calCard.selectedMonth && calCard.curYear === calCard.selectedYear

                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 20

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 21
                                        height: 21
                                        radius: 11
                                        color: dayCell.isToday ? Theme.accent : (dayCell.isSelected ? Theme.surfaceHighTranslucent : (dayMouse.containsMouse && dayCell.isValid ? Theme.frameTranslucent : "transparent"))
                                        border.width: dayCell.isSelected && !dayCell.isToday ? 1 : 0
                                        border.color: Theme.accent
                                        Behavior on color { ColorAnimation { duration: 120 } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: dayCell.isValid ? dayCell.dayNum : ""
                                            color: dayCell.isToday ? Theme.frameBg : Theme.textPrimary
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize - 3
                                            font.bold: dayCell.isToday || dayCell.isSelected
                                        }
                                    }

                                    MouseArea {
                                        id: dayMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: dayCell.isValid
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            calCard.selectedDay = dayCell.dayNum
                                            calCard.selectedMonth = calCard.curMonth
                                            calCard.selectedYear = calCard.curYear
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }
        }
    }
}
