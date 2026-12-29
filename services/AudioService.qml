import QtQuick
import Quickshell
import Quickshell.Io

// Universal cava audio visualizer service (zero fake/demo/heartbeat waveforms!)
// Resolves cava.conf dynamically from the plugin's own directory so any installer works cleanly.
Item {
    id: root
    property bool active: true
    property string pluginDir: ""

    property int barCount: 48
    property var bars: {
        var a = []
        for (var i = 0; i < 48; i++) a.push(0.0)
        return a
    }
    property real peak: 0.0
    property real bass: 0.0
    property real mid: 0.0
    property real treble: 0.0
    property bool hasAudio: false
    property bool cavaAvailable: true

    signal audioUpdated()

    function resetAudio() {
        var zeros = []
        for (var i = 0; i < root.barCount; i++) zeros.push(0.0)
        root.bars = zeros
        root.peak = 0.0
        root.bass = 0.0
        root.mid = 0.0
        root.treble = 0.0
        root.hasAudio = false
        audioUpdated()
    }

    readonly property string cavaConfPath: {
        var base = pluginDir && pluginDir.length > 0
                 ? pluginDir
                 : Qt.resolvedUrl("..").toString().replace(/^file:\/\//, "")
        return base.replace(/\/$/, "") + "/cava.conf"
    }

    onActiveChanged: {
        if (!active) {
            resetAudio()
        }
    }

    Process {
        id: cavaProc
        command: ["cava", "-p", root.cavaConfPath]
        running: root.active && root.cavaAvailable && root.cavaConfPath.length > 0
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: function(line) {
                if (!root.active) return
                var raw = line.trim()
                if (raw.length === 0) return
                var parts = raw.split(";")
                var next = []
                var mx = 0, bSum = 0, mSum = 0, tSum = 0
                var count = Math.min(root.barCount, parts.length)
                for (var i = 0; i < root.barCount; i++) {
                    var parsed = i < count ? parseInt(parts[i]) : 0
                    var v = isNaN(parsed) ? 0.0 : parsed / 1000.0
                    v = Math.max(0.0, Math.min(1.0, v))
                    next.push(v)
                    if (v > mx) mx = v
                    if (i < 12) bSum += v
                    else if (i < 30) mSum += v
                    else tSum += v
                }
                if (mx > 0.005) {
                    root.hasAudio = true
                    root.bars = next
                    root.bass = root.bass * 0.55 + (bSum / 12.0) * 0.45
                    root.mid  = root.mid  * 0.55 + (mSum / 18.0) * 0.45
                    root.treble = root.treble * 0.55 + (tSum / 18.0) * 0.45
                    root.peak = root.peak * 0.65 + mx * 0.35
                    root.audioUpdated()
                } else {
                    if (root.hasAudio || root.peak > 0.0) {
                        root.resetAudio()
                    }
                }
            }
        }
        onExited: function(exitCode) {
            if (root.active) {
                root.resetAudio()
                // If cava is missing (127), stop retrying endlessly
                if (exitCode === 127) {
                    root.cavaAvailable = false
                } else {
                    restartTimer.restart()
                }
            }
        }
    }

    Timer {
        id: restartTimer
        interval: 2000
        onTriggered: {
            if (root.active && root.cavaAvailable && !cavaProc.running) {
                cavaProc.running = true
            }
        }
    }
}
