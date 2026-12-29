import QtQuick
import Quickshell
import Quickshell.Io

// Universal real-telemetry service driven dynamically by hardware profile paths.
// Zero fake/sample/fallback values: unread or missing metrics stay at explicit sentinels (-1 / "--" / "N/A").
// Never calls nvidia-smi — reads dGPU runtime_status directly from sysfs so suspended GPUs stay asleep.
Item {
    id: root
    property bool active: true
    required property var hardware

    // ── Live System Metrics (strict sentinels until real read) ─────────────
    property int cpuPct: -1
    property int ramPct: -1
    property real ramUsedGb: -1.0
    property real ramTotalGb: -1.0
    property int diskPct: -1
    property int diskUsedGb: -1
    property int diskTotalGb: -1

    property int cpuTemp: -1
    property int nvmeTemp: -1
    property int acpiTemp: -1

    property int fan1Rpm: -1
    property int fan2Rpm: -1
    property int maxFanRpm: 6000
    property var fanRpms: []

    property int batPct: -1
    property string batStatus: ""
    property real batPowerW: -1.0
    property real batVoltageV: -1.0

    property real netRxKbs: -1.0
    property real netTxKbs: -1.0
    property string netIface: ""

    property string gpuState: ""
    property int volumePct: -1
    property bool volumeMuted: false
    property string mediaTitle: ""
    property string mediaArtist: ""
    property bool mediaPlaying: false

    property int procCount: -1
    property real loadAvg1: -1.0
    property string uptimeShort: "--"
    property string timeHHMM: "--:--"
    property string timeSS: "--"
    property string dateStr: "--- --"
    property string dayStr: "---"

    // Live Radar Telemetry
    property var topProcs: []
    property string wifiSsid: ""
    property int wifiSignal: -1
    property string localIp: ""
    property string gatewayIp: ""
    property var lanNodes: []

    // Rolling real-sample histories (up to 48 samples, 0..1)
    property var cpuHistory: []
    property var netHistory: []

    // Internal trackers
    property real _prevCpuTotal: 0
    property real _prevCpuIdle: 0
    property real _prevRxBytes: 0
    property real _prevTxBytes: 0
    property real _prevNetTimeMs: 0
    property var _prevIfBytes: ({})
    property string _defaultRouteIface: ""
    property var _procBuf: []
    property var _lanBuf: []

    signal telemetryUpdated()

    function resetTelemetry() {
        cpuPct = -1; ramPct = -1; ramUsedGb = -1.0; ramTotalGb = -1.0
        diskPct = -1; diskUsedGb = -1; diskTotalGb = -1
        cpuTemp = -1; nvmeTemp = -1; acpiTemp = -1
        fan1Rpm = -1; fan2Rpm = -1; fanRpms = []
        batPct = -1; batStatus = ""; batPowerW = -1.0; batVoltageV = -1.0
        netRxKbs = -1.0; netTxKbs = -1.0; netIface = ""
        gpuState = ""; volumePct = -1; volumeMuted = false
        mediaTitle = ""; mediaArtist = ""; mediaPlaying = false
        procCount = -1; loadAvg1 = -1.0; uptimeShort = "--"
        timeHHMM = "--:--"; timeSS = "--"; dateStr = "--- --"; dayStr = "---"
        topProcs = []; wifiSsid = ""; wifiSignal = -1
        localIp = ""; gatewayIp = ""; lanNodes = []
        cpuHistory = []; netHistory = []
        _prevCpuTotal = 0; _prevCpuIdle = 0
        _prevRxBytes = 0; _prevTxBytes = 0; _prevNetTimeMs = 0
        _prevIfBytes = ({}); _defaultRouteIface = ""
        _procBuf = []; _lanBuf = []
        telemetryUpdated()
    }

    onActiveChanged: {
        if (!active) {
            resetTelemetry()
        } else {
            if (!hardware.detected) hardware.detect()
            updateClock()
            if (!fastProc.running) fastProc.running = true
            if (!mediaProc.running) mediaProc.running = true
            if (!diskProc.running) diskProc.running = true
            if (!topProcScanner.running) topProcScanner.running = true
            if (!netScanProc.running) netScanProc.running = true
        }
    }

    // ── Clock (1s) ─────────────────────────────────────────────────────────
    function updateClock() {
        if (!root.active) return
        var d = new Date()
        var hh = d.getHours(), mm = d.getMinutes(), ss = d.getSeconds()
        timeHHMM = (hh < 10 ? "0" : "") + hh + ":" + (mm < 10 ? "0" : "") + mm
        timeSS = (ss < 10 ? "0" : "") + ss
        var months = ["JAN","FEB","MAR","APR","MAY","JUN","JUL","AUG","SEP","OCT","NOV","DEC"]
        var days = ["SUN","MON","TUE","WED","THU","FRI","SAT"]
        dateStr = months[d.getMonth()] + " " + (d.getDate() < 10 ? "0" : "") + d.getDate()
        dayStr = days[d.getDay()]
        telemetryUpdated()
    }

    Timer {
        interval: 1000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: root.updateClock()
    }

    // ── Universal Fast Sampler (1s) using auto-discovered sysfs paths ───────
    function buildFastCommand() {
        var ctPath = hardware.cpuTempPath || ""
        var ntPath = hardware.nvmeTempPath || ""
        var stPath = hardware.sysTempPath || ""
        var batPath = hardware.batteryPath || ""
        var dgpuPath = hardware.dgpuStatusPath || ""
        var fList = hardware.fanPaths || []
        var fExpr = ""
        for (var i = 0; i < fList.length; i++) {
            fExpr += "F" + i + "=$(cat '" + fList[i] + "' 2>/dev/null || echo -1); "
        }
        var fOut = ""
        for (var j = 0; j < fList.length; j++) {
            fOut += (j > 0 ? "," : "") + "$F" + j
        }

        return "echo CPU=$(head -n1 /proc/stat); " +
            "echo MEM=$(awk '/MemTotal|MemAvailable/{print $1 $2}' /proc/meminfo | tr '\\n' ' '); " +
            "echo LOAD=$(cut -d' ' -f1 /proc/loadavg 2>/dev/null); " +
            "echo UP=$(cut -d' ' -f1 /proc/uptime 2>/dev/null); " +
            "echo PROCS=$(ls -d /proc/[0-9]* 2>/dev/null | wc -l); " +
            "CT=" + (ctPath ? "$(cat '" + ctPath + "' 2>/dev/null || echo -1)" : "-1") + "; " +
            "NT=" + (ntPath ? "$(cat '" + ntPath + "' 2>/dev/null || echo -1)" : "-1") + "; " +
            "ST=" + (stPath ? "$(cat '" + stPath + "' 2>/dev/null || echo -1)" : "-1") + "; " +
            "echo THERM=$CT:$NT:$ST; " +
            fExpr + "echo FANS=" + fOut + "; " +
            (batPath
                ? ("BC=$(cat '" + batPath + "/capacity' 2>/dev/null || echo -1); " +
                   "BS=$(cat '" + batPath + "/status' 2>/dev/null || echo N/A); " +
                   "BV=$(cat '" + batPath + "/voltage_now' 2>/dev/null || echo -1); " +
                   "if [ -r '" + batPath + "/power_now' ]; then BP=$(cat '" + batPath + "/power_now' 2>/dev/null || echo -1); " +
                   "elif [ -r '" + batPath + "/current_now' ] && [ \"$BV\" -gt 0 ]; then CI=$(cat '" + batPath + "/current_now' 2>/dev/null || echo 0); BP=$(awk -v c=\"$CI\" -v v=\"$BV\" 'BEGIN{printf \"%.0f\", (c*v)/1000000}'); " +
                   "else BP=-1; fi; echo BAT=$BC:$BS:$BP:$BV; ")
                : "echo BAT=-1:AC ONLY:-1:-1; ") +
            (dgpuPath
                ? ("echo GPU=$(cat '" + dgpuPath + "' 2>/dev/null || echo unavailable); ")
                : "echo GPU=igpu; ") +
            "echo DEFIF=$(ip -4 route show default 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i==\"dev\") {print $(i+1); exit}}'); " +
            "echo NET=$(awk '/wlp|enp|eth|wlan|usb|enx/{gsub(\":\",\"\",$1); print $1\":\"$2\":\"$10}' /proc/net/dev | tr '\\n' ',')"
    }

    Process {
        id: fastProc
        command: ["bash", "-c", root.buildFastCommand()]
        stdout: SplitParser {
            onRead: function(line) {
                if (!root.active) return
                root.parseFastLine(line.trim())
            }
        }
        onExited: {
            if (!root.active) return
            root.telemetryUpdated()
        }
    }

    function parseFastLine(line) {
        if (line.indexOf("CPU=") === 0) {
            var parts = line.substring(4).trim().split(/\s+/)
            if (parts.length >= 6) {
                var user = Number(parts[1]), nice = Number(parts[2]), sys = Number(parts[3])
                var idle = Number(parts[4]), iowait = Number(parts[5])
                var irq = Number(parts[6] || 0), soft = Number(parts[7] || 0), steal = Number(parts[8] || 0)
                var total = user + nice + sys + idle + iowait + irq + soft + steal
                var idleAll = idle + iowait
                if (!isNaN(total) && !isNaN(idleAll)) {
                    if (_prevCpuTotal > 0 && total > _prevCpuTotal) {
                        var dt = total - _prevCpuTotal
                        var di = idleAll - _prevCpuIdle
                        cpuPct = Math.round(Math.max(0, Math.min(100, (dt - di) * 100 / dt)))
                    }
                    _prevCpuTotal = total
                    _prevCpuIdle = idleAll
                    if (cpuPct >= 0) {
                        var nextCpu = cpuHistory.slice()
                        nextCpu.push(Math.max(0.0, Math.min(1.0, cpuPct / 100.0)))
                        if (nextCpu.length > 48) nextCpu = nextCpu.slice(nextCpu.length - 48)
                        cpuHistory = nextCpu
                    }
                }
            }
        } else if (line.indexOf("MEM=") === 0) {
            var mt = line.match(/MemTotal:(\d+)/)
            var ma = line.match(/MemAvailable:(\d+)/)
            if (mt && ma) {
                var totKb = Number(mt[1]), avKb = Number(ma[1])
                if (totKb > 0 && !isNaN(avKb)) {
                    var usedKb = Math.max(0, totKb - avKb)
                    ramTotalGb = totKb / 1048576.0
                    ramUsedGb = usedKb / 1048576.0
                    ramPct = Math.round(usedKb * 100 / totKb)
                }
            }
        } else if (line.indexOf("LOAD=") === 0) {
            var lv = Number(line.substring(5).trim())
            loadAvg1 = (!isNaN(lv) && lv >= 0) ? lv : -1.0
        } else if (line.indexOf("UP=") === 0) {
            var upSec = Number(line.substring(3).trim())
            if (!isNaN(upSec) && upSec >= 0) {
                var sec = Math.floor(upSec)
                var h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60)
                uptimeShort = (h < 10 ? "0" : "") + h + "H " + (m < 10 ? "0" : "") + m + "M"
            } else {
                uptimeShort = "--"
            }
        } else if (line.indexOf("PROCS=") === 0) {
            var pc = parseInt(line.substring(6).trim())
            procCount = (!isNaN(pc) && pc >= 0) ? pc : -1
        } else if (line.indexOf("THERM=") === 0) {
            var tp = line.substring(6).split(":")
            if (tp.length >= 3) {
                var ctRaw = Number(tp[0]), ntRaw = Number(tp[1]), atRaw = Number(tp[2])
                cpuTemp = (!isNaN(ctRaw) && ctRaw > 0) ? Math.round(ctRaw / 1000) : -1
                nvmeTemp = (!isNaN(ntRaw) && ntRaw > 0) ? Math.round(ntRaw / 1000) : -1
                acpiTemp = (!isNaN(atRaw) && atRaw > 0) ? Math.round(atRaw / 1000) : -1
            }
        } else if (line.indexOf("FANS=") === 0) {
            var rawFans = line.substring(5).trim()
            var list = []
            if (rawFans.length > 0) {
                var fp = rawFans.split(",")
                for (var fi = 0; fi < fp.length; fi++) {
                    var rpm = parseInt(fp[fi])
                    var cleanRpm = (!isNaN(rpm) && rpm >= 0) ? rpm : -1
                    list.push(cleanRpm)
                    if (cleanRpm > maxFanRpm) maxFanRpm = Math.ceil(cleanRpm / 1000) * 1000
                }
            }
            fanRpms = list
            fan1Rpm = list.length >= 1 ? list[0] : -1
            fan2Rpm = list.length >= 2 ? list[1] : -1
        } else if (line.indexOf("BAT=") === 0) {
            var bp = line.substring(4).split(":")
            if (bp.length >= 4) {
                var bc = parseInt(bp[0])
                batPct = (!isNaN(bc) && bc >= 0) ? bc : -1
                batStatus = bp[1].trim().length > 0 ? bp[1].trim() : "N/A"
                var bpw = Number(bp[2])
                batPowerW = (!isNaN(bpw) && bpw >= 0) ? (bpw / 1000000.0) : -1.0
                var bvv = Number(bp[3])
                batVoltageV = (!isNaN(bvv) && bvv >= 0) ? (bvv / 1000000.0) : -1.0
            }
        } else if (line.indexOf("GPU=") === 0) {
            var gs = line.substring(4).trim().toLowerCase()
            gpuState = gs.length > 0 ? gs : "unavailable"
        } else if (line.indexOf("DEFIF=") === 0) {
            _defaultRouteIface = line.substring(6).trim()
        } else if (line.indexOf("NET=") === 0) {
            var entries = line.substring(4).split(",")
            var rxSum = 0, txSum = 0
            var nextIfBytes = {}
            var deltaIface = "", bestDelta = 0
            for (var i = 0; i < entries.length; i++) {
                var e = entries[i].split(":")
                if (e.length >= 3 && e[0] !== "") {
                    var ifName = e[0], r = Number(e[1]), t = Number(e[2])
                    if (!isNaN(r) && !isNaN(t) && r >= 0 && t >= 0) {
                        rxSum += r; txSum += t
                        nextIfBytes[ifName] = { rx: r, tx: t }
                        if (_prevIfBytes[ifName]) {
                            var dBytes = Math.max(0, r - _prevIfBytes[ifName].rx) + Math.max(0, t - _prevIfBytes[ifName].tx)
                            if (dBytes > bestDelta) { bestDelta = dBytes; deltaIface = ifName }
                        }
                    }
                }
            }
            _prevIfBytes = nextIfBytes
            netIface = _defaultRouteIface !== "" ? _defaultRouteIface : deltaIface

            var nowMs = Date.now()
            if (_prevNetTimeMs > 0 && nowMs > _prevNetTimeMs) {
                var secDt = (nowMs - _prevNetTimeMs) / 1000.0
                netRxKbs = Math.max(0.0, (rxSum - _prevRxBytes) / 1024.0 / secDt)
                netTxKbs = Math.max(0.0, (txSum - _prevTxBytes) / 1024.0 / secDt)
            }
            _prevRxBytes = rxSum; _prevTxBytes = txSum; _prevNetTimeMs = nowMs
            if (netRxKbs >= 0 && netTxKbs >= 0) {
                var nextNet = netHistory.slice()
                nextNet.push(Math.min(1.0, Math.log((netRxKbs + netTxKbs) + 1) / Math.log(5000)))
                if (nextNet.length > 48) nextNet = nextNet.slice(nextNet.length - 48)
                netHistory = nextNet
            }
        }
    }

    Timer {
        interval: 1000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!fastProc.running) {
                fastProc.command = ["bash", "-c", root.buildFastCommand()]
                fastProc.running = true
            }
        }
    }

    // ── Audio Volume & Media (2s) ──────────────────────────────────────────
    Process {
        id: mediaProc
        command: ["bash", "-c",
            "echo VOL=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || echo UNAVAILABLE); " +
            "ST=$(playerctl status 2>/dev/null || echo ''); " +
            "echo MST=$ST; " +
            "if [ \"$ST\" = \"Playing\" ] || [ \"$ST\" = \"Paused\" ]; then " +
            "  echo MTL=$(playerctl metadata title 2>/dev/null | head -c 48); " +
            "  echo MAR=$(playerctl metadata artist 2>/dev/null | head -c 36); " +
            "fi"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                if (!root.active) return
                line = line.trim()
                if (line.indexOf("VOL=") === 0) {
                    var vm = line.match(/([0-9]+\.[0-9]+)/)
                    if (vm) {
                        volumePct = Math.round(Number(vm[1]) * 100)
                        volumeMuted = line.indexOf("MUTED") !== -1
                    } else {
                        volumePct = -1; volumeMuted = false
                    }
                } else if (line.indexOf("MST=") === 0) {
                    var st = line.substring(4).trim()
                    mediaPlaying = (st === "Playing")
                    if (st !== "Playing" && st !== "Paused") { mediaTitle = ""; mediaArtist = "" }
                } else if (line.indexOf("MTL=") === 0) mediaTitle = line.substring(4).trim()
                else if (line.indexOf("MAR=") === 0) mediaArtist = line.substring(4).trim()
            }
        }
        onExited: { if (root.active) root.telemetryUpdated() }
    }

    Timer {
        interval: 2000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: { if (!mediaProc.running) mediaProc.running = true }
    }

    // ── Disk Usage (15s) ───────────────────────────────────────────────────
    Process {
        id: diskProc
        command: ["bash", "-c", "df -BG -P / | awk 'NR==2{gsub(\"G\",\"\",$3); gsub(\"G\",\"\",$2); gsub(\"%\",\"\",$5); print $3\":\"$2\":\"$5}'"]
        stdout: SplitParser {
            onRead: function(line) {
                if (!root.active) return
                var p = line.trim().split(":")
                if (p.length >= 3) {
                    var u = parseInt(p[0]), t = parseInt(p[1]), pct = parseInt(p[2])
                    if (!isNaN(u) && !isNaN(t) && !isNaN(pct) && t > 0) {
                        diskUsedGb = u; diskTotalGb = t; diskPct = pct
                    } else {
                        diskUsedGb = -1; diskTotalGb = -1; diskPct = -1
                    }
                }
            }
        }
        onExited: { if (root.active) root.telemetryUpdated() }
    }

    Timer {
        interval: 15000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: { if (!diskProc.running) diskProc.running = true }
    }

    // ── Top Processes (2.5s) ───────────────────────────────────────────────
    Process {
        id: topProcScanner
        command: ["bash", "-c",
            "ps -eo pcpu=,pmem=,comm= --sort=-pcpu | awk '" +
            "{cpu=$1+0; mem=$2+0; $1=\"\"; $2=\"\"; sub(/^[[:space:]]+/, \"\"); n=$0; " +
            "if(n==\"\"||n==\"ps\"||n==\"awk\"||n==\"bash\"||n==\"cava\"||n==\"sort\"||n==\"head\") next; " +
            "if(index(n,\"Isolated\")>0||index(n,\"Web\")>0) n=\"WEB\"; " +
            "else if(index(n,\"quickshell\")>0) n=\"QSHL\"; " +
            "else { gsub(/\\|/, \"\", n); if(length(n)>7) n=substr(n,1,7); } " +
            "c[n]+=cpu; m[n]+=mem; } " +
            "END { for (k in c) printf \"%s|%.1f|%.1f\\n\", toupper(k), c[k], m[k]; }' | " +
            "sort -t'|' -k2 -nr | head -n 5"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                if (!root.active) return
                var p = line.trim().split("|")
                if (p.length >= 3 && p[0].length > 0) {
                    var c = Number(p[1]), m = Number(p[2])
                    root._procBuf.push({ name: p[0], cpu: isNaN(c) ? 0 : c, mem: isNaN(m) ? 0 : m })
                }
            }
        }
        onStarted: { if (root.active) root._procBuf = [] }
        onExited: {
            if (!root.active) return
            root.topProcs = root._procBuf.slice(0, 5)
            root.telemetryUpdated()
        }
    }

    Timer {
        interval: 2500
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: { if (!topProcScanner.running) topProcScanner.running = true }
    }

    // ── Wi-Fi / LAN Radar (5s) ─────────────────────────────────────────────
    Process {
        id: netScanProc
        command: ["bash", "-c",
            "W=$(nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi list --rescan no 2>/dev/null | grep '^yes:' | head -n 1); " +
            "if [ -n \"$W\" ]; then echo \"WIFI=$W\"; else echo \"WIFI=no::\"; fi; " +
            "RT=$(ip -4 route show default 2>/dev/null | head -n 1); " +
            "GW=$(echo \"$RT\" | awk '{for(i=1;i<=NF;i++) if($i==\"via\") {print $(i+1); exit}}'); " +
            "IP=$(echo \"$RT\" | awk '{for(i=1;i<=NF;i++) if($i==\"src\") {print $(i+1); exit}}'); " +
            "DEV=$(echo \"$RT\" | awk '{for(i=1;i<=NF;i++) if($i==\"dev\") {print $(i+1); exit}}'); " +
            "if [ -z \"$IP\" ] && [ -n \"$DEV\" ]; then IP=$(ip -4 -o addr show dev \"$DEV\" scope global 2>/dev/null | awk '{split($4,a,\"/\"); print a[1]; exit}'); fi; " +
            "echo GW=$GW; echo LIP=$IP; echo DEV=$DEV; " +
            "ip -4 neigh show 2>/dev/null | awk '/REACHABLE|STALE|DELAY/{print \"NODE=\"$1}'"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                if (!root.active) return
                line = line.trim()
                if (line.indexOf("WIFI=") === 0) {
                    var payload = line.substring(5)
                    if (payload.indexOf("yes:") === 0) {
                        var rest = payload.substring(4)
                        var lastColon = rest.lastIndexOf(":")
                        if (lastColon >= 0) {
                            var rawSsid = rest.substring(0, lastColon)
                            var sig = parseInt(rest.substring(lastColon + 1))
                            root.wifiSsid = rawSsid.replace(/\\:/g, ":").replace(/\\\\/g, "\\")
                            root.wifiSignal = (!isNaN(sig) && sig >= 0) ? sig : -1
                        } else { root.wifiSsid = ""; root.wifiSignal = -1 }
                    } else { root.wifiSsid = ""; root.wifiSignal = -1 }
                } else if (line.indexOf("GW=") === 0) root.gatewayIp = line.substring(3).trim()
                else if (line.indexOf("LIP=") === 0) root.localIp = line.substring(4).trim()
                else if (line.indexOf("DEV=") === 0) {
                    var dev = line.substring(4).trim()
                    root._defaultRouteIface = dev
                    if (dev.length > 0 && root.netIface === "") root.netIface = dev
                } else if (line.indexOf("NODE=") === 0) {
                    var ip = line.substring(5).trim()
                    if (ip.length > 0 && root._lanBuf.length < 6) root._lanBuf.push(ip)
                }
            }
        }
        onStarted: { if (root.active) root._lanBuf = [] }
        onExited: {
            if (!root.active) return
            root.lanNodes = root._lanBuf.slice()
            root.telemetryUpdated()
        }
    }

    Timer {
        interval: 5000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: { if (!netScanProc.running) netScanProc.running = true }
    }
}
