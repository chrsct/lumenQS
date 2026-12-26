pragma Singleton
import Quickshell 0.1
import Quickshell.Io
import QtQuick

QtObject {
    id: root

    signal settingsLoaded

    readonly property string path: Quickshell.env("HOME") + "/.config/quickshell/lumenqs/settings.json"
    property var data: {}
    property bool loaded: false

    function get(key, def) {
        return root.data[key] !== undefined ? root.data[key] : def
    }

    function set(key, value) {
        if (root.data === undefined) root.data = {}
        root.data[key] = value
        root.loaded = true
        var json = JSON.stringify(root.data)
        writeProc.command = [
            "sh", "-c",
            "mkdir -p " + Quickshell.env("HOME") + "/.config/quickshell/lumenqs && echo '" + json + "' > " + root.path
        ]
        writeProc.running = true
    }

    property FileView settingsFile: FileView {
        id: settingsFile
        path: root.path
        onLoaded: {
            try {
                root.data = JSON.parse(text())
                root.loaded = true
                root.settingsLoaded()
            } catch (e) {
                root.data = {}
                root.loaded = true
                root.settingsLoaded()
            }
        }
    }

    property Process writeProc: Process {
        id: writeProc
        command: []
    }
}
