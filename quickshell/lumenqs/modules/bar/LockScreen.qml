import Quickshell 0.1
import Quickshell.Wayland
import Quickshell.Services.Pam
import QtQuick
import QtQuick.Layouts
import "../../commons"

PanelWindow {
    id: lockWin

    visible: ShellState.locked || backdrop.opacity > 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    WlrLayershell.namespace: "lumenqs-lock"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: ShellState.locked ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property string errorMsg: ""
    property date now: new Date()

    Timer {
        interval: 1000
        running: ShellState.locked
        repeat: true
        triggeredOnStart: true
        onTriggered: lockWin.now = new Date()
    }

    PamContext {
        id: pam
        user: Quickshell.env("USER") || "user"
        onPamMessage: {
            if (pam.responseRequired) {
                pam.respond(passInput.text)
            }
        }
        onCompleted: function(result) {
            if (result === PamResult.Success) {
                lockWin.errorMsg = ""
                passInput.text = ""
                ShellState.locked = false
            } else {
                lockWin.errorMsg = "Incorrect password"
                passInput.text = ""
                passInput.forceActiveFocus()
            }
        }
    }

    Connections {
        target: ShellState
        function onLockedChanged() {
            if (ShellState.locked) {
                lockWin.errorMsg = ""
                passInput.text = ""
                passInput.forceActiveFocus()
            }
        }
    }

    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Theme.withAlpha(Theme.rawFrameBg, 0.72)
        opacity: ShellState.locked ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 18
            scale: ShellState.locked ? 1.0 : 0.94
            Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutQuint } }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(lockWin.now, ShellState.clockFormat === "24h" ? "HH:mm" : "h:mm AP")
                color: Theme.textPrimary
                font.family: Theme.font
                font.pixelSize: 64
                font.weight: Font.Bold
                font.features: ({ "tnum": 1 })
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(lockWin.now, "dddd, MMMM d")
                color: Theme.textMuted
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 3
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 12
                width: 280
                height: 46
                radius: 23
                color: Theme.surface
                border.width: 1.5
                border.color: lockWin.errorMsg !== "" ? "#F38BA8" : Theme.accent

                RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 16
                        rightMargin: 16
                    }
                    spacing: 10

                    Text {
                        text: "󰌾"
                        color: Theme.accent
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.fontSize + 2
                    }

                    TextInput {
                        id: passInput
                        Layout.fillWidth: true
                        color: Theme.textPrimary
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        echoMode: TextInput.Password
                        clip: true
                        onAccepted: {
                            if (text.length > 0 && !pam.active) {
                                lockWin.errorMsg = ""
                                pam.start()
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Enter password..."
                            color: Theme.textMuted
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            visible: passInput.text === ""
                        }
                    }
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                visible: lockWin.errorMsg !== ""
                text: lockWin.errorMsg
                color: "#F38BA8"
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
                font.weight: Font.DemiBold
            }
        }
    }
}
