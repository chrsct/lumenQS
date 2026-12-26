import Quickshell 0.1
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: popup

    visible: ShellState.notifOpen || cardContainer.opacity > 0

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

    WlrLayershell.namespace: "lumenqs-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.notifOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    Shortcut { sequence: "Escape"; enabled: ShellState.notifOpen; onActivated: ShellState.notifOpen = false }

    readonly property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 18)
    property var toastNotif: null
    property var notifTimes: ({})

    property var groupedNotifs: {
        var list = notifServer.trackedNotifications.values
        var map = {}
        var order = []
        for (var i = list.length - 1; i >= 0; i--) {
            var n = list[i]
            var app = n.appName || "Notification"
            if (!map[app]) {
                map[app] = { appName: app, items: [], latest: n }
                order.push(map[app])
            }
            map[app].items.push(n)
        }
        return order
    }

    function formatNotifTime(id) {
        var ts = popup.notifTimes[id]
        if (!ts) return ""
        var fmt = ShellState.clockFormat === "24h" ? "HH:mm" : (ShellState.clockFormat === "12h_lower" ? "h:mm ap" : "h:mm AP")
        return Qt.formatDateTime(new Date(ts), fmt)
    }

    Timer {
        id: toastTimer
        interval: 5000
        repeat: false
        onTriggered: popup.toastNotif = null
    }

    NotificationServer {
        id: notifServer
        keepOnReload: true
        onNotification: function(notification) {
            notification.tracked = true
            var tracked = notifServer.trackedNotifications.values
            while (tracked.length > 15) {
                tracked[0].dismiss()
                tracked = notifServer.trackedNotifications.values
            }
            var map = Object.assign({}, popup.notifTimes)
            map[notification.id] = Date.now()
            popup.notifTimes = map
            if (!ShellState.dndOn && !ShellState.notifOpen) {
                popup.toastNotif = notification
                toastTimer.restart()
            }
        }
    }

    Binding {
        target: ShellState
        property: "notifCount"
        value: notifServer.trackedNotifications.values.length
    }

    PanelWindow {
        id: toastWin
        visible: popup.toastNotif !== null && !ShellState.notifOpen
        anchors {
            top: true
            left: true
        }
        margins {
            top: Theme.barHeight + 10
            left: 16
        }
        implicitWidth: 280
        implicitHeight: 42
        color: "transparent"
        WlrLayershell.namespace: "lumenqs-toast"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Rectangle {
            id: toastCard
            width: 280
            height: 42
            radius: 21
            color: Theme.frameBg
            opacity: popup.toastNotif !== null && !ShellState.notifOpen ? 1.0 : 0.0
            transform: Translate {
                y: popup.toastNotif !== null && !ShellState.notifOpen ? 0 : -14
                Behavior on y { NumberAnimation { duration: 280; easing.type: Easing.OutQuint } }
            }
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    popup.toastNotif = null
                    toastTimer.stop()
                    ShellState.notifOpen = true
                }
            }

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 14
                    rightMargin: 14
                }
                spacing: 8

                Text {
                    text: "󰂚"
                    color: Theme.accent
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.fontSize
                }

                Text {
                    Layout.fillWidth: true
                    text: popup.toastNotif ? ((popup.toastNotif.appName || "Notification") + ": " + (popup.toastNotif.summary || popup.toastNotif.body || "")) : ""
                    color: Theme.textPrimary
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Text {
                    text: "󰅖"
                    color: Theme.textMuted
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.fontSize - 2
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -5
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            popup.toastNotif = null
                            toastTimer.stop()
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: ShellState.notifOpen
        onClicked: ShellState.closeAllPopups()
    }

    Item {
        id: cardContainer
        width: ShellState.notifOpen ? (card.width + popup.radius) : 0
        height: parent.height - 8
        clip: true
        anchors {
            top: parent.top
            left: parent.left
            leftMargin: 8
        }
        opacity: ShellState.notifOpen ? 1.0 : 0.0
        Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutQuint } }
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        Canvas {
            id: rightEar
            width: popup.radius
            height: popup.radius
            anchors {
                top: card.top
                left: card.right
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
                ctx.arc(r, r, r, -Math.PI / 2, Math.PI, true)
                ctx.closePath()
                ctx.fill()
            }
        }

        Canvas {
            id: bottomEar
            width: popup.radius
            height: popup.radius
            anchors {
                bottom: card.bottom
                left: card.right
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
            id: card
            width: 340
            height: parent.height
            anchors {
                top: parent.top
                left: parent.left
            }
            topLeftRadius: 0
            topRightRadius: 0
            bottomLeftRadius: 0
            bottomRightRadius: 0
            color: Theme.frameBg
            focus: ShellState.notifOpen
            Keys.onEscapePressed: ShellState.notifOpen = false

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
                    spacing: 8

                    Text {
                        text: "Notifications"
                        color: Theme.textPrimary
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 4
                        font.weight: Font.Bold
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        width: 34
                        height: 30
                        radius: ShellState.dndOn ? 15 : 10
                        color: ShellState.dndOn ? Theme.accent : Theme.surface

                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            anchors.centerIn: parent
                            text: ShellState.dndOn ? "󰂛" : "󰂚"
                            color: ShellState.dndOn ? Theme.frameBg : Theme.textPrimary
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize + 1
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.dndOn = !ShellState.dndOn
                        }
                    }

                    Rectangle {
                        visible: opacity > 0
                        opacity: notifServer.trackedNotifications.values.length > 0 ? 1.0 : 0.0
                        height: 30
                        width: clearLabel.implicitWidth + 20
                        radius: clearMouse.pressed ? 10 : 15
                        scale: clearMouse.pressed ? 0.94 : 1.0
                        color: clearMouse.containsMouse ? Theme.surfaceHigh : Theme.surface

                        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutQuint } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            id: clearLabel
                            anchors.centerIn: parent
                            text: "Clear"
                            color: Theme.textPrimary
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            font.weight: Font.DemiBold
                        }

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

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.centerIn: parent
                        visible: notifServer.trackedNotifications.values.length === 0
                        spacing: 8

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: ShellState.dndOn ? "󰂛" : "󰂚"
                            color: Theme.textMuted
                            font.family: Theme.iconFont
                            font.pixelSize: 36
                            opacity: 0.5
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: ShellState.dndOn ? "Do Not Disturb is on" : "All caught up"
                            color: Theme.textMuted
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            font.weight: Font.Medium
                        }
                    }

                    ListView {
                        anchors.fill: parent
                        visible: popup.groupedNotifs.length > 0
                        clip: true
                        spacing: 10
                        model: popup.groupedNotifs

                        delegate: Rectangle {
                            required property var modelData
                            property bool expanded: false
                            width: ListView.view.width
                            height: notifCol.implicitHeight + 24
                            radius: 16
                            color: Theme.surface
                            clip: true
                            Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }

                            ColumnLayout {
                                id: notifCol
                                anchors {
                                    fill: parent
                                    margins: 12
                                }
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Text {
                                        text: modelData.appName
                                        color: Theme.accent
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 3
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Rectangle {
                                        visible: modelData.items.length > 1
                                        height: 18
                                        width: cntLbl.implicitWidth + 10
                                        radius: 9
                                        color: Theme.accent

                                        Text {
                                            id: cntLbl
                                            anchors.centerIn: parent
                                            text: String(modelData.items.length)
                                            color: Theme.frameBg
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize - 4
                                            font.weight: Font.Bold
                                        }
                                    }

                                    Item { Layout.fillWidth: true }

                                    Text {
                                        visible: popup.formatNotifTime(modelData.latest.id) !== ""
                                        text: popup.formatNotifTime(modelData.latest.id)
                                        color: Theme.textMuted
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 3
                                    }

                                    Text {
                                        visible: modelData.items.length > 1 || (modelData.latest.body || "") !== ""
                                        text: expanded ? "󰅃" : "󰅀"
                                        color: Theme.textMuted
                                        font.family: Theme.iconFont
                                        font.pixelSize: Theme.fontSize - 2

                                        MouseArea {
                                            anchors.fill: parent
                                            anchors.margins: -5
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: expanded = !expanded
                                        }
                                    }

                                    Text {
                                        text: "󰅖"
                                        color: Theme.textMuted
                                        font.family: Theme.iconFont
                                        font.pixelSize: Theme.fontSize - 2

                                        MouseArea {
                                            anchors.fill: parent
                                            anchors.margins: -5
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                var arr = modelData.items.slice()
                                                for (var i = 0; i < arr.length; i++) arr[i].dismiss()
                                            }
                                        }
                                    }
                                }

                                Repeater {
                                    model: expanded ? modelData.items : [modelData.latest]

                                    ColumnLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: 2

                                        Text {
                                            visible: (modelData.summary || "") !== ""
                                            text: modelData.summary || ""
                                            color: Theme.textPrimary
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize - 1
                                            font.weight: Font.DemiBold
                                            wrapMode: Text.Wrap
                                            Layout.fillWidth: true
                                        }

                                        Text {
                                            visible: (modelData.body || "") !== ""
                                            text: modelData.body || ""
                                            color: Theme.textMuted
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize - 2
                                            wrapMode: Text.Wrap
                                            maximumLineCount: expanded ? 0 : 2
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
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
}
