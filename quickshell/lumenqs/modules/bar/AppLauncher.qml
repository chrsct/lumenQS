import Quickshell 0.1
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: popup

    visible: ShellState.launcherOpen || cardContainer.height > 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    WlrLayershell.namespace: "lumenqs-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.launcherOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    Shortcut { sequence: "Escape"; enabled: ShellState.launcherOpen; onActivated: ShellState.launcherOpen = false }

    readonly property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 18)
    property string query: ""
    property int selectedIndex: 0

    property var filteredApps: {
        var all = DesktopEntries.applications.values
        var q = popup.query.trim().toLowerCase()
        var out = []
        for (var i = 0; i < all.length; i++) {
            var a = all[i]
            if (!a || a.noDisplay) continue
            var name = (a.name || "").toLowerCase()
            var comment = (a.comment || "").toLowerCase()
            if (q === "" || name.indexOf(q) !== -1 || comment.indexOf(q) !== -1) {
                out.push(a)
            }
        }
        out.sort(function(x, y) {
            return (x.name || "").localeCompare(y.name || "")
        })
        return out
    }

    onQueryChanged: selectedIndex = 0

    Connections {
        target: ShellState
        function onLauncherOpenChanged() {
            if (ShellState.launcherOpen) {
                popup.query = ""
                popup.selectedIndex = 0
                searchInput.text = ""
                searchInput.forceActiveFocus()
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: ShellState.launcherOpen
        onClicked: ShellState.closeAllPopups()
    }

    Item {
        id: cardContainer
        width: ShellState.launcherOpen ? (card.width + popup.radius) : 0
        height: ShellState.launcherOpen ? (card.height + popup.radius) : 0
        clip: true
        anchors {
            bottom: parent.bottom
            bottomMargin: ShellState.edgeMargin
            left: parent.left
            leftMargin: ShellState.edgeMargin
        }
        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
        Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }

        Canvas {
            id: topEar
            width: popup.radius
            height: popup.radius
            anchors {
                bottom: card.top
                left: card.left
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
                ctx.lineTo(0, r)
                ctx.lineTo(r, r)
                ctx.arc(r, 0, r, Math.PI / 2, Math.PI, false)
                ctx.closePath()
                ctx.fill()
            }
        }

        Canvas {
            id: rightEar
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
            width: 396
            height: 480
            anchors {
                bottom: parent.bottom
                left: parent.left
            }
            topLeftRadius: 0
            topRightRadius: popup.radius + 4
            bottomLeftRadius: 0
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

                Rectangle {
                    Layout.fillWidth: true
                    height: 44
                    radius: 22
                    color: Theme.surface

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 16
                            rightMargin: 14
                        }
                        spacing: 10

                        Text {
                            text: "󰍉"
                            color: Theme.accent
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize + 3
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            color: Theme.textPrimary
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            clip: true
                            onTextChanged: popup.query = text
                            Keys.onEscapePressed: ShellState.launcherOpen = false
                            Keys.onRightPressed: {
                                if (popup.selectedIndex < popup.filteredApps.length - 1) {
                                    popup.selectedIndex++
                                    appGrid.positionViewAtIndex(popup.selectedIndex, GridView.Contain)
                                }
                            }
                            Keys.onLeftPressed: {
                                if (popup.selectedIndex > 0) {
                                    popup.selectedIndex--
                                    appGrid.positionViewAtIndex(popup.selectedIndex, GridView.Contain)
                                }
                            }
                            Keys.onDownPressed: {
                                if (popup.selectedIndex + 4 < popup.filteredApps.length) {
                                    popup.selectedIndex += 4
                                    appGrid.positionViewAtIndex(popup.selectedIndex, GridView.Contain)
                                }
                            }
                            Keys.onUpPressed: {
                                if (popup.selectedIndex - 4 >= 0) {
                                    popup.selectedIndex -= 4
                                    appGrid.positionViewAtIndex(popup.selectedIndex, GridView.Contain)
                                }
                            }
                            Keys.onReturnPressed: {
                                if (popup.filteredApps.length > 0) {
                                    var idx = Math.max(0, Math.min(popup.selectedIndex, popup.filteredApps.length - 1))
                                    popup.filteredApps[idx].execute()
                                    ShellState.launcherOpen = false
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Search applications..."
                                color: Theme.textMuted
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                visible: searchInput.text === ""
                            }
                        }

                        Text {
                            visible: searchInput.text !== ""
                            text: "󰅖"
                            color: Theme.textMuted
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.fontSize
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -5
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    searchInput.text = ""
                                    searchInput.forceActiveFocus()
                                }
                            }
                        }
                    }
                }

                GridView {
                    id: appGrid
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    cellWidth: Math.floor(width / 4)
                    cellHeight: 86
                    model: popup.filteredApps

                    delegate: Item {
                        required property var modelData
                        required property int index
                        property bool isSelected: index === popup.selectedIndex
                        width: appGrid.cellWidth
                        height: appGrid.cellHeight

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 4
                            radius: isSelected ? 18 : 12
                            color: isSelected ? Theme.surfaceHigh : (appMouse.containsMouse ? Theme.surface : "transparent")

                            Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
                            Behavior on color { ColorAnimation { duration: 130 } }

                            ColumnLayout {
                                anchors.centerIn: parent
                                width: parent.width - 12
                                spacing: 6

                                Image {
                                    id: appIcon
                                    Layout.alignment: Qt.AlignHCenter
                                    Layout.preferredWidth: 36
                                    Layout.preferredHeight: 36
                                    source: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""
                                    sourceSize.width: 72
                                    sourceSize.height: 72
                                    mipmap: true
                                    smooth: true
                                    visible: status === Image.Ready
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    visible: !appIcon.visible
                                    text: (modelData.name || "?").charAt(0).toUpperCase()
                                    color: Theme.accent
                                    font.family: Theme.font
                                    font.pixelSize: 22
                                    font.weight: Font.Bold
                                }

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData.name || ""
                                    color: isSelected ? Theme.accent : Theme.textPrimary
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 3
                                    font.weight: isSelected ? Font.DemiBold : Font.Normal
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                }
                            }

                            MouseArea {
                                id: appMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: popup.selectedIndex = index
                                onClicked: {
                                    modelData.execute()
                                    ShellState.launcherOpen = false
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
