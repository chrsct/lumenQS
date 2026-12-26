import Quickshell 0.1
import Quickshell.Wayland
import QtQuick
import "../../commons"

PanelWindow {
    id: frame

    WlrLayershell.namespace: "lumenqs-frame"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusiveZone: -1

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    mask: Region {}

    property real radius: (Config.cornerRadius !== undefined ? Config.cornerRadius : 18)
    property real borderThickness: 8

    Item {
        anchors.fill: parent

        Rectangle {
            anchors {
                top: parent.top
                topMargin: Theme.barHeight
                bottom: parent.bottom
                bottomMargin: frame.borderThickness
                left: parent.left
            }
            width: frame.borderThickness
            color: Theme.frameBg
        }

        Rectangle {
            anchors {
                top: parent.top
                topMargin: Theme.barHeight
                bottom: parent.bottom
                bottomMargin: frame.borderThickness
                right: parent.right
            }
            width: frame.borderThickness
            color: Theme.frameBg
        }

        Rectangle {
            anchors {
                bottom: parent.bottom
                left: parent.left
                right: parent.right
            }
            height: frame.borderThickness
            color: Theme.frameBg
        }

        Canvas {
            anchors {
                top: parent.top
                topMargin: Theme.barHeight
                left: parent.left
                leftMargin: frame.borderThickness
            }
            width: frame.radius
            height: frame.radius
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
            anchors {
                top: parent.top
                topMargin: Theme.barHeight
                right: parent.right
                rightMargin: frame.borderThickness
            }
            width: frame.radius
            height: frame.radius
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
                ctx.arc(0, r, r, -Math.PI / 2, 0, false)
                ctx.closePath()
                ctx.fill()
            }
        }

        Canvas {
            anchors {
                bottom: parent.bottom
                bottomMargin: frame.borderThickness
                left: parent.left
                leftMargin: frame.borderThickness
            }
            width: frame.radius
            height: frame.radius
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
                ctx.arc(r, 0, r, Math.PI / 2, Math.PI, false)
                ctx.closePath()
                ctx.fill()
            }
        }

        Canvas {
            anchors {
                bottom: parent.bottom
                bottomMargin: frame.borderThickness
                right: parent.right
                rightMargin: frame.borderThickness
            }
            width: frame.radius
            height: frame.radius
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
                ctx.arc(0, 0, r, Math.PI / 2, 0, true)
                ctx.closePath()
                ctx.fill()
            }
        }
    }
}
