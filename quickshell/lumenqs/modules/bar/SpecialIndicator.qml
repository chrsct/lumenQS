import Quickshell 0.1
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: indicator

    property string rawSpecialName: ""

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activespecial" || event.name === "activespecialv2") {
                var parts = String(event.data || "").split(",")
                if (event.name === "activespecialv2") {
                    indicator.rawSpecialName = parts.length >= 2 ? parts[1].trim() : ""
                } else {
                    indicator.rawSpecialName = parts.length >= 1 ? parts[0].trim() : ""
                }
            }
        }
    }

    property bool inSpecial: rawSpecialName !== ""

    property bool isEmpty: {
        if (!inSpecial) return false
        var list = Hyprland.toplevels.values
        for (var i = 0; i < list.length; i++) {
            var t = list[i]
            if (t && t.workspace && String(t.workspace.name || "") === rawSpecialName) {
                return false
            }
        }
        return true
    }

    property bool showOverlay: inSpecial && isEmpty

    visible: showOverlay || backdrop.opacity > 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    margins {
        top: Theme.barHeight
        bottom: 8
        left: 8
        right: 8
    }

    color: "transparent"
    mask: Region {}

    WlrLayershell.namespace: "lumenqs-special"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusiveZone: -1

    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: ShellState.lightMode ? Qt.rgba(0, 0, 0, 0.38) : Qt.rgba(0, 0, 0, 0.52)
        opacity: indicator.showOverlay ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 340; easing.type: Easing.OutQuint } }

        Image {
            anchors {
                top: parent.top
                left: parent.left
                topMargin: 28
                leftMargin: 32
            }
            height: 140
            width: 56
            source: Qt.resolvedUrl("../../assets/lumenqs-logo.png")
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            opacity: indicator.showOverlay ? 0.85 : 0.0
            Behavior on opacity { NumberAnimation { duration: 340; easing.type: Easing.OutQuint } }
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 10
            opacity: indicator.showOverlay ? 1.0 : 0.0
            scale: indicator.showOverlay ? 1.0 : 0.88
            transform: Translate {
                y: indicator.showOverlay ? 0 : 18
                Behavior on y { NumberAnimation { duration: 380; easing.type: Easing.OutQuint } }
            }
            Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
            Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutQuint } }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Special Workspace"
                color: "#FFFFFF"
                font.family: Theme.font
                font.pixelSize: 22
                font.weight: Font.DemiBold
                opacity: 0.92
            }
        }
    }

    Repeater {
        model: [
            { top: true, left: true },
            { top: true, left: false },
            { top: false, left: true },
            { top: false, left: false }
        ]
        Canvas {
            required property var modelData
            width: 20
            height: 20
            anchors.top: modelData.top ? parent.top : undefined
            anchors.bottom: !modelData.top ? parent.bottom : undefined
            anchors.left: modelData.left ? parent.left : undefined
            anchors.right: !modelData.left ? parent.right : undefined
            property color fillCol: Theme.frameBg
            onFillColChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                var r = width
                ctx.fillStyle = fillCol
                ctx.beginPath()
                if (modelData.top && modelData.left) {
                    ctx.moveTo(0, 0); ctx.lineTo(r, 0); ctx.arc(r, r, r, -Math.PI / 2, Math.PI, true); ctx.closePath()
                } else if (modelData.top && !modelData.left) {
                    ctx.moveTo(r, 0); ctx.lineTo(0, 0); ctx.arc(0, r, r, -Math.PI / 2, 0, false); ctx.closePath()
                } else if (!modelData.top && modelData.left) {
                    ctx.moveTo(0, r); ctx.lineTo(r, r); ctx.arc(r, 0, r, Math.PI / 2, Math.PI, false); ctx.closePath()
                } else {
                    ctx.moveTo(r, r); ctx.lineTo(0, r); ctx.arc(0, 0, r, Math.PI / 2, 0, true); ctx.closePath()
                }
                ctx.fill()
            }
        }
    }
}
