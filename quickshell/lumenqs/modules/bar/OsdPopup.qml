import Quickshell 0.1
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: osd

    property bool open: false
    property string mode: "volume"
    property real value: 0.5
    property bool muted: false

    function showVolume() {
        osd.mode = "volume"
        volProc.running = true
        osd.open = true
        hideTimer.restart()
    }

    function showBrightness() {
        osd.mode = "brightness"
        brightProc.running = true
        osd.open = true
        hideTimer.restart()
    }

    visible: osd.open || cardContainer.opacity > 0

    anchors {
        bottom: true
        left: true
        right: true
    }

    margins {
        bottom: 8
    }

    implicitHeight: 90
    color: "transparent"
    mask: Region {}

    WlrLayershell.namespace: "lumenqs-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 18)

    Timer {
        id: hideTimer
        interval: 1800
        repeat: false
        onTriggered: osd.open = false
    }

    Process {
        id: volProc
        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@"]
        stdout: SplitParser {
            onRead: function(line) {
                var s = line.trim()
                osd.muted = s.indexOf("MUTED") !== -1
                var m = s.match(/([0-9]+\.[0-9]+)/)
                if (m) osd.value = Math.max(0, Math.min(1, parseFloat(m[1])))
            }
        }
    }

    Process {
        id: brightProc
        command: ["sh", "-c", "brightnessctl -m | awk -F, '{gsub(\"%\",\"\",$4); print $4/100}'"]
        stdout: SplitParser {
            onRead: function(line) {
                var v = parseFloat(line.trim())
                if (!isNaN(v)) {
                    osd.muted = false
                    osd.value = Math.max(0, Math.min(1, v))
                }
            }
        }
    }

    Item {
        id: cardContainer
        width: card.width + osd.radius * 2
        height: osd.open ? card.height : 0
        clip: true
        anchors {
            bottom: parent.bottom
            horizontalCenter: parent.horizontalCenter
        }
        opacity: osd.open ? 1.0 : 0.0
        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        Canvas {
            id: leftEar
            width: osd.radius
            height: osd.radius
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
            id: rightEar
            width: osd.radius
            height: osd.radius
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
            width: 260
            height: 50
            anchors {
                bottom: parent.bottom
                horizontalCenter: parent.horizontalCenter
            }
            topLeftRadius: osd.radius
            topRightRadius: osd.radius
            bottomLeftRadius: 0
            bottomRightRadius: 0
            color: Theme.frameBg

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 16
                    rightMargin: 16
                }
                spacing: 12

                Text {
                    text: osd.mode === "brightness" ? "󰃠" : (osd.muted || osd.value <= 0.01 ? "󰝟" : "󰕾")
                    color: osd.muted ? Theme.textMuted : Theme.accent
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.fontSize + 4
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 10
                    radius: 5
                    color: Theme.surface
                    clip: true

                    Rectangle {
                        width: osd.muted ? 0 : (parent.width * osd.value)
                        height: parent.height
                        radius: 5
                        color: Theme.accent
                        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                    }
                }

                Text {
                    text: osd.muted ? "Mute" : (Math.round(osd.value * 100) + "%")
                    color: Theme.textPrimary
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignRight
                    Layout.preferredWidth: 38
                }
            }
        }
    }
}
