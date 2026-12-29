# Stark HUD for Nilastia

A modular, sci-fi standby & diagnostic HUD plugin for the [Nilastia](https://github.com/ST-SARAVANAPRIYAN/Nilastia) desktop shell.

Inspired by Iron Man's tactical HUD, it **automatically adapts to whoever installs it** — detecting your exact laptop/desktop model name, cooling fans, thermal sensors, battery, discrete GPU power state (without waking suspended NVIDIA GPUs), active network interface, Wi-Fi/LAN devices, top processes, and live audio spectrum.

---

## Features

- **Universal Hardware Auto-Detection (`services/HardwareProfile.qml`)**
  - Reads DMI model/vendor/chassis type, CPU vendor, battery (`BAT*`), discrete GPU (`boot_vga == 0`), thermal sensors (`coretemp`, `k10temp`, `zenpower`, `cpu_thermal`, `nvme`, `drivetemp`, `acpitz`, `pch_*`), and all `hwmon` fans automatically.
  - Zero `nvidia-smi` polling — suspended dGPUs stay asleep.
  - **Zero fake or sample data:** missing sensors display explicit `--`, `N/A`, or `SUSPENDED` states, and silent audio renders a flat zero baseline.
- **Modular 3D Chassis Wireframes (`chassis/`)**
  - **`GamingLaptop3D.qml`** — Stepped rear thermal exhaust shelf, dynamic 0/1/2 spinning fans, CPU/dGPU dies, battery pack, keyboard + numpad, and live `cava` spectrum on the lid.
  - **`Ultrabook3D.qml`** — Sleek thin-wedge chassis for ThinkPad, XPS, MacBook, Framework, Yoga, IdeaPad, Spectre, etc.
  - **`DesktopTower3D.qml`** — Glass-side mid-tower PC with 3 front intake fans, CPU tower cooler, GPU bar, and PSU shroud.
  - Auto-selected from your hardware (or overridden anytime in **Nilastia Settings → Plugins → starkhud**).
- **3-in-1 Tactical Radar (`components/HudRadar.qml`)**
  - Top CPU process scanner (real live apps pulling closer to center under load).
  - Circular 360° `cava` audio visualizer ring.
  - Wi-Fi signal arc, SSID badge, gateway & LAN neighbor diamond blips.
- **Concentric Curved `ENVIRONMENTALS` Wedges (`components/HudRightStack.qml`)**
  - True annular arc sectors for `CPU`, `RAM`, `DISK`, and `BATT` (or `LOAD` on AC-only desktops).
- **Smart Standby & Lock-on-Movement**
  - Shows automatically after your configured idle timeout (default **5 min**).
  - Respects fullscreen video & active media playback (`playerctl` + PipeWire `pactl`).
  - Optionally locks the session using Nilastia's native lockscreen the instant movement/input is detected.
  - **0% background polling** while hidden (`cava` and all telemetry timers stop automatically).
- **Native Nilastia Settings & Themes**
  - Toggle auto-standby, idle timeout, pause during media, lock on wake, click-through desktop widget mode, 3D chassis override, and 4 live accent palettes (**Iron Man Crimson**, **Arc Reactor Cyan**, **Emerald Stealth**, **Stealth Mono**).

---

## Architecture

```text
nilastia-stark-hud/
├── manifest.json            # Nilastia plugin manifest, keybind & entry point
├── StarkHud.qml             # Entry point Scope (IPC, IdleMonitor, WlrLayershell)
├── Settings.qml             # SettingsObject schema (persisted in plugins.json)
├── SettingsUi.qml           # Native Nilastia Nexus plugin settings UI
├── cava.conf                # Bundled raw ASCII cava configuration
├── theme/HudTheme.qml       # Singleton palettes, fonts, geometry & drawing helpers
├── services/
│   ├── HardwareProfile.qml  # Auto-detects machine identity, sensors, fans, battery, dGPU
│   ├── TelemetryService.qml # Real-only /proc, /sys, wpctl, playerctl, nmcli, ps telemetry
│   └── AudioService.qml     # cava stream (flat zero when silent or cava missing)
├── chassis/
│   ├── ChassisModel.qml     # Profile switcher (auto / gaming / ultrabook / desktop)
│   ├── GamingLaptop3D.qml
│   ├── Ultrabook3D.qml
│   └── DesktopTower3D.qml
└── components/
    ├── BackgroundGrid.qml
    ├── HudCenterCore.qml
    ├── HudLeftWing.qml
    ├── HudFlightMode.qml
    ├── HudRightStack.qml
    ├── HudLowerRightWing.qml
    └── HudRadar.qml
```

---

## Dependencies

- **Nilastia** shell on Niri/Wayland (`Quickshell` ≥ 0.3)
- Optional (graceful fallback if missing): `cava` (live audio visualizer), `playerctl` (media metadata/pause check), `wpctl` (volume), `pactl` (active audio stream check), `nmcli` (Wi-Fi SSID/signal)

---

## Installation

```bash
git clone https://github.com/ihariganesh/nilastia-stark-hud
cd nilastia-stark-hud
./install.sh
```

Then enable **`starkhud`** in **Nilastia Settings → Plugins**.

### Uninstall

```bash
./install.sh --uninstall
```

---

## Controls & IPC

- **Default Keybind:** `Mod+Shift+L` (auto-registered in `75-plugin-binds.kdl`)
- **IPC Commands:**
  ```bash
  quickshell -c niri-nilastia-shell ipc call starkhud toggle
  quickshell -c niri-nilastia-shell ipc call starkhud open
  quickshell -c niri-nilastia-shell ipc call starkhud close
  ```
- **Manual close:** `Esc`, `Space`, `Q`, or double-click.
- **Idle-opened wake:** any movement, click, or keypress triggers Nilastia's lockscreen (when *Lock Screen on Movement* is enabled).
