import QtQuick
import hari.starkhud.theme 1.0

Canvas {
    id: root
    required property var telemetry
    width: HudTheme.designW
    height: HudTheme.designH

    onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)

        ctx.save()
        ctx.translate(1156, 794)
        ctx.rotate(-0.52)

        ctx.beginPath()
        ctx.moveTo(0, -14); ctx.lineTo(256, -14); ctx.lineTo(244, 152); ctx.lineTo(14, 152); ctx.closePath()
        ctx.fillStyle = "rgba(10,11,13,0.90)"; ctx.fill()
        ctx.strokeStyle = "rgba(237,240,242,0.40)"; ctx.lineWidth = 1.25; ctx.stroke()

        ctx.strokeStyle = HudTheme.redCore; ctx.lineWidth = 2.0
        ctx.beginPath(); ctx.moveTo(14, -18); ctx.lineTo(156, -18); ctx.stroke()

        ctx.font = "bold 11px '" + HudTheme.fontDisplay + "'"
        ctx.fillStyle = HudTheme.whiteSoft; ctx.textAlign = "left"; ctx.textBaseline = "middle"
        ctx.fillText("NETWORK / AUDIO MATRIX", 14, 2)

        ctx.strokeStyle = "rgba(237,240,242,0.22)"; ctx.lineWidth = 1
        ctx.beginPath(); ctx.moveTo(12, 12); ctx.lineTo(242, 12); ctx.stroke()

        var rxValid = telemetry.netRxKbs >= 0, txValid = telemetry.netTxKbs >= 0, volValid = telemetry.volumePct >= 0
        var rxNorm = rxValid ? HudTheme.clamp(Math.log(telemetry.netRxKbs + 1) / Math.log(4000), 0, 1) : 0
        var txNorm = txValid ? HudTheme.clamp(Math.log(telemetry.netTxKbs + 1) / Math.log(2000), 0, 1) : 0
        var volNorm = (volValid && !telemetry.volumeMuted) ? HudTheme.clamp(telemetry.volumePct / 100.0, 0, 1) : 0

        var items = [
            {lbl:"RX DOWN", val:rxValid ? HudTheme.formatRate(telemetry.netRxKbs) : "--", unit:rxValid ? "/S" : "", norm:rxNorm, y:38, col:HudTheme.redHot, valid:rxValid},
            {lbl:"TX UP",   val:txValid ? HudTheme.formatRate(telemetry.netTxKbs) : "--", unit:txValid ? "/S" : "", norm:txNorm, y:80, col:HudTheme.orangeGlow, valid:txValid},
            {lbl:(volValid && telemetry.volumeMuted) ? "MUTED" : "OUTPUT",
             val:volValid ? (telemetry.volumeMuted ? "MUTE" : telemetry.volumePct + "") : "--",
             unit:(volValid && !telemetry.volumeMuted) ? "%" : "",
             norm:volNorm, y:122, col:HudTheme.redCore, valid:volValid && !telemetry.volumeMuted}
        ]

        for (var i = 0; i < items.length; i++) {
            var it = items[i]
            ctx.fillStyle = HudTheme.silver; ctx.font = "bold 9px '" + HudTheme.fontMono + "'"; ctx.textAlign = "left"
            ctx.fillText("▸ " + it.lbl, 16, it.y - 10)
            var segs = 16, active = it.valid ? Math.round(it.norm * segs) : 0
            for (var s = 0; s < segs; s++) {
                ctx.fillStyle = s < active ? it.col : "rgba(255,255,255,0.12)"
                ctx.fillRect(18 + s * 7.6, it.y - 2, 5.2, 16)
            }
            ctx.strokeStyle = HudTheme.accentRgba(0.52); ctx.lineWidth = 1.0
            ctx.strokeRect(148, it.y - 14, 86, 30)
            ctx.font = "italic bold " + (it.val.length >= 6 ? "18" : "20") + "px '" + HudTheme.fontDisplay + "'"
            ctx.fillStyle = it.valid ? HudTheme.white : HudTheme.steel
            ctx.textAlign = "right"
            ctx.fillText(it.val, it.unit.length > 0 ? 212 : 228, it.y + 3)
            if (it.unit.length > 0) {
                ctx.font = "bold 8px '" + HudTheme.fontMono + "'"; ctx.fillStyle = HudTheme.amberHot
                ctx.textAlign = "left"; ctx.fillText(it.unit, 214, it.y + 6)
            }
        }
        ctx.restore()
    }

    Connections { target: root.telemetry; function onTelemetryUpdated() { root.requestPaint() } }
    Connections { target: HudTheme; function onActivePaletteChanged() { root.requestPaint() } }
    Component.onCompleted: requestPaint()
}
