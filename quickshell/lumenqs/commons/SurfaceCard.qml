import QtQuick

Rectangle {
    id: root

    property int paddingX: 12
    property bool elevated: false

    color: elevated ? (Theme.surfaceHigh || "#242430") : (Theme.surface || "#1c1c24")
    radius: Theme.pillRadius !== undefined ? Theme.pillRadius : 10
    border.width: 0
    implicitHeight: Theme.pillHeight !== undefined ? Theme.pillHeight : 32

    Behavior on color {
        ColorAnimation { duration: 180 }
    }
}