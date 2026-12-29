import QtQuick
import hari.starkhud.theme 1.0

Canvas {
    id: root
    required property var telemetry
    required property var hardware

    width: HudTheme.designW
    height: HudTheme.designH
    Component.onCompleted: requestPaint()

    onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)

        ctx.save()
        ctx.translate(656, 804)
        ctx.rotate(0.54)

        ctx.beginPath()
        ctx.moveTo(-148, -76); ctx.lineTo(148, -76); ctx.lineTo(132, 76); ctx.lineTo(-136, 76); ctx.closePath()
        ctx.fillStyle = "rgba(10,11,13,0.90)"; ctx.fill()
        ctx.strokeStyle = "rgba(237,240,242,0.40)"; ctx.lineWidth = 1.25; ctx.stroke()

        ctx.strokeStyle = HudTheme.redCore; ctx.lineWidth = 2.0
        ctx.beginPath(); ctx.moveTo(-136, 78); ctx.lineTo(42, 78); ctx.stroke()

        ctx.font = "bold 11px '" + HudTheme.fontDisplay + "'"
        ctx.fillStyle = HudTheme.whiteSoft; ctx.textAlign = "left"; ctx.textBaseline = "middle"
        ctx.fillText("THERMALS // COOLING", -124, 58)

        var maxRpm = Math.max(1000, telemetry.maxFanRpm)
        var maxK = maxRpm / 1000.0
        ctx.font = "bold 7.5px '" + HudTheme.fontMono + "'"
        ctx.fillStyle = "rgba(237,240,242,0.62)"; ctx.textAlign = "center"
        for (var sc = 0; sc <= 4; sc++) {
            var sx = -112 + sc * 34
            var lbl = sc === 0 ? "0" : (maxK * sc / 4.0).toFixed(1) + "K"
            ctx.fillText(lbl, sx, 40)
            ctx.beginPath(); ctx.strokeStyle = "rgba(237,240,242,0.32)"; ctx.lineWidth = 1
            ctx.moveTo(sx, 28); ctx.lineTo(sx, 33); ctx.stroke()
        }

        var f1Valid = telemetry.fan1Rpm >= 0
        var f2Valid = telemetry.fan2Rpm >= 0
        var tValid  = telemetry.cpuTemp >= 0
        var f1Norm = f1Valid ? HudTheme.clamp(telemetry.fan1Rpm / maxRpm, 0, 1) : 0
        var f2Norm = f2Valid ? HudTheme.clamp(telemetry.fan2Rpm / maxRpm, 0, 1) : 0
        var tNorm  = tValid  ? HudTheme.clamp((telemetry.cpuTemp - 25) / 70.0, 0, 1) : 0

        var bars = [
            {lbl:"FAN 1",     val:f1Valid ? telemetry.fan1Rpm + " RPM" : "N/A", norm:f1Norm, y:-56, hot:false},
            {lbl:"FAN 2",     val:f2Valid ? telemetry.fan2Rpm + " RPM" : "N/A", norm:f2Norm, y:-32, hot:false},
            {lbl:"CORE HEAT", val:tValid  ? telemetry.cpuTemp + "°C"   : "--",  norm:tNorm,  y:-8,  hot:tValid && tNorm > 0.72}
        ]
        for (var b = 0; b < bars.length; b++) {
            var bar = bars[b]
            ctx.font = "bold 8px '" + HudTheme.fontMono + "'"
            ctx.fillStyle = HudTheme.silver; ctx.textAlign = "left"; ctx.fillText(bar.lbl, -130, bar.y)
            var segs = 16, act = Math.round(bar.norm * segs)
            for (var k = 0; k < segs; k++) {
                ctx.fillStyle = k < act ? (bar.hot ? HudTheme.redHot : HudTheme.redCore) : "rgba(255,255,255,0.10)"
                ctx.fillRect(-42 + k * 7.2, bar.y - 6, 5.2, 12)
            }
            ctx.font = "bold 8px '" + HudTheme.fontMono + "'"
            ctx.fillStyle = bar.val === "N/A" || bar.val === "--" ? HudTheme.steel : HudTheme.white
            ctx.textAlign = "right"; ctx.fillText(bar.val, 132, bar.y)
        }

        // Fan Load Dial
        var gx = 84, gy = 30, gr = 34
        ctx.beginPath(); ctx.arc(gx, gy, gr, 0, Math.PI * 2)
        ctx.fillStyle = "rgba(6,7,8,0.90)"; ctx.fill()
        ctx.strokeStyle = "rgba(237,240,242,0.52)"; ctx.lineWidth = 1.2; ctx.stroke()

        var anyFan = f1Valid || f2Valid
        var peakRpm = Math.max(f1Valid ? telemetry.fan1Rpm : 0, f2Valid ? telemetry.fan2Rpm : 0)
        var fanNorm = anyFan ? HudTheme.clamp(peakRpm / maxRpm, 0, 1) : 0
        var startAng = Math.PI * 0.75, sweep = Math.PI * 1.5
        ctx.beginPath(); ctx.arc(gx, gy, gr - 6, startAng, startAng + sweep, false)
        ctx.strokeStyle = "rgba(255,255,255,0.14)"; ctx.lineWidth = 3.5; ctx.stroke()
        if (anyFan && fanNorm > 0) {
            ctx.beginPath(); ctx.arc(gx, gy, gr - 6, startAng, startAng + sweep * fanNorm, false)
            ctx.strokeStyle = fanNorm > 0.8 ? HudTheme.redHot : HudTheme.orangeGlow; ctx.lineWidth = 3.5; ctx.stroke()
        }
        ctx.textAlign = "center"; ctx.textBaseline = "middle"
        ctx.font = "bold 12px '" + HudTheme.fontMono + "'"
        ctx.fillStyle = anyFan ? HudTheme.white : HudTheme.steel
        ctx.fillText(anyFan ? Math.round(fanNorm * 100) + "%" : "N/A", gx, gy - 2)
        ctx.font = "bold 6.5px '" + HudTheme.fontMono + "'"
        ctx.fillStyle = "rgba(237,240,242,0.62)"; ctx.fillText("FAN", gx, gy + 11)
        ctx.restore()
    }

    Connections { target: root.telemetry; function onTelemetryUpdated() { root.requestPaint() } }
    Connections { target: root.hardware; function onProfileReady() { root.requestPaint() } }
    Connections { target: HudTheme; function onActivePaletteChanged() { root.requestPaint() } }
}
