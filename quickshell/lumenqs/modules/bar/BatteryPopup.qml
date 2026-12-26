import Quickshell 0.1
import Quickshell.Wayland
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../commons"

PanelWindow {
    id: popup

    visible: popup.hasBattery && (ShellState.batteryOpen || cardContainer.opacity > 0)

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

    WlrLayershell.namespace: "lumenqs-battery"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.batteryOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    Shortcut { sequence: "Escape"; enabled: ShellState.batteryOpen; onActivated: ShellState.batteryOpen = false }

    property var batDevice: {
        var list = UPower.devices.values
        for (var i = 0; i < list.length; i++) {
            if (list[i].isLaptopBattery) {
                return list[i]
            }
        }
        return UPower.displayDevice
    }
    property bool hasBattery: batDevice !== null && batDevice.isLaptopBattery
    property real level: hasBattery ? Math.max(0, Math.min(1, batDevice.percentage)) : 0
    property int percent: Math.round(level * 100)
    property int rawState: hasBattery ? batDevice.state : UPowerDeviceState.Unknown
    property bool charging: rawState === UPowerDeviceState.Charging || rawState === UPowerDeviceState.PendingCharge
    property bool full: rawState === UPowerDeviceState.FullyCharged && percent >= 99
    property bool onAc: UPower.onBattery === false
    property color waterColor: charging || full ? Theme.accent : (percent <= 20 ? "#F38BA8" : Theme.accent)
    property string stateText: {
        if (full) return "Full"
        if (charging) return "Charging"
        if (onAc && rawState === UPowerDeviceState.FullyCharged) return "Plugged In"
        return "Battery"
    }
    property string timeText: {
        if (!hasBattery) return ""
        var secs = charging ? batDevice.timeToFull : batDevice.timeToEmpty
        if (!secs || secs <= 0) return ""
        var h = Math.floor(secs / 3600)
        var m = Math.floor((secs % 3600) / 60)
        if (h > 0) return h + "h " + m + "m"
        return m + "m"
    }
    property real wavePhase: 0
    property real anchorX: 0
    readonly property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 18)

    NumberAnimation on wavePhase {
        from: 0
        to: Math.PI * 2
        duration: 2400
        loops: Animation.Infinite
        running: ShellState.batteryOpen
    }

    MouseArea {
        anchors.fill: parent
        enabled: ShellState.batteryOpen
        onClicked: ShellState.closeAllPopups()
    }

    Item {
        id: cardContainer
        width: card.width + popup.radius * 2
        height: ShellState.batteryOpen ? card.height : 0
        clip: true
        x: Math.round(popup.anchorX > 0
            ? Math.max(8, Math.min(parent.width - width - 8, popup.anchorX - width / 2))
            : Math.max(8, parent.width - width - Math.max(0, Config.sideMargin - popup.radius)))
        anchors.top: parent.top
        opacity: ShellState.batteryOpen ? 1.0 : 0.0
        Behavior on height { NumberAnimation { duration: 340; easing.type: Easing.OutQuint } }
        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

        Canvas {
            id: leftEar
            width: popup.radius
            height: popup.radius
            anchors {
                top: card.top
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
                ctx.moveTo(0, 0)
                ctx.lineTo(r, 0)
                ctx.lineTo(r, r)
                ctx.arc(0, r, r, 0, -Math.PI / 2, true)
                ctx.closePath()
                ctx.fill()
            }
        }

        Canvas {
            id: rightEar
            width: popup.radius
            height: popup.radius
            anchors {
                top: card.top
                left: card.right
                leftMargin: -1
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

        Rectangle {
            id: card
            width: 148
            height: 210
            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
            }
            topLeftRadius: 0
            topRightRadius: 0
            bottomLeftRadius: popup.radius
            bottomRightRadius: popup.radius
            color: Theme.frameBg
            clip: true

            MouseArea {
                anchors.fill: parent
            }

            Rectangle {
                id: waveMask
                anchors.fill: parent
                topLeftRadius: 0
                topRightRadius: 0
                bottomLeftRadius: popup.radius
                bottomRightRadius: popup.radius
                visible: false
                layer.enabled: true
            }

            Item {
                id: waveLayer
                anchors.fill: parent
                visible: false
                layer.enabled: true

                Canvas {
                    id: waveCanvas
                    anchors.fill: parent
                    property real phase: popup.wavePhase
                    property real lvl: popup.level
                    property color fillClr: popup.waterColor

                    onPhaseChanged: requestPaint()
                    onLvlChanged: requestPaint()
                    onFillClrChanged: requestPaint()

                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        var w = width
                        var h = height
                        var fillY = h - Math.max(0, Math.min(h, h * lvl))

                        ctx.save()
                        ctx.globalAlpha = 0.20
                        ctx.fillStyle = fillClr
                        ctx.beginPath()
                        ctx.moveTo(0, h)
                        for (var x = 0; x <= w; x += 2) {
                            var wave = Math.sin((x / w) * Math.PI * 2.5 + phase) * 5
                            ctx.lineTo(x, Math.max(0, Math.min(h, fillY + wave)))
                        }
                        ctx.lineTo(w, h)
                        ctx.closePath()
                        ctx.fill()
                        ctx.restore()

                        ctx.save()
                        ctx.globalAlpha = 0.34
                        ctx.fillStyle = fillClr
                        ctx.beginPath()
                        ctx.moveTo(0, h)
                        for (var x2 = 0; x2 <= w; x2 += 2) {
                            var wave2 = Math.cos((x2 / w) * Math.PI * 2.2 - phase * 1.15) * 4
                            ctx.lineTo(x2, Math.max(0, Math.min(h, fillY + 3 + wave2)))
                        }
                        ctx.lineTo(w, h)
                        ctx.closePath()
                        ctx.fill()
                        ctx.restore()
                    }
                }
            }

            MultiEffect {
                anchors.fill: parent
                source: waveLayer
                maskEnabled: true
                maskSource: waveMask
            }

            ColumnLayout {
                anchors {
                    fill: parent
                    margins: 16
                }
                spacing: 6

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: popup.charging ? "󰂄" : (popup.percent <= 20 ? "󰁺" : "󰁹")
                    color: popup.waterColor
                    font.family: Theme.iconFont
                    font.pixelSize: 24
                }

                Item { Layout.fillHeight: true }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: popup.percent + "%"
                    color: Theme.textPrimary
                    font.family: Theme.font
                    font.pixelSize: 32
                    font.weight: Font.Bold
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    height: 22
                    width: stateLbl.implicitWidth + 16
                    radius: 11
                    color: Theme.surface

                    Text {
                        id: stateLbl
                        anchors.centerIn: parent
                        text: popup.stateText
                        color: popup.waterColor
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 3
                        font.weight: Font.DemiBold
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: popup.timeText !== ""
                    text: popup.timeText + (popup.charging ? " to full" : " left")
                    color: Theme.textMuted
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 3
                }

                Item { Layout.fillHeight: true }
            }
        }
    }
}
