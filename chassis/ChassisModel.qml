import QtQuick
import hari.starkhud.chassis 1.0

// Modular 3D Chassis Dispatcher — automatically picks the matching 3D hardware wireframe
// ("gaming", "ultrabook", "desktop") from HardwareProfile, or honors user override from Settings.
Item {
    id: root
    required property var telemetry
    required property var audio
    required property var hardware
    property string modelOverride: "auto"

    width: 264
    height: 264

    readonly property string activeProfile: {
        if (modelOverride && modelOverride !== "auto") return modelOverride
        return hardware && hardware.autoChassisProfile ? hardware.autoChassisProfile : "ultrabook"
    }

    GamingLaptop3D {
        anchors.fill: parent
        visible: root.activeProfile === "gaming"
        telemetry: root.telemetry
        audio: root.audio
        hardware: root.hardware
    }

    Ultrabook3D {
        anchors.fill: parent
        visible: root.activeProfile === "ultrabook"
        telemetry: root.telemetry
        audio: root.audio
        hardware: root.hardware
    }

    DesktopTower3D {
        anchors.fill: parent
        visible: root.activeProfile === "desktop"
        telemetry: root.telemetry
        audio: root.audio
        hardware: root.hardware
    }
}
