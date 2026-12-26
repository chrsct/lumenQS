import Quickshell 0.1
import Quickshell.Wayland
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../commons"

PanelWindow {
    id: popup

    visible: ShellState.mediaOpen || cardContainer.opacity > 0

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

    WlrLayershell.namespace: "lumenqs-media"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.mediaOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    Shortcut { sequence: "Escape"; enabled: ShellState.mediaOpen; onActivated: ShellState.mediaOpen = false }

    readonly property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 18)
    property real anchorX: 0

    property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    property real pos: player ? player.position : 0
    property real len: player ? player.length : 0

    Timer {
        interval: 1000
        running: ShellState.mediaOpen && popup.player !== null && popup.player.isPlaying
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (popup.player) {
                popup.pos = popup.player.position
                popup.len = popup.player.length
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: ShellState.mediaOpen
        onClicked: ShellState.closeAllPopups()
    }

    Item {
        id: cardContainer
        width: card.width + popup.radius * 2
        height: ShellState.mediaOpen ? card.height : 0
        clip: true
        x: Math.round(popup.anchorX > 0
            ? Math.max(8, Math.min(parent.width - width - 8, popup.anchorX - width / 2))
            : Math.round((parent.width - width) / 2))
        anchors.top: parent.top
        opacity: ShellState.mediaOpen ? 1.0 : 0.0
        Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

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
            width: 380
            height: 84
            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
            }
            topLeftRadius: 0
            topRightRadius: 0
            bottomLeftRadius: popup.radius
            bottomRightRadius: popup.radius
            color: Theme.frameBg

            MouseArea {
                anchors.fill: parent
            }

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 14
                    rightMargin: 14
                    topMargin: 10
                    bottomMargin: 12
                }
                spacing: 12

                Item {
                    width: 48
                    height: 48
                    Layout.alignment: Qt.AlignVCenter

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        border.width: 2
                        border.color: popup.player && popup.player.isPlaying ? Theme.accent : Theme.surfaceHigh
                        Behavior on border.color { ColorAnimation { duration: 200 } }
                    }

                    Item {
                        id: disc
                        anchors.fill: parent
                        anchors.margins: 3

                        RotationAnimator on rotation {
                            from: 0
                            to: 360
                            duration: 9000
                            loops: Animation.Infinite
                            running: ShellState.mediaOpen && cardContainer.height === card.height && popup.player !== null && popup.player.isPlaying
                        }

                        Rectangle {
                            id: discMask
                            anchors.fill: parent
                            radius: width / 2
                            visible: false
                            layer.enabled: true
                        }

                        Rectangle {
                            id: discBg
                            anchors.fill: parent
                            radius: width / 2
                            color: Theme.surface
                            visible: !artImg.visible

                            Text {
                                anchors.centerIn: parent
                                text: "󰎆"
                                color: Theme.accent
                                font.family: Theme.iconFont
                                font.pixelSize: 18
                            }
                        }

                        Image {
                            id: artImg
                            anchors.fill: parent
                            source: popup.player && popup.player.trackArtUrl ? popup.player.trackArtUrl : ""
                            fillMode: Image.PreserveAspectCrop
                            visible: false
                            smooth: true
                            layer.enabled: true
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: artImg
                            maskEnabled: true
                            maskSource: discMask
                            visible: artImg.status === Image.Ready
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 10
                            height: 10
                            radius: 5
                            color: Theme.frameBg
                            border.width: 1
                            border.color: Theme.surfaceHigh
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 4

                    Text {
                        Layout.fillWidth: true
                        text: popup.player ? (popup.player.trackTitle || "Unknown Track") : "Nothing Playing"
                        color: Theme.textPrimary
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: popup.player !== null && (popup.player.trackArtist || "") !== ""
                        text: popup.player ? (popup.player.trackArtist || "") : ""
                        color: Theme.textMuted
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        height: 4
                        radius: 2
                        color: Theme.surface
                        visible: popup.player !== null && popup.len > 0

                        Rectangle {
                            width: popup.len > 0 ? Math.max(0, Math.min(parent.width, parent.width * (popup.pos / popup.len))) : 0
                            height: parent.height
                            radius: 2
                            color: Theme.accent

                            Behavior on width {
                                NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -5
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(mouse) {
                                if (popup.player && popup.player.canSeek && popup.len > 0) {
                                    var ratio = Math.max(0, Math.min(1, mouse.x / width))
                                    popup.player.position = ratio * popup.len
                                    popup.pos = ratio * popup.len
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    spacing: 8
                    Layout.alignment: Qt.AlignVCenter

                    Text {
                        text: "󰒮"
                        color: popup.player && popup.player.canGoPrevious ? Theme.textPrimary : Theme.textMuted
                        font.family: Theme.iconFont
                        font.pixelSize: 16
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -5
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (popup.player) popup.player.previous()
                        }
                    }

                    Rectangle {
                        width: 34
                        height: 34
                        radius: popup.player && popup.player.isPlaying ? 10 : 17
                        color: Theme.accent

                        Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }

                        Text {
                            anchors.centerIn: parent
                            text: popup.player && popup.player.isPlaying ? "󰏤" : "󰐊"
                            color: Theme.frameBg
                            font.family: Theme.iconFont
                            font.pixelSize: 16
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (popup.player) popup.player.togglePlaying()
                        }
                    }

                    Text {
                        text: "󰒭"
                        color: popup.player && popup.player.canGoNext ? Theme.textPrimary : Theme.textMuted
                        font.family: Theme.iconFont
                        font.pixelSize: 16
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -5
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (popup.player) popup.player.next()
                        }
                    }
                }
            }
        }
    }
}
