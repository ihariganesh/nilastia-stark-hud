import QtQuick
import hari.starkhud.theme 1.0

// Sleek slim-wedge 3D perspective wireframe for Ultrabooks / ThinkPads / XPS / Framework / MacBook / Yoga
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
        var fov = 780.0, dist = 760.0, scale = 0.56
        var ox = width * 0.50, oy = height * 0.65
        return function(x, y, z) {
            var cz = z - 48.0
            var rx = x * cy - y * sy, ry = x * sy + y * cy
            var camUp = cz * cp - ry * sp, camToward = ry * cp + cz * sp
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

    function lidPt(u, v, backOff) {
        var hingeY = -98.0, hingeZ = 10.0
        var tilt = 16.0 * Math.PI / 180.0, b = backOff || 0.0
        return [u, hingeY - v * Math.sin(tilt) - b * Math.cos(tilt), hingeZ + v * Math.cos(tilt) - b * Math.sin(tilt)]
    }

    onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)

        var hasTemp = telemetry.cpuTemp >= 0
        var tempHot = hasTemp && telemetry.cpuTemp >= 75
        var tempWarm = hasTemp && telemetry.cpuTemp >= 58
        var bass = audio.hasAudio ? HudTheme.clamp(audio.bass, 0, 1) : 0
        var wireMain = tempHot ? HudTheme.redHot : (tempWarm ? HudTheme.amberHot : HudTheme.amberGold)
        var proj = makeProjector(25.0, 24.0)

        var cMid = proj(0, 0, 22)
        var aura = ctx.createRadialGradient(cMid.x, cMid.y, 10, cMid.x, cMid.y, 122)
        aura.addColorStop(0.0, HudTheme.accentRgba(0.18 + bass * 0.14))
        aura.addColorStop(1.0, "rgba(0,0,0,0)")
        ctx.fillStyle = aura; ctx.fillRect(0, 0, width, height)

        // Slim wedge base (tapers thin at front!)
        var hw = 164, yf = 108, yr = -102, zBot = 0, zFront = 6, zRear = 11
        poly3D(ctx, proj, [[-hw, yf, zBot], [hw, yf, zBot], [hw, yr, zBot], [-hw, yr, zBot]],
               "rgba(14, 10, 10, 0.56)", HudTheme.accentRgba(0.45), 1.0)

        // Internal battery block
        if (hardware.hasBattery) {
            var batFrac = telemetry.batPct >= 0 ? HudTheme.clamp(telemetry.batPct / 100.0, 0, 1) : 0
            poly3D(ctx, proj, [[-122, 42, 3], [122, 42, 3], [122, 92, 3], [-122, 92, 3]],
                   "rgba(18,12,10,0.45)", HudTheme.warmRgba(0.35), 0.85)
            for (var bs = 0; bs < 8; bs++) {
                var x0 = -117 + bs * (234 / 8) + 2, x1 = x0 + (234 / 8) - 4
                var bOn = telemetry.batPct >= 0 && bs < Math.round(batFrac * 8)
                poly3D(ctx, proj, [[x0, 46, 3.5], [x1, 46, 3.5], [x1, 88, 3.5], [x0, 88, 3.5]],
                       bOn ? HudTheme.accentRgba(0.34) : "rgba(255,255,255,0.03)",
                       bOn ? HudTheme.warmRgba(0.50) : "rgba(255,255,255,0.08)", 0.6)
            }
        }

        // Single centered cooling fan or passive heatsink
        if (hardware.fanCount >= 1) {
            var fx = 0, fy = -68
            ctx.beginPath()
            for (var s = 0; s <= 24; s++) {
                var a = s * Math.PI * 2 / 24
                var fp = proj(fx + Math.cos(a) * 28, fy + Math.sin(a) * 28, 6)
                if (s === 0) ctx.moveTo(fp.x, fp.y); else ctx.lineTo(fp.x, fp.y)
            }
            ctx.strokeStyle = HudTheme.redCore; ctx.lineWidth = 1.1; ctx.stroke()
            for (var bl = 0; bl < 8; bl++) {
                var ba = fanAngle + bl * (Math.PI * 2 / 8)
                line3D(ctx, proj, [fx + Math.cos(ba) * 5, fy + Math.sin(ba) * 5, 6.5],
                       [fx + Math.cos(ba + 0.35) * 25, fy + Math.sin(ba + 0.35) * 25, 6.5],
                       telemetry.fan1Rpm > 0 ? HudTheme.amberHot : HudTheme.steel, 1.2)
            }
        } else {
            poly3D(ctx, proj, [[-48, -82, 5], [48, -82, 5], [48, -56, 5], [-48, -56, 5]],
                   HudTheme.warmRgba(0.18), HudTheme.warmRgba(0.55), 0.9)
        }

        // Top deck & sleek vertical edges
        poly3D(ctx, proj, [[-hw, yf, zFront], [hw, yf, zFront], [hw, yr, zRear], [-hw, yr, zRear]],
               "rgba(24, 14, 12, 0.16)", wireMain, 1.35)
        line3D(ctx, proj, [-hw, yf, zBot], [-hw, yf, zFront], wireMain, 1.0)
        line3D(ctx, proj, [hw, yf, zBot], [hw, yf, zFront], wireMain, 1.0)
        line3D(ctx, proj, [-hw, yr, zBot], [-hw, yr, zRear], wireMain, 1.0)
        line3D(ctx, proj, [hw, yr, zBot], [hw, yr, zRear], wireMain, 1.0)

        // Compact chiclet keyboard + wide centered glass trackpad
        poly3D(ctx, proj, [[-136, -64, 9], [136, -64, 9], [136, 22, 8], [-136, 22, 8]],
               "rgba(14,10,10,0.22)", HudTheme.warmRgba(0.36), 0.8)
        for (var ky = -52; ky <= 14; ky += 16) line3D(ctx, proj, [-132, ky, 8.8], [132, ky, 8.8], HudTheme.warmRgba(0.22), 0.65)
        for (var kx = -118; kx <= 118; kx += 22) line3D(ctx, proj, [kx, -62, 8.8], [kx, 20, 8.5], HudTheme.warmRgba(0.18), 0.65)
        poly3D(ctx, proj, [[-58, 36, 7.6], [58, 36, 7.6], [58, 96, 6.4], [-58, 96, 6.4]],
               HudTheme.accentRgba(0.08), HudTheme.warmRgba(0.55), 1.0)

        // Ultra-slim centered hinge & thin-bezel 14"/16" lid
        var lw = 164, lh = 204
        line3D(ctx, proj, [-88, yr + 4, zRear], [88, yr + 4, zRear], wireMain, 2.2)
        poly3D(ctx, proj, [lidPt(-lw, 0, 4), lidPt(lw, 0, 4), lidPt(lw, lh, 4), lidPt(-lw, lh, 4)],
               "rgba(18, 12, 12, 0.30)", HudTheme.accentRgba(0.42), 1.0)
        poly3D(ctx, proj, [lidPt(-lw, 0, 0), lidPt(lw, 0, 0), lidPt(lw, lh, 0), lidPt(-lw, lh, 0)],
               "rgba(12, 10, 10, 0.62)", wireMain, 1.4)

        var sX = 152, sB = 18, sT = 192
        poly3D(ctx, proj, [lidPt(-sX, sB, 0), lidPt(sX, sB, 0), lidPt(sX, sT, 0), lidPt(-sX, sT, 0)],
               "rgba(24, 12, 12, 0.36)", HudTheme.accentRgba(0.60), 1.1)

        var midV = 100
        line3D(ctx, proj, lidPt(-128, midV, -0.5), lidPt(128, midV, -0.5), HudTheme.accentRgba(0.32), 0.9)
        if (audio.hasAudio) {
            var bars = audio.bars, barN = 26
            for (var b = 0; b < barN; b++) {
                var u = -126 + (b / (barN - 1)) * 252
                var bVal = (bars && bars.length > 0) ? bars[Math.floor(b * bars.length / barN)] : 0
                if (bVal <= 0.005) continue
                var hBar = bVal * 70
                line3D(ctx, proj, lidPt(u, midV - hBar * 0.45, -0.5), lidPt(u, midV + hBar * 0.55, -0.5),
                       bVal > 0.50 ? HudTheme.amberGold : HudTheme.orangeGlow, 1.9)
            }
        }

        var logoP = proj.apply(null, lidPt(0, 166, -0.5))
        ctx.save()
        ctx.translate(logoP.x, logoP.y)
        ctx.font = "bold 9.5px '" + HudTheme.fontDisplay + "'"
        ctx.fillStyle = HudTheme.whiteSoft
        ctx.textAlign = "center"
        ctx.textBaseline = "middle"
        ctx.fillText((hardware.displayName || "SYSTEM").toUpperCase(), 0, 0)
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
