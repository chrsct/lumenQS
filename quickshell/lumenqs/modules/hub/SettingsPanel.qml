import Quickshell 0.1
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: settingsWin

    visible: ShellState.settingsOpen || drawerContainer.height > 0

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

    WlrLayershell.namespace: "lumenqs-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.settingsOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    Shortcut {
        sequence: "Escape"
        enabled: ShellState.settingsOpen
        onActivated: ShellState.settingsOpen = false
    }

    readonly property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 20)
    property string activeTab: "appearance"
    property string monitorName: ""
    property string dispRes: "1920x1080"
    property string dispHz: "60"
    property string dispScale: "1"
    property var supportedResolutions: ["1920x1080"]
    property var supportedRates: ["60"]
    property int vrrMode: 1
    property bool tearingOn: true
    property string shellVersion: "1.2.0"

    FileView {
        id: versionFile
        path: Quickshell.env("HOME") + "/.config/quickshell/lumenqs/version.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                var data = JSON.parse(text())
                if (data.version) settingsWin.shellVersion = String(data.version)
            } catch (e) {}
        }
    }

    function notifyChange(msg) {
        Quickshell.execDetached(["notify-send", "-r", "9999", "-a", "LumenQS Settings", "Settings Updated", msg])
    }

    function applyMonitor() {
        if (monitorName === "") return
        var lua = 'hl.monitor({ output = "' + monitorName + '", mode = "' + dispRes + '@' + dispHz + '", position = "0x0", scale = "' + dispScale + '" })'
        Quickshell.execDetached(["hyprctl", "eval", lua])
        notifyChange("Display: " + dispRes + " @ " + dispHz + "Hz (" + dispScale + "x)")
    }

    Process {
        id: monQueryProc
        command: ["hyprctl", "monitors", "-j"]
        property string buf: ""
        onStarted: buf = ""
        stdout: SplitParser {
            onRead: function(line) { monQueryProc.buf += line + "\n" }
        }
        onExited: {
            try {
                var list = JSON.parse(monQueryProc.buf)
                if (!list || list.length === 0) return
                var m = list[0]
                settingsWin.monitorName = m.name || ""
                settingsWin.dispRes = m.width + "x" + m.height
                settingsWin.dispHz = String(Math.round(m.refreshRate || 60))
                settingsWin.dispScale = String(m.scale || 1)
                var resSet = {}
                var hzSet = {}
                var modes = m.availableModes || []
                for (var i = 0; i < modes.length; i++) {
                    var parts = String(modes[i]).split("@")
                    if (parts.length === 2) {
                        resSet[parts[0]] = true
                        var hz = String(Math.round(parseFloat(parts[1])))
                        if (hz !== "NaN") hzSet[hz] = true
                    }
                }
                var rList = Object.keys(resSet)
                var hList = Object.keys(hzSet).sort(function(a, b) { return parseInt(a) - parseInt(b) })
                if (rList.length > 0) settingsWin.supportedResolutions = rList
                if (hList.length > 0) settingsWin.supportedRates = hList
            } catch (e) {}
        }
    }

    Connections {
        target: ShellState
        function onSettingsOpenChanged() {
            if (ShellState.settingsOpen) monQueryProc.running = true
        }
    }

    readonly property real targetDrawerHeight: 330

    readonly property var themeSwatches: [
        { id: "auto", label: "Auto", color: Theme.wallAccent },
        { id: "zen", label: "Zen", color: "#9DB88F" },
        { id: "nord", label: "Nord", color: "#88C0D0" },
        { id: "mono", label: "Mono", color: "#F5F5F5" },
        { id: "colorblind", label: "Contrast", color: "#E69F00" }
    ]

    MouseArea {
        anchors.fill: parent
        enabled: ShellState.settingsOpen
        onClicked: ShellState.closeAllPopups()
    }

    Item {
        id: drawerContainer
        width: drawer.width + settingsWin.radius * 2
        height: ShellState.settingsOpen ? drawer.height : 0
        clip: true
        anchors {
            bottom: parent.bottom
            bottomMargin: ShellState.edgeMargin
            horizontalCenter: parent.horizontalCenter
        }
        Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }

        Canvas {
            id: leftEar
            width: settingsWin.radius
            height: settingsWin.radius
            anchors {
                bottom: drawer.bottom
                right: drawer.left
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
            id: rightEar
            width: settingsWin.radius
            height: settingsWin.radius
            anchors {
                bottom: drawer.bottom
                left: drawer.right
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
                ctx.lineTo(0, r)
                ctx.lineTo(0, 0)
                ctx.arc(r, 0, r, Math.PI, Math.PI / 2, true)
                ctx.closePath()
                ctx.fill()
            }
        }

        Rectangle {
            id: drawer
            width: 580
            height: settingsWin.targetDrawerHeight
            anchors {
                bottom: parent.bottom
                horizontalCenter: parent.horizontalCenter
            }
            color: Theme.frameBg
            topLeftRadius: settingsWin.radius + 4
            topRightRadius: settingsWin.radius + 4
            bottomLeftRadius: 0
            bottomRightRadius: 0
            focus: ShellState.settingsOpen
            Keys.onEscapePressed: ShellState.settingsOpen = false

            Behavior on height { NumberAnimation { duration: 280; easing.type: Easing.OutQuint } }

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors {
                    fill: parent
                    leftMargin: 20
                    rightMargin: 20
                    topMargin: 18
                    bottomMargin: 20
                }
                spacing: 14

                Rectangle {
                    id: tabBar
                    Layout.fillWidth: true
                    height: 44
                    radius: 22
                    color: Theme.surface

                    property int activeIndex: {
                        if (settingsWin.activeTab === "datetime") return 1
                        if (settingsWin.activeTab === "display") return 2
                        if (settingsWin.activeTab === "power") return 3
                        if (settingsWin.activeTab === "system") return 4
                        return 0
                    }

                    Rectangle {
                        id: tabSlider
                        y: 4
                        height: parent.height - 8
                        width: (parent.width - 8) / 5
                        x: 4 + tabBar.activeIndex * width
                        radius: 18
                        color: Theme.accent
                        Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 0

                        Repeater {
                            model: [
                                { id: "appearance", icon: "󰏘", label: "Theme" },
                                { id: "datetime", icon: "󰥔", label: "Time" },
                                { id: "display", icon: "󰍹", label: "Display" },
                                { id: "power", icon: "󰂄", label: "Power" },
                                { id: "system", icon: "󰋼", label: "System" }
                            ]

                            Rectangle {
                                required property var modelData
                                property bool isActive: settingsWin.activeTab === modelData.id
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 18
                                color: "transparent"

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Text {
                                        text: modelData.icon
                                        color: isActive ? Theme.frameBg : Theme.textMuted
                                        font.family: Theme.iconFont
                                        font.pixelSize: Theme.fontSize + 1
                                    }

                                    Text {
                                        text: modelData.label
                                        color: isActive ? Theme.frameBg : Theme.textPrimary
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 1
                                        font.weight: Font.DemiBold
                                    }
                                }

                                MouseArea {
                                    id: tabMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: settingsWin.activeTab = modelData.id
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 20
                    color: Theme.surface
                    clip: true

                    Flickable {
                        anchors.fill: parent
                        anchors.margins: 18
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        contentWidth: width
                        contentHeight: settingsWin.activeTab === "appearance" ? appearanceCol.implicitHeight
                            : (settingsWin.activeTab === "datetime" ? datetimeCol.implicitHeight
                            : (settingsWin.activeTab === "display" ? displayCol.implicitHeight
                            : (settingsWin.activeTab === "power" ? powerCol.implicitHeight : systemCol.implicitHeight)))

                        ColumnLayout {
                            id: appearanceCol
                            width: parent.width
                            visible: opacity > 0
                            opacity: settingsWin.activeTab === "appearance" ? 1.0 : 0.0
                            transform: Translate {
                                y: settingsWin.activeTab === "appearance" ? 0 : 10
                                Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
                            }
                            spacing: 16

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "Theme Palette"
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
                            spacing: 14

                            Repeater {
                                model: settingsWin.themeSwatches
                                Item {
                                    required property var modelData
                                    property bool isActive: ShellState.themeMode === modelData.id
                                    Layout.preferredWidth: 42
                                    Layout.preferredHeight: 42

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: isActive ? 42 : 30
                                        height: isActive ? 42 : 30
                                        radius: isActive ? 14 : 15
                                        color: "transparent"
                                        border.width: isActive ? 2 : 0
                                        border.color: modelData.color
                                        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
                                        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
                                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                    }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: isActive ? 30 : 24
                                        height: isActive ? 30 : 24
                                        radius: isActive ? 10 : 12
                                        color: modelData.color
                                        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
                                        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
                                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }

                                        Text {
                                            anchors.centerIn: parent
                                            visible: modelData.id === "auto"
                                            text: "󰏘"
                                            color: Theme.frameBg
                                            font.family: Theme.iconFont
                                            font.pixelSize: isActive ? 15 : 12
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ShellState.themeMode = modelData.id
                                            SettingsPersistence.set("themeMode", modelData.id)
                                            settingsWin.notifyChange("Theme: " + modelData.label)
                                        }
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Wallpaper"
                                color: Theme.textPrimary
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.weight: Font.Medium
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                height: 28
                                width: wallBtnLbl.implicitWidth + 24
                                radius: 14
                                color: wallBtnMouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
                                Text {
                                    id: wallBtnLbl
                                    anchors.centerIn: parent
                                    text: "Browse"
                                    color: Theme.frameBg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 2
                                    font.weight: Font.DemiBold
                                }
                                MouseArea {
                                    id: wallBtnMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        ShellState.settingsOpen = false
                                        ShellState.wallpaperOpen = true
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Font"
                                color: Theme.textPrimary
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.weight: Font.Medium
                            }
                            Item { Layout.fillWidth: true }
                            Row {
                                spacing: 6
                                Repeater {
                                    model: [
                                        { id: "Inter", label: "Inter" },
                                        { id: "Geist", label: "Geist" },
                                        { id: "Space Grotesk", label: "Grotesk" },
                                        { id: "JetBrainsMono Nerd Font", label: "Mono" },
                                        { id: "Noto Sans", label: "Noto" }
                                    ]
                                    Rectangle {
                                        required property var modelData
                                        property bool isActive: ShellState.fontFamily === modelData.id
                                        height: 26
                                        width: fLbl.implicitWidth + 16
                                        radius: isActive ? 13 : 8
                                        color: isActive ? Theme.accent : Theme.surfaceHigh
                                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                        Text {
                                            id: fLbl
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
                                                ShellState.fontFamily = modelData.id
                                                SettingsPersistence.set("fontFamily", modelData.id)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Light Mode"
                                color: Theme.textPrimary
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.weight: Font.Medium
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                width: 46; height: 26; radius: 13
                                color: ShellState.lightMode ? Theme.accent : Theme.surfaceHigh
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Rectangle {
                                    width: 20; height: 20; radius: ShellState.lightMode ? 7 : 10; y: 3
                                    x: ShellState.lightMode ? 23 : 3
                                    color: Theme.frameBg
                                    Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }
                                    Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        ShellState.lightMode = !ShellState.lightMode
                                        SettingsPersistence.set("lightMode", ShellState.lightMode)
                                        settingsWin.notifyChange(ShellState.lightMode ? "Light Mode enabled" : "Dark Mode enabled")
                                    }
                                }
                            }
                        }
                    }

                        ColumnLayout {
                            id: datetimeCol
                            width: parent.width
                            visible: opacity > 0
                            opacity: settingsWin.activeTab === "datetime" ? 1.0 : 0.0
                            transform: Translate {
                                y: settingsWin.activeTab === "datetime" ? 0 : 10
                                Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
                            }
                            spacing: 14

                        Text {
                            text: "Time Format"
                            color: Theme.textMuted
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            font.weight: Font.DemiBold
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Repeater {
                                model: [
                                    { id: "12h_upper", label: "12H (PM)" },
                                    { id: "12h_lower", label: "12H (pm)" },
                                    { id: "24h", label: "24H" }
                                ]
                                Rectangle {
                                    required property var modelData
                                    property bool isActive: ShellState.clockFormat === modelData.id
                                    Layout.fillWidth: true
                                    height: 40
                                    radius: isActive ? 20 : 12
                                    color: isActive ? Theme.accent : Theme.surfaceHigh

                                    Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                    Behavior on color { ColorAnimation { duration: 150 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.label
                                        color: isActive ? Theme.frameBg : Theme.textPrimary
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 1
                                        font.weight: Font.DemiBold
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ShellState.clockFormat = modelData.id
                                            ShellState.use24h = (modelData.id === "24h")
                                            SettingsPersistence.set("clockFormat", modelData.id)
                                            SettingsPersistence.set("use24h", ShellState.use24h)
                                            settingsWin.notifyChange("Time format: " + modelData.label)
                                        }
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Show Seconds"
                                color: Theme.textPrimary
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.weight: Font.Medium
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                width: 46; height: 26; radius: 13
                                color: ShellState.showSeconds ? Theme.accent : Theme.surfaceHigh
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Rectangle {
                                    width: 20; height: 20; radius: ShellState.showSeconds ? 7 : 10; y: 3
                                    x: ShellState.showSeconds ? 23 : 3
                                    color: Theme.frameBg
                                    Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }
                                    Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        ShellState.showSeconds = !ShellState.showSeconds
                                        SettingsPersistence.set("showSeconds", ShellState.showSeconds)
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Show Date on Bar"
                                color: Theme.textPrimary
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.weight: Font.Medium
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                width: 46; height: 26; radius: 13
                                color: ShellState.showDate ? Theme.accent : Theme.surfaceHigh
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Rectangle {
                                    width: 20; height: 20; radius: ShellState.showDate ? 7 : 10; y: 3
                                    x: ShellState.showDate ? 23 : 3
                                    color: Theme.frameBg
                                    Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }
                                    Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        ShellState.showDate = !ShellState.showDate
                                        SettingsPersistence.set("showDate", ShellState.showDate)
                                    }
                                }
                            }
                        }

                        Text {
                            text: "Date Style"
                            color: Theme.textMuted
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            font.weight: Font.DemiBold
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Repeater {
                                model: [
                                    { id: "short", label: "Fri Dec 26" },
                                    { id: "numeric", label: "12/26" },
                                    { id: "iso", label: "2026-12-26" }
                                ]
                                Rectangle {
                                    required property var modelData
                                    property bool isActive: ShellState.dateFormat === modelData.id
                                    Layout.fillWidth: true
                                    height: 36
                                    radius: isActive ? 18 : 10
                                    color: isActive ? Theme.accent : Theme.surfaceHigh

                                    Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                    Behavior on color { ColorAnimation { duration: 150 } }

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
                                            ShellState.dateFormat = modelData.id
                                            SettingsPersistence.set("dateFormat", modelData.id)
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            text: "Location"
                            color: Theme.textMuted
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            font.weight: Font.DemiBold
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: ["Local", "Manila", "Tokyo", "London", "New York", "Los Angeles"]
                                Rectangle {
                                    required property string modelData
                                    property bool isActive: ShellState.timezone === modelData
                                    width: locLbl.implicitWidth + 20
                                    height: 30
                                    radius: isActive ? 15 : 9
                                    color: isActive ? Theme.accent : Theme.surfaceHigh
                                    Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                    Behavior on color { ColorAnimation { duration: 150 } }

                                    Text {
                                        id: locLbl
                                        anchors.centerIn: parent
                                        text: modelData
                                        color: isActive ? Theme.frameBg : Theme.textPrimary
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 2
                                        font.weight: Font.DemiBold
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ShellState.timezone = modelData
                                            SettingsPersistence.set("timezone", modelData)
                                            settingsWin.notifyChange("Location: " + modelData)
                                        }
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }

                        ColumnLayout {
                            id: displayCol
                            width: parent.width
                            visible: opacity > 0
                            opacity: settingsWin.activeTab === "display" ? 1.0 : 0.0
                            transform: Translate {
                                y: settingsWin.activeTab === "display" ? 0 : 10
                                Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
                            }
                            spacing: 12

                            Text { text: settingsWin.monitorName !== "" ? ("Resolution · " + settingsWin.monitorName) : "Resolution"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize - 2; font.weight: Font.DemiBold }

                            Flow {
                                Layout.fillWidth: true
                                spacing: 6
                                Repeater {
                                    model: settingsWin.supportedResolutions
                                    Rectangle {
                                        required property string modelData
                                        property bool isActive: settingsWin.dispRes === modelData
                                        width: resLbl.implicitWidth + 20
                                        height: 30
                                        radius: isActive ? 15 : 9
                                        color: isActive ? Theme.accent : Theme.surfaceHigh
                                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                        Text { id: resLbl; anchors.centerIn: parent; text: modelData; color: isActive ? Theme.frameBg : Theme.textPrimary; font.family: Theme.font; font.pixelSize: Theme.fontSize - 2; font.weight: Font.DemiBold }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { settingsWin.dispRes = modelData; settingsWin.applyMonitor() } }
                                    }
                                }
                            }

                            Text { text: "Refresh Rate (Hz)"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize - 2; font.weight: Font.DemiBold }

                            Flow {
                                Layout.fillWidth: true
                                spacing: 6
                                Repeater {
                                    model: settingsWin.supportedRates
                                    Rectangle {
                                        required property string modelData
                                        property bool isActive: settingsWin.dispHz === modelData
                                        width: hzLbl.implicitWidth + 20
                                        height: 30
                                        radius: isActive ? 15 : 9
                                        color: isActive ? Theme.accent : Theme.surfaceHigh
                                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                        Text { id: hzLbl; anchors.centerIn: parent; text: modelData + "Hz"; color: isActive ? Theme.frameBg : Theme.textPrimary; font.family: Theme.font; font.pixelSize: Theme.fontSize - 2; font.weight: Font.DemiBold }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { settingsWin.dispHz = modelData; settingsWin.applyMonitor() } }
                                    }
                                }
                            }

                            Text { text: "Scale"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize - 2; font.weight: Font.DemiBold }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Repeater {
                                    model: ["1", "1.25", "1.5"]
                                    Rectangle {
                                        required property string modelData
                                        property bool isActive: settingsWin.dispScale === modelData
                                        Layout.fillWidth: true
                                        height: 32
                                        radius: isActive ? 16 : 9
                                        color: isActive ? Theme.accent : Theme.surfaceHigh
                                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                        Text { anchors.centerIn: parent; text: modelData + "x"; color: isActive ? Theme.frameBg : Theme.textPrimary; font.family: Theme.font; font.pixelSize: Theme.fontSize - 2; font.weight: Font.DemiBold }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { settingsWin.dispScale = modelData; settingsWin.applyMonitor() } }
                                    }
                                }
                            }

                            Text { text: "VRR (Adaptive Sync)"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize - 2; font.weight: Font.DemiBold }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Repeater {
                                    model: [
                                        { id: 0, label: "Off" },
                                        { id: 1, label: "On" },
                                        { id: 2, label: "Fullscreen" }
                                    ]
                                    Rectangle {
                                        required property var modelData
                                        property bool isActive: settingsWin.vrrMode === modelData.id
                                        Layout.fillWidth: true
                                        height: 32
                                        radius: isActive ? 16 : 9
                                        color: isActive ? Theme.accent : Theme.surfaceHigh
                                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                        Text { anchors.centerIn: parent; text: modelData.label; color: isActive ? Theme.frameBg : Theme.textPrimary; font.family: Theme.font; font.pixelSize: Theme.fontSize - 2; font.weight: Font.DemiBold }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                settingsWin.vrrMode = modelData.id
                                                Quickshell.execDetached(["hyprctl", "eval", "hl.config({ misc = { vrr = " + modelData.id + " } })"])
                                            }
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "Allow Tearing"; color: Theme.textPrimary; font.family: Theme.font; font.pixelSize: Theme.fontSize; font.weight: Font.Medium }
                                Item { Layout.fillWidth: true }
                                Rectangle {
                                    width: 46; height: 26; radius: 13
                                    color: settingsWin.tearingOn ? Theme.accent : Theme.surfaceHigh
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                    Rectangle {
                                        width: 20; height: 20; radius: settingsWin.tearingOn ? 7 : 10; y: 3
                                        x: settingsWin.tearingOn ? 23 : 3
                                        color: Theme.frameBg
                                        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }
                                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            settingsWin.tearingOn = !settingsWin.tearingOn
                                            Quickshell.execDetached(["hyprctl", "eval", "hl.config({ general = { allow_tearing = " + (settingsWin.tearingOn ? "true" : "false") + " } })"])
                                        }
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            id: powerCol
                            width: parent.width
                            visible: opacity > 0
                            opacity: settingsWin.activeTab === "power" ? 1.0 : 0.0
                            transform: Translate {
                                y: settingsWin.activeTab === "power" ? 0 : 10
                                Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
                            }
                            spacing: 14

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Repeater {
                                model: [
                                    { id: "power-saver", label: "Saver" },
                                    { id: "balanced", label: "Balanced" },
                                    { id: "performance", label: "Performance" }
                                ]
                                Rectangle {
                                    required property var modelData
                                    property bool isActive: ShellState.powerProfile === modelData.id
                                    Layout.fillWidth: true
                                    height: 40
                                    radius: isActive ? 20 : 12
                                    color: isActive ? Theme.accent : Theme.surfaceHigh

                                    Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                    Behavior on color { ColorAnimation { duration: 150 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.label
                                        color: isActive ? Theme.frameBg : Theme.textPrimary
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 1
                                        font.weight: Font.DemiBold
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ShellState.powerProfile = modelData.id
                                            SettingsPersistence.set("powerProfile", modelData.id)
                                            Quickshell.execDetached(["powerprofilesctl", "set", modelData.id])
                                            settingsWin.notifyChange("Power profile: " + modelData.label)
                                        }
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Keep Awake"
                                color: Theme.textPrimary
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.weight: Font.Medium
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                width: 46; height: 26; radius: 13
                                color: ShellState.caffeineOn ? Theme.accent : Theme.surfaceHigh
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Rectangle {
                                    width: 20; height: 20; radius: ShellState.caffeineOn ? 7 : 10; y: 3
                                    x: ShellState.caffeineOn ? 23 : 3
                                    color: Theme.frameBg
                                    Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }
                                    Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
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
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Battery"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: UPower.displayDevice.isLaptopBattery
                                    ? Math.round(UPower.displayDevice.percentage * 100) + "% · " + (UPower.onBattery ? "Battery" : "AC")
                                    : "AC"
                                color: Theme.textPrimary
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.weight: Font.DemiBold
                            }
                        }

                        Text {
                            text: "Screen & Sleep"
                            color: Theme.textMuted
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            font.weight: Font.DemiBold
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            ColumnLayout {
                                spacing: 1
                                Text {
                                    text: "Auto-Lock"
                                    color: Theme.textPrimary
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize
                                    font.weight: Font.Medium
                                }
                                Text {
                                    text: ShellState.idleLockEnabled ? ("After " + ShellState.lockTimeoutMin + " min idle") : "Never"
                                    color: Theme.textMuted
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 2
                                }
                            }

                            Item { Layout.fillWidth: true }

                            RowLayout {
                                spacing: 4
                                visible: ShellState.idleLockEnabled

                                Rectangle {
                                    width: 28; height: 28; radius: 14
                                    color: lockMinusMouse.containsMouse ? Theme.accent : Theme.surfaceHigh
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Text {
                                        anchors.centerIn: parent
                                        text: "−"
                                        color: lockMinusMouse.containsMouse ? Theme.frameBg : Theme.textPrimary
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize + 1
                                        font.weight: Font.Bold
                                    }
                                    MouseArea {
                                        id: lockMinusMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            var next = Math.max(1, ShellState.lockTimeoutMin - 1)
                                            ShellState.lockTimeoutMin = next
                                            SettingsPersistence.set("lockTimeoutMin", next)
                                        }
                                    }
                                }

                                Rectangle {
                                    width: 58; height: 28; radius: 14
                                    color: Theme.surfaceHigh
                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 2
                                        TextInput {
                                            id: lockMinInput
                                            width: 26
                                            horizontalAlignment: Text.AlignRight
                                            text: String(ShellState.lockTimeoutMin)
                                            color: Theme.textPrimary
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize - 1
                                            font.weight: Font.DemiBold
                                            validator: IntValidator { bottom: 1; top: 120 }
                                            selectByMouse: true
                                            onEditingFinished: {
                                                var v = parseInt(text)
                                                if (isNaN(v) || v < 1) v = 1
                                                if (v > 120) v = 120
                                                ShellState.lockTimeoutMin = v
                                                SettingsPersistence.set("lockTimeoutMin", v)
                                                text = String(v)
                                            }
                                        }
                                        Text {
                                            text: "m"
                                            color: Theme.textMuted
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize - 2
                                        }
                                    }
                                }

                                Rectangle {
                                    width: 28; height: 28; radius: 14
                                    color: lockPlusMouse.containsMouse ? Theme.accent : Theme.surfaceHigh
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Text {
                                        anchors.centerIn: parent
                                        text: "+"
                                        color: lockPlusMouse.containsMouse ? Theme.frameBg : Theme.textPrimary
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize + 1
                                        font.weight: Font.Bold
                                    }
                                    MouseArea {
                                        id: lockPlusMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            var next = Math.min(120, ShellState.lockTimeoutMin + 1)
                                            ShellState.lockTimeoutMin = next
                                            SettingsPersistence.set("lockTimeoutMin", next)
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: 46; height: 26; radius: 13
                                color: ShellState.idleLockEnabled ? Theme.accent : Theme.surfaceHigh
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Rectangle {
                                    width: 20; height: 20; radius: ShellState.idleLockEnabled ? 7 : 10; y: 3
                                    x: ShellState.idleLockEnabled ? 23 : 3
                                    color: Theme.frameBg
                                    Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }
                                    Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        ShellState.idleLockEnabled = !ShellState.idleLockEnabled
                                        SettingsPersistence.set("idleLockEnabled", ShellState.idleLockEnabled)
                                        settingsWin.notifyChange(ShellState.idleLockEnabled ? ("Auto-Lock: " + ShellState.lockTimeoutMin + " min") : "Auto-Lock: Never")
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            ColumnLayout {
                                spacing: 1
                                Text {
                                    text: "Auto-Suspend"
                                    color: Theme.textPrimary
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize
                                    font.weight: Font.Medium
                                }
                                Text {
                                    text: ShellState.autoSuspendEnabled ? ("After " + ShellState.suspendTimeoutMin + " min idle") : "Never"
                                    color: Theme.textMuted
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 2
                                }
                            }

                            Item { Layout.fillWidth: true }

                            RowLayout {
                                spacing: 4
                                visible: ShellState.autoSuspendEnabled

                                Rectangle {
                                    width: 28; height: 28; radius: 14
                                    color: suspMinusMouse.containsMouse ? Theme.accent : Theme.surfaceHigh
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Text {
                                        anchors.centerIn: parent
                                        text: "−"
                                        color: suspMinusMouse.containsMouse ? Theme.frameBg : Theme.textPrimary
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize + 1
                                        font.weight: Font.Bold
                                    }
                                    MouseArea {
                                        id: suspMinusMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            var next = Math.max(1, ShellState.suspendTimeoutMin - 5)
                                            ShellState.suspendTimeoutMin = next
                                            SettingsPersistence.set("suspendTimeoutMin", next)
                                        }
                                    }
                                }

                                Rectangle {
                                    width: 58; height: 28; radius: 14
                                    color: Theme.surfaceHigh
                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 2
                                        TextInput {
                                            id: suspMinInput
                                            width: 26
                                            horizontalAlignment: Text.AlignRight
                                            text: String(ShellState.suspendTimeoutMin)
                                            color: Theme.textPrimary
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize - 1
                                            font.weight: Font.DemiBold
                                            validator: IntValidator { bottom: 1; top: 240 }
                                            selectByMouse: true
                                            onEditingFinished: {
                                                var v = parseInt(text)
                                                if (isNaN(v) || v < 1) v = 1
                                                if (v > 240) v = 240
                                                ShellState.suspendTimeoutMin = v
                                                SettingsPersistence.set("suspendTimeoutMin", v)
                                                text = String(v)
                                            }
                                        }
                                        Text {
                                            text: "m"
                                            color: Theme.textMuted
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize - 2
                                        }
                                    }
                                }

                                Rectangle {
                                    width: 28; height: 28; radius: 14
                                    color: suspPlusMouse.containsMouse ? Theme.accent : Theme.surfaceHigh
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Text {
                                        anchors.centerIn: parent
                                        text: "+"
                                        color: suspPlusMouse.containsMouse ? Theme.frameBg : Theme.textPrimary
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize + 1
                                        font.weight: Font.Bold
                                    }
                                    MouseArea {
                                        id: suspPlusMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            var next = Math.min(240, ShellState.suspendTimeoutMin + 5)
                                            ShellState.suspendTimeoutMin = next
                                            SettingsPersistence.set("suspendTimeoutMin", next)
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: 46; height: 26; radius: 13
                                color: ShellState.autoSuspendEnabled ? Theme.accent : Theme.surfaceHigh
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Rectangle {
                                    width: 20; height: 20; radius: ShellState.autoSuspendEnabled ? 7 : 10; y: 3
                                    x: ShellState.autoSuspendEnabled ? 23 : 3
                                    color: Theme.frameBg
                                    Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }
                                    Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        ShellState.autoSuspendEnabled = !ShellState.autoSuspendEnabled
                                        SettingsPersistence.set("autoSuspendEnabled", ShellState.autoSuspendEnabled)
                                        settingsWin.notifyChange(ShellState.autoSuspendEnabled ? ("Auto-Suspend: " + ShellState.suspendTimeoutMin + " min") : "Auto-Suspend: Never")
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }

                        ColumnLayout {
                            id: systemCol
                            width: parent.width
                            visible: opacity > 0
                            opacity: settingsWin.activeTab === "system" ? 1.0 : 0.0
                            transform: Translate {
                                y: settingsWin.activeTab === "system" ? 0 : 10
                                Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
                            }
                            spacing: 12

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Shell"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                            Item { Layout.fillWidth: true }
                            Text { text: "LumenQS v" + settingsWin.shellVersion; color: Theme.accent; font.family: Theme.font; font.pixelSize: Theme.fontSize; font.weight: Font.DemiBold }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Host"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                            Item { Layout.fillWidth: true }
                            Text { text: Quickshell.env("HOSTNAME") || "archlinux"; color: Theme.textPrimary; font.family: Theme.font; font.pixelSize: Theme.fontSize; font.weight: Font.DemiBold }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "User"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                            Item { Layout.fillWidth: true }
                            Text { text: Quickshell.env("USER") || "user"; color: Theme.textPrimary; font.family: Theme.font; font.pixelSize: Theme.fontSize; font.weight: Font.DemiBold }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Desktop"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                            Item { Layout.fillWidth: true }
                            Text { text: Quickshell.env("XDG_CURRENT_DESKTOP") || "Hyprland"; color: Theme.textPrimary; font.family: Theme.font; font.pixelSize: Theme.fontSize; font.weight: Font.DemiBold }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Display"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                            Item { Layout.fillWidth: true }
                            Text { text: Quickshell.env("WAYLAND_DISPLAY") || "wayland-1"; color: Theme.textPrimary; font.family: Theme.font; font.pixelSize: Theme.fontSize; font.weight: Font.DemiBold }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.topMargin: 6
                            height: 36
                            radius: 18
                            color: reloadMouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
                            Text {
                                anchors.centerIn: parent
                                text: "󰑐  Reload LumenQS"
                                color: Theme.frameBg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                font.weight: Font.DemiBold
                            }
                            MouseArea {
                                id: reloadMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["sh", "-c", "pkill -f quickshell; qs -c lumenqs &"])
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }
                    }
                }
            }
        }
    }
}
