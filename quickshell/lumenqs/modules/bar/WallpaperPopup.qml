import Quickshell 0.1
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: popup

    visible: ShellState.wallpaperOpen || cardContainer.opacity > 0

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

    WlrLayershell.namespace: "lumenqs-wallpaper"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.wallpaperOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    Shortcut { sequence: "Escape"; enabled: ShellState.wallpaperOpen; onActivated: ShellState.wallpaperOpen = false }

    readonly property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 18)
    readonly property string wallDir: Quickshell.env("HOME") + "/Pictures/wallpaper"
    property var wallpapers: []

    Process {
        id: listProc
        command: ["find", popup.wallDir, "-maxdepth", "1", "-type", "f", "(", "-iname", "*.png", "-o", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.webp", ")", "-printf", "%f\n"]
        stdout: SplitParser {
            onRead: function(line) {
                var f = line.trim()
                if (f !== "") {
                    var arr = popup.wallpapers.slice()
                    arr.push(f)
                    popup.wallpapers = arr
                }
            }
        }
        onStarted: popup.wallpapers = []
    }

    Connections {
        target: ShellState
        function onWallpaperOpenChanged() {
            if (ShellState.wallpaperOpen) {
                ShellState.mediaOpen = false
                ShellState.batteryOpen = false
                ShellState.perfOpen = false
                ShellState.clockOpen = false
                ShellState.notifOpen = false
                ShellState.settingsOpen = false
                ShellState.wifiOpen = false
                listProc.running = true
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: ShellState.wallpaperOpen
        onClicked: ShellState.closeAllPopups()
    }

    Item {
        id: cardContainer
        width: card.width + popup.radius * 2
        height: ShellState.wallpaperOpen ? card.height : 0
        clip: true
        anchors {
            top: parent.top
            horizontalCenter: parent.horizontalCenter
        }
        opacity: ShellState.wallpaperOpen ? 1.0 : 0.0
        Behavior on height { NumberAnimation { duration: 320; easing.type: Easing.OutQuint } }
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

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

        Rectangle {
            id: card
            width: 860
            height: 240
            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
            }
            topLeftRadius: 0
            topRightRadius: 0
            bottomLeftRadius: popup.radius
            bottomRightRadius: popup.radius
            color: Theme.frameBg
            focus: ShellState.wallpaperOpen
            Keys.onEscapePressed: ShellState.wallpaperOpen = false

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors {
                    fill: parent
                    margins: 14
                }
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Wallpapers"
                        color: Theme.textPrimary
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        font.weight: Font.DemiBold
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: popup.wallpapers.length + " found"
                        color: Theme.textMuted
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                    }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    orientation: ListView.Horizontal
                    spacing: 10
                    clip: true
                    model: popup.wallpapers

                    delegate: Rectangle {
                        required property string modelData
                        width: 260
                        height: ListView.view.height
                        radius: 16
                        color: Theme.surface
                        clip: true
                        scale: wallMouse.containsMouse ? 0.97 : 1.0
                        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutQuint } }

                        Image {
                            anchors.fill: parent
                            source: "file://" + popup.wallDir + "/" + modelData
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 520
                            sourceSize.height: 360
                            mipmap: true
                            asynchronous: true
                            smooth: true
                        }

                        MouseArea {
                            id: wallMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var fullPath = popup.wallDir + "/" + modelData
                                Quickshell.execDetached(["sh", "-c", "\"$HOME/.config/hypr/wallpaper.sh\" \"$1\"; \"$HOME/.config/quickshell/wallpaper.sh\" \"$1\"", "_", fullPath])
                                ShellState.wallpaperOpen = false
                            }
                        }
                    }
                }
            }
        }
    }
}
