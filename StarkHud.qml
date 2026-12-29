import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import hari.starkhud.theme 1.0
import hari.starkhud.services 1.0
import hari.starkhud.components 1.0

// Nilastia plugin entry point for Stark HUD.
// Fully universal: auto-detects any user's laptop/desktop model, sensors, fans, battery, dGPU, and network.
Scope {
    id: root

    property var entryPoint: null
    property string pluginDir: (entryPoint && entryPoint.plugin && entryPoint.plugin.dir)
                               ? entryPoint.plugin.dir
                               : Qt.resolvedUrl(".").toString().replace(/^file:\/\//, "")
    property var settings: null

    // Reactive settings bindings
    readonly property bool enableAutoStandby: (settings && settings.enableAutoStandby !== undefined) ? settings.enableAutoStandby : true
    readonly property int idleTimeoutSec: Math.max(60, Math.round((settings && settings.idleTimeoutMinutes ? settings.idleTimeoutMinutes : 5) * 60))
    readonly property bool pauseDuringMedia: (settings && settings.pauseDuringMedia !== undefined) ? settings.pauseDuringMedia : true
    readonly property bool lockOnWake: (settings && settings.lockOnWake !== undefined) ? settings.lockOnWake : true
    readonly property bool isWidget: (settings && settings.widgetMode !== undefined) ? settings.widgetMode : false
    readonly property string chassisOverride: (settings && settings.chassisModel) ? settings.chassisModel : "auto"
    readonly property string accentTheme: (settings && settings.accentTheme) ? settings.accentTheme : "crimson"

    onAccentThemeChanged: HudTheme.activePalette = accentTheme
    Component.onCompleted: HudTheme.activePalette = accentTheme

    property bool hudShown: false
    property bool openedByIdle: false
    property bool lockDispatched: false

    readonly property bool effectivelyShown: isWidget || hudShown

    function openManual(): void {
        root.openedByIdle = false
        root.lockDispatched = false
        root.hudShown = true
    }

    function openFromIdle(): void {
        root.openedByIdle = true
        root.lockDispatched = false
        root.hudShown = true
    }

    function closeHud(): void {
        root.openedByIdle = false
        root.hudShown = false
    }

    function lockAndHide(): void {
        if (root.lockDispatched) return
        root.lockDispatched = true
        root.openedByIdle = false
        root.hudShown = false
        if (root.lockOnWake) {
            Quickshell.execDetached(["quickshell", "-c", "niri-nilastia-shell", "ipc", "call", "lock", "lock"])
        }
    }

    // Native Nilastia IPC: `quickshell -c niri-nilastia-shell ipc call starkhud {open|close|toggle}`
    IpcHandler {
        target: "starkhud"
        function open(): void { root.openManual() }
        function close(): void { root.closeHud() }
        function toggle(): void {
            if (root.hudShown) root.closeHud()
            else root.openManual()
        }
    }

    HardwareProfile {
        id: hardwareSvc
    }

    TelemetryService {
        id: telemetrySvc
        active: root.effectivelyShown
        hardware: hardwareSvc
    }

    AudioService {
        id: audioSvc
        active: root.effectivelyShown
        pluginDir: root.pluginDir
    }

    // One-shot media check run ONLY when idle triggers (zero continuous background polling)
    Process {
        id: mediaInhibitCheck
        command: ["bash", "-c",
            "if playerctl -a status 2>/dev/null | grep -qx 'Playing'; then echo BUSY; " +
            "elif pactl list sink-inputs 2>/dev/null | grep -q 'Corked: no'; then echo BUSY; " +
            "else echo FREE; fi"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                if (!root.enableAutoStandby || root.isWidget || !idleMon.isIdle || root.hudShown) return
                if (line.trim() === "FREE") root.openFromIdle()
            }
        }
    }

    Timer {
        id: mediaRecheckTimer
        interval: 30000
        running: root.enableAutoStandby && root.pauseDuringMedia && !root.isWidget && idleMon.isIdle && !root.hudShown
        repeat: true
        onTriggered: if (!mediaInhibitCheck.running) mediaInhibitCheck.running = true
    }

    IdleMonitor {
        id: idleMon
        enabled: root.enableAutoStandby && !root.isWidget
        timeout: root.idleTimeoutSec
        respectInhibitors: root.pauseDuringMedia

        onIsIdleChanged: {
            if (!root.enableAutoStandby || root.isWidget) return
            if (isIdle) {
                root.lockDispatched = false
                if (!root.hudShown) {
                    if (root.pauseDuringMedia) {
                        if (!mediaInhibitCheck.running) mediaInhibitCheck.running = true
                    } else {
                        root.openFromIdle()
                    }
                }
            } else {
                if (root.hudShown && root.openedByIdle) root.lockAndHide()
            }
        }
    }

    Variants {
        model: root.effectivelyShown ? Quickshell.screens : []

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            color: root.isWidget ? "transparent" : "#08090a"
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }

            WlrLayershell.namespace: root.isWidget ? "starkhud-widget" : "starkhud-standby"
            WlrLayershell.layer: root.isWidget ? WlrLayer.Background : WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.isWidget ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive

            mask: root.isWidget ? emptyRegion : null
            Region { id: emptyRegion }

            property real hudOpacity: 0.0
            property real startMouseX: -1
            property real startMouseY: -1
            property bool wakeArmed: false

            Component.onCompleted: {
                hudOpacity = 1.0
                if (!root.isWidget) keySink.forceActiveFocus()
                armTimer.restart()
            }

            Timer { id: armTimer; interval: 250; onTriggered: win.wakeArmed = true }

            Item {
                anchors.fill: parent
                opacity: win.hudOpacity
                Behavior on opacity { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    color: root.isWidget ? "#00000000" : HudTheme.bgDeep
                }

                Item {
                    anchors.centerIn: parent
                    width: HudTheme.designW
                    height: HudTheme.designH
                    scale: Math.min(parent.width / HudTheme.designW, parent.height / HudTheme.designH)

                    BackgroundGrid { visible: !root.isWidget }

                    HudRightStack {
                        telemetry: telemetrySvc
                        hardware: hardwareSvc
                    }

                    HudLeftWing {
                        telemetry: telemetrySvc
                        audio: audioSvc
                        hardware: hardwareSvc
                        chassisOverride: root.chassisOverride
                    }

                    HudFlightMode {
                        telemetry: telemetrySvc
                        hardware: hardwareSvc
                    }

                    HudLowerRightWing {
                        telemetry: telemetrySvc
                    }

                    HudCenterCore {
                        telemetry: telemetrySvc
                        audio: audioSvc
                        hardware: hardwareSvc
                    }

                    HudRadar {
                        telemetry: telemetrySvc
                        audio: audioSvc
                    }

                    Row {
                        visible: !root.isWidget
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.rightMargin: 28
                        anchors.bottomMargin: 22
                        spacing: 16
                        opacity: 0.34

                        Text {
                            text: (root.openedByIdle && root.lockOnWake) ? "[ANY INPUT] LOCK" : "[ESC] CLOSE"
                            color: HudTheme.silver
                            font.family: HudTheme.fontMono
                            font.pixelSize: 10
                            font.bold: true
                        }
                    }

                    Text {
                        visible: !root.isWidget
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 28
                        anchors.bottomMargin: 22
                        text: {
                            var dev = (hardwareSvc.displayName && hardwareSvc.displayName.length > 0)
                                    ? hardwareSvc.displayName.toUpperCase() : "SYSTEM"
                            var minLbl = Math.round(root.idleTimeoutSec / 60) + "M"
                            return root.enableAutoStandby ? (dev + " // AUTO-STANDBY (" + minLbl + ")") : (dev + " // STARK HUD")
                        }
                        color: HudTheme.silver
                        opacity: 0.24
                        font.family: HudTheme.fontMono
                        font.pixelSize: 10
                        font.letterSpacing: 1.4
                    }
                }

                Item {
                    id: keySink
                    anchors.fill: parent
                    focus: !root.isWidget
                    enabled: !root.isWidget

                    Keys.onPressed: function(event) {
                        if (root.openedByIdle) {
                            root.lockAndHide()
                            event.accepted = true
                        } else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Q || event.key === Qt.Key_Space) {
                            win.closeSmooth()
                            event.accepted = true
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: root.openedByIdle
                        onClicked: { if (root.openedByIdle) root.lockAndHide() }
                        onDoubleClicked: { if (root.openedByIdle) root.lockAndHide(); else win.closeSmooth() }
                        onPositionChanged: function(mouse) {
                            if (!root.openedByIdle || !win.wakeArmed) return
                            if (win.startMouseX < 0) { win.startMouseX = mouse.x; win.startMouseY = mouse.y; return }
                            var dx = mouse.x - win.startMouseX, dy = mouse.y - win.startMouseY
                            if (dx * dx + dy * dy > 144) root.lockAndHide()
                        }
                    }
                }
            }

            function closeSmooth() {
                hudOpacity = 0.0
                closeTimer.restart()
            }

            Timer {
                id: closeTimer
                interval: 260
                onTriggered: root.closeHud()
            }
        }
    }
}
