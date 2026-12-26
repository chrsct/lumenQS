import Quickshell 0.1
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: popup

    visible: ShellState.perfOpen || cardContainer.opacity > 0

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

    MouseArea {
        anchors.fill: parent
        enabled: ShellState.perfOpen
        onClicked: ShellState.closeAllPopups()
    }

    Item {
        id: cardContainer
        width: card.width + popup.radius * 2
        height: ShellState.perfOpen ? card.height : 0
        clip: true
        x: Math.round(popup.anchorX > 0
            ? Math.max(8, Math.min(parent.width - width - 8, popup.anchorX - width / 2))
            : Math.max(8, parent.width - width - Math.max(0, Config.sideMargin - popup.radius)))
        anchors.top: parent.top
        opacity: ShellState.perfOpen ? 1.0 : 0.0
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
            width: 240
            height: 152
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

            ColumnLayout {
                anchors {
                    fill: parent
                    margins: 14
                }
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8

                    Repeater {
                        model: [
                            { icon: "󰻠", label: "CPU", val: popup.cpuNow },
                            { icon: "󰍛", label: "RAM", val: popup.ramNow },
                            { icon: "󰢮", label: "GPU", val: popup.gpuNow }
                        ]

                        Rectangle {
                            required property var modelData
                            property color barCol: modelData.val > 85 ? "#F38BA8" : Theme.accent
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 14
                            color: Theme.surface
                            clip: true

                            Rectangle {
                                anchors {
                                    bottom: parent.bottom
                                    left: parent.left
                                    right: parent.right
                                    margins: 8
                                }
                                height: 4
                                radius: 2
                                color: Theme.surfaceHigh

                                Rectangle {
                                    width: parent.width * Math.max(0, Math.min(1, modelData.val / 100.0))
                                    height: parent.height
                                    radius: 2
                                    color: parent.parent.barCol
                                    Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
                                }
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.icon
                                    color: parent.parent.barCol
                                    font.family: Theme.iconFont
                                    font.pixelSize: Theme.fontSize + 2
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.val + "%"
                                    color: Theme.textPrimary
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize
                                    font.weight: Font.Bold
                                    font.features: ({ "tnum": 1 })
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.label
                                    color: Theme.textMuted
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 3
                                    font.weight: Font.DemiBold
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    visible: popup.uptimeText !== ""
                    Layout.alignment: Qt.AlignHCenter
                    height: 20
                    width: upLbl.implicitWidth + 16
                    radius: 10
                    color: Theme.surface

                    Text {
                        id: upLbl
                        anchors.centerIn: parent
                        text: "Up " + popup.uptimeText
                        color: Theme.textMuted
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 3
                        font.weight: Font.Medium
                    }
                }
            }
        }
    }
}
