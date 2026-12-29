import QtQuick
import Quickshell
import Quickshell.Io

// Universal hardware auto-detector for ANY Linux laptop or desktop.
// Discovers DMI vendor/model/chassis, CPU vendor, discrete GPU sysfs path (zero nvidia-smi wake!),
// battery path, hwmon thermal sensors, and all cooling fan sysfs paths dynamically.
Item {
    id: root

    property bool detected: false

    // ── Identity ───────────────────────────────────────────────────────────
    property string vendor: ""
    property string productName: ""
    property string productVersion: ""
    property int chassisTypeNum: 0
    property string displayName: ""        // e.g. "LOQ 15IAX9", "ThinkPad T14", "XPS 15 9530"
    property string shortTag: "SYS"        // e.g. "LOQ", "ROG", "XPS", "THINKPAD", "PC"
    property string wingHeader: "SYS DIAGNOSTICS" // <= 16 chars so curved wing header always fits cleanly!

    // ── Auto-detected Chassis Profile: "gaming" | "ultrabook" | "desktop" ──
    property string autoChassisProfile: "ultrabook"

    // ── CPU & GPU ──────────────────────────────────────────────────────────
    property string cpuVendor: ""          // "intel" | "amd" | "arm" | ""
    property bool hasDiscreteGpu: false
    property string dgpuStatusPath: ""     // e.g. "/sys/class/drm/card0/device/power/runtime_status"

    // ── Power & Cooling ────────────────────────────────────────────────────
    property bool hasBattery: false
    property string batteryPath: ""        // e.g. "/sys/class/power_supply/BAT1"
    property string cpuTempPath: ""
    property string nvmeTempPath: ""
    property string sysTempPath: ""
    property var fanPaths: []              // e.g. ["/sys/class/hwmon/hwmon4/fan1_input", ...]
    property int fanCount: 0

    signal profileReady()

    function isBogusDmi(s) {
        if (!s) return true
        var low = s.trim().toLowerCase()
        return low === "" ||
               low === "default string" ||
               low === "to be filled by o.e.m." ||
               low === "system product name" ||
               low === "system version" ||
               low === "not applicable" ||
               low === "none" ||
               low === "invalid" ||
               low === "unknown"
    }

    function computeLabels() {
        var name = !isBogusDmi(productVersion) ? productVersion.trim()
                 : (!isBogusDmi(productName) ? productName.trim() : "")
        if (name === "" && !isBogusDmi(vendor)) {
            name = vendor.trim() + " PC"
        }
        if (name === "") {
            name = "LINUX SYSTEM"
        }
        // Keep clean compact display label for 3D screen & footer
        var clean = name.replace(/^LENOVO\s+/i, "")
                        .replace(/^ASUSTeK COMPUTER INC\.\s*/i, "")
                        .replace(/^Hewlett-Packard\s+/i, "")
                        .replace(/^Micro-Star International Co\., Ltd\.\s*/i, "")
                        .replace(/\s+/g, " ")
                        .trim()
        displayName = clean.length > 20 ? clean.substring(0, 20).trim() : clean

        // Short uppercase tag for callouts & curved header
        var words = clean.toUpperCase().split(/\s+/)
        var first = words[0] || "SYS"
        if (first.length > 8) first = first.substring(0, 8)
        // Friendly brand/line tags
        var low = (vendor + " " + productName + " " + productVersion).toLowerCase()
        if (low.indexOf("thinkpad") >= 0) first = "THINKPAD"
        else if (low.indexOf("ideapad") >= 0) first = "IDEAPAD"
        else if (low.indexOf("legion") >= 0) first = "LEGION"
        else if (low.indexOf("loq") >= 0) first = "LOQ"
        else if (low.indexOf("zephyrus") >= 0 || low.indexOf("strix") >= 0 || low.indexOf("rog") >= 0) first = "ROG"
        else if (low.indexOf("tuf") >= 0) first = "TUF"
        else if (low.indexOf("omen") >= 0) first = "OMEN"
        else if (low.indexOf("victus") >= 0) first = "VICTUS"
        else if (low.indexOf("predator") >= 0) first = "PREDATOR"
        else if (low.indexOf("nitro") >= 0) first = "NITRO"
        else if (low.indexOf("xps") >= 0) first = "XPS"
        else if (low.indexOf("latitude") >= 0) first = "LATITUDE"
        else if (low.indexOf("framework") >= 0) first = "FRMWK"
        else if (low.indexOf("macbook") >= 0) first = "MACBOOK"
        else if (low.indexOf("yoga") >= 0) first = "YOGA"
        else if (low.indexOf("spectre") >= 0) first = "SPECTRE"
        else if (low.indexOf("katana") >= 0) first = "KATANA"
        else if (low.indexOf("alienware") >= 0) first = "ALIENWR"
        else if (low.indexOf("razer") >= 0 || low.indexOf("blade") >= 0) first = "BLADE"

        shortTag = first
        // Keep curved wing header <= 16 chars so it always fits the arc cleanly
        if ((first + " DIAGNOSTICS").length <= 16) {
            wingHeader = first + " DIAGNOSTICS"
        } else if ((first + " DIAG").length <= 16) {
            wingHeader = first + " DIAG"
        } else {
            wingHeader = "SYS DIAGNOSTICS"
        }

        // Auto-detect chassis profile
        var desktopTypes = [3, 4, 5, 6, 7, 15, 16, 17, 23, 24]
        var isDesktopType = desktopTypes.indexOf(chassisTypeNum) >= 0 || (!hasBattery && chassisTypeNum === 0)
        var gamingWords = ["loq", "legion", "rog", "tuf", "strix", "zephyrus", "omen", "victus",
                           "nitro", "predator", "helios", "triton", "raider", "katana", "stealth",
                           "vector", "alienware", "blade", "aorus", "pulse", "crosshair", "g15", "g16"]
        var isGamingName = false
        for (var i = 0; i < gamingWords.length; i++) {
            if (low.indexOf(gamingWords[i]) >= 0) {
                isGamingName = true
                break
            }
        }
        if (isDesktopType && !hasBattery) {
            autoChassisProfile = "desktop"
        } else if (isGamingName || (fanCount >= 2 && hasDiscreteGpu)) {
            autoChassisProfile = "gaming"
        } else {
            autoChassisProfile = "ultrabook"
        }
    }

    function detect() {
        if (!probeProc.running) probeProc.running = true
    }

    Process {
        id: probeProc
        command: ["bash", "-c",
            "echo VENDOR=$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null); " +
            "echo PNAME=$(cat /sys/class/dmi/id/product_name 2>/dev/null); " +
            "echo PVER=$(cat /sys/class/dmi/id/product_version 2>/dev/null); " +
            "echo CTYPE=$(cat /sys/class/dmi/id/chassis_type 2>/dev/null || echo 0); " +
            "CPUV=$(awk -F: '/vendor_id|model name/{print $2; exit}' /proc/cpuinfo 2>/dev/null | tr 'A-Z' 'a-z'); " +
            "case \"$CPUV\" in *intel*) echo CPUV=intel ;; *amd*) echo CPUV=amd ;; *arm*) echo CPUV=arm ;; *) echo CPUV= ;; esac; " +
            // Dynamically locate discrete GPU (boot_vga == 0) WITHOUT waking it!
            "DGPU=''; " +
            "for c in /sys/class/drm/card[0-9]*; do " +
            "  [ -e \"$c/device/boot_vga\" ] || continue; " +
            "  if [ \"$(cat $c/device/boot_vga 2>/dev/null)\" = \"0\" ] && [ -e \"$c/device/power/runtime_status\" ]; then " +
            "    DGPU=\"$c/device/power/runtime_status\"; break; " +
            "  fi; " +
            "done; " +
            "echo DGPU=$DGPU; " +
            // Locate first battery dynamically
            "BAT=''; for b in /sys/class/power_supply/BAT*; do [ -d \"$b\" ] && { BAT=\"$b\"; break; }; done; " +
            "echo BAT=$BAT; " +
            // Locate thermal sensors dynamically across all hwmon devices
            "CT=''; NT=''; ST=''; FANS=''; " +
            "for h in /sys/class/hwmon/hwmon*; do " +
            "  N=$(cat \"$h/name\" 2>/dev/null); " +
            "  case \"$N\" in " +
            "    coretemp|k10temp|zenpower|cpu_thermal) [ -z \"$CT\" ] && [ -r \"$h/temp1_input\" ] && CT=\"$h/temp1_input\" ;; " +
            "    nvme|drivetemp) [ -z \"$NT\" ] && [ -r \"$h/temp1_input\" ] && NT=\"$h/temp1_input\" ;; " +
            "    acpitz|pch_*) [ -z \"$ST\" ] && [ -r \"$h/temp1_input\" ] && ST=\"$h/temp1_input\" ;; " +
            "  esac; " +
            "  for f in \"$h\"/fan*_input; do " +
            "    [ -r \"$f\" ] && FANS=\"${FANS}${FANS:+,}$f\"; " +
            "  done; " +
            "done; " +
            "echo CT=$CT; echo NT=$NT; echo ST=$ST; echo FANS=$FANS"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                line = line.trim()
                if (line.indexOf("VENDOR=") === 0) root.vendor = line.substring(7).trim()
                else if (line.indexOf("PNAME=") === 0) root.productName = line.substring(6).trim()
                else if (line.indexOf("PVER=") === 0) root.productVersion = line.substring(5).trim()
                else if (line.indexOf("CTYPE=") === 0) root.chassisTypeNum = parseInt(line.substring(6)) || 0
                else if (line.indexOf("CPUV=") === 0) root.cpuVendor = line.substring(5).trim()
                else if (line.indexOf("DGPU=") === 0) {
                    var dp = line.substring(5).trim()
                    root.dgpuStatusPath = dp
                    root.hasDiscreteGpu = dp.length > 0
                } else if (line.indexOf("BAT=") === 0) {
                    var bp = line.substring(4).trim()
                    root.batteryPath = bp
                    root.hasBattery = bp.length > 0
                } else if (line.indexOf("CT=") === 0) root.cpuTempPath = line.substring(3).trim()
                else if (line.indexOf("NT=") === 0) root.nvmeTempPath = line.substring(3).trim()
                else if (line.indexOf("ST=") === 0) root.sysTempPath = line.substring(3).trim()
                else if (line.indexOf("FANS=") === 0) {
                    var raw = line.substring(5).trim()
                    var list = raw.length > 0 ? raw.split(",") : []
                    root.fanPaths = list.slice(0, 4)
                    root.fanCount = root.fanPaths.length
                }
            }
        }
        onExited: {
            root.computeLabels()
            root.detected = true
            root.profileReady()
        }
    }

    Component.onCompleted: detect()
}
