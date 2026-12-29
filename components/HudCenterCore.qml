import QtQuick
import hari.starkhud.theme 1.0

Item {
    id: root
    required property var telemetry
    required property var audio
    required property var hardware

    width: HudTheme.designW
    height: HudTheme.designH

    Canvas {
        id: staticCore
        anchors.fill: parent
        Component.onCompleted: requestPaint()
        Connections { target: HudTheme; function onActivePaletteChanged() { staticCore.requestPaint() } }

        onPaint: {
            var ctx = getContext("2d")
            var cx = HudTheme.coreCx, cy = HudTheme.coreCy
            ctx.clearRect(0, 0, width, height)

            ctx.save()
            ctx.beginPath()
            ctx.arc(cx, cy, 355, HudTheme.deg2rad(-58), HudTheme.deg2rad(60), false)
            ctx.strokeStyle = "rgba(255,255,255,0.14)"; ctx.lineWidth = 1.2; ctx.stroke()

            var domeGrad = ctx.createRadialGradient(cx, cy, 120, cx, cy, 355)
            domeGrad.addColorStop(0.0, "rgba(18,20,22,0.30)")
            domeGrad.addColorStop(0.75, "rgba(16,17,19,0.55)")
            domeGrad.addColorStop(1.0, "rgba(12,12,13,0.15)")
            ctx.fillStyle = domeGrad
            ctx.beginPath(); ctx.arc(cx, cy, 355, 0, Math.PI * 2); ctx.fill()

            for (var deg = -56; deg <= 56; deg += 2) {
                var rad = HudTheme.deg2rad(deg), major = (deg % 10 === 0)
                ctx.beginPath()
                ctx.strokeStyle = major ? "rgba(237,240,242,0.55)" : "rgba(237,240,242,0.22)"
                ctx.lineWidth = major ? 1.4 : 0.8
                ctx.moveTo(cx + Math.cos(rad) * (major ? 338 : 347), cy + Math.sin(rad) * (major ? 338 : 347))
                ctx.lineTo(cx + Math.cos(rad) * 355, cy + Math.sin(rad) * 355)
                ctx.stroke()
            }

            var brackets = [-45, 45]
            for (var b = 0; b < brackets.length; b++) {
                var bRad = HudTheme.deg2rad(brackets[b])
                ctx.save()
                ctx.translate(cx + Math.cos(bRad) * 392, cy + Math.sin(bRad) * 392)
                ctx.rotate(bRad)
                ctx.fillStyle = HudTheme.redHot; ctx.fillRect(-16, -2.5, 22, 5)
                ctx.strokeStyle = "rgba(255,255,255,0.65)"; ctx.lineWidth = 1.2
                ctx.beginPath(); ctx.moveTo(-26, -16); ctx.lineTo(-26, 16); ctx.stroke()
                for (var t = -20; t <= 20; t += 5) {
                    ctx.beginPath(); ctx.strokeStyle = "rgba(255,255,255,0.4)"; ctx.lineWidth = 1
                    ctx.moveTo(-26, t); ctx.lineTo(-34, t); ctx.stroke()
                }
                ctx.restore()
            }

            ctx.beginPath(); ctx.moveTo(cx, cy - 344); ctx.lineTo(cx - 4, cy - 337); ctx.lineTo(cx + 4, cy - 337); ctx.closePath()
            ctx.fillStyle = HudTheme.whiteSoft; ctx.fill()

            ctx.font = "bold 9.5px '" + HudTheme.fontMono + "'"
            ctx.fillStyle = "rgba(237,240,242,0.66)"
            ctx.textAlign = "center"; ctx.textBaseline = "middle"
            var leftLabels = [{d:-52,t:"0"},{d:-40.5,t:"25"},{d:-29,t:"50"},{d:-17.5,t:"75"},{d:-6,t:"100"}]
            for (var ll = 0; ll < leftLabels.length; ll++) {
                var lRad = HudTheme.deg2rad(leftLabels[ll].d)
                ctx.fillText(leftLabels[ll].t, cx + Math.cos(lRad) * 266, cy + Math.sin(lRad) * 266)
            }
            var memRad = HudTheme.deg2rad(-29)
            ctx.font = "bold 8.5px '" + HudTheme.fontMono + "'"; ctx.fillStyle = HudTheme.amberHot
            ctx.fillText("MEM", cx + Math.cos(memRad) * 284, cy + Math.sin(memRad) * 284)

            ctx.font = "bold 9.5px '" + HudTheme.fontMono + "'"; ctx.fillStyle = "rgba(237,240,242,0.66)"
            var rightLabels = [{d:8,t:"0"},{d:20,t:"25"},{d:32,t:"50"},{d:44,t:"75"},{d:56,t:"100"}]
            for (var rl = 0; rl < rightLabels.length; rl++) {
                var rRad = HudTheme.deg2rad(rightLabels[rl].d)
                ctx.fillText(rightLabels[rl].t, cx + Math.cos(rRad) * 282, cy + Math.sin(rRad) * 282)
            }
            var cpuLblRad = HudTheme.deg2rad(32)
            ctx.font = "bold 8.5px '" + HudTheme.fontMono + "'"; ctx.fillStyle = HudTheme.orangeGlow
            ctx.fillText("CPU", cx + Math.cos(cpuLblRad) * 305, cy + Math.sin(cpuLblRad) * 305)

            ctx.beginPath(); ctx.arc(cx, cy, 355, HudTheme.deg2rad(142), HudTheme.deg2rad(202), false)
            ctx.strokeStyle = "rgba(255,255,255,0.28)"; ctx.lineWidth = 1.5; ctx.stroke()
            ctx.beginPath(); ctx.arc(cx, cy, 344, HudTheme.deg2rad(150), HudTheme.deg2rad(194), false)
            HudTheme.strokeGlow(ctx, HudTheme.redCore, 3.5, HudTheme.redHot, 9, 0.25)

            ctx.beginPath(); ctx.arc(cx, cy, 298, 0, Math.PI * 2)
            ctx.strokeStyle = "rgba(255,255,255,0.12)"; ctx.lineWidth = 1; ctx.stroke()

            var rings = [
                {r:222,a:0.20,w:1.0,dash:[]}, {r:212,a:0.14,w:0.8,dash:[3,5]},
                {r:186,a:0.30,w:1.3,dash:[]}, {r:162,a:0.16,w:0.9,dash:[8,4]}, {r:140,a:0.36,w:1.2,dash:[]}
            ]
            for (var ri = 0; ri < rings.length; ri++) {
                ctx.beginPath(); ctx.setLineDash(rings[ri].dash)
                ctx.arc(cx, cy, rings[ri].r, 0, Math.PI * 2)
                ctx.strokeStyle = "rgba(237,240,242," + rings[ri].a + ")"; ctx.lineWidth = rings[ri].w; ctx.stroke()
            }
            ctx.setLineDash([])

            for (var td = 0; td < 360; td += 4) {
                var tr = HudTheme.deg2rad(td), isM = (td % 20 === 0)
                ctx.beginPath()
                ctx.strokeStyle = isM ? "rgba(237,240,242,0.45)" : "rgba(237,240,242,0.16)"
                ctx.lineWidth = isM ? 1.2 : 0.7
                ctx.moveTo(cx + Math.cos(tr) * (isM ? 166 : 171), cy + Math.sin(tr) * (isM ? 166 : 171))
                ctx.lineTo(cx + Math.cos(tr) * 179, cy + Math.sin(tr) * 179); ctx.stroke()
            }

            ctx.beginPath(); ctx.arc(cx, cy, 134, 0, Math.PI * 2)
            ctx.fillStyle = "rgba(6,7,8,0.78)"; ctx.fill()

            var spokes = [0, 120, 240]
            for (var s = 0; s < spokes.length; s++) {
                var sr = HudTheme.deg2rad(spokes[s] + 180)
                ctx.beginPath(); ctx.strokeStyle = "rgba(237,240,242,0.48)"; ctx.lineWidth = 1.6
                ctx.moveTo(cx + Math.cos(sr) * 32, cy + Math.sin(sr) * 32)
                ctx.lineTo(cx + Math.cos(sr) * 118, cy + Math.sin(sr) * 118); ctx.stroke()
                ctx.beginPath(); ctx.strokeStyle = "rgba(255,255,255,0.26)"; ctx.lineWidth = 1
                ctx.moveTo(cx + Math.cos(sr - 0.08) * 102, cy + Math.sin(sr - 0.08) * 102)
                ctx.lineTo(cx + Math.cos(sr) * 110, cy + Math.sin(sr) * 110)
                ctx.lineTo(cx + Math.cos(sr + 0.08) * 102, cy + Math.sin(sr + 0.08) * 102); ctx.stroke()
            }

            ctx.font = "bold 12px '" + HudTheme.fontDisplay + "'"
            ctx.fillStyle = HudTheme.white; ctx.textAlign = "center"; ctx.textBaseline = "middle"
            HudTheme.drawCurvedText(ctx, "STANDBY", cx, cy, 88, 0, 7.8, false)
            ctx.fillStyle = HudTheme.silver
            HudTheme.drawCurvedText(ctx, "STATS", cx, cy, 88, 240, 8.2, true)
            HudTheme.drawCurvedText(ctx, "AUDIO", cx, cy, 88, 120, 8.2, true)

            for (var ab = 0; ab < 3; ab++) {
                ctx.beginPath(); ctx.arc(cx, cy, 62, HudTheme.deg2rad(ab * 120 - 38), HudTheme.deg2rad(ab * 120 + 38), false)
                ctx.strokeStyle = ab === 0 ? "rgba(237,240,242,0.55)" : "rgba(237,240,242,0.22)"
                ctx.lineWidth = ab === 0 ? 2.0 : 1.0; ctx.stroke()
            }

            ctx.beginPath(); ctx.arc(cx, cy, 24, 0, Math.PI * 2); ctx.strokeStyle = "rgba(237,240,242,0.45)"; ctx.lineWidth = 1.2; ctx.stroke()
            ctx.beginPath(); ctx.arc(cx, cy, 13, 0, Math.PI * 2); ctx.strokeStyle = HudTheme.redHot; ctx.lineWidth = 1.5; ctx.stroke()
            ctx.beginPath(); ctx.arc(cx, cy, 3, 0, Math.PI * 2); ctx.fillStyle = HudTheme.white; ctx.fill()

            ctx.strokeStyle = "rgba(237,240,242,0.25)"; ctx.lineWidth = 1
            ctx.beginPath()
            ctx.moveTo(cx - 196, cy); ctx.lineTo(cx - 134, cy); ctx.moveTo(cx + 134, cy); ctx.lineTo(cx + 196, cy)
            ctx.moveTo(cx, cy - 196); ctx.lineTo(cx, cy - 134); ctx.moveTo(cx, cy + 134); ctx.lineTo(cx, cy + 196)
            ctx.stroke()

            ctx.beginPath(); ctx.arc(cx, cy, 168, HudTheme.deg2rad(118), HudTheme.deg2rad(154), false)
            ctx.strokeStyle = "rgba(237,240,242,0.45)"; ctx.lineWidth = 1.2; ctx.stroke()
            ctx.beginPath(); ctx.arc(cx, cy, 206, HudTheme.deg2rad(118), HudTheme.deg2rad(154), false)
            ctx.strokeStyle = "rgba(237,240,242,0.28)"; ctx.lineWidth = 1.0; ctx.stroke()
            ctx.restore()
        }
    }

    Canvas {
        id: dynamicCore
        anchors.fill: parent
        Component.onCompleted: requestPaint()

        onPaint: {
            var ctx = getContext("2d")
            var cx = HudTheme.coreCx, cy = HudTheme.coreCy
            ctx.clearRect(0, 0, width, height)

            var cpuValid = telemetry.cpuPct >= 0, ramValid = telemetry.ramPct >= 0
            var volValid = !telemetry.volumeMuted && telemetry.volumePct >= 0
            var cpuNorm = cpuValid ? HudTheme.clamp(telemetry.cpuPct / 100.0, 0, 1) : 0
            var ramNorm = ramValid ? HudTheme.clamp(telemetry.ramPct / 100.0, 0, 1) : 0
            var volNorm = volValid ? HudTheme.clamp(telemetry.volumePct / 100.0, 0, 1) : 0
            var audBass = audio.hasAudio ? HudTheme.clamp(audio.bass, 0, 1) : 0

            for (var seg = 0; seg < 3; seg++) {
                var s0 = seg * 120 + 18
                ctx.beginPath(); ctx.arc(cx, cy, 201, HudTheme.deg2rad(s0), HudTheme.deg2rad(s0 + 52), false)
                ctx.strokeStyle = seg === 0 ? HudTheme.accentRgba(0.45) : "rgba(237,240,242,0.22)"
                ctx.lineWidth = 2.0; ctx.stroke()
            }

            ctx.save()
            ctx.setLineDash([2, 8])
            ctx.beginPath(); ctx.arc(cx, cy, 148, HudTheme.deg2rad(-4), HudTheme.deg2rad(312), false)
            ctx.strokeStyle = HudTheme.warmRgba(0.32); ctx.lineWidth = 1.5; ctx.stroke()
            ctx.setLineDash([]); ctx.restore()

            HudTheme.drawRadialTicks(ctx, cx, cy, 226, 252, -52, -6, 24, ramValid ? Math.round(ramNorm * 24) : 0,
                                     telemetry.ramPct >= 80 ? HudTheme.redHot : HudTheme.amberHot,
                                     "rgba(237,240,242,0.14)", 2.2, 3.6)
            HudTheme.drawRadialTicks(ctx, cx, cy, 240, 268, 6, 62, 30, cpuValid ? Math.round(cpuNorm * 30) : 0,
                                     telemetry.cpuPct > 75 ? HudTheme.redHot : HudTheme.orangeGlow,
                                     "rgba(237,240,242,0.14)", 2.2, 3.8)
            HudTheme.drawRadialTicks(ctx, cx, cy, 224, 234, 6, 62, 18, cpuValid ? Math.round(cpuNorm * 18) : 0,
                                     HudTheme.redCore, "rgba(237,240,242,0.12)", 1.5, 2.2)

            if (audio.hasAudio) {
                var eqBars = audio.bars
                for (var eb = 0; eb < 24; eb++) {
                    var eRad = HudTheme.deg2rad(68 + eb * 2.5)
                    var barVal = (eqBars && eqBars.length > eb) ? eqBars[eb] : 0
                    if (barVal <= 0.005) continue
                    var len = barVal * 30
                    ctx.beginPath()
                    ctx.strokeStyle = barVal > 0.55 ? HudTheme.amberHot : (barVal > 0.25 ? HudTheme.redHot : HudTheme.orangeGlow)
                    ctx.lineWidth = 2.6
                    ctx.moveTo(cx + Math.cos(eRad) * 212, cy + Math.sin(eRad) * 212)
                    ctx.lineTo(cx + Math.cos(eRad) * (212 + len), cy + Math.sin(eRad) * (212 + len))
                    ctx.stroke()
                }
                if (audBass > 0.08) {
                    ctx.beginPath(); ctx.arc(cx, cy, 128 + audBass * 8, 0, Math.PI * 2)
                    ctx.strokeStyle = HudTheme.accentRgba((0.12 + audBass * 0.38).toFixed(3))
                    ctx.lineWidth = 1.5 + audBass * 2.0; ctx.stroke()
                }
            }

            HudTheme.drawRadialTicks(ctx, cx, cy, 314, 332, 146, 200, 28, volValid ? Math.round(volNorm * 28) : 0,
                                     HudTheme.redHot, "rgba(255,255,255,0.12)", 2.2, 3.2)

            // Status Hex Pods
            var netActive = (telemetry.localIp !== "" || telemetry.wifiSignal > 0 || telemetry.netRxKbs > 0 || telemetry.netTxKbs > 0)
            var netHot = (telemetry.netRxKbs >= 0 && telemetry.netTxKbs >= 0 && (telemetry.netRxKbs + telemetry.netTxKbs > 2))
            var sndActive = audio.hasAudio || (telemetry.volumePct >= 0 && !telemetry.volumeMuted)
            var gpuActive = (telemetry.gpuState === "active")
            var gpuLabel = hardware.hasDiscreteGpu ? "GPU" : "IGPU"
            var pods = [
                {deg:-38, r:196, col:audio.hasAudio ? HudTheme.amberHot : HudTheme.amberGold, label:"SND", active:sndActive},
                {deg:-14, r:196, col:netHot ? HudTheme.redHot : HudTheme.redCore, label:"NET", active:netActive},
                {deg:-26, r:166, col:gpuActive ? HudTheme.orangeGlow : HudTheme.steel, label:gpuLabel, active:gpuActive || !hardware.hasDiscreteGpu}
            ]
            for (var p = 0; p < pods.length; p++) {
                var pod = pods[p], pRad = HudTheme.deg2rad(pod.deg)
                ctx.save()
                ctx.translate(cx + Math.cos(pRad) * pod.r, cy + Math.sin(pRad) * pod.r)
                ctx.beginPath()
                for (var k = 0; k < 6; k++) {
                    var a = Math.PI / 6 + k * Math.PI / 3
                    if (k === 0) ctx.moveTo(Math.cos(a) * 18, Math.sin(a) * 18); else ctx.lineTo(Math.cos(a) * 18, Math.sin(a) * 18)
                }
                ctx.closePath()
                ctx.fillStyle = pod.active ? "rgba(28, 16, 12, 0.85)" : "rgba(18,20,22,0.78)"; ctx.fill()
                ctx.strokeStyle = pod.active ? pod.col : "rgba(237,240,242,0.32)"; ctx.lineWidth = pod.active ? 2.0 : 1.1; ctx.stroke()
                ctx.fillStyle = pod.active ? HudTheme.white : HudTheme.silver
                ctx.font = "bold 7.5px '" + HudTheme.fontMono + "'"
                ctx.textAlign = "center"; ctx.textBaseline = "middle"
                ctx.fillText(pod.label, 0, 0.5)
                ctx.restore()
            }

            // Centered horizontal clock frame in crown
            ctx.save()
            var clkW = 152, clkH = 40, clkX = cx - clkW / 2, clkY = cy - 328
            ctx.fillStyle = "rgba(8,9,10,0.82)"; ctx.fillRect(clkX, clkY, clkW, clkH)
            ctx.strokeStyle = "rgba(237,240,242,0.28)"; ctx.lineWidth = 1.0; ctx.strokeRect(clkX, clkY, clkW, clkH)
            ctx.fillStyle = HudTheme.redCore
            ctx.fillRect(clkX, clkY, 24, 2); ctx.fillRect(clkX + clkW - 24, clkY, 24, 2)
            ctx.fillRect(clkX, clkY + clkH - 1.5, clkW, 1.5)

            var hhmm = telemetry.timeHHMM.length > 0 ? telemetry.timeHHMM : "--:--"
            var ss = telemetry.timeSS.length > 0 ? telemetry.timeSS : "--"
            ctx.textAlign = "center"; ctx.textBaseline = "middle"
            ctx.font = "italic bold 26px '" + HudTheme.fontDisplay + "'"; ctx.fillStyle = HudTheme.white
            ctx.fillText(hhmm, cx - 18, clkY + 16)
            ctx.textAlign = "left"; ctx.font = "bold 11px '" + HudTheme.fontMono + "'"; ctx.fillStyle = HudTheme.orangeGlow
            ctx.fillText(":" + ss, cx + 18, clkY + 18)
            ctx.textAlign = "center"; ctx.font = "bold 8.5px '" + HudTheme.fontMono + "'"; ctx.fillStyle = "rgba(237,240,242,0.68)"
            ctx.fillText(telemetry.dayStr + "  •  " + telemetry.dateStr, cx, clkY + 32)
            ctx.restore()

            // Bottom-right slanted TMP / PRC / LOD readouts
            ctx.save()
            ctx.font = "bold 14px '" + HudTheme.fontDisplay + "'"; ctx.textAlign = "center"; ctx.textBaseline = "middle"
            var brItems = [
                {deg:124, v:telemetry.cpuTemp >= 0 ? telemetry.cpuTemp + "°" : "--", l:"TMP"},
                {deg:136, v:telemetry.procCount >= 0 ? telemetry.procCount + "" : "--", l:"PRC"},
                {deg:148, v:telemetry.loadAvg1 >= 0 ? telemetry.loadAvg1.toFixed(1) : "--", l:"LOD"}
            ]
            for (var bi = 0; bi < brItems.length; bi++) {
                var bd = HudTheme.deg2rad(brItems[bi].deg)
                ctx.save()
                ctx.translate(cx + Math.cos(bd) * 187, cy + Math.sin(bd) * 187)
                ctx.rotate(bd - Math.PI / 2)
                ctx.fillStyle = HudTheme.white; ctx.fillText(brItems[bi].v, 0, -4)
                ctx.font = "7px '" + HudTheme.fontMono + "'"; ctx.fillStyle = HudTheme.amberHot
                ctx.fillText(brItems[bi].l, 0, 7)
                ctx.font = "bold 14px '" + HudTheme.fontDisplay + "'"
                ctx.restore()
            }
            ctx.restore()

            // Cyan micro-reactor accent
            var cyRad = HudTheme.deg2rad(134)
            ctx.save()
            ctx.translate(cx + Math.cos(cyRad) * 268, cy + Math.sin(cyRad) * 268)
            ctx.beginPath(); ctx.arc(0, 0, 14, 0, Math.PI * 2); ctx.fillStyle = "rgba(18,42,54,0.72)"; ctx.fill()
            ctx.strokeStyle = HudTheme.cyanAccent; ctx.lineWidth = 1.6; ctx.stroke()
            ctx.beginPath(); ctx.arc(0, 0, 7, 0, Math.PI * 2); ctx.strokeStyle = "rgba(255,255,255,0.8)"; ctx.lineWidth = 1.0; ctx.stroke()
            ctx.beginPath(); ctx.arc(0, 0, 2.5, 0, Math.PI * 2); ctx.fillStyle = HudTheme.cyanAccent; ctx.fill()
            ctx.beginPath(); ctx.arc(0, 0, 20, 0, Math.PI * 2); ctx.strokeStyle = "rgba(88,209,255,0.28)"; ctx.lineWidth = 2.0; ctx.stroke()
            ctx.restore()

            // Bottom-center uptime & GPU/PWR/media line
            ctx.save()
            ctx.font = "bold 10px '" + HudTheme.fontMono + "'"; ctx.textAlign = "center"
            ctx.fillStyle = "rgba(237,240,242,0.58)"
            var ifTxt = telemetry.netIface.length > 0 ? telemetry.netIface.toUpperCase() : "--"
            ctx.fillText("UPTIME " + telemetry.uptimeShort + "   |   " + ifTxt, cx, cy + 258)
            if (telemetry.mediaTitle.length > 0) {
                ctx.fillStyle = HudTheme.amberHot
                var label = (telemetry.mediaPlaying ? "▶ " : "❚❚ ") + telemetry.mediaTitle
                if (label.length > 34) label = label.substring(0, 33) + "…"
                ctx.fillText(label.toUpperCase(), cx, cy + 274)
            } else {
                var gpuLabelTxt = hardware.hasDiscreteGpu ? ("DGPU: " + (telemetry.gpuState || "--").toUpperCase()) : "GPU: INTEGRATED"
                var batTxt = telemetry.batStatus ? telemetry.batStatus.toUpperCase() : "PWR --"
                ctx.fillStyle = gpuActive ? HudTheme.orangeGlow : "rgba(149,155,162,0.70)"
                ctx.fillText(gpuLabelTxt + "   //   " + batTxt, cx, cy + 274)
            }
            ctx.restore()
        }
    }

    Connections { target: root.telemetry; function onTelemetryUpdated() { dynamicCore.requestPaint() } }
    Connections { target: root.audio; function onAudioUpdated() { dynamicCore.requestPaint() } }
    Connections { target: root.hardware; function onProfileReady() { dynamicCore.requestPaint() } }
    Connections { target: HudTheme; function onActivePaletteChanged() { dynamicCore.requestPaint() } }
}
