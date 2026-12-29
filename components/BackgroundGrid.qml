import QtQuick
import hari.starkhud.theme 1.0

Canvas {
    id: root
    width: HudTheme.designW
    height: HudTheme.designH
    renderStrategy: Canvas.Cooperative

    Component.onCompleted: requestPaint()
    Connections { target: HudTheme; function onActivePaletteChanged() { root.requestPaint() } }

    onPaint: {
        var ctx = getContext("2d")
        var w = width, h = height
        ctx.clearRect(0, 0, w, h)

        var bg = ctx.createRadialGradient(HudTheme.coreCx, HudTheme.coreCy, 60, HudTheme.coreCx, HudTheme.coreCy, 1180)
        bg.addColorStop(0.0, "#151211")
        bg.addColorStop(0.32, "#0d0d0e")
        bg.addColorStop(0.68, "#08090a")
        bg.addColorStop(1.0, "#040506")
        ctx.fillStyle = bg; ctx.fillRect(0, 0, w, h)

        var glow1 = ctx.createRadialGradient(HudTheme.coreCx, HudTheme.coreCy, 20, HudTheme.coreCx, HudTheme.coreCy, 420)
        glow1.addColorStop(0.0, HudTheme.accentRgba(0.08))
        glow1.addColorStop(0.55, HudTheme.accentRgba(0.025))
        glow1.addColorStop(1.0, "rgba(0,0,0,0)")
        ctx.fillStyle = glow1; ctx.fillRect(0, 0, w, h)

        var glow2 = ctx.createRadialGradient(HudTheme.radarCx, HudTheme.radarCy, 10, HudTheme.radarCx, HudTheme.radarCy, 260)
        glow2.addColorStop(0.0, HudTheme.accentRgba(0.05))
        glow2.addColorStop(1.0, "rgba(0,0,0,0)")
        ctx.fillStyle = glow2; ctx.fillRect(0, 0, w, h)

        ctx.strokeStyle = "rgba(255,255,255,0.024)"; ctx.lineWidth = 1
        var step = 12
        ctx.beginPath()
        for (var x = 0; x <= w; x += step) { ctx.moveTo(x + 0.5, 0); ctx.lineTo(x + 0.5, h) }
        ctx.stroke()

        ctx.strokeStyle = "rgba(255,255,255,0.015)"
        ctx.beginPath()
        for (var y = 0; y <= h; y += step) { ctx.moveTo(0, y + 0.5); ctx.lineTo(w, y + 0.5) }
        ctx.stroke()

        ctx.fillStyle = "rgba(255,255,255,0.035)"
        for (var mx = 0; mx <= w; mx += 96) for (var my = 0; my <= h; my += 96) ctx.fillRect(mx, my, 1, 1)

        var vig = ctx.createRadialGradient(w * 0.5, h * 0.5, h * 0.35, w * 0.5, h * 0.5, w * 0.65)
        vig.addColorStop(0.0, "rgba(0,0,0,0)"); vig.addColorStop(1.0, "rgba(0,0,0,0.58)")
        ctx.fillStyle = vig; ctx.fillRect(0, 0, w, h)
    }
}
