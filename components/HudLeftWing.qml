import QtQuick
import hari.starkhud.theme 1.0
import hari.starkhud.chassis 1.0

Item {
    id: root
    required property var telemetry
    required property var audio
    required property var hardware
    property string chassisOverride: "auto"

    width: HudTheme.designW
    height: HudTheme.designH

    Canvas {
        id: wingFrame
        anchors.fill: parent
        Component.onCompleted: requestPaint()
        Connections { target: root.hardware; function onProfileReady() { wingFrame.requestPaint() } }
        Connections { target: HudTheme; function onActivePaletteChanged() { wingFrame.requestPaint() } }

        onPaint: {
            var ctx = getContext("2d")
            var cx = HudTheme.coreCx, cy = HudTheme.coreCy
            ctx.clearRect(0, 0, width, height)

            HudTheme.annularSector(ctx, cx, cy, 296, 622, 233, 308)
            var bg = ctx.createRadialGradient(cx - 240, cy - 20, 80, cx - 180, cy, 480)
            bg.addColorStop(0.0, "rgba(22,14,12,0.78)")
            bg.addColorStop(0.6, "rgba(12,13,15,0.84)")
            bg.addColorStop(1.0, "rgba(8,9,10,0.90)")
            ctx.fillStyle = bg; ctx.fill()
            ctx.strokeStyle = "rgba(237,240,242,0.38)"; ctx.lineWidth = 1.3; ctx.stroke()

            ctx.beginPath(); ctx.arc(cx, cy, 632, HudTheme.deg2rad(236), HudTheme.deg2rad(305), false)
            ctx.strokeStyle = "rgba(237,240,242,0.18)"; ctx.lineWidth = 1.0; ctx.stroke()
            ctx.beginPath(); ctx.arc(cx, cy, 628, HudTheme.deg2rad(248), HudTheme.deg2rad(294), false)
            ctx.strokeStyle = HudTheme.redCore; ctx.lineWidth = 2.0; ctx.stroke()
            ctx.beginPath(); ctx.arc(cx, cy, 456, HudTheme.deg2rad(236), HudTheme.deg2rad(303), false)
            ctx.strokeStyle = "rgba(237,240,242,0.22)"; ctx.lineWidth = 1.0; ctx.stroke()

            // Dynamic machine wing header (auto-fit to curve!)
            ctx.save()
            ctx.font = "bold 14px '" + HudTheme.fontSans + "'"
            ctx.fillStyle = "rgba(237,240,242,0.84)"
            ctx.textAlign = "center"; ctx.textBaseline = "middle"
            var hdr = (root.hardware.wingHeader || "SYS DIAGNOSTICS").toUpperCase()
            var spacing = hdr.length > 14 ? 2.5 : 2.75
            HudTheme.drawCurvedText(ctx, hdr, cx, cy, 594, 282, spacing, false)
            ctx.restore()

            ctx.save()
            ctx.font = "bold 9.5px '" + HudTheme.fontMono + "'"
            ctx.fillStyle = "rgba(237,240,242,0.58)"; ctx.textAlign = "center"
            HudTheme.drawCurvedText(ctx, "CORE TEMP", cx, cy, 474, 290, 1.55, false)
            HudTheme.drawCurvedText(ctx, "NVME SYS", cx, cy, 518, 293, 1.45, false)
            ctx.restore()

            ctx.save()
            ctx.font = "bold 9px '" + HudTheme.fontMono + "'"
            ctx.textAlign = "left"; ctx.textBaseline = "middle"
            ctx.fillStyle = HudTheme.amberHot;  ctx.fillText("AUD/WAV", 406, 548)
            ctx.fillStyle = HudTheme.whiteSoft; ctx.fillText("CPU/EEG", 406, 602)
            ctx.fillStyle = HudTheme.redHot;    ctx.fillText(root.hardware.hasBattery ? "RT PWR" : "PWR SRC", 406, 652)
            ctx.restore()
        }
    }

    // Dynamic 3D Hardware Chassis (Gaming Laptop / Ultrabook / Desktop Tower!)
    ChassisModel {
        id: chassis
        telemetry: root.telemetry
        audio: root.audio
        hardware: root.hardware
        modelOverride: root.chassisOverride
        x: 528
        y: 374
        scale: 1.02
        transformOrigin: Item.Center
    }

    Canvas {
        id: wingLive
        anchors.fill: parent
        Component.onCompleted: requestPaint()

        onPaint: {
            var ctx = getContext("2d")
            var cx = HudTheme.coreCx, cy = HudTheme.coreCy
            ctx.clearRect(0, 0, width, height)

            var cpuTempN = telemetry.cpuTemp >= 0 ? HudTheme.clamp((telemetry.cpuTemp - 25) / 70.0, 0, 1) : 0
            var nvmeN    = telemetry.nvmeTemp >= 0 ? HudTheme.clamp((telemetry.nvmeTemp - 20) / 60.0, 0, 1) : 0

            HudTheme.drawRadialTicks(ctx, cx, cy, 488, 506, 282, 303, 21, Math.round(cpuTempN * 21),
                                     telemetry.cpuTemp > 75 ? HudTheme.redHot : HudTheme.orangeGlow,
                                     "rgba(255,255,255,0.12)", 2.0, 3.0)
            HudTheme.drawRadialTicks(ctx, cx, cy, 532, 548, 283, 303, 18, Math.round(nvmeN * 18),
                                     HudTheme.redCore, "rgba(255,255,255,0.12)", 1.8, 2.6)

            // Temps box
            ctx.save()
            ctx.translate(414, 482)
            ctx.fillStyle = "rgba(8,9,10,0.85)"; ctx.fillRect(-6, -16, 122, 34)
            ctx.strokeStyle = "rgba(237,240,242,0.22)"; ctx.lineWidth = 1.0; ctx.strokeRect(-6, -16, 122, 34)
            ctx.font = "bold 13px '" + HudTheme.fontMono + "'"
            ctx.fillStyle = telemetry.cpuTemp >= 0 ? HudTheme.white : HudTheme.steel
            ctx.fillText(HudTheme.formatVal(telemetry.cpuTemp, "°", "--°"), 2, 0)
            ctx.fillStyle = telemetry.nvmeTemp >= 0 ? HudTheme.silver : HudTheme.steel
            ctx.fillText(HudTheme.formatVal(telemetry.nvmeTemp, "°", "--°"), 42, 0)
            ctx.fillStyle = telemetry.acpiTemp >= 0 ? HudTheme.orangeGlow : HudTheme.steel
            ctx.fillText(HudTheme.formatVal(telemetry.acpiTemp, "°", "--°"), 80, 0)
            ctx.font = "7.5px '" + HudTheme.fontMono + "'"; ctx.fillStyle = "rgba(237,240,242,0.52)"
            ctx.fillText("CPU", 2, 12); ctx.fillText("NVM", 42, 12); ctx.fillText("SYS", 80, 12)
            ctx.restore()

            ctx.strokeStyle = "rgba(237,240,242,0.38)"; ctx.lineWidth = 1.0
            ctx.beginPath(); ctx.moveTo(400, 512); ctx.lineTo(532, 512); ctx.stroke()

            var colX = 406, traceW = 132

            // Straight horizontal AUD/WAV
            ctx.save()
            var audY = 574
            ctx.fillStyle = "rgba(8,9,10,0.55)"; ctx.fillRect(colX - 2, audY - 18, traceW + 4, 36)
            ctx.strokeStyle = audio.hasAudio ? HudTheme.warmRgba(0.28) : HudTheme.warmRgba(0.42); ctx.lineWidth = 1
            ctx.beginPath(); ctx.moveTo(colX, audY); ctx.lineTo(colX + traceW, audY); ctx.stroke()
            if (audio.hasAudio && audio.bars.length > 1) {
                var n = audio.bars.length
                ctx.beginPath()
                for (var i = 0; i < n; i++) {
                    var x = colX + (i / (n - 1)) * traceW
                    var amp = (audio.bars[i] || 0) * 15.5 * (i % 2 === 0 ? -1 : 1)
                    if (i === 0) ctx.moveTo(x, audY + amp); else ctx.lineTo(x, audY + amp)
                }
                HudTheme.strokeGlow(ctx, HudTheme.amberGold, 1.35, HudTheme.orangeGlow, 4.5, 0.44)
                ctx.strokeStyle = HudTheme.accentRgba(0.65); ctx.lineWidth = 1.3
                for (var bi = 0; bi < n; bi += 2) {
                    var bx = colX + (bi / (n - 1)) * traceW, bh = (audio.bars[bi] || 0) * 11.0
                    ctx.beginPath(); ctx.moveTo(bx, audY - bh); ctx.lineTo(bx, audY + bh); ctx.stroke()
                }
            }
            ctx.restore()

            // Straight horizontal CPU/EEG
            ctx.save()
            var cpuY = 632
            ctx.fillStyle = "rgba(8,9,10,0.55)"; ctx.fillRect(colX - 2, cpuY - 22, traceW + 4, 26)
            ctx.font = "bold 8.5px '" + HudTheme.fontMono + "'"
            ctx.fillStyle = telemetry.cpuPct >= 0 ? HudTheme.whiteSoft : HudTheme.steel
            ctx.textAlign = "right"; ctx.textBaseline = "middle"
            ctx.fillText(telemetry.cpuPct >= 0 ? (telemetry.cpuPct + "%") : "--", colX + traceW, 602)
            ctx.strokeStyle = "rgba(255,255,255,0.22)"; ctx.lineWidth = 0.8
            ctx.beginPath(); ctx.moveTo(colX, cpuY); ctx.lineTo(colX + traceW, cpuY); ctx.stroke()
            var hist = telemetry.cpuHistory
            if (hist.length >= 2) {
                ctx.beginPath()
                for (var hi = 0; hi < hist.length; hi++) {
                    var hx = colX + (hi / (hist.length - 1)) * traceW
                    var hy = cpuY - (HudTheme.clamp(hist[hi] || 0, 0, 1) * 19)
                    if (hi === 0) ctx.moveTo(hx, hy); else ctx.lineTo(hx, hy)
                }
                ctx.strokeStyle = "rgba(237,240,242,0.88)"; ctx.lineWidth = 1.2; ctx.stroke()
            }
            ctx.restore()

            // Straight horizontal RT PWR / AC ONLY
            ctx.save()
            var pwrY = 668, hasBat = telemetry.batPct >= 0
            var batN = hasBat ? HudTheme.clamp(telemetry.batPct / 100.0, 0, 1) : 0
            var batStr = hardware.hasBattery
                       ? (hasBat ? (telemetry.batPct + "% " + (telemetry.batPowerW >= 0 ? telemetry.batPowerW.toFixed(1) + "W" : "")) : "N/A")
                       : "AC ONLY"
            ctx.font = "bold 8.5px '" + HudTheme.fontMono + "'"
            ctx.fillStyle = hasBat || !hardware.hasBattery ? HudTheme.whiteSoft : HudTheme.steel
            ctx.textAlign = "right"; ctx.textBaseline = "middle"
            ctx.fillText(batStr, colX + traceW, 652)
            var pSegs = 18, pAct = hasBat ? Math.round(batN * pSegs) : (hardware.hasBattery ? 0 : pSegs)
            var segStep = traceW / pSegs
            for (var ps = 0; ps < pSegs; ps++) {
                ctx.fillStyle = ps < pAct ? (hasBat && telemetry.batPct <= 20 ? HudTheme.redHot : HudTheme.redCore) : "rgba(255,255,255,0.10)"
                ctx.fillRect(colX + ps * segStep, pwrY - 4, segStep - 1.8, 9)
            }
            ctx.restore()

            // Dynamic machine callout above 3D chassis
            var hasCpuTemp = telemetry.cpuTemp >= 0
            var statusTxt = !hasCpuTemp ? "--" : (telemetry.cpuTemp >= 75 ? "CRITICAL" : (telemetry.cpuTemp >= 58 ? "ELEVATED" : "NOMINAL"))
            var statusCol = !hasCpuTemp ? HudTheme.silver : (telemetry.cpuTemp >= 75 ? HudTheme.redHot : (telemetry.cpuTemp >= 58 ? HudTheme.amberHot : HudTheme.white))
            var cpuTempStr = hasCpuTemp ? (telemetry.cpuTemp + "°C") : "--°"
            var gpuLine = hardware.hasDiscreteGpu
                        ? ("DGPU " + (telemetry.gpuState === "active" ? "ACTIVE" : (telemetry.gpuState === "suspended" ? "SUSPENDED" : "--")))
                        : "IGPU ONLY"
            ctx.save()
            ctx.strokeStyle = statusCol; ctx.lineWidth = 1.1
            ctx.beginPath(); ctx.moveTo(616, 444); ctx.lineTo(598, 398); ctx.lineTo(748, 398); ctx.stroke()
            ctx.fillStyle = statusCol; ctx.beginPath(); ctx.arc(616, 444, 2.8, 0, Math.PI * 2); ctx.fill()
            ctx.font = "bold 10px '" + HudTheme.fontDisplay + "'"; ctx.fillStyle = statusCol; ctx.textAlign = "left"
            ctx.fillText(hardware.shortTag + " // " + statusTxt, 602, 374)
            ctx.font = "7.5px '" + HudTheme.fontMono + "'"; ctx.fillStyle = "rgba(237,240,242,0.70)"
            ctx.fillText("CORE " + cpuTempStr + "  " + gpuLine, 602, 389)
            ctx.restore()

            ctx.save()
            ctx.font = "bold 8px '" + HudTheme.fontMono + "'"
            ctx.fillStyle = audio.hasAudio ? HudTheme.amberHot : "rgba(237,240,242,0.44)"
            ctx.textAlign = "left"
            ctx.fillText(!audio.cavaAvailable ? "○ CAVA MISSING" : (audio.hasAudio ? "● AUDIO LIVE" : "○ AUDIO SILENT"), 400, 526)
            ctx.restore()
        }
    }

    Connections { target: root.telemetry; function onTelemetryUpdated() { wingLive.requestPaint() } }
    Connections { target: root.audio; function onAudioUpdated() { wingLive.requestPaint() } }
    Connections { target: root.hardware; function onProfileReady() { wingLive.requestPaint() } }
    Connections { target: HudTheme; function onActivePaletteChanged() { wingLive.requestPaint() } }
}
