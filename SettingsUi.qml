import QtQuick
import QtQuick.Layouts
import Nilastia.Config
import qs.components
import qs.components.controls
import qs.modules.nexus.common
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: root

    property var settings
    property string detectedSummary: "Detecting hardware..."

    spacing: Tokens.spacing.medium

    property list<MenuItem> chassisItems: [
        MenuItem { text: "Auto-detect (System)"; value: "auto"; icon: "auto_awesome" },
        MenuItem { text: "Gaming Laptop (3D)"; value: "gaming"; icon: "laptop_chromebook" },
        MenuItem { text: "Ultrabook / Slim (3D)"; value: "ultrabook"; icon: "laptop_mac" },
        MenuItem { text: "Desktop Tower (3D)"; value: "desktop"; icon: "desktop_windows" }
    ]

    property list<MenuItem> themeItems: [
        MenuItem { text: "Iron Man Crimson"; value: "crimson"; icon: "local_fire_department" },
        MenuItem { text: "Arc Reactor Cyan"; value: "cyan"; icon: "bolt" },
        MenuItem { text: "Emerald Stealth"; value: "emerald"; icon: "eco" },
        MenuItem { text: "Stealth Mono"; value: "mono"; icon: "contrast" }
    ]

    Process {
        id: infoProbe
        running: true
        command: ["bash", "-c",
            "V=$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null); " +
            "P=$(cat /sys/class/dmi/id/product_version 2>/dev/null); " +
            "N=$(cat /sys/class/dmi/id/product_name 2>/dev/null); " +
            "F=$(ls /sys/class/hwmon/hwmon*/fan*_input 2>/dev/null | wc -l); " +
            "B=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | wc -l); " +
            "echo \"${V} ${P:-$N}  •  ${F} fan(s)  •  $([ \"$B\" -gt 0 ] && echo Battery || echo AC Only)\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                var clean = text.trim()
                if (clean.length > 0) root.detectedSummary = clean
            }
        }
    }

    // Compact live detected hardware banner
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: infoText.implicitHeight + 18
        radius: 12
        color: Colours.palette.m3surfaceContainerHigh

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 10

            MaterialIcon {
                text: "memory"
                color: Colours.palette.m3primary
            }
            StyledText {
                id: infoText
                Layout.fillWidth: true
                text: "Detected: " + root.detectedSummary
                color: Colours.palette.m3onSurface
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 1

        ToggleRow {
            first: true
            text: "Auto-Standby on Idle"
            subtext: "Show the HUD automatically after the configured idle timeout"
            checked: root.settings ? (root.settings.enableAutoStandby !== undefined ? root.settings.enableAutoStandby : true) : true
            onToggled: if (root.settings) root.settings.enableAutoStandby = checked
        }

        SliderRow {
            label: "Idle Timeout"
            value: root.settings ? (((root.settings.idleTimeoutMinutes || 5) - 1) / 14.0) : (4 / 14.0)
            valueLabel: root.settings ? (Math.round(root.settings.idleTimeoutMinutes || 5) + " min") : "5 min"
            onMoved: v => {
                if (root.settings) root.settings.idleTimeoutMinutes = Math.round(1 + v * 14)
            }
        }

        ToggleRow {
            text: "Pause During Video & Music"
            subtext: "Respect fullscreen inhibitors and active PipeWire / MPRIS media streams"
            checked: root.settings ? (root.settings.pauseDuringMedia !== undefined ? root.settings.pauseDuringMedia : true) : true
            onToggled: if (root.settings) root.settings.pauseDuringMedia = checked
        }

        ToggleRow {
            text: "Lock Screen on Movement"
            subtext: "Open Nilastia's lockscreen when movement or input wakes an idle-opened HUD"
            checked: root.settings ? (root.settings.lockOnWake !== undefined ? root.settings.lockOnWake : true) : true
            onToggled: if (root.settings) root.settings.lockOnWake = checked
        }

        ToggleRow {
            text: "Pin as Desktop Widget"
            subtext: "Keep click-through HUD behind windows continuously"
            checked: root.settings ? (root.settings.widgetMode !== undefined ? root.settings.widgetMode : false) : false
            onToggled: if (root.settings) root.settings.widgetMode = checked
        }

        SelectRow {
            label: "3D Chassis Model"
            subtext: "Auto-detect your machine or pick a 3D wireframe silhouette"
            menuItems: root.chassisItems
            active: {
                var val = (root.settings && root.settings.chassisModel) ? root.settings.chassisModel : "auto"
                for (var i = 0; i < root.chassisItems.length; i++)
                    if (root.chassisItems[i].value === val) return root.chassisItems[i]
                return root.chassisItems[0]
            }
            onSelected: item => { if (root.settings && item) root.settings.chassisModel = item.value }
        }

        SelectRow {
            last: true
            label: "Accent Palette"
            subtext: "Updates HUD glow, meters, waveforms, and 3D chassis live"
            menuItems: root.themeItems
            active: {
                var val = (root.settings && root.settings.accentTheme) ? root.settings.accentTheme : "crimson"
                for (var i = 0; i < root.themeItems.length; i++)
                    if (root.themeItems[i].value === val) return root.themeItems[i]
                return root.themeItems[0]
            }
            onSelected: item => { if (root.settings && item) root.settings.accentTheme = item.value }
        }
    }
}
