import QtQuick
import hari.starkhud.theme 1.0

// True-3D perspective wireframe for gaming laptops (LOQ / Legion / ROG / TUF / Omen / Nitro / Predator / Katana etc.)
// Dynamically adapts to ANY user's detected model name, fan count (0/1/2), dGPU presence, and battery presence!
Canvas {
    id: root
    required property var telemetry
    required property var audio
    required property var hardware

    width: 264
    height: 264

    property real fanAngle1: 0
    property real fanAngle2: 0

    function makeProjector(yawDeg, pitchDeg) {
        var yaw = yawDeg * Math.PI / 180.0
        var pitch = pitchDeg * Math.PI / 180.0
        var cy = Math.cos(yaw), sy = Math.sin(yaw)
        var cp = Math.cos(pitch), sp = Math.sin(pitch)
        var fov = 780.0, dist = 760.0, scale = 0.56
        var ox = width * 0.50, oy = height * 0.65

        return function(x, y, z) {
            var cz = z - 48.0
            var rx = x * cy - y * sy
            var ry = x * sy + y * cy
            var camUp = cz * cp - ry * sp
            var camToward = ry * cp + cz * sp
            var depth = Math.max(120.0, dist - camToward)
            var f = (fov / depth) * scale
            return { x: ox + rx * f, y: oy - camUp * f, depth: depth }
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
        var hingeY = -80.0, hingeZ = 16.0
        var tilt = 18.0 * Math.PI / 180.0, b = backOff || 0.0
        return [u, hingeY - v * Math.sin(tilt) - b * Math.cos(tilt), hingeZ + v * Math.cos(tilt) - b * Math.sin(tilt)]
    }

    onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)

        var hasTemp = telemetry.cpuTemp >= 0
        var tempHot = hasTemp && telemetry.cpuTemp >= 75
        var tempWarm = hasTemp && telemetry.cpuTemp >= 58
        var gpuActive = telemetry.gpuState === "active"
        var hasDgpu = hardware.hasDiscreteGpu
        var hasBat = hardware.hasBattery
        var fanCount = hardware.fanCount
        var bass = audio.hasAudio ? HudTheme.clamp(audio.bass, 0, 1) : 0

        var wireGold = tempHot ? HudTheme.redHot : (tempWarm ? HudTheme.amberHot : HudTheme.amberGold)
        var wireRed  = tempHot ? HudTheme.redHot : HudTheme.redCore
        var wireDim  = HudTheme.accentRgba(0.32)

        var proj = makeProjector(25.0, 24.0)

        // Subtle warm thermal aura
        var cMid = proj(0, 8, 22)
        var aura = ctx.createRadialGradient(cMid.x, cMid.y, 10, cMid.x, cMid.y, 128)
        aura.addColorStop(0.0, HudTheme.accentRgba(0.20 + bass * 0.14))
        aura.addColorStop(0.55, HudTheme.accentRgba(0.07))
        aura.addColorStop(1.0, "rgba(0,0,0,0)")
        ctx.fillStyle = aura
        ctx.fillRect(0, 0, width, height)

        // Platform ring
        ctx.save()
        ctx.beginPath()
        for (var gs = 0; gs <= 48; gs++) {
            var ga = gs * Math.PI * 2 / 48
            var gp = proj(Math.cos(ga) * 195, Math.sin(ga) * 145, -10)
            if (gs === 0) ctx.moveTo(gp.x, gp.y); else ctx.lineTo(gp.x, gp.y)
        }
        ctx.setLineDash([4, 6])
        ctx.strokeStyle = HudTheme.accentRgba(0.24)
        ctx.lineWidth = 1.0; ctx.stroke(); ctx.setLineDash([])
        ctx.restore()

        // Base chassis + stepped rear exhaust shelf
        var hw = 172, yf = 114, yh = -80, yr = -126, zBot = 0, zTop = 17, zShelf = 14
        poly3D(ctx, proj, [[-hw+6, yf, zBot], [hw-6, yf, zBot], [hw, yf-8, zBot], [hw, yr+8, zBot],
                           [hw-10, yr, zBot], [-hw+10, yr, zBot], [-hw, yr+8, zBot], [-hw, yf-8, zBot]],
               "rgba(16, 10, 10, 0.56)", HudTheme.accentRgba(0.52), 1.0)
        poly3D(ctx, proj, [[-hw, yh, zShelf], [hw, yh, zShelf], [hw-8, yr, zShelf], [-hw+8, yr, zShelf]],
               HudTheme.accentRgba(0.10), wireRed, 1.2)
        for (var vx = -152; vx <= -84; vx += 10) line3D(ctx, proj, [vx, yh - 3, zShelf], [vx, yr + 4, zShelf], HudTheme.accentRgba(0.52), 0.9)
        for (var vx2 = 84; vx2 <= 152; vx2 += 10) line3D(ctx, proj, [vx2, yh - 3, zShelf], [vx2, yr + 4, zShelf], HudTheme.accentRgba(0.52), 0.9)

        // Internal Battery pack (when device has battery)
        if (hasBat) {
            var hasBatVal = telemetry.batPct >= 0
            var batFrac = hasBatVal ? HudTheme.clamp(telemetry.batPct / 100.0, 0, 1) : 0
            poly3D(ctx, proj, [[-116, 48, 6], [116, 48, 6], [116, 98, 6], [-116, 98, 6]],
                   "rgba(18, 12, 10, 0.45)", HudTheme.warmRgba(0.36), 0.85)
            var batSegs = 10
            for (var bs = 0; bs < batSegs; bs++) {
                var x0 = -111 + bs * (222 / batSegs) + 1.8, x1 = x0 + (222 / batSegs) - 3.6
                var bOn = hasBatVal && bs < Math.round(batFrac * batSegs)
                poly3D(ctx, proj, [[x0, 52, 6.5], [x1, 52, 6.5], [x1, 94, 6.5], [x0, 94, 6.5]],
                       bOn ? HudTheme.accentRgba(0.34) : "rgba(255,255,255,0.03)",
                       bOn ? HudTheme.warmRgba(0.55) : "rgba(255,255,255,0.08)", 0.6)
            }
        }

        // NVMe SSD module (if sensor detected)
        if (hardware.nvmeTempPath.length > 0) {
            poly3D(ctx, proj, [[124, -8, 8], [152, -8, 8], [152, 72, 8], [124, 72, 8]],
                   HudTheme.warmRgba(0.14), HudTheme.warmRgba(0.56), 0.9)
        }

        // Heatpipes & CPU/dGPU dies
        var hpCol = tempHot ? HudTheme.redHot : HudTheme.orangeGlow
        if (fanCount >= 2) {
            line3D(ctx, proj, [-98, -62, 10], [-28, -48, 10], hpCol, 2.2)
            line3D(ctx, proj, [-28, -48, 10], [hasDgpu ? 38 : 98, hasDgpu ? -48 : -62, 10], hpCol, 2.2)
            if (hasDgpu) line3D(ctx, proj, [38, -48, 10], [98, -62, 10], gpuActive ? HudTheme.redHot : HudTheme.warmRgba(0.45), 2.0)
        } else if (fanCount === 1) {
            line3D(ctx, proj, [-102, -58, 10], [0, -48, 10], hpCol, 2.2)
        } else {
            line3D(ctx, proj, [-64, -48, 10], [64, -48, 10], hpCol, 2.0)
        }

        var cpuX = hasDgpu ? -28 : 0
        var cpuFill = tempHot ? HudTheme.accentRgba(0.72) : (tempWarm ? HudTheme.warmRgba(0.52) : HudTheme.warmRgba(0.36))
        poly3D(ctx, proj, [[cpuX - 20, -64, 11], [cpuX + 20, -64, 11], [cpuX + 20, -32, 11], [cpuX - 20, -32, 11]],
               cpuFill, HudTheme.white, 1.2)

        if (hasDgpu) {
            var gpuFill = gpuActive ? HudTheme.accentRgba(0.65) : "rgba(70,84,100,0.34)"
            var gpuStroke = gpuActive ? HudTheme.amberHot : "rgba(180,192,204,0.55)"
            poly3D(ctx, proj, [[18, -64, 11], [58, -64, 11], [58, -32, 11], [18, -32, 11]],
                   gpuFill, gpuStroke, 1.0)
        }

        // Dynamic blower fans (0, 1, or 2 — spinning strictly when RPM > 0!)
        var fans = []
        if (fanCount >= 1) fans.push({ fx: -102, fy: -58, ang: fanAngle1, rpm: telemetry.fan1Rpm })
        if (fanCount >= 2) fans.push({ fx:  102, fy: -58, ang: fanAngle2, rpm: telemetry.fan2Rpm })
        for (var fi = 0; fi < fans.length; fi++) {
            var fn = fans[fi]
            var fCol = fn.rpm > 0 ? HudTheme.amberHot : HudTheme.steel
            ctx.beginPath()
            for (var s = 0; s <= 24; s++) {
                var a = s * Math.PI * 2 / 24
                var fp = proj(fn.fx + Math.cos(a) * 32, fn.fy + Math.sin(a) * 32, 11)
                if (s === 0) ctx.moveTo(fp.x, fp.y); else ctx.lineTo(fp.x, fp.y)
            }
            ctx.fillStyle = "rgba(25, 14, 12, 0.58)"; ctx.fill()
            ctx.strokeStyle = wireRed; ctx.lineWidth = 1.15; ctx.stroke()
            for (var bl = 0; bl < 8; bl++) {
                var ba = fn.ang + bl * (Math.PI * 2 / 8)
                line3D(ctx, proj, [fn.fx + Math.cos(ba) * 6, fn.fy + Math.sin(ba) * 6, 11.5],
                       [fn.fx + Math.cos(ba + 0.35) * 28, fn.fy + Math.sin(ba + 0.35) * 28, 11.5], fCol, 1.25)
            }
            var fHub = proj(fn.fx, fn.fy, 12)
            ctx.beginPath(); ctx.arc(fHub.x, fHub.y, 2.5, 0, Math.PI * 2)
            ctx.fillStyle = HudTheme.white; ctx.fill()
        }

        // Top deck, side walls, keyboard + numpad, touchpad
        poly3D(ctx, proj, [[-hw+6, yf, zTop], [hw-6, yf, zTop], [hw, yf-8, zTop], [hw, yh, zTop],
                           [-hw, yh, zTop], [-hw, yf-8, zTop]],
               "rgba(32, 14, 10, 0.16)", wireGold, 1.35)
        var corners = [[-hw+6, yf], [hw-6, yf], [hw, yf-8], [hw, yh], [-hw, yh], [-hw, yf-8]]
        for (var wc = 0; wc < corners.length; wc++) {
            line3D(ctx, proj, [corners[wc][0], corners[wc][1], zBot], [corners[wc][0], corners[wc][1], zTop], wireGold, 1.0)
        }
        line3D(ctx, proj, [-hw+6, yf, zTop], [hw-6, yf, zTop], HudTheme.amberGold, 1.5)
        line3D(ctx, proj, [-hw+6, yf, zBot], [hw-6, yf, zBot], wireRed, 1.15)
        line3D(ctx, proj, [-hw, yf-8, zTop], [-hw, yh, zTop], wireGold, 1.2)
        line3D(ctx, proj, [-hw, yf-8, zBot], [-hw, yh, zBot], wireDim, 0.9)

        poly3D(ctx, proj, [[-154, -56, zTop], [154, -56, zTop], [154, 34, zTop], [-154, 34, zTop]],
               "rgba(16, 10, 8, 0.22)", HudTheme.warmRgba(0.36), 0.85)
        for (var ky = -44; ky <= 26; ky += 17) line3D(ctx, proj, [-150, ky, zTop], [150, ky, zTop], HudTheme.warmRgba(0.24), 0.65)
        for (var kx = -134; kx <= 76; kx += 20) line3D(ctx, proj, [kx, -54, zTop], [kx, 32, zTop], HudTheme.warmRgba(0.20), 0.65)
        line3D(ctx, proj, [88, -54, zTop], [88, 32, zTop], HudTheme.warmRgba(0.44), 0.9)
        for (var nx = 108; nx <= 138; nx += 18) line3D(ctx, proj, [nx, -54, zTop], [nx, 32, zTop], HudTheme.warmRgba(0.20), 0.65)

        poly3D(ctx, proj, [[-82, 46, zTop], [28, 46, zTop], [28, 104, zTop], [-82, 104, zTop]],
               HudTheme.accentRgba(0.08), HudTheme.warmRgba(0.56), 1.0)

        var pb = proj(0, -68, zTop + 0.5)
        ctx.beginPath(); ctx.arc(pb.x, pb.y, 3.6, 0, Math.PI * 2)
        ctx.strokeStyle = tempHot ? HudTheme.redHot : HudTheme.amberGold; ctx.lineWidth = 1.4; ctx.stroke()
        ctx.beginPath(); ctx.arc(pb.x, pb.y, 1.4, 0, Math.PI * 2); ctx.fillStyle = HudTheme.white; ctx.fill()

        // 15.6" angled display lid + camera lip
        var lw = 172, lh = 204
        line3D(ctx, proj, [-118, yh, zTop + 1], [-80, yh, zTop + 1], wireGold, 2.2)
        line3D(ctx, proj, [80, yh, zTop + 1], [118, yh, zTop + 1], wireGold, 2.2)
        poly3D(ctx, proj, [lidPt(-lw, 0, 7), lidPt(lw, 0, 7), lidPt(lw, lh, 7), lidPt(-lw, lh, 7)],
               "rgba(20, 10, 10, 0.34)", HudTheme.accentRgba(0.48), 1.0)
        poly3D(ctx, proj, [lidPt(-lw, 0, 0), lidPt(lw, 0, 0), lidPt(lw, lh, 0),
                           lidPt(36, lh, 0), lidPt(30, lh + 9, 0), lidPt(-30, lh + 9, 0), lidPt(-36, lh, 0),
                           lidPt(-lw, lh, 0)],
               "rgba(14, 10, 10, 0.62)", wireGold, 1.45)
        line3D(ctx, proj, lidPt(-lw, lh, 0), lidPt(-lw, lh, 7), wireGold, 1.0)
        line3D(ctx, proj, lidPt(lw, lh, 0),  lidPt(lw, lh, 7),  wireGold, 1.0)
        line3D(ctx, proj, lidPt(-lw, 0, 0),  lidPt(-lw, 0, 7),  wireGold, 1.0)
        line3D(ctx, proj, lidPt(lw, 0, 0),   lidPt(lw, 0, 7),   wireGold, 1.0)

        var sX = 158, sB = 22, sT = 190
        poly3D(ctx, proj, [lidPt(-sX, sB, 0), lidPt(sX, sB, 0), lidPt(sX, sT, 0), lidPt(-sX, sT, 0)],
               "rgba(28, 12, 10, 0.36)", HudTheme.accentRgba(0.62), 1.15)
        var camP = proj.apply(null, lidPt(0, lh + 3, 0))
        ctx.beginPath(); ctx.arc(camP.x, camP.y, 1.5, 0, Math.PI * 2); ctx.fillStyle = HudTheme.amberHot; ctx.fill()

        for (var sv = sB + 32; sv < sT; sv += 32) line3D(ctx, proj, lidPt(-sX + 6, sv, 0), lidPt(sX - 6, sv, 0), HudTheme.warmRgba(0.15), 0.65)
        for (var su = -sX + 48; su < sX; su += 48) line3D(ctx, proj, lidPt(su, sB + 4, 0), lidPt(su, sT - 4, 0), HudTheme.warmRgba(0.13), 0.65)

        // Live cava spectrum on screen (flat zero baseline when silent)
        var midV = 98
        line3D(ctx, proj, lidPt(-134, midV, -0.5), lidPt(134, midV, -0.5), HudTheme.accentRgba(0.32), 0.9)
        if (audio.hasAudio) {
            var bars = audio.bars, barN = 26
            for (var b = 0; b < barN; b++) {
                var u = -132 + (b / (barN - 1)) * 264
                var bVal = (bars && bars.length > 0) ? bars[Math.floor(b * bars.length / barN)] : 0
                if (bVal <= 0.005) continue
                var hBar = bVal * 72
                line3D(ctx, proj, lidPt(u, midV - hBar * 0.45, -0.5), lidPt(u, midV + hBar * 0.55, -0.5),
                       bVal > 0.50 ? HudTheme.amberGold : (bVal > 0.22 ? HudTheme.orangeGlow : HudTheme.redCore), 1.9)
            }
        }

        // Dynamic user's laptop name etched right inside the 3D display!
        var logoP = proj.apply(null, lidPt(0, 164, -0.5))
        ctx.save()
        ctx.translate(logoP.x, logoP.y)
        ctx.font = "bold 9.5px '" + HudTheme.fontDisplay + "'"
        ctx.fillStyle = HudTheme.whiteSoft
        ctx.textAlign = "center"
        ctx.textBaseline = "middle"
        var screenLbl = (hardware.displayName && hardware.displayName.length > 0) ? hardware.displayName.toUpperCase() : "SYSTEM"
        ctx.fillText(screenLbl, 0, 0)
        ctx.restore()
    }

    Timer {
        interval: 33
        running: root.telemetry.active && (root.telemetry.fan1Rpm > 0 || root.telemetry.fan2Rpm > 0)
        repeat: true
        onTriggered: {
            var maxRpm = Math.max(1000, root.telemetry.maxFanRpm)
            if (root.telemetry.fan1Rpm > 0) root.fanAngle1 = (root.fanAngle1 + (root.telemetry.fan1Rpm / maxRpm) * 0.42) % (Math.PI * 2)
            if (root.telemetry.fan2Rpm > 0) root.fanAngle2 = (root.fanAngle2 - (root.telemetry.fan2Rpm / maxRpm) * 0.42) % (Math.PI * 2)
            root.requestPaint()
        }
    }

    Connections {
        target: root.telemetry
        function onTelemetryUpdated() { root.requestPaint() }
    }
    Connections {
        target: root.audio
        function onAudioUpdated() { root.requestPaint() }
    }
    Connections {
        target: root.hardware
        function onProfileReady() { root.requestPaint() }
    }
    Connections {
        target: HudTheme
        function onActivePaletteChanged() { root.requestPaint() }
    }
    Component.onCompleted: requestPaint()
}
