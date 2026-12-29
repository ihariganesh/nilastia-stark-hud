import QtQuick
import hari.starkhud.theme 1.0

// True-3D perspective wireframe for desktop PC towers (shows glass panel, front intake fans, CPU tower cooler, GPU card & PSU shroud!)
Canvas {
    id: root
    required property var telemetry
    required property var audio
    required property var hardware

    width: 264
    height: 264

    property real fanAngle: 0

    function makeProjector(yawDeg, pitchDeg) {
        var yaw = yawDeg * Math.PI / 180.0, pitch = pitchDeg * Math.PI / 180.0
        var cy = Math.cos(yaw), sy = Math.sin(yaw), cp = Math.cos(pitch), sp = Math.sin(pitch)
        var fov = 760.0, dist = 760.0, scale = 0.62
        var ox = width * 0.50, oy = height * 0.54
        return function(x, y, z) {
            var rx = x * cy - y * sy, ry = x * sy + y * cy
            var camUp = z * cp - ry * sp, camToward = ry * cp + z * sp
            var f = (fov / Math.max(120.0, dist - camToward)) * scale
            return { x: ox + rx * f, y: oy - camUp * f }
        }
    }

    function poly3D(ctx, proj, pts, fill, stroke, lineW) {
        ctx.beginPath()
        for (var i = 0; i < pts.length; i++) {
            var p = proj(pts[i][0], pts[i][1], pts[i][2])
            if (i === 0) ctx.moveTo(p.x, p.y); else ctx.lineTo(p.x, p.y)
        }
        ctx.closePath()
        if (fill) { ctx.fillStyle = fill; ctx.fill() }
        if (stroke) { ctx.strokeStyle = stroke; ctx.lineWidth = lineW || 1; ctx.stroke() }
    }

    function line3D(ctx, proj, a, b, stroke, lineW) {
        var pa = proj(a[0], a[1], a[2]), pb = proj(b[0], b[1], b[2])
        ctx.beginPath(); ctx.strokeStyle = stroke; ctx.lineWidth = lineW || 1
        ctx.moveTo(pa.x, pa.y); ctx.lineTo(pb.x, pb.y); ctx.stroke()
    }

    onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)

        var hasTemp = telemetry.cpuTemp >= 0
        var tempHot = hasTemp && telemetry.cpuTemp >= 75
        var tempWarm = hasTemp && telemetry.cpuTemp >= 58
        var gpuActive = telemetry.gpuState === "active"
        var wireMain = tempHot ? HudTheme.redHot : (tempWarm ? HudTheme.amberHot : HudTheme.amberGold)
        var proj = makeProjector(-28.0, 14.0)

        var cMid = proj(0, 0, 0)
        var aura = ctx.createRadialGradient(cMid.x, cMid.y, 12, cMid.x, cMid.y, 125)
        aura.addColorStop(0.0, HudTheme.accentRgba(0.18))
        aura.addColorStop(1.0, "rgba(0,0,0,0)")
        ctx.fillStyle = aura; ctx.fillRect(0, 0, width, height)

        // Mid-tower dimensions
        var hx = 68, hy = 128, hz = 138
        // Back/bottom dark planes
        poly3D(ctx, proj, [[-hx, -hy, -hz], [hx, -hy, -hz], [hx, hy, -hz], [-hx, hy, -hz]], "rgba(12,10,10,0.60)", HudTheme.accentRgba(0.45), 1.0)
        // Tempered glass left side panel (+X facing viewer)
        poly3D(ctx, proj, [[hx, -hy, -hz], [hx, hy, -hz], [hx, hy, hz], [hx, -hy, hz]], "rgba(20,14,14,0.28)", wireMain, 1.45)
        // Front mesh face (+Y)
        poly3D(ctx, proj, [[-hx, hy, -hz], [hx, hy, -hz], [hx, hy, hz], [-hx, hy, hz]], "rgba(16,12,12,0.40)", HudTheme.redCore, 1.25)
        // Top panel
        poly3D(ctx, proj, [[-hx, -hy, hz], [hx, -hy, hz], [hx, hy, hz], [-hx, hy, hz]], "rgba(24,14,14,0.25)", wireMain, 1.2)
        // Rear frame lines
        line3D(ctx, proj, [-hx, -hy, -hz], [-hx, -hy, hz], HudTheme.warmRgba(0.35), 0.9)
        line3D(ctx, proj, [-hx, -hy, hz], [hx, -hy, hz], wireMain, 1.1)
        line3D(ctx, proj, [-hx, -hy, hz], [-hx, hy, hz], wireMain, 1.1)

        // PSU shroud (bottom chamber)
        poly3D(ctx, proj, [[-hx+6, -hy+6, -78], [hx-6, -hy+6, -78], [hx-6, hy-24, -78], [-hx+6, hy-24, -78]],
               HudTheme.accentRgba(0.10), HudTheme.warmRgba(0.40), 0.9)

        // Motherboard tray & CPU tower cooler block (glows with coretemp!)
        poly3D(ctx, proj, [[-48, -104, -52], [-48, 36, -52], [-48, 36, 98], [-48, -104, 98]],
               "rgba(24,14,12,0.28)", HudTheme.warmRgba(0.30), 0.8)
        poly3D(ctx, proj, [[-40, -56, 26], [12, -56, 26], [12, -8, 26], [-40, -8, 26]],
               tempHot ? HudTheme.accentRgba(0.65) : HudTheme.warmRgba(0.34), HudTheme.white, 1.1)
        poly3D(ctx, proj, [[12, -56, 26], [12, -8, 26], [12, -8, 76], [12, -56, 76]],
               tempHot ? HudTheme.accentRgba(0.50) : HudTheme.warmRgba(0.28), wireMain, 1.1)

        // Discrete GPU horizontal bar card
        poly3D(ctx, proj, [[-44, -104, -22], [28, -104, -22], [28, 34, -22], [-44, 34, -22]],
               gpuActive ? HudTheme.accentRgba(0.55) : "rgba(70,84,100,0.34)",
               gpuActive ? HudTheme.amberHot : "rgba(180,192,204,0.52)", 1.15)
        line3D(ctx, proj, [28, -104, -12], [28, 34, -12], gpuActive ? HudTheme.redHot : HudTheme.steel, 2.2)

        // 3 Front Intake Fans
        var fZs = [80, 12, -56]
        for (var fi = 0; fi < fZs.length; fi++) {
            var fz = fZs[fi]
            ctx.beginPath()
            for (var s = 0; s <= 20; s++) {
                var a = s * Math.PI * 2 / 20
                var fp = proj(Math.cos(a) * 28, hy, fz + Math.sin(a) * 28)
                if (s === 0) ctx.moveTo(fp.x, fp.y); else ctx.lineTo(fp.x, fp.y)
            }
            ctx.strokeStyle = HudTheme.redCore; ctx.lineWidth = 1.1; ctx.stroke()
            for (var bl = 0; bl < 6; bl++) {
                var ba = fanAngle + bl * (Math.PI * 2 / 6)
                line3D(ctx, proj, [Math.cos(ba) * 5, hy, fz + Math.sin(ba) * 5],
                       [Math.cos(ba + 0.35) * 25, hy, fz + Math.sin(ba + 0.35) * 25],
                       telemetry.fan1Rpm > 0 ? HudTheme.amberHot : HudTheme.steel, 1.1)
            }
        }

        // Dynamic model name etched on glass panel
        var lblP = proj(hx, -20, -106)
        ctx.save()
        ctx.translate(lblP.x, lblP.y)
        ctx.font = "bold 9px '" + HudTheme.fontDisplay + "'"
        ctx.fillStyle = HudTheme.whiteSoft
        ctx.textAlign = "center"
        ctx.textBaseline = "middle"
        ctx.fillText((hardware.displayName || "DESKTOP PC").toUpperCase(), 0, 0)
        ctx.restore()
    }

    Timer {
        interval: 33
        running: root.telemetry.active && root.telemetry.fan1Rpm > 0
        repeat: true
        onTriggered: {
            var maxRpm = Math.max(1000, root.telemetry.maxFanRpm)
            root.fanAngle = (root.fanAngle + (root.telemetry.fan1Rpm / maxRpm) * 0.42) % (Math.PI * 2)
            root.requestPaint()
        }
    }

    Connections { target: root.telemetry; function onTelemetryUpdated() { root.requestPaint() } }
    Connections { target: root.audio; function onAudioUpdated() { root.requestPaint() } }
    Connections { target: root.hardware; function onProfileReady() { root.requestPaint() } }
    Connections { target: HudTheme; function onActivePaletteChanged() { root.requestPaint() } }
    Component.onCompleted: requestPaint()
}
