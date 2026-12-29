import QtQuick
import hari.starkhud.theme 1.0

// 3-in-1 Tactical Radar:
//  1) Top Process Scanner (real live CPU/RAM processes)
//  2) Circular 360° CAVA Audio Visualizer Ring
//  3) Wi-Fi / LAN Radar (signal arc, SSID %, gateway & LAN neighbor diamond blips)
Item {
    id: root
    required property var telemetry
    required property var audio

    width: HudTheme.designW
    height: HudTheme.designH

    function hashAngle(str) {
        var h = 2166136261
        for (var i = 0; i < str.length; i++) { h ^= str.charCodeAt(i); h = Math.imul(h, 16777619) }
        return Math.abs(h) % 360
    }

    function shortIpTail(ip) {
        if (!ip) return "GW"
        var parts = ip.split(".")
        return parts.length === 4 ? ("." + parts[3]) : ip
    }

    Canvas {
        id: radarBezel
        anchors.fill: parent
        Component.onCompleted: requestPaint()
        Connections { target: HudTheme; function onActivePaletteChanged() { radarBezel.requestPaint() } }

        onPaint: {
            var ctx = getContext("2d")
            var cx = HudTheme.radarCx, cy = HudTheme.radarCy
            ctx.clearRect(0, 0, width, height)

            ctx.strokeStyle = "rgba(237,240,242,0.45)"; ctx.lineWidth = 1.2
            ctx.beginPath()
            ctx.moveTo(cx + 165, cy - 122); ctx.lineTo(cx + 225, cy - 165)
            ctx.moveTo(cx + 168, cy + 120); ctx.lineTo(cx + 228, cy + 162)
            ctx.stroke()
            ctx.fillStyle = HudTheme.whiteSoft
            ctx.beginPath(); ctx.arc(cx + 225, cy - 165, 2.5, 0, Math.PI * 2); ctx.fill()
            ctx.beginPath(); ctx.arc(cx + 228, cy + 162, 2.5, 0, Math.PI * 2); ctx.fill()

            var metal = ctx.createRadialGradient(cx, cy, 155, cx, cy, 206)
            metal.addColorStop(0.0, "#101214"); metal.addColorStop(0.18, "#2b2f35")
            metal.addColorStop(0.45, "#464c54"); metal.addColorStop(0.70, "#24282d")
            metal.addColorStop(0.92, "#353a40"); metal.addColorStop(1.0, "#141619")
            ctx.beginPath(); ctx.arc(cx, cy, 206, 0, Math.PI * 2); ctx.fillStyle = metal; ctx.fill()

            for (var s = 0; s < 12; s++) {
                var sRad = HudTheme.deg2rad(s * 30 + 15)
                ctx.beginPath(); ctx.strokeStyle = "rgba(8,9,10,0.65)"; ctx.lineWidth = 3.5
                ctx.moveTo(cx + Math.cos(sRad) * 184, cy + Math.sin(sRad) * 184)
                ctx.lineTo(cx + Math.cos(sRad) * 207, cy + Math.sin(sRad) * 207); ctx.stroke()
            }
            ctx.beginPath(); ctx.arc(cx, cy, 184, 0, Math.PI * 2)
            ctx.strokeStyle = "rgba(237,240,242,0.38)"; ctx.lineWidth = 1.2; ctx.stroke()

            var glass = ctx.createRadialGradient(cx, cy, 10, cx, cy, 156)
            glass.addColorStop(0.0, "#140908"); glass.addColorStop(0.65, "#090a0b"); glass.addColorStop(1.0, "#050506")
            ctx.beginPath(); ctx.arc(cx, cy, 156, 0, Math.PI * 2); ctx.fillStyle = glass; ctx.fill()

            ctx.font = "bold 7.5px '" + HudTheme.fontMono + "'"; ctx.textAlign = "center"; ctx.textBaseline = "middle"
            for (var d = 0; d < 360; d += 3) {
                var r = HudTheme.deg2rad(d), maj = (d % 30 === 0), med = (d % 15 === 0)
                ctx.beginPath()
                ctx.strokeStyle = maj ? "rgba(237,240,242,0.85)" : (med ? "rgba(237,240,242,0.48)" : "rgba(237,240,242,0.22)")
                ctx.lineWidth = maj ? 1.4 : 0.8
                ctx.moveTo(cx + Math.cos(r) * (maj ? 156 : (med ? 159 : 162)), cy + Math.sin(r) * (maj ? 156 : (med ? 159 : 162)))
                ctx.lineTo(cx + Math.cos(r) * 167, cy + Math.sin(r) * 167); ctx.stroke()
                if (maj) {
                    ctx.save()
                    ctx.translate(cx + Math.cos(r) * 175, cy + Math.sin(r) * 175); ctx.rotate(r + Math.PI / 2)
                    ctx.fillStyle = "rgba(237,240,242,0.75)"
                    ctx.fillText((d < 10 ? "00" : (d < 100 ? "0" : "")) + d, 0, 0)
                    ctx.restore()
                }
            }

            var rRings = [38, 76, 114, 152]
            for (var ri = 0; ri < rRings.length; ri++) {
                ctx.beginPath(); ctx.setLineDash(ri % 2 === 1 ? [3, 4] : [])
                ctx.arc(cx, cy, rRings[ri], 0, Math.PI * 2)
                ctx.strokeStyle = ri === 3 ? "rgba(237,240,242,0.42)" : "rgba(237,240,242,0.16)"
                ctx.lineWidth = 1.0; ctx.stroke()
            }
            ctx.setLineDash([])

            ctx.strokeStyle = "rgba(237,240,242,0.20)"; ctx.lineWidth = 1
            ctx.beginPath()
            ctx.moveTo(cx - 152, cy); ctx.lineTo(cx + 152, cy); ctx.moveTo(cx, cy - 152); ctx.lineTo(cx, cy + 152)
            ctx.stroke()
            ctx.strokeStyle = "rgba(237,240,242,0.08)"; ctx.beginPath()
            ctx.moveTo(cx - 107, cy - 107); ctx.lineTo(cx + 107, cy + 107); ctx.moveTo(cx + 107, cy - 107); ctx.lineTo(cx - 107, cy + 107)
            ctx.stroke()

            ctx.font = "bold 7.5px '" + HudTheme.fontMono + "'"
            ctx.fillStyle = "rgba(237,240,242,0.46)"; ctx.textAlign = "left"
            ctx.fillText("PROC / AUDIO / LAN", cx + 174, cy - 178)
        }
    }

    Canvas {
        id: radarLive
        anchors.fill: parent
        Component.onCompleted: requestPaint()

        onPaint: {
            var ctx = getContext("2d")
            var cx = HudTheme.radarCx, cy = HudTheme.radarCy
            ctx.clearRect(0, 0, width, height)

            ctx.save()
            ctx.beginPath(); ctx.arc(cx, cy, 152, 0, Math.PI * 2); ctx.clip()

            var bass = audio.hasAudio ? HudTheme.clamp(audio.bass, 0, 1) : 0
            var bars = audio.bars, barN = bars ? bars.length : 0

            // Continuous baseline ring + live 360° cava bars
            ctx.beginPath(); ctx.arc(cx, cy, 150, 0, Math.PI * 2)
            ctx.strokeStyle = audio.hasAudio ? HudTheme.accentRgba(0.24) : HudTheme.accentRgba(0.32)
            ctx.lineWidth = 1.1; ctx.stroke()
            if (audio.hasAudio && barN > 0) {
                for (var eb = 0; eb < 48; eb++) {
                    var eRad = HudTheme.deg2rad(eb * (360.0 / 48.0))
                    var v = bars[eb % barN] || 0
                    if (v <= 0.005) continue
                    var rIn = 150 - v * 28.0
                    ctx.beginPath()
                    ctx.strokeStyle = v > 0.55 ? HudTheme.amberGold : (v > 0.25 ? HudTheme.orangeGlow : HudTheme.accentRgba(0.55))
                    ctx.lineWidth = 2.0
                    ctx.moveTo(cx + Math.cos(eRad) * 150, cy + Math.sin(eRad) * 150)
                    ctx.lineTo(cx + Math.cos(eRad) * rIn, cy + Math.sin(eRad) * rIn); ctx.stroke()
                }
            }

            // Wi-Fi signal arc
            var sigNorm = telemetry.wifiSignal >= 0 ? HudTheme.clamp(telemetry.wifiSignal / 100.0, 0, 1) : 0
            if (sigNorm > 0) {
                var arcSpan = 100 * sigNorm
                ctx.beginPath()
                ctx.arc(cx, cy, 118, HudTheme.deg2rad(180 - arcSpan / 2), HudTheme.deg2rad(180 + arcSpan / 2), false)
                ctx.strokeStyle = "rgba(88, 209, 255, 0.65)"; ctx.lineWidth = 2.4; ctx.stroke()
            }

            ctx.strokeStyle = HudTheme.whiteSoft; ctx.lineWidth = 1.25
            ctx.beginPath(); ctx.arc(cx, cy, 7 + bass * 4, 0, Math.PI * 2); ctx.stroke()

            // LAN / Gateway diamond blips
            var lanList = telemetry.lanNodes || []
            ctx.font = "bold 7.2px '" + HudTheme.fontMono + "'"; ctx.textAlign = "center"; ctx.textBaseline = "middle"
            for (var li = 0; li < lanList.length; li++) {
                var ip = lanList[li], isGw = (ip === telemetry.gatewayIp)
                var lDeg = isGw ? 198 : (144 + ((li * 19) % 44))
                var lRad = HudTheme.deg2rad(lDeg)
                var lx = cx + Math.cos(lRad) * 102, ly = cy + Math.sin(lRad) * 102
                ctx.beginPath(); ctx.moveTo(lx, ly - 4.5); ctx.lineTo(lx + 4, ly); ctx.lineTo(lx, ly + 4.5); ctx.lineTo(lx - 4, ly); ctx.closePath()
                ctx.fillStyle = isGw ? "rgba(88,209,255,0.88)" : "rgba(88,209,255,0.48)"; ctx.fill()
                ctx.strokeStyle = HudTheme.cyanAccent; ctx.lineWidth = 0.9; ctx.stroke()
                ctx.fillStyle = "rgba(180,236,255,0.90)"
                ctx.fillText(isGw ? "GW " + shortIpTail(ip) : shortIpTail(ip), lx, ly - 9)
            }

            // Top Process Scanner blips
            var procs = telemetry.topProcs || []
            if (procs.length === 0) {
                ctx.font = "bold 7.5px '" + HudTheme.fontMono + "'"
                ctx.fillStyle = "rgba(237,240,242,0.42)"; ctx.textAlign = "center"
                ctx.fillText("NO ACTIVE PROC", cx, cy - 28)
            } else {
                var procSectors = [225, 290, 345, 38, 92]
                for (var p = 0; p < procs.length; p++) {
                    var pr = procs[p]
                    var pDeg = procSectors[p % procSectors.length]
                    var loadNorm = HudTheme.clamp(pr.cpu / 35.0, 0, 1)
                    var pR = 92 - loadNorm * 48
                    var pRad = HudTheme.deg2rad(pDeg)
                    var px = cx + Math.cos(pRad) * pR, py = cy + Math.sin(pRad) * pR
                    var hot = pr.cpu >= 10.0

                    ctx.beginPath(); ctx.arc(px, py, hot ? 11 : 8, 0, Math.PI * 2)
                    ctx.strokeStyle = hot ? HudTheme.accentRgba(0.55) : HudTheme.warmRgba(0.45)
                    ctx.lineWidth = 1.1; ctx.stroke()

                    if (hot) {
                        ctx.beginPath(); ctx.moveTo(px, py - 5); ctx.lineTo(px + 4.5, py + 3.5); ctx.lineTo(px - 4.5, py + 3.5); ctx.closePath()
                        ctx.strokeStyle = HudTheme.redHot; ctx.lineWidth = 1.2; ctx.stroke()
                    }
                    ctx.beginPath(); ctx.arc(px, py, 2.2, 0, Math.PI * 2)
                    ctx.fillStyle = hot ? HudTheme.redHot : HudTheme.amberHot; ctx.fill()

                    var lblTxt = pr.name + " " + Math.round(pr.cpu) + "%"
                    ctx.font = "bold 7.2px '" + HudTheme.fontMono + "'"
                    var rightSide = px > cx + 22
                    ctx.textAlign = rightSide ? "right" : "left"
                    var tx = rightSide ? px - 9 : px + 9
                    var tw = ctx.measureText(lblTxt).width
                    ctx.fillStyle = "rgba(8,9,10,0.78)"
                    ctx.fillRect(rightSide ? tx - tw - 2 : tx - 2, py - 5.5, tw + 4, 11)
                    ctx.fillStyle = "rgba(237,240,242,0.92)"
                    ctx.fillText(lblTxt, tx, py)
                }
            }

            // Bottom Network Badge
            var netBadge = telemetry.wifiSsid.length > 0
                         ? ("WIFI " + (telemetry.wifiSsid.length > 10 ? telemetry.wifiSsid.substring(0, 9) + "…" : telemetry.wifiSsid).toUpperCase() +
                            (telemetry.wifiSignal >= 0 ? " " + telemetry.wifiSignal + "%" : ""))
                         : (telemetry.localIp.length > 0 ? ("LAN " + (telemetry.netIface || "UP").toUpperCase()) : "NET OFFLINE")
            ctx.font = "bold 7.5px '" + HudTheme.fontMono + "'"; ctx.textAlign = "center"
            var ww = ctx.measureText(netBadge).width + 10
            ctx.fillStyle = "rgba(8,12,16,0.82)"; ctx.fillRect(cx - ww / 2, cy + 122, ww, 13)
            ctx.strokeStyle = telemetry.localIp.length > 0 || telemetry.wifiSsid.length > 0 ? "rgba(88,209,255,0.45)" : "rgba(149,155,162,0.35)"
            ctx.lineWidth = 0.8; ctx.strokeRect(cx - ww / 2, cy + 122, ww, 13)
            ctx.fillStyle = telemetry.localIp.length > 0 || telemetry.wifiSsid.length > 0 ? HudTheme.cyanAccent : HudTheme.silver
            ctx.fillText(netBadge, cx, cy + 129)

            ctx.restore()
        }
    }

    Connections { target: root.telemetry; function onTelemetryUpdated() { radarLive.requestPaint() } }
    Connections { target: root.audio; function onAudioUpdated() { radarLive.requestPaint() } }
    Connections { target: HudTheme; function onActivePaletteChanged() { radarLive.requestPaint() } }
}
