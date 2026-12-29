import Nilastia.Plugins
import QtQuick

SettingsObject {
    property bool enableAutoStandby: true
    property int idleTimeoutMinutes: 5
    property bool pauseDuringMedia: true
    property bool lockOnWake: true
    property bool widgetMode: false
    property string chassisModel: "auto"
    property string accentTheme: "crimson"

    SettingMeta on enableAutoStandby {
        label: "Auto-Standby on Idle"
        description: "Automatically show Stark HUD after the idle timeout"
        inputType: SettingMeta.Switch
    }

    SettingMeta on idleTimeoutMinutes {
        label: "Idle Timeout (Minutes)"
        description: "Minutes of inactivity before Stark HUD appears"
        inputType: SettingMeta.Slider
        min: 1
        max: 15
        step: 1
    }

    SettingMeta on pauseDuringMedia {
        label: "Pause During Video & Music"
        description: "Do not open the HUD while fullscreen video, apps, or audio streams are active"
        inputType: SettingMeta.Switch
    }

    SettingMeta on lockOnWake {
        label: "Lock Screen on Movement"
        description: "Trigger Nilastia's lockscreen when movement or input wakes an idle-opened HUD"
        inputType: SettingMeta.Switch
    }

    SettingMeta on widgetMode {
        label: "Pin as Desktop Widget"
        description: "Keep the HUD click-through behind windows instead of as a standby overlay"
        inputType: SettingMeta.Switch
    }

    SettingMeta on chassisModel {
        label: "3D Chassis Model"
        description: "Auto-detect your machine type or override the 3D wireframe hardware model"
        options: ["auto", "gaming", "ultrabook", "desktop"]
    }

    SettingMeta on accentTheme {
        label: "Accent Palette"
        description: "HUD color scheme across all rings, gauges, waveforms, and 3D wireframe"
        options: ["crimson", "cyan", "emerald", "mono"]
    }
}
