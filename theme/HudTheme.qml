pragma Singleton
import QtQuick

QtObject {
    id: theme

    // Active palette id: "crimson" | "cyan" | "emerald" | "mono"
    property string activePalette: "crimson"

    // ── Static neutral backdrop & typography tokens ────────────────────────
    readonly property color bgBase:       "#08090a"
    readonly property color bgDeep:       "#040506"
    readonly property color bgPanel:      "#120b0a0a"
    readonly property color gridLine:     "#14161a"
    readonly property color gridDot:      "#1d2025"

    readonly property color white:        "#edf0f2"
    readonly property color whiteSoft:    "#c7ccd1"
    readonly property color silver:       "#959ba2"
    readonly property color steel:        "#636970"
    readonly property color slate:        "#3c4148"
    readonly property color slateDark:    "#222529"
    readonly property color borderHair:   "#4a4f56"

    // ── Reactive Accent Palette (updates live when user changes setting!) ──
    readonly property color redHot:     activePalette === "cyan"    ? "#00e5ff"
                                      : activePalette === "emerald" ? "#00e676"
                                      : activePalette === "mono"    ? "#f2f4f7"
                                      : "#ff3b14"
    readonly property color redCore:    activePalette === "cyan"    ? "#00b8d4"
                                      : activePalette === "emerald" ? "#00c853"
                                      : activePalette === "mono"    ? "#b8bec6"
                                      : "#e62e10"
    readonly property color redDeep:    activePalette === "cyan"    ? "#0b4c5e"
                                      : activePalette === "emerald" ? "#0a4d26"
                                      : activePalette === "mono"    ? "#454a52"
                                      : "#8a170a"
    readonly property color redMuted:   activePalette === "cyan"    ? "#072c36"
                                      : activePalette === "emerald" ? "#072d18"
                                      : activePalette === "mono"    ? "#26292e"
                                      : "#521109"
    readonly property color orangeGlow: activePalette === "cyan"    ? "#38dcff"
                                      : activePalette === "emerald" ? "#3df592"
                                      : activePalette === "mono"    ? "#d8dde3"
                                      : "#ff6a1a"
    readonly property color amberHot:   activePalette === "cyan"    ? "#80ecff"
                                      : activePalette === "emerald" ? "#8affbe"
                                      : activePalette === "mono"    ? "#edf0f2"
                                      : "#ffa52e"
    readonly property color amberGold:  activePalette === "cyan"    ? "#b8f4ff"
                                      : activePalette === "emerald" ? "#baffd9"
                                      : activePalette === "mono"    ? "#cfd4da"
                                      : "#f2c15a"
    readonly property color cyanAccent: activePalette === "cyan"    ? "#ffa52e"
                                      : "#58d1ff"
    readonly property color cyanDim:    "#1a556e"

    // Helper RGBA strings for Canvas gradients
    function accentRgba(alpha) {
        if (activePalette === "cyan")    return "rgba(0, 200, 235, " + alpha + ")"
        if (activePalette === "emerald") return "rgba(0, 220, 118, " + alpha + ")"
        if (activePalette === "mono")    return "rgba(220, 226, 234, " + alpha + ")"
        return "rgba(255, 62, 20, " + alpha + ")"
    }

    function warmRgba(alpha) {
        if (activePalette === "cyan")    return "rgba(120, 232, 255, " + alpha + ")"
        if (activePalette === "emerald") return "rgba(110, 255, 180, " + alpha + ")"
        if (activePalette === "mono")    return "rgba(237, 240, 242, " + alpha + ")"
        return "rgba(255, 165, 46, " + alpha + ")"
    }

    // ── Fonts ──────────────────────────────────────────────────────────────
    readonly property string fontDisplay: "Nimbus Sans Narrow"
    readonly property string fontSans:    "Google Sans Flex"
    readonly property string fontMono:    "JetBrainsMono Nerd Font"

    // ── Canonical 1920x1080 Geometry ───────────────────────────────────────
    readonly property real designW: 1920
    readonly property real designH: 1080
    readonly property real coreCx:  960
    readonly property real coreCy:  548
    readonly property real radarCx: 1598
    readonly property real radarCy: 526

    // ── Drawing Helpers ────────────────────────────────────────────────────
    function deg2rad(deg) {
        return (deg - 90) * Math.PI / 180.0
    }

    function annularSector(ctx, cx, cy, rIn, rOut, degStart, degEnd) {
        ctx.beginPath()
        ctx.arc(cx, cy, rOut, deg2rad(degStart), deg2rad(degEnd), false)
        ctx.arc(cx, cy, rIn, deg2rad(degEnd), deg2rad(degStart), true)
        ctx.closePath()
    }

    function drawCurvedText(ctx, text, cx, cy, r, centerDeg, charSpacingDeg, inward) {
        if (!text || text.length === 0) return
        var totalDeg = (text.length - 1) * charSpacingDeg
        var startDeg = centerDeg - totalDeg / 2
        ctx.save()
        for (var i = 0; i < text.length; i++) {
            var deg = inward ? (centerDeg + totalDeg / 2 - i * charSpacingDeg)
                             : (startDeg + i * charSpacingDeg)
            var rad = deg2rad(deg)
            var x = cx + Math.cos(rad) * r
            var y = cy + Math.sin(rad) * r
            ctx.save()
            ctx.translate(x, y)
            ctx.rotate(rad + (inward ? -Math.PI / 2 : Math.PI / 2))
            ctx.fillText(text.charAt(i), 0, 0)
            ctx.restore()
        }
        ctx.restore()
    }

    function drawRadialTicks(ctx, cx, cy, rInner, rOuter, startDeg, endDeg, count, activeCount, activeColor, inactiveColor, lineW, activeLineW) {
        var step = count > 1 ? (endDeg - startDeg) / (count - 1) : 0
        for (var i = 0; i < count; i++) {
            var rad = deg2rad(startDeg + i * step)
            var active = i < activeCount
            ctx.beginPath()
            ctx.strokeStyle = active ? activeColor : inactiveColor
            ctx.lineWidth = active ? (activeLineW || lineW) : lineW
            ctx.moveTo(cx + Math.cos(rad) * rInner, cy + Math.sin(rad) * rInner)
            ctx.lineTo(cx + Math.cos(rad) * rOuter, cy + Math.sin(rad) * rOuter)
            ctx.stroke()
        }
    }

    function strokeGlow(ctx, color, coreWidth, glowColor, glowWidth, glowAlpha) {
        ctx.save()
        ctx.globalAlpha = glowAlpha !== undefined ? glowAlpha : 0.35
        ctx.strokeStyle = glowColor || color
        ctx.lineWidth = glowWidth
        ctx.stroke()
        ctx.restore()

        ctx.strokeStyle = color
        ctx.lineWidth = coreWidth
        ctx.stroke()
    }

    function formatRate(kbs) {
        if (kbs === null || kbs === undefined || isNaN(kbs) || kbs < 0) return "--"
        if (kbs >= 1024) return (kbs / 1024).toFixed(1) + "M"
        if (kbs >= 100)  return Math.round(kbs) + "K"
        return kbs.toFixed(1) + "K"
    }

    function formatVal(v, suffix, fallback) {
        if (v === null || v === undefined || v === "" || isNaN(v) || Number(v) < 0) {
            return (fallback !== undefined && fallback !== null) ? fallback : "--"
        }
        return v + (suffix || "")
    }

    function clamp(v, lo, hi) {
        return Math.max(lo, Math.min(hi, v))
    }
}
