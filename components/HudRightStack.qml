import QtQuick
import hari.starkhud.theme 1.0

// Concentric radial curved "ENVIRONMENTALS" panel on right side of center core.
Canvas {
    id: root
    required property var telemetry
    required property var hardware
    width: HudTheme.designW
    height: HudTheme.designH

    onPaint: {
        var ctx = getContext("2d")
        var cx = HudTheme.coreCx, cy = HudTheme.coreCy
        ctx.clearRect(0, 0, width, height)

        var innerR = 274, outerR = 420, startDeg = 60, endDeg = 105.5
        HudTheme.annularSector(ctx, cx, cy, innerR, outerR, startDeg, endDeg)
        var bg = ctx.createRadialGradient(cx, cy, innerR, cx, cy, outerR)
        bg.addColorStop(0.0, "rgba(18,19,22,0.84)")
        bg.addColorStop(0.6, "rgba(12,13,15,0.88)")
        bg.addColorStop(1.0, "rgba(9,10,12,0.82)")
        ctx.fillStyle = bg; ctx.fill()
        ctx.strokeStyle = "rgba(237,240,242,0.36)"; ctx.lineWidth = 1.2; ctx.stroke()

        ctx.beginPath(); ctx.arc(cx, cy, outerR + 7, HudTheme.deg2rad(startDeg + 2.5), HudTheme.deg2rad(endDeg - 2.5), false)
        ctx.strokeStyle = HudTheme.redCore; ctx.lineWidth = 2.6; ctx.stroke()

        ctx.beginPath(); ctx.arc(cx, cy, innerR - 4, HudTheme.deg2rad(startDeg + 2), HudTheme.deg2rad(endDeg - 2), false)
        ctx.strokeStyle = "rgba(237,240,242,0.16)"; ctx.lineWidth = 0.9; ctx.stroke()

        var hdrRad = HudTheme.deg2rad(63.0)
        ctx.save()
        ctx.translate(cx + Math.cos(hdrRad) * (innerR + 12), cy + Math.sin(hdrRad) * (innerR + 12))
        ctx.rotate(hdrRad)
        ctx.font = "bold 10.5px '" + HudTheme.fontDisplay + "'"
        ctx.fillStyle = HudTheme.white; ctx.textAlign = "left"; ctx.textBaseline = "middle"
        ctx.fillText("ENVIRONMENTALS", 0, 0)
        ctx.restore()

        // Fourth row adapts gracefully for desktops without battery (shows LOAD % or N/A!)
        var row4Lbl = hardware.hasBattery ? "BATT" : "LOAD"
        var row4Pct = hardware.hasBattery ? telemetry.batPct
                    : (telemetry.loadAvg1 >= 0 ? Math.min(100, Math.round(telemetry.loadAvg1 * 25)) : -1)
        var row4Hot = hardware.hasBattery ? (telemetry.batPct >= 0 && telemetry.batPct <= 20)
                    : (row4Pct >= 80)

        var rows = [
            {lbl:"CPU",    pct:telemetry.cpuPct,  hot:telemetry.cpuPct >= 75},
            {lbl:"RAM",    pct:telemetry.ramPct,  hot:telemetry.ramPct >= 80},
            {lbl:"DISK",   pct:telemetry.diskPct, hot:telemetry.diskPct >= 85},
            {lbl:row4Lbl,  pct:row4Pct,           hot:row4Hot}
        ]

        var rIn = 284, rOut = 410, rowSpan = 8.2, rowGap = 1.6, firstStart = 66.2
        for (var i = 0; i < rows.length; i++) {
            var r = rows[i]
            var d0 = firstStart + i * (rowSpan + rowGap), d1 = d0 + rowSpan
            var dMid = (d0 + d1) * 0.5, midRad = HudTheme.deg2rad(dMid)
            var isValid = r.pct >= 0, isHot = isValid && r.hot
            var pctNorm = isValid ? HudTheme.clamp(r.pct / 100.0, 0, 1) : 0

            HudTheme.annularSector(ctx, cx, cy, rIn, rOut, d0, d1)
            ctx.fillStyle = "rgba(7,8,9,0.90)"; ctx.fill()
            ctx.strokeStyle = isHot ? HudTheme.accentRgba(0.85) : (isValid ? "rgba(237,240,242,0.52)" : "rgba(99,105,112,0.45)")
            ctx.lineWidth = 1.1; ctx.stroke()

            HudTheme.annularSector(ctx, cx, cy, rIn, rIn + 4.5, d0, d1)
            ctx.fillStyle = isHot ? HudTheme.redHot : (isValid && pctNorm > 0.5 ? HudTheme.orangeGlow : (isValid ? HudTheme.redDeep : HudTheme.slateDark))
            ctx.fill()

            ctx.beginPath(); ctx.arc(cx, cy, rOut + 0.5, HudTheme.deg2rad(d0), HudTheme.deg2rad(d0 + 1.3), false)
            ctx.strokeStyle = isValid ? HudTheme.white : HudTheme.steel; ctx.lineWidth = 2.6; ctx.stroke()

            var segs = 10, activeSegs = isValid ? Math.round(pctNorm * segs) : 0
            var barRIn = 358, barROut = 403, barPad = 1.15
            var segStep = ((d1 - d0) - barPad * 2) / segs
            for (var s = 0; s < segs; s++) {
                var sd1 = (d1 - barPad) - s * segStep, sd0 = sd1 - segStep * 0.58
                HudTheme.annularSector(ctx, cx, cy, barRIn, barROut, sd0, sd1)
                ctx.fillStyle = s < activeSegs ? (isHot ? HudTheme.redHot : HudTheme.redCore) : "rgba(255,255,255,0.08)"
                ctx.fill()
            }

            ctx.save()
            ctx.translate(cx + Math.cos(midRad) * (rIn + 11), cy + Math.sin(midRad) * (rIn + 11))
            ctx.rotate(midRad)
            var txt = isValid ? ((r.pct < 10 ? "0" : "") + r.pct + "%") : "--"
            ctx.font = "italic bold " + (isValid && r.pct >= 100 ? "28" : "33") + "px '" + HudTheme.fontDisplay + "'"
            ctx.fillStyle = isValid ? (isHot ? "#ffede8" : HudTheme.white) : HudTheme.steel
            ctx.textAlign = "left"; ctx.textBaseline = "middle"; ctx.fillText(txt, 0, 1)
            ctx.restore()

            var lblRad = HudTheme.deg2rad(d0 + 2.0)
            ctx.save()
            ctx.translate(cx + Math.cos(lblRad) * (barROut - 1), cy + Math.sin(lblRad) * (barROut - 1))
            ctx.rotate(lblRad)
            ctx.font = "bold 8.5px '" + HudTheme.fontMono + "'"
            ctx.fillStyle = isHot ? HudTheme.amberHot : (isValid ? HudTheme.whiteSoft : HudTheme.silver)
            ctx.textAlign = "right"; ctx.textBaseline = "middle"; ctx.fillText(r.lbl, 0, 0)
            ctx.restore()
        }
    }

    Connections { target: root.telemetry; function onTelemetryUpdated() { root.requestPaint() } }
    Connections { target: root.hardware; function onProfileReady() { root.requestPaint() } }
    Connections { target: HudTheme; function onActivePaletteChanged() { root.requestPaint() } }
    Component.onCompleted: requestPaint()
}
