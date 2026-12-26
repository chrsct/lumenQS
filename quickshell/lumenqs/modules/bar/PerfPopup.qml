import Quickshell 0.1
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: popup

    visible: ShellState.perfOpen || compactContainer.height > 0 || expandedContainer.height > 0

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

    WlrLayershell.namespace: "lumenqs-perf"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.perfOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    Shortcut { sequence: "Escape"; enabled: ShellState.perfOpen; onActivated: ShellState.perfOpen = false }

    readonly property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 18)

    property var cpuSeries: []
    property var ramSeries: []
    property var gpuSeries: []
    property int cpuNow: 0
    property int ramNow: 0
    property int gpuNow: 0
    property string ramDetail: ""
    property string gpuDetail: ""
    property string uptimeText: ""
    property int tick: 0
    property real anchorX: 0
    property bool expanded: false
    property var topTasks: []

    Connections {
        target: ShellState
        function onPerfOpenChanged() {
            if (!ShellState.perfOpen) popup.expanded = false
        }
    }

    Process {
        id: taskProc
        command: ["sh", "-c", "ps -eo comm=,%cpu=,rss= --sort=-%cpu | head -n 6"]
        property var buf: []
        onStarted: buf = []
        stdout: SplitParser {
            onRead: function(line) {
                var parts = line.trim().split(/\s+/)
                if (parts.length >= 3) {
                    var kb = parseInt(parts[2]) || 0
                    var mb = kb / 1024.0
                    var memStr = mb >= 1024 ? ((mb / 1024.0).toFixed(1) + "G") : (Math.round(mb) + "M")
                    taskProc.buf.push({ name: parts[0], cpu: parts[1] + "%", mem: memStr })
                }
            }
        }
        onExited: popup.topTasks = taskProc.buf.slice()
    }

    Timer {
        interval: 2500
        running: ShellState.perfOpen && popup.expanded
        repeat: true
        triggeredOnStart: true
        onTriggered: taskProc.running = true
    }

    MouseArea {
        anchors.fill: parent
        enabled: ShellState.perfOpen
        onClicked: ShellState.closeAllPopups()
    }

    Item {
        id: compactContainer
        width: compactCard.width + popup.radius * 2
        height: (ShellState.perfOpen && !popup.expanded) ? compactCard.height : 0
        clip: true
        x: Math.round(popup.anchorX > 0
            ? Math.max(8, Math.min(parent.width - width - 8, popup.anchorX - width / 2))
            : Math.max(8, parent.width - width - Math.max(0, Config.sideMargin - popup.radius)))
        anchors.top: parent.top
        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }

        Canvas {
            width: popup.radius
            height: popup.radius
            anchors { top: parent.top; right: compactCard.left; rightMargin: -1 }
            property color fillCol: Theme.frameBg
            onFillColChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d"); ctx.reset()
                var r = Math.min(width, height)
                ctx.fillStyle = fillCol
                ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo(r, 0); ctx.lineTo(r, r)
                ctx.arc(0, r, r, 0, -Math.PI / 2, true); ctx.closePath(); ctx.fill()
            }
        }

        Canvas {
            width: popup.radius
            height: popup.radius
            anchors { top: parent.top; left: compactCard.right; leftMargin: -1 }
            property color fillCol: Theme.frameBg
            onFillColChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d"); ctx.reset()
                var r = Math.min(width, height)
                ctx.fillStyle = fillCol
                ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo(r, 0)
                ctx.arc(r, r, r, -Math.PI / 2, Math.PI, true); ctx.closePath(); ctx.fill()
            }
        }

        Rectangle {
            id: compactCard
            width: 268
            height: 130
            anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
            topLeftRadius: 0; topRightRadius: 0
            bottomLeftRadius: popup.radius; bottomRightRadius: popup.radius
            color: Theme.frameBg

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors { fill: parent; margins: 12 }
                spacing: 6

                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 20

                    Repeater {
                        model: [
                            { label: "CPU", val: popup.cpuNow },
                            { label: "GPU", val: popup.gpuNow },
                            { label: "RAM", val: popup.ramNow }
                        ]

                        ColumnLayout {
                            required property var modelData
                            width: 62
                            spacing: 6

                            Item {
                                Layout.alignment: Qt.AlignHCenter
                                width: 62; height: 62

                                Canvas {
                                    anchors.fill: parent
                                    property real animVal: modelData.val / 100.0
                                    property color trackCol: Theme.surface
                                    property color arcCol: modelData.val > 85 ? "#F38BA8" : Theme.accent
                                    Behavior on animVal { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }
                                    onAnimValChanged: requestPaint()
                                    onTrackColChanged: requestPaint()
                                    onArcColChanged: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d"); ctx.reset()
                                        var cx = width / 2, cy = height / 2, rad = Math.min(cx, cy) - 5
                                        ctx.lineWidth = 6; ctx.lineCap = "round"
                                        ctx.beginPath(); ctx.strokeStyle = trackCol; ctx.arc(cx, cy, rad, 0, Math.PI * 2, false); ctx.stroke()
                                        if (animVal > 0.005) {
                                            ctx.beginPath(); ctx.strokeStyle = arcCol
                                            ctx.arc(cx, cy, rad, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0, Math.min(1, animVal)), false)
                                            ctx.stroke()
                                        }
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.val + "%"
                                    color: Theme.textPrimary
                                    font.family: Theme.font; font.pixelSize: Theme.fontSize - 1; font.weight: Font.Bold
                                    font.features: ({ "tnum": 1 })
                                }
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.label
                                color: Theme.textMuted
                                font.family: Theme.font; font.pixelSize: Theme.fontSize - 3; font.weight: Font.DemiBold
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        visible: popup.uptimeText !== ""
                        height: 22; width: upLbl.implicitWidth + 16; radius: 11; color: Theme.surface
                        Text { id: upLbl; anchors.centerIn: parent; text: "Up " + popup.uptimeText; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize - 3; font.weight: Font.Medium }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        height: 22; width: moreRow.implicitWidth + 16; radius: 11
                        color: moreMouse.containsMouse ? Theme.surfaceHigh : Theme.surface
                        Row {
                            id: moreRow; anchors.centerIn: parent; spacing: 4
                            Text { text: "More"; color: Theme.accent; font.family: Theme.font; font.pixelSize: Theme.fontSize - 3; font.weight: Font.DemiBold }
                            Text { text: "󰅀"; color: Theme.accent; font.family: Theme.iconFont; font.pixelSize: Theme.fontSize - 3 }
                        }
                        MouseArea {
                            id: moreMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ShellState.wallpaperOpen = false
                                popup.expanded = true
                            }
                        }
                    }
                }
            }
        }
    }

    Item {
        id: expandedContainer
        width: expandedCard.width + popup.radius * 2
        height: (ShellState.perfOpen && popup.expanded) ? expandedCard.height : 0
        clip: true
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        Behavior on height { NumberAnimation { duration: 280; easing.type: Easing.OutQuint } }

        Canvas {
            width: popup.radius
            height: popup.radius
            anchors { top: parent.top; right: expandedCard.left; rightMargin: -1 }
            property color fillCol: Theme.frameBg
            onFillColChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d"); ctx.reset()
                var r = Math.min(width, height)
                ctx.fillStyle = fillCol
                ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo(r, 0); ctx.lineTo(r, r)
                ctx.arc(0, r, r, 0, -Math.PI / 2, true); ctx.closePath(); ctx.fill()
            }
        }

        Canvas {
            width: popup.radius
            height: popup.radius
            anchors { top: parent.top; left: expandedCard.right; leftMargin: -1 }
            property color fillCol: Theme.frameBg
            onFillColChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d"); ctx.reset()
                var r = Math.min(width, height)
                ctx.fillStyle = fillCol
                ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo(r, 0)
                ctx.arc(r, r, r, -Math.PI / 2, Math.PI, true); ctx.closePath(); ctx.fill()
            }
        }

        Rectangle {
            id: expandedCard
            width: 560
            height: 290
            anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
            topLeftRadius: 0; topRightRadius: 0
            bottomLeftRadius: popup.radius; bottomRightRadius: popup.radius
            color: Theme.frameBg

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors { fill: parent; margins: 16 }
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text { text: "Performance"; color: Theme.textPrimary; font.family: Theme.font; font.pixelSize: Theme.fontSize + 1; font.weight: Font.Bold }
                    Text { text: "CPU " + popup.cpuNow + "%  ·  GPU " + popup.gpuNow + "%  ·  RAM " + popup.ramNow + "%" + (popup.ramDetail !== "" ? (" (" + popup.ramDetail + ")") : ""); color: Theme.accent; font.family: Theme.font; font.pixelSize: Theme.fontSize - 2; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }) }
                    Item { Layout.fillWidth: true }

                    Rectangle {
                        height: 24; width: lessRow.implicitWidth + 16; radius: 12
                        color: lessMouse.containsMouse ? Theme.surfaceHigh : Theme.surface
                        Row {
                            id: lessRow; anchors.centerIn: parent; spacing: 4
                            Text { text: "Less"; color: Theme.accent; font.family: Theme.font; font.pixelSize: Theme.fontSize - 3; font.weight: Font.DemiBold }
                            Text { text: "󰅃"; color: Theme.accent; font.family: Theme.iconFont; font.pixelSize: Theme.fontSize - 3 }
                        }
                        MouseArea {
                            id: lessMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: popup.expanded = false
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 12

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 14
                        color: Theme.surface
                        clip: true

                        ColumnLayout {
                            anchors { fill: parent; margins: 10 }
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                Row { spacing: 4; Rectangle { width: 8; height: 8; radius: 4; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter } Text { text: "CPU"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize - 3; font.weight: Font.DemiBold } }
                                Row { spacing: 4; Rectangle { width: 8; height: 8; radius: 4; color: "#38BDF8"; anchors.verticalCenter: parent.verticalCenter } Text { text: "GPU"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize - 3; font.weight: Font.DemiBold } }
                                Row { spacing: 4; Rectangle { width: 8; height: 8; radius: 4; color: "#22C55E"; anchors.verticalCenter: parent.verticalCenter } Text { text: "RAM"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize - 3; font.weight: Font.DemiBold } }
                                Item { Layout.fillWidth: true }
                            }

                            Canvas {
                                id: sparkCanvas
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                property int nonce: popup.tick
                                property color cpuCol: Theme.accent
                                onNonceChanged: requestPaint()
                                onCpuColChanged: requestPaint()

                                function drawSeries(ctx, arr, col) {
                                    if (!arr || arr.length < 2) return
                                    var step = width / (arr.length - 1)
                                    ctx.beginPath()
                                    for (var i = 0; i < arr.length; i++) {
                                        var v = Math.max(0, Math.min(100, arr[i]))
                                        var px = i * step
                                        var py = height - (v / 100.0) * (height - 4) - 2
                                        if (i === 0) ctx.moveTo(px, py)
                                        else ctx.lineTo(px, py)
                                    }
                                    ctx.strokeStyle = col; ctx.lineWidth = 2.2; ctx.lineCap = "round"; ctx.lineJoin = "round"; ctx.stroke()
                                }

                                onPaint: {
                                    var ctx = getContext("2d"); ctx.reset()
                                    drawSeries(ctx, popup.ramSeries, "#22C55E")
                                    drawSeries(ctx, popup.gpuSeries, "#38BDF8")
                                    drawSeries(ctx, popup.cpuSeries, cpuCol)
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 230
                        Layout.fillHeight: true
                        radius: 14
                        color: Theme.surface

                        ColumnLayout {
                            anchors { fill: parent; margins: 12 }
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "Top Tasks"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize - 3; font.weight: Font.DemiBold; Layout.fillWidth: true }
                                Text { text: "CPU"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize - 4; font.weight: Font.DemiBold; Layout.preferredWidth: 38; horizontalAlignment: Text.AlignRight }
                                Text { text: "RAM"; color: Theme.textMuted; font.family: Theme.font; font.pixelSize: Theme.fontSize - 4; font.weight: Font.DemiBold; Layout.preferredWidth: 38; horizontalAlignment: Text.AlignRight }
                            }

                            Repeater {
                                model: popup.topTasks
                                RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Text { text: modelData.name; color: Theme.textPrimary; font.family: Theme.font; font.pixelSize: Theme.fontSize - 3; elide: Text.ElideRight; Layout.fillWidth: true }
                                    Text { text: modelData.cpu; color: Theme.accent; font.family: Theme.font; font.pixelSize: Theme.fontSize - 3; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }); Layout.preferredWidth: 38; horizontalAlignment: Text.AlignRight }
                                    Text { text: modelData.mem; color: "#22C55E"; font.family: Theme.font; font.pixelSize: Theme.fontSize - 3; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }); Layout.preferredWidth: 38; horizontalAlignment: Text.AlignRight }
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
