import Quickshell 0.1
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../commons"

PanelWindow {
    id: root

    WlrLayershell.namespace: "lumenqs-bar"

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight
    color: "transparent"

    property int cpuUsage: 0
    property int ramUsage: 0
    property string ramDetail: ""
    property int gpuUsage: 0
    property string gpuDetail: ""
    property string uptimeText: ""
    property var prevIdle: 0
    property real perfCenterX: 0
    property real batteryCenterX: 0
    property real mediaCenterX: 0
    property var urgentWorkspaces: ({})

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            var ws = Hyprland.focusedWorkspace
            if (ws && root.urgentWorkspaces[ws.id]) {
                var next = Object.assign({}, root.urgentWorkspaces)
                delete next[ws.id]
                root.urgentWorkspaces = next
            }
        }
        function onRawEvent(event) {
            if (event.name === "urgent") {
                var addr = String(event.data || "").trim().toLowerCase()
                if (addr.indexOf("0x") === 0) addr = addr.slice(2)
                var list = Hyprland.toplevels.values
                var activeId = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1
                for (var i = 0; i < list.length; i++) {
                    var t = list[i]
                    var tAddr = String(t.address || "").toLowerCase()
                    if (tAddr.indexOf("0x") === 0) tAddr = tAddr.slice(2)
                    if (tAddr === addr && t.workspace && t.workspace.id !== activeId) {
                        var next = Object.assign({}, root.urgentWorkspaces)
                        next[t.workspace.id] = true
                        root.urgentWorkspaces = next
                        break
                    }
                }
            }
        }
    }
    property bool showCava: false
    property var cavaBars: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property string lastTrackTitle: root.activePlayer ? (root.activePlayer.trackTitle || "") : ""

    onLastTrackTitleChanged: {
        root.showCava = false
        if (root.activePlayer && root.activePlayer.isPlaying) {
            cavaSwitchTimer.restart()
        }
    }

    Connections {
        target: root.activePlayer
        function onIsPlayingChanged() {
            if (root.activePlayer && root.activePlayer.isPlaying) {
                root.showCava = false
                cavaSwitchTimer.restart()
            } else {
                cavaSwitchTimer.stop()
                root.showCava = false
            }
        }
    }

    Timer {
        id: cavaSwitchTimer
        interval: 1500
        repeat: false
        running: root.activePlayer !== null && root.activePlayer.isPlaying && !root.showCava
        onTriggered: {
            if (root.activePlayer && root.activePlayer.isPlaying) {
                root.showCava = true
            }
        }
    }

    Process {
        id: barCavaProc
        command: ["sh", "-c", "cava -p /dev/stdin <<'EOF'\n[general]\nbars = 16\nframerate = 30\n[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 100\nEOF"]
        running: root.activePlayer !== null && root.activePlayer.isPlaying && root.showCava
        stdout: SplitParser {
            onRead: function(line) {
                var parts = line.trim().split(";").filter(function(p) { return p.length > 0 })
                if (parts.length > 0) {
                    var arr = []
                    for (var i = 0; i < 16; i++) {
                        var v = i < parts.length ? parseInt(parts[i]) : 0
                        arr.push(isNaN(v) ? 0 : Math.max(0, Math.min(100, v)))
                    }
                    root.cavaBars = arr
                }
            }
        }
    }
    property var prevTotal: 0

    property var cpuHistory: []
    property var ramHistory: []
    property var gpuHistory: []
    property int historyNonce: 0

    function pushHistory(arr, val) {
        var next = arr.slice()
        next.push(Math.max(0, Math.min(100, val)))
        if (next.length > 24) next.shift()
        return next
    }

    property var activePlayer: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    property string leftTitleText: {
        if (root.activePlayer) {
            var t = root.activePlayer.trackTitle || ""
            var a = root.activePlayer.trackArtist || ""
            if (t !== "" && a !== "") return t + " — " + a
            if (t !== "") return t
            return "Media Playing"
        }
        if (Hyprland.activeToplevel !== null && Hyprland.activeToplevel.title !== "") {
            return Hyprland.activeToplevel.title
        }
        return "LumenQS"
    }
    property var regularWorkspaces: {
        var list = []
        var all = Hyprland.workspaces.values
        for (var i = 0; i < all.length; i++) {
            if (all[i].id > 0) {
                list.push(all[i])
            }
        }
        return list
    }
    property bool inSpecial: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id < 0
    property string specialName: {
        if (!inSpecial) return ""
        var n = Hyprland.focusedWorkspace.name || ""
        return n.replace("special:", "")
    }

    Process {
        id: sysInfoProc
        command: [
            "sh", "-c",
            "head -n1 /proc/stat; " +
            "free -m | awk '/Mem:/ {printf \"%d %.1f/%.1fG\\n\", int($3/$2*100), $3/1024, $2/1024}'; " +
            "if command -v nvidia-smi >/dev/null 2>&1; then " +
            "nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total --format=csv,noheader,nounits | awk -F', ' '{printf \"%d %.1f/%.1fG\\n\", $1, $2/1024, $3/1024}'; " +
            "elif [ -f /sys/class/drm/card0/device/gpu_busy_percent ]; then " +
            "printf \"%d AMD\\n\" \"$(cat /sys/class/drm/card0/device/gpu_busy_percent)\"; " +
            "elif [ -f /sys/class/drm/card1/device/gpu_busy_percent ]; then " +
            "printf \"%d AMD\\n\" \"$(cat /sys/class/drm/card1/device/gpu_busy_percent)\"; " +
            "else echo \"0 N/A\"; fi; " +
            "uptime -p | sed 's/up //'"
        ]
        property int lineIdx: 0
        stdout: SplitParser {
            onRead: function(line) {
                var t = line.trim()
                if (sysInfoProc.lineIdx === 0) {
                    var parts = t.split(/\s+/)
                    if (parts.length >= 5) {
                        var idle = parseInt(parts[4]) + (parts.length > 5 ? parseInt(parts[5]) : 0)
                        var total = 0
                        for (var i = 1; i < parts.length; i++) total += parseInt(parts[i]) || 0
                        if (root.prevTotal > 0) {
                            var dTotal = total - root.prevTotal
                            var dIdle = idle - root.prevIdle
                            if (dTotal > 0) {
                                root.cpuUsage = Math.round(((dTotal - dIdle) / dTotal) * 100)
                            }
                        }
                        root.prevIdle = idle
                        root.prevTotal = total
                    }
                } else if (sysInfoProc.lineIdx === 1) {
                    var rParts = t.split(" ")
                    var ram = parseInt(rParts[0])
                    if (!isNaN(ram)) root.ramUsage = ram
                    if (rParts.length > 1) root.ramDetail = rParts[1]
                } else if (sysInfoProc.lineIdx === 2) {
                    var gParts = t.split(" ")
                    var gpu = parseInt(gParts[0])
                    if (!isNaN(gpu)) root.gpuUsage = gpu
                    if (gParts.length > 1) root.gpuDetail = gParts[1]
                } else if (sysInfoProc.lineIdx === 3) {
                    root.uptimeText = t
                }
                sysInfoProc.lineIdx++
            }
        }
        onStarted: lineIdx = 0
        onExited: function() {
            root.cpuHistory = root.pushHistory(root.cpuHistory, root.cpuUsage)
            root.ramHistory = root.pushHistory(root.ramHistory, root.ramUsage)
            root.gpuHistory = root.pushHistory(root.gpuHistory, root.gpuDetail === "N/A" ? 0 : root.gpuUsage)
            root.historyNonce++
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: sysInfoProc.running = true
    }

    SystemClock {
        id: clock
        precision: ShellState.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    function displayDate(d) {
        var tz = ShellState.timezone
        if (!tz || tz === "Local") return d
        var offsets = { "Manila": 8, "Tokyo": 9, "London": 0, "New York": -5, "Los Angeles": -8 }
        if (offsets[tz] === undefined) return d
        var utcMs = d.getTime() + d.getTimezoneOffset() * 60000
        return new Date(utcMs + offsets[tz] * 3600000)
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.frameBg

        Item {
            anchors.fill: parent
            anchors.leftMargin: Config.sideMargin
            anchors.rightMargin: Config.sideMargin

            Rectangle {
                id: leftModule
                anchors.centerIn: parent
                height: Theme.pillHeight
                width: Math.min(leftRow.implicitWidth + 16, 360)
                radius: 10
                color: leftTitleMouse.containsMouse || ShellState.mediaOpen ? Theme.surface : "transparent"
                onXChanged: root.mediaCenterX = mapToItem(null, width / 2, 0).x
                onWidthChanged: root.mediaCenterX = mapToItem(null, width / 2, 0).x
                Component.onCompleted: root.mediaCenterX = mapToItem(null, width / 2, 0).x

                Behavior on color {
                    ColorAnimation { duration: 150 }
                }

                RowLayout {
                    id: leftRow
                    anchors {
                        fill: parent
                        leftMargin: 8
                        rightMargin: 8
                    }
                    spacing: 8

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredWidth: root.showCava && root.activePlayer && root.activePlayer.isPlaying ? (16 * 5 - 2) : Math.min(leftLabel.implicitWidth, 270)
                        Layout.fillHeight: true
                        clip: true

                        Behavior on Layout.preferredWidth {
                            NumberAnimation { duration: 320; easing.type: Easing.OutQuint }
                        }

                        Text {
                            id: leftLabel
                            y: (root.showCava && root.activePlayer && root.activePlayer.isPlaying) ? -30 : (parent.height - height) / 2
                            opacity: (root.showCava && root.activePlayer && root.activePlayer.isPlaying) ? 0.0 : 1.0
                            width: parent.width
                            elide: Text.ElideRight
                            color: ShellState.mediaOpen ? Theme.accent : (root.activePlayer ? Theme.textPrimary : Theme.textMuted)
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            font.weight: root.activePlayer !== null || ShellState.mediaOpen ? Font.DemiBold : Font.Normal
                            text: root.leftTitleText

                            Behavior on y {
                                NumberAnimation { duration: 280; easing.type: Easing.OutQuint }
                            }
                            Behavior on opacity {
                                NumberAnimation { duration: 160 }
                            }
                        }

                        Row {
                            id: barCavaRow
                            y: (root.showCava && root.activePlayer && root.activePlayer.isPlaying) ? (parent.height - height) / 2 : parent.height + 10
                            opacity: (root.showCava && root.activePlayer && root.activePlayer.isPlaying) ? 1.0 : 0.0
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 2

                            Behavior on y {
                                NumberAnimation { duration: 280; easing.type: Easing.OutQuint }
                            }
                            Behavior on opacity {
                                NumberAnimation { duration: 160 }
                            }

                            Repeater {
                                model: 16
                                Item {
                                    required property int index
                                    property int val: root.cavaBars[index] || 0
                                    width: 3
                                    height: 16

                                    Rectangle {
                                        width: 3
                                        height: Math.max(3, Math.round((parent.val / 100.0) * 16))
                                        radius: 1.5
                                        color: Theme.accent
                                        anchors.bottom: parent.bottom

                                        Behavior on height {
                                            NumberAnimation { duration: 60; easing.type: Easing.OutCubic }
                                        }
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: leftTitleMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.activePlayer) {
                                    ShellState.batteryOpen = false
                                    ShellState.perfOpen = false
                                    ShellState.mediaOpen = !ShellState.mediaOpen
                                } else {
                                    ShellState.mediaOpen = false
                                    ShellState.batteryOpen = false
                                    ShellState.perfOpen = false
                                    ShellState.hubOpen = !ShellState.hubOpen
                                }
                            }
                        }
                    }
                }
            }

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Rectangle {
                    width: Theme.pillHeight - 4
                    height: Theme.pillHeight - 4
                    radius: 8
                    color: notifMouse.containsMouse ? Theme.surface : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: ShellState.dndOn ? "󰂛" : "󰂚"
                        color: notifMouse.containsMouse || ShellState.notifOpen ? Theme.accent : Theme.textPrimary
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.fontSize
                    }

                    Rectangle {
                        width: 6
                        height: 6
                        radius: 3
                        color: Theme.accent
                        anchors {
                            top: parent.top
                            right: parent.right
                            topMargin: 3
                            rightMargin: 3
                        }
                        scale: ShellState.notifCount > 0 ? 1.0 : 0.0
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }
                    }

                    MouseArea {
                        id: notifMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ShellState.launcherOpen = false
                            ShellState.notifOpen = !ShellState.notifOpen
                        }
                    }
                }

                Row {
                    id: wsRow
                    spacing: 4

                    Repeater {
                        model: root.regularWorkspaces

                        Rectangle {
                            required property var modelData
                            property bool isActive: Hyprland.focusedWorkspace?.id === modelData.id

                            width: isActive ? 32 : 28
                            height: Theme.pillHeight - 4
                            radius: isActive ? 11 : 8
                            color: isActive ? Theme.surface : (wsMouse.containsMouse ? Theme.surfaceHigh : "transparent")
                            border.width: isActive ? 1.5 : 0
                            border.color: Theme.accent

                            Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutQuint } }
                            Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.id
                                color: parent.isActive ? Theme.accent : (root.urgentWorkspaces[modelData.id] ? "#F59E0B" : (wsMouse.containsMouse ? Theme.textPrimary : Theme.textMuted))
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                font.weight: (parent.isActive || root.urgentWorkspaces[modelData.id]) ? Font.Bold : Font.Medium

                                Behavior on color { ColorAnimation { duration: 150 } }
                            }

                            Rectangle {
                                visible: !parent.isActive && Boolean(root.urgentWorkspaces[modelData.id])
                                width: 6
                                height: 6
                                radius: 3
                                color: "#F59E0B"
                                anchors {
                                    top: parent.top
                                    right: parent.right
                                    topMargin: 2
                                    rightMargin: 2
                                }
                                SequentialAnimation on opacity {
                                    running: !parent.parent.isActive && Boolean(root.urgentWorkspaces[modelData.id])
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 1.0; to: 0.25; duration: 650; easing.type: Easing.InOutSine }
                                    NumberAnimation { from: 0.25; to: 1.0; duration: 650; easing.type: Easing.InOutSine }
                                }
                            }

                            MouseArea {
                                id: wsMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["hyprctl", "dispatch", "workspace", String(modelData.id)])
                            }
                        }
                    }
                }

                Rectangle {
                    id: specialPill
                    visible: root.inSpecial
                    height: Theme.pillHeight - 4
                    width: specialRow.implicitWidth + 16
                    radius: 12
                    color: specialMouse.containsMouse ? Theme.surfaceHigh : Theme.surface
                    border.width: 1
                    border.color: Theme.accent
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Row {
                        id: specialRow
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            text: "󰘥"
                            color: Theme.accent
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize - 1
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: root.specialName !== "" ? root.specialName : "special"
                            color: Theme.accent
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            font.weight: Font.DemiBold
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: specialMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached(["hyprctl", "dispatch", "togglespecialworkspace", root.specialName])
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Row {
                    id: trayRow
                    visible: SystemTray.items.values.length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Repeater {
                        model: SystemTray.items
                        Item {
                            width: 17
                            height: 17

                            Image {
                                anchors.fill: parent
                                source: modelData.icon
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }

                            MouseArea {
                                id: trayMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                property bool forceTip: false
                                onExited: forceTip = false
                                onClicked: function(mouse) {
                                    if (mouse.button === Qt.RightButton) {
                                        forceTip = !forceTip
                                    } else if (modelData.hasMenu && modelData.menu) {
                                        forceTip = false
                                        var pos = trayMouse.mapToItem(null, trayMouse.width / 2, 0)
                                        var same = ShellState.trayMenuOpen && ShellState.trayMenuHandle === modelData.menu
                                        ShellState.closeAllPopups()
                                        if (!same) {
                                            ShellState.trayMenuX = pos.x
                                            ShellState.trayMenuTitle = modelData.tooltipTitle || modelData.title || modelData.id || "Tray"
                                            ShellState.trayMenuHandle = modelData.menu
                                            ShellState.trayMenuOpen = true
                                        }
                                    } else {
                                        modelData.activate()
                                    }
                                }
                            }

                            ToolTip {
                                id: trayTip
                                visible: trayMouse.forceTip
                                delay: 0
                                timeout: 4000
                                text: modelData.tooltipTitle || modelData.title || modelData.id || "Tray"
                                background: Rectangle {
                                    color: Theme.surfaceHigh
                                    radius: 6
                                }
                                contentItem: Text {
                                    text: trayTip.text
                                    color: Theme.textPrimary
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 2
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    id: perfPill
                    height: Theme.pillHeight - 4
                    width: 30
                    radius: ShellState.perfOpen ? 12 : 8
                    color: perfStripMouse.containsMouse || ShellState.perfOpen ? Theme.surface : "transparent"
                    onXChanged: root.perfCenterX = mapToItem(null, width / 2, 0).x
                    onWidthChanged: root.perfCenterX = mapToItem(null, width / 2, 0).x
                    Component.onCompleted: root.perfCenterX = mapToItem(null, width / 2, 0).x

                    Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Row {
                        anchors.centerIn: parent
                        spacing: 3

                        Repeater {
                            model: [root.cpuUsage, root.ramUsage, root.gpuUsage]
                            Item {
                                required property int modelData
                                width: 3
                                height: 14

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 1.5
                                    color: Theme.surfaceHigh
                                }

                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: Math.max(3, Math.round(parent.height * Math.max(0, Math.min(1, parent.modelData / 100.0))))
                                    radius: 1.5
                                    color: parent.modelData > 85 ? "#F38BA8" : Theme.accent
                                    Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: perfStripMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.perfCenterX = perfPill.mapToItem(null, perfPill.width / 2, 0).x
                            ShellState.mediaOpen = false
                            ShellState.batteryOpen = false
                            ShellState.clockOpen = false
                            ShellState.wallpaperOpen = false
                            ShellState.trayMenuOpen = false
                            ShellState.perfOpen = !ShellState.perfOpen
                        }
                    }
                }

                Rectangle {
                    id: batteryPill
                    visible: UPower.displayDevice.isLaptopBattery
                    height: Theme.pillHeight - 4
                    width: batteryRow.implicitWidth + 16
                    radius: 8
                    color: batteryMouse.containsMouse || ShellState.batteryOpen ? Theme.surface : "transparent"
                    onXChanged: root.batteryCenterX = mapToItem(null, width / 2, 0).x
                    onWidthChanged: root.batteryCenterX = mapToItem(null, width / 2, 0).x
                    Component.onCompleted: root.batteryCenterX = mapToItem(null, width / 2, 0).x

                    Behavior on color {
                        ColorAnimation { duration: 150 }
                    }

                    Row {
                        id: batteryRow
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            property bool charging: UPower.displayDevice.state === UPowerDeviceState.Charging
                            text: charging ? "󰂄" : "󰁹"
                            color: ShellState.batteryOpen || charging ? Theme.accent : (UPower.displayDevice.percentage < 0.2 ? "#F38BA8" : Theme.textMuted)
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: Math.round(UPower.displayDevice.percentage * 100) + "%"
                            color: ShellState.batteryOpen ? Theme.accent : Theme.textPrimary
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            font.weight: Font.DemiBold
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: batteryMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.batteryCenterX = batteryPill.mapToItem(null, batteryPill.width / 2, 0).x
                            ShellState.mediaOpen = false
                            ShellState.perfOpen = false
                            ShellState.clockOpen = false
                            ShellState.trayMenuOpen = false
                            ShellState.batteryOpen = !ShellState.batteryOpen
                        }
                    }
                }

                Rectangle {
                    width: Theme.pillHeight - 4
                    height: Theme.pillHeight - 4
                    radius: ShellState.lightMode ? 12 : 8
                    color: modeMouse.containsMouse ? Theme.surface : "transparent"
                    Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: ShellState.lightMode ? "󰖨" : "󰖔"
                        color: modeMouse.containsMouse ? Theme.accent : Theme.textPrimary
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.fontSize
                    }

                    MouseArea {
                        id: modeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ShellState.lightMode = !ShellState.lightMode
                            SettingsPersistence.set("lightMode", ShellState.lightMode)
                        }
                    }
                }

                Rectangle {
                    height: Theme.pillHeight - 4
                    width: Math.max(ShellState.showSeconds ? (ShellState.showDate ? 188 : 88) : (ShellState.showDate ? 156 : 68), clockLabel.implicitWidth + 16)
                    radius: 8
                    color: clockMouse.containsMouse || ShellState.clockOpen ? Theme.surface : "transparent"

                    Text {
                        id: clockLabel
                        anchors.centerIn: parent
                        color: ShellState.clockOpen ? Theme.accent : Theme.textPrimary
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                        font.weight: Font.DemiBold
                        font.features: ({ "tnum": 1 })
                        text: {
                            var tf = ShellState.clockFormat === "24h"
                                ? (ShellState.showSeconds ? "HH:mm:ss" : "HH:mm")
                                : (ShellState.clockFormat === "12h_lower"
                                    ? (ShellState.showSeconds ? "h:mm:ss ap" : "h:mm ap")
                                    : (ShellState.showSeconds ? "h:mm:ss AP" : "h:mm AP"))
                            var dt = root.displayDate(clock.date)
                            if (!ShellState.showDate) return Qt.formatDateTime(dt, tf)
                            var df = ShellState.dateFormat === "iso" ? "yyyy-MM-dd"
                                : (ShellState.dateFormat === "numeric" ? "MM/dd" : "ddd MMM d")
                            return Qt.formatDateTime(dt, df + "  •  " + tf)
                        }
                    }

                    MouseArea {
                        id: clockMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ShellState.batteryOpen = false
                            ShellState.perfOpen = false
                            ShellState.trayMenuOpen = false
                            ShellState.clockOpen = !ShellState.clockOpen
                        }
                    }
                }
            }
        }
    }
}