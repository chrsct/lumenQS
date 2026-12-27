import Quickshell 0.1
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: trayWin

    visible: ShellState.trayMenuOpen || cardContainer.height > 0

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

    WlrLayershell.namespace: "lumenqs-traymenu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.trayMenuOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    Shortcut {
        sequence: "Escape"
        enabled: ShellState.trayMenuOpen
        onActivated: ShellState.trayMenuOpen = false
    }

    property var menuStack: []
    property var activeMenu: menuStack.length > 0 ? menuStack[menuStack.length - 1] : ShellState.trayMenuHandle
    readonly property real radius: 18

    Connections {
        target: ShellState
        function onTrayMenuOpenChanged() {
            if (!ShellState.trayMenuOpen) {
                trayWin.menuStack = []
            }
        }
        function onTrayMenuHandleChanged() {
            trayWin.menuStack = []
        }
    }

    QsMenuOpener {
        id: opener
        menu: trayWin.activeMenu
    }

    MouseArea {
        anchors.fill: parent
        enabled: ShellState.trayMenuOpen
        onClicked: ShellState.trayMenuOpen = false
    }

    Item {
        id: cardContainer
        width: card.width + trayWin.radius * 2
        height: ShellState.trayMenuOpen ? card.height : 0
        clip: true
        x: Math.round(Math.max(8, Math.min(parent.width - width - 8, ShellState.trayMenuX - width / 2)))
        y: 0

        Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }

        Canvas {
            id: leftEar
            width: trayWin.radius
            height: trayWin.radius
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
            width: trayWin.radius
            height: trayWin.radius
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
                ctx.moveTo(r, 0)
                ctx.lineTo(0, 0)
                ctx.lineTo(0, r)
                ctx.arc(r, r, r, Math.PI, -Math.PI / 2, false)
                ctx.closePath()
                ctx.fill()
            }
        }

        Rectangle {
            id: card
            width: 230
            height: Math.min(420, Math.max(60, menuCol.implicitHeight + 24))
            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
            }
            color: Theme.frameBg
            topLeftRadius: 0
            topRightRadius: 0
            bottomLeftRadius: trayWin.radius
            bottomRightRadius: trayWin.radius

            Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }

            MouseArea {
                anchors.fill: parent
            }

            Flickable {
                anchors {
                    fill: parent
                    margins: 12
                }
                contentWidth: width
                contentHeight: menuCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: menuCol
                    width: parent.width
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 4
                        spacing: 6

                        Rectangle {
                            visible: trayWin.menuStack.length > 0
                            width: 24
                            height: 24
                            radius: 12
                            color: backMouse.containsMouse ? Theme.surfaceHigh : Theme.surface
                            Text {
                                anchors.centerIn: parent
                                text: "󰅁"
                                color: Theme.textPrimary
                                font.family: Theme.iconFont
                                font.pixelSize: 13
                            }
                            MouseArea {
                                id: backMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    var next = trayWin.menuStack.slice(0, -1)
                                    trayWin.menuStack = next
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: ShellState.trayMenuTitle || "Tray"
                            color: Theme.textMuted
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                    }

                    Repeater {
                        model: opener.children

                        Item {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: modelData.isSeparator ? 9 : 32

                            Rectangle {
                                visible: modelData.isSeparator
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 1
                                color: Theme.surfaceHigh
                            }

                            Rectangle {
                                visible: !modelData.isSeparator
                                anchors.fill: parent
                                radius: 10
                                color: (itemMouse.containsMouse && modelData.enabled) ? Theme.surfaceHigh : "transparent"
                                Behavior on color { ColorAnimation { duration: 100 } }

                                RowLayout {
                                    anchors {
                                        fill: parent
                                        leftMargin: 10
                                        rightMargin: 10
                                    }
                                    spacing: 8

                                    Image {
                                        visible: String(modelData.icon || "") !== ""
                                        source: modelData.icon || ""
                                        Layout.preferredWidth: 15
                                        Layout.preferredHeight: 15
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: String(modelData.text || "").replace(/&/g, "")
                                        color: modelData.enabled ? Theme.textPrimary : Theme.textMuted
                                        opacity: modelData.enabled ? 1.0 : 0.5
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 1
                                        font.weight: Font.Medium
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: modelData.hasChildren
                                        text: "󰅂"
                                        color: Theme.textMuted
                                        font.family: Theme.iconFont
                                        font.pixelSize: 13
                                    }
                                }

                                MouseArea {
                                    id: itemMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: modelData.enabled
                                    cursorShape: modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: {
                                        if (modelData.hasChildren) {
                                            var next = trayWin.menuStack.slice()
                                            next.push(modelData)
                                            trayWin.menuStack = next
                                        } else {
                                            modelData.triggered()
                                            ShellState.trayMenuOpen = false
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
