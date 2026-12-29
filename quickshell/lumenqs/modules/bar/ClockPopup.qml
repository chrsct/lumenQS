import Quickshell 0.1
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: popup

    visible: ShellState.clockOpen || cardContainer.height > 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    margins {
        top: ShellState.isFullscreen ? 0 : Theme.barHeight
    }

    color: "transparent"
    mask: Region { item: popup.pinned ? card : bgClickArea }

    WlrLayershell.namespace: "lumenqs-clock"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.clockOpen && !popup.pinned ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    Shortcut { sequence: "Escape"; enabled: ShellState.clockOpen && !popup.pinned; onActivated: ShellState.clockOpen = false }

    readonly property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 18)
    property bool pinned: false
    property date currentDate: new Date()
    property int calYear: currentDate.getFullYear()
    property int calMonth: currentDate.getMonth()
    property int calSlideDir: 1
    property real volumeVal: 0.5
    property real brightnessVal: 0.7

    readonly property var themeSwatches: [
        { id: "auto", label: "Auto", color: Theme.wallAccent },
        { id: "zen", label: "Zen", color: "#9DB88F" },
        { id: "nord", label: "Nord", color: "#88C0D0" },
        { id: "mono", label: "Mono", color: "#FFFFFF" },
        { id: "colorblind", label: "Contrast", color: "#0078D7" }
    ]

    function shiftMonth(delta) {
        popup.calSlideDir = delta >= 0 ? 1 : -1
        var d = new Date(popup.calYear, popup.calMonth + delta, 1)
        popup.calYear = d.getFullYear()
        popup.calMonth = d.getMonth()
        calAnim.restart()
    }

    Process {
        id: volReadProc
        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{print $2}'"]
        running: ShellState.clockOpen
        stdout: SplitParser {
            onRead: function(line) {
                var v = parseFloat(line.trim())
                if (!isNaN(v)) popup.volumeVal = Math.max(0, Math.min(1, v))
            }
        }
    }

    Process {
        id: brightReadProc
        command: ["sh", "-c", "brightnessctl -m | awk -F, '{gsub(\"%\",\"\",$4); print $4/100}'"]
        running: ShellState.clockOpen
        stdout: SplitParser {
            onRead: function(line) {
                var v = parseFloat(line.trim())
                if (!isNaN(v)) popup.brightnessVal = Math.max(0.05, Math.min(1, v))
            }
        }
    }

    Timer {
        interval: ShellState.showSeconds ? 1000 : 30000
        running: ShellState.clockOpen
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var d = new Date()
            var tz = ShellState.timezone
            var offsets = { "Manila": 8, "Tokyo": 9, "London": 0, "New York": -5, "Los Angeles": -8 }
            if (tz && tz !== "Local" && offsets[tz] !== undefined) {
                var utcMs = d.getTime() + d.getTimezoneOffset() * 60000
                popup.currentDate = new Date(utcMs + offsets[tz] * 3600000)
            } else {
                popup.currentDate = d
            }
        }
    }

    MouseArea {
        id: bgClickArea
        anchors.fill: parent
        enabled: ShellState.clockOpen && !popup.pinned
        onClicked: ShellState.closeAllPopups()
    }

    Item {
        id: cardContainer
        width: ShellState.clockOpen ? (card.width + popup.radius) : 0
        height: ShellState.clockOpen ? (card.height + popup.radius) : 0
        clip: true
        anchors {
            top: parent.top
            topMargin: 0
            right: parent.right
            rightMargin: ShellState.edgeMargin
        }
        Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutQuint } }
        Behavior on height { NumberAnimation { duration: 320; easing.type: Easing.OutQuint } }

        Canvas {
            id: leftEar
            width: popup.radius
            height: popup.radius
            anchors {
                top: card.top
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
                ctx.moveTo(0, 0)
                ctx.lineTo(r, 0)
                ctx.lineTo(r, r)
                ctx.arc(0, r, r, 0, -Math.PI / 2, true)
                ctx.closePath()
                ctx.fill()
            }
        }

        Canvas {
            id: bottomEar
            width: popup.radius
            height: popup.radius
            anchors {
                top: card.bottom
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
                ctx.moveTo(r, r)
                ctx.lineTo(r, 0)
                ctx.lineTo(0, 0)
                ctx.arc(0, r, r, -Math.PI / 2, 0, false)
                ctx.closePath()
                ctx.fill()
            }
        }

        Rectangle {
            id: card
            width: 340
            height: 615
            anchors {
                top: parent.top
                right: parent.right
            }
            topLeftRadius: 0
            topRightRadius: 0
            bottomLeftRadius: popup.radius
            bottomRightRadius: 0
            color: Theme.frameBg

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors {
                    fill: parent
                    margins: 18
                }
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "Theme"
                        color: Theme.textMuted
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                        font.weight: Font.DemiBold
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: ShellState.themeMode.charAt(0).toUpperCase() + ShellState.themeMode.slice(1)
                        color: Theme.accent
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                        font.weight: Font.DemiBold
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Repeater {
                        model: popup.themeSwatches
                        Item {
                            required property var modelData
                            property bool isActive: ShellState.themeMode === modelData.id
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34

                            Rectangle {
                                anchors.centerIn: parent
                                width: isActive ? 34 : 26
                                height: isActive ? 34 : 26
                                radius: width / 2
                                color: "transparent"
                                border.width: isActive ? 2 : 0
                                border.color: modelData.color
                                Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
                                Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                width: isActive ? 24 : 20
                                height: isActive ? 24 : 20
                                radius: width / 2
                                color: modelData.color
                                Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
                                Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }

                                Text {
                                    anchors.centerIn: parent
                                    visible: modelData.id === "auto"
                                    text: "󰏘"
                                    color: Theme.frameBg
                                    font.family: Theme.iconFont
                                    font.pixelSize: isActive ? 13 : 11
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ShellState.themeMode = modelData.id
                                    SettingsPersistence.set("themeMode", modelData.id)
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            text: popup.volumeVal <= 0.01 ? "󰝟" : "󰕾"
                            color: Theme.accent
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize + 2
                            Layout.preferredWidth: 20
                        }

                        Rectangle {
                            id: volTrack
                            Layout.fillWidth: true
                            height: 18
                            radius: 9
                            color: Theme.surface
                            clip: true

                            Rectangle {
                                width: parent.width * popup.volumeVal
                                height: parent.height
                                radius: 9
                                color: Theme.accent
                                Behavior on width { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                function apply(x) {
                                    var r = Math.max(0, Math.min(1, x / width))
                                    popup.volumeVal = r
                                    Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", Math.round(r * 100) + "%"])
                                }
                                onClicked: function(mouse) { apply(mouse.x) }
                                onPositionChanged: function(mouse) { if (pressed) apply(mouse.x) }
                            }
                        }

                        Text {
                            text: Math.round(popup.volumeVal * 100) + "%"
                            color: Theme.textMuted
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            horizontalAlignment: Text.AlignRight
                            Layout.preferredWidth: 34
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            text: "󰃠"
                            color: Theme.accent
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize + 2
                            Layout.preferredWidth: 20
                        }

                        Rectangle {
                            id: brightTrack
                            Layout.fillWidth: true
                            height: 18
                            radius: 9
                            color: Theme.surface
                            clip: true

                            Rectangle {
                                width: parent.width * popup.brightnessVal
                                height: parent.height
                                radius: 9
                                color: Theme.accent
                                Behavior on width { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                function apply(x) {
                                    var r = Math.max(0.05, Math.min(1, x / width))
                                    popup.brightnessVal = r
                                    Quickshell.execDetached(["brightnessctl", "set", Math.round(r * 100) + "%"])
                                }
                                onClicked: function(mouse) { apply(mouse.x) }
                                onPositionChanged: function(mouse) { if (pressed) apply(mouse.x) }
                            }
                        }

                        Text {
                            text: Math.round(popup.brightnessVal * 100) + "%"
                            color: Theme.textMuted
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            horizontalAlignment: Text.AlignRight
                            Layout.preferredWidth: 34
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: [
                            { id: "power-saver", label: "Saver" },
                            { id: "balanced", label: "Balanced" },
                            { id: "performance", label: "Perf" }
                        ]
                        Rectangle {
                            required property var modelData
                            property bool isActive: ShellState.powerProfile === modelData.id
                            Layout.fillWidth: true
                            height: 30
                            radius: isActive ? 15 : 8
                            color: isActive ? Theme.accent : Theme.surface

                            Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                            Behavior on color { ColorAnimation { duration: 160 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                color: isActive ? Theme.frameBg : Theme.textPrimary
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 2
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ShellState.powerProfile = modelData.id
                                    SettingsPersistence.set("powerProfile", modelData.id)
                                    Quickshell.execDetached(["powerprofilesctl", "set", modelData.id])
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: ShellState.caffeineOn ? 17 : 10
                        color: ShellState.caffeineOn ? Theme.accent : Theme.surface
                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                text: ShellState.caffeineOn ? "󰅶" : "󰾪"
                                color: ShellState.caffeineOn ? Theme.frameBg : Theme.textMuted
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize + 1
                            }
                            Text {
                                text: "Keep Awake"
                                color: ShellState.caffeineOn ? Theme.frameBg : Theme.textPrimary
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 2
                                font.weight: Font.DemiBold
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ShellState.caffeineOn = !ShellState.caffeineOn
                                SettingsPersistence.set("caffeineOn", ShellState.caffeineOn)
                                if (ShellState.caffeineOn) {
                                    Quickshell.execDetached(["systemd-inhibit", "--what=sleep,idle", "--who=LumenQS", "--why=Keep Awake", "sleep", "infinity"])
                                } else {
                                    Quickshell.execDetached(["pkill", "-f", "systemd-inhibit.*LumenQS"])
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: ShellState.eyeProtection ? 17 : 10
                        color: ShellState.eyeProtection ? Theme.accent : Theme.surface
                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                text: ShellState.eyeProtection ? "󰖔" : "󰖨"
                                color: ShellState.eyeProtection ? Theme.frameBg : Theme.textMuted
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize + 1
                            }
                            Text {
                                text: "Eye Care"
                                color: ShellState.eyeProtection ? Theme.frameBg : Theme.textPrimary
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 2
                                font.weight: Font.DemiBold
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ShellState.eyeProtection = !ShellState.eyeProtection
                                if (ShellState.eyeProtection) {
                                    Quickshell.execDetached(["hyprsunset", "-t", "4000"])
                                } else {
                                    Quickshell.execDetached(["pkill", "hyprsunset"])
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: Qt.formatDateTime(new Date(popup.calYear, popup.calMonth, 1), "MMMM yyyy")
                            color: Theme.textPrimary
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            font.weight: Font.DemiBold
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            width: 24
                            height: 24
                            radius: 12
                            color: prevCalMouse.containsMouse ? Theme.surfaceHigh : Theme.surface
                            Text {
                                anchors.centerIn: parent
                                text: "󰅁"
                                color: Theme.textPrimary
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize - 2
                            }
                            MouseArea {
                                id: prevCalMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: popup.shiftMonth(-1)
                            }
                        }

                        Rectangle {
                            width: 24
                            height: 24
                            radius: 12
                            color: nextCalMouse.containsMouse ? Theme.surfaceHigh : Theme.surface
                            Text {
                                anchors.centerIn: parent
                                text: "󰅂"
                                color: Theme.textPrimary
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.fontSize - 2
                            }
                            MouseArea {
                                id: nextCalMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: popup.shiftMonth(1)
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: calGrid.implicitHeight
                        clip: true

                        ParallelAnimation {
                            id: calAnim
                            NumberAnimation {
                                target: calGrid
                                property: "x"
                                from: popup.calSlideDir * 28
                                to: 0
                                duration: 260
                                easing.type: Easing.OutQuint
                            }
                            NumberAnimation {
                                target: calGrid
                                property: "opacity"
                                from: 0.0
                                to: 1.0
                                duration: 220
                                easing.type: Easing.OutCubic
                            }
                        }

                        GridLayout {
                            id: calGrid
                            width: parent.width
                            columns: 7
                            uniformCellWidths: true
                            rowSpacing: 4
                            columnSpacing: 4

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
                                font.weight: Font.DemiBold
                            }
                        }

                        Repeater {
                            model: {
                                var firstDay = new Date(popup.calYear, popup.calMonth, 1).getDay()
                                var daysInMonth = new Date(popup.calYear, popup.calMonth + 1, 0).getDate()
                                var arr = []
                                for (var i = 0; i < firstDay; i++) arr.push(0)
                                for (var j = 1; j <= daysInMonth; j++) arr.push(j)
                                while (arr.length < 42) arr.push(0)
                                return arr
                            }

                            Rectangle {
                                required property int modelData
                                property bool isToday: popup.calYear === popup.currentDate.getFullYear()
                                    && popup.calMonth === popup.currentDate.getMonth()
                                    && modelData === popup.currentDate.getDate()
                                Layout.fillWidth: true
                                height: 28
                                radius: 14
                                color: modelData === 0 ? "transparent" : (isToday ? Theme.accent : "transparent")

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData === 0 ? "" : String(modelData)
                                    color: isToday ? Theme.frameBg : Theme.textPrimary
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 2
                                    font.weight: isToday ? Font.Bold : Font.Normal
                                }
                            }
                        }
                    }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.surfaceHigh
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: Qt.formatDateTime(popup.currentDate, ShellState.clockFormat === "24h"
                                ? (ShellState.showSeconds ? "HH:mm:ss" : "HH:mm")
                                : (ShellState.clockFormat === "12h_lower"
                                    ? (ShellState.showSeconds ? "h:mm:ss ap" : "h:mm ap")
                                    : (ShellState.showSeconds ? "h:mm:ss AP" : "h:mm AP")))
                            color: Theme.textPrimary
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + 10
                            font.weight: Font.Bold
                        }

                        Text {
                            text: Qt.formatDateTime(popup.currentDate, "dddd, MMMM d")
                            color: Theme.textMuted
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                        }
                    }

                    Rectangle {
                        width: 38
                        height: 38
                        radius: popup.pinned ? 12 : 19
                        color: popup.pinned ? Theme.accent : (pinBtnMouse.containsMouse ? Theme.surfaceHigh : Theme.surface)
                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰐃"
                            color: popup.pinned ? Theme.frameBg : (pinBtnMouse.containsMouse ? Theme.accent : Theme.textPrimary)
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize + 3
                        }

                        MouseArea {
                            id: pinBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: popup.pinned = !popup.pinned
                        }
                    }

                    Rectangle {
                        width: 38
                        height: 38
                        radius: 19
                        color: settingsBtnMouse.containsMouse ? Theme.surfaceHigh : Theme.surface

                        Text {
                            anchors.centerIn: parent
                            text: "󰒓"
                            color: settingsBtnMouse.containsMouse ? Theme.accent : Theme.textPrimary
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize + 4
                        }

                        MouseArea {
                            id: settingsBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ShellState.clockOpen = false
                                ShellState.settingsOpen = !ShellState.settingsOpen
                            }
                        }
                    }
                }
            }
        }
    }
}
