pragma Singleton
import QtQuick

QtObject {
    id: theme

    property bool darkMode: true
    property real uiScale: 1.0
    // "default" | "blue" | "purple" | "teal" | "amber" | "custom"
    property string accentPreset: "default"
    property color customAccent: "transparent"

    function sp(px) {
        var clamped = Math.max(0.85, Math.min(1.30, uiScale))
        return Math.round(px * clamped)
    }

    function _toColor(c) {
        if (c === undefined || c === null) return Qt.rgba(0, 0, 0, 1)
        if (typeof c === "string") {
            var s = c.trim()
            if (/^#[0-9A-Fa-f]{6}$/.test(s)) {
                return Qt.rgba(
                    parseInt(s.slice(1, 3), 16) / 255.0,
                    parseInt(s.slice(3, 5), 16) / 255.0,
                    parseInt(s.slice(5, 7), 16) / 255.0,
                    1.0
                )
            }
            if (/^#[0-9A-Fa-f]{8}$/.test(s)) {
                return Qt.rgba(
                    parseInt(s.slice(3, 5), 16) / 255.0,
                    parseInt(s.slice(5, 7), 16) / 255.0,
                    parseInt(s.slice(7, 9), 16) / 255.0,
                    parseInt(s.slice(1, 3), 16) / 255.0
                )
            }
            return Qt.color(s)
        }
        return c
    }

    function _linearize(ch) {
        return ch <= 0.03928 ? (ch / 12.92) : Math.pow((ch + 0.055) / 1.055, 2.4)
    }

    function relativeLuminance(c) {
        var col = _toColor(c)
        return 0.2126 * _linearize(col.r) + 0.7152 * _linearize(col.g) + 0.0722 * _linearize(col.b)
    }

    function contrastRatio(c1, c2) {
        var l1 = relativeLuminance(c1)
        var l2 = relativeLuminance(c2)
        var hi = Math.max(l1, l2)
        var lo = Math.min(l1, l2)
        return (hi + 0.05) / (lo + 0.05)
    }

    function contrastTextFor(bgColor) {
        var rWhite = contrastRatio(bgColor, "#FFFFFF")
        var rDark = contrastRatio(bgColor, "#0E1117")
        return rWhite >= rDark ? "#FFFFFF" : "#0E1117"
    }

    function contrastPaletteFor(bgColor) {
        var textCol = contrastTextFor(bgColor)
        var isLightText = textCol === "#FFFFFF"
        return {
            text: textCol,
            muted: isLightText ? "#B4BCCB" : "#4B5565",
            ripple: isLightText ? "#2EFFFFFF" : "#22000000"
        }
    }

    function _rgbToHsl(r, g, b) {
        var max = Math.max(r, g, b)
        var min = Math.min(r, g, b)
        var h = 0.0
        var s = 0.0
        var l = (max + min) * 0.5
        if (max !== min) {
            var d = max - min
            s = l > 0.5 ? d / (2.0 - max - min) : d / (max + min)
            if (max === r) h = (g - b) / d + (g < b ? 6.0 : 0.0)
            else if (max === g) h = (b - r) / d + 2.0
            else h = (r - g) / d + 4.0
            h /= 6.0
        }
        return { h: h, s: s, l: l }
    }

    function deriveAccentTokens(baseColor, isDark) {
        var col = _toColor(baseColor)
        var hsl = _rgbToHsl(col.r, col.g, col.b)
        var h = hsl.h
        var s = hsl.s < 0.08 ? hsl.s : Math.max(0.45, Math.min(0.92, hsl.s))
        var l = isDark
                ? Math.max(0.56, Math.min(0.70, hsl.l < 0.45 ? 0.64 : hsl.l))
                : Math.max(0.38, Math.min(0.52, hsl.l > 0.65 ? 0.46 : hsl.l))
        var hoverL = isDark ? Math.min(0.78, l + 0.07) : Math.max(0.32, l - 0.06)
        var pressedL = isDark ? Math.max(0.46, l - 0.08) : Math.max(0.26, l - 0.12)
        var softL = isDark ? 0.20 : 0.92
        var softS = isDark ? Math.min(0.65, s) : Math.min(0.85, s)

        var accentC = Qt.hsla(h, s, l, 1.0)
        return {
            accent: accentC,
            hover: Qt.hsla(h, s, hoverL, 1.0),
            pressed: Qt.hsla(h, s, pressedL, 1.0),
            soft: Qt.hsla(h, softS, softL, 1.0),
            onAccent: contrastTextFor(accentC)
        }
    }

    readonly property bool _useCustomAccent: accentPreset === "custom" && customAccent.a > 0.01
    readonly property var _customTokens: _useCustomAccent
                                         ? deriveAccentTokens(customAccent, darkMode)
                                         : null

    // High-contrast Telegram WebK-aligned Light / Dark semantic palette
    readonly property color canvas: darkMode ? "#0A0B0E" : "#E3E7EF"
    readonly property color surface: darkMode ? "#16181D" : "#FFFFFF"
    readonly property color surfaceAlt: darkMode ? "#21242C" : "#EEF1F6"
    readonly property color surfaceHover: darkMode ? "#2B303B" : "#E2E7F0"
    readonly property color surfacePressed: darkMode ? "#353B48" : "#D3DBE8"
    readonly property color outline: darkMode ? "#3B4252" : "#C3CBD9"
    readonly property color divider: darkMode ? "#282D38" : "#D8DFE9"

    readonly property color textPrimary: darkMode ? "#F8FAFC" : "#0E1117"
    readonly property color textMuted: darkMode ? "#B4BCCB" : "#4B5565"
    readonly property color textDisabled: darkMode ? "#687082" : "#94A0B2"

    readonly property color accent: {
        if (_customTokens) return _customTokens.accent
        if (accentPreset === "blue") return darkMode ? "#40A7FF" : "#1A7FE8"
        if (accentPreset === "purple") return darkMode ? "#8B78F6" : "#6B4CE6"
        if (accentPreset === "teal") return darkMode ? "#14C8B4" : "#00897B"
        if (accentPreset === "amber") return darkMode ? "#F5A623" : "#C87000"
        return darkMode ? "#8B78F6" : "#1A7FE8"
    }
    readonly property color accentHover: {
        if (_customTokens) return _customTokens.hover
        if (accentPreset === "blue") return darkMode ? "#5BB5FF" : "#136FD0"
        if (accentPreset === "purple") return darkMode ? "#9D8DFA" : "#5B3BD6"
        if (accentPreset === "teal") return darkMode ? "#2BD8C5" : "#00766A"
        if (accentPreset === "amber") return darkMode ? "#FFB944" : "#AE6000"
        return darkMode ? "#9D8DFA" : "#136FD0"
    }
    readonly property color accentPressed: {
        if (_customTokens) return _customTokens.pressed
        if (accentPreset === "blue") return darkMode ? "#2692F0" : "#0E5EB5"
        if (accentPreset === "purple") return darkMode ? "#745EEB" : "#4B2CC0"
        if (accentPreset === "teal") return darkMode ? "#0DA897" : "#006359"
        if (accentPreset === "amber") return darkMode ? "#DC8E10" : "#945000"
        return darkMode ? "#745EEB" : "#0E5EB5"
    }
    readonly property color accentSoft: {
        if (_customTokens) return _customTokens.soft
        if (accentPreset === "blue") return darkMode ? "#16324F" : "#DCEEFF"
        if (accentPreset === "purple") return darkMode ? "#2A2352" : "#EAE4FF"
        if (accentPreset === "teal") return darkMode ? "#113836" : "#D8F3EF"
        if (accentPreset === "amber") return darkMode ? "#3F2C10" : "#FFEED4"
        return darkMode ? "#2A2352" : "#DCEEFF"
    }
    readonly property color accentText: _customTokens ? _customTokens.onAccent : "#FFFFFF"

    readonly property color selectionBg: accent
    readonly property color selectionText: accentText

    readonly property color badgeMutedBg: darkMode ? "#3E4554" : "#B8C1CE"
    readonly property color badgeMutedText: darkMode ? "#F1F5F9" : "#FFFFFF"

    readonly property color ok: darkMode ? "#3CE26B" : "#1A8836"
    readonly property color okSoft: darkMode ? "#143520" : "#D8F5E0"

    readonly property color warn: darkMode ? "#FFB636" : "#C46D00"
    readonly property color warnSoft: darkMode ? "#3D2B0F" : "#FFECD1"

    readonly property color danger: darkMode ? "#FF5A65" : "#D62839"
    readonly property color dangerHover: darkMode ? "#FF747E" : "#BD1F2F"
    readonly property color dangerPressed: darkMode ? "#E6424D" : "#A31927"
    readonly property color dangerSoft: darkMode ? "#40181F" : "#FCE0E3"

    readonly property color overlayScrim: darkMode ? "#AD000000" : "#66000000"
    readonly property color rippleColor: darkMode ? "#2EFFFFFF" : "#22000000"

    // Geometry & Typography tokens
    readonly property int radiusSm: 6
    readonly property int radiusMd: 10
    readonly property int radiusLg: 14
    readonly property int radiusPill: 999

    property string fontFamily: Qt.platform.os === "windows" ? "Microsoft YaHei UI" : "Noto Sans CJK SC"
    property string monoFontFamily: Qt.platform.os === "windows" ? "JetBrains Mono" : "DejaVu Sans Mono"

    // Motion aliases (follow TqMotion.reduceAnimations)
    readonly property int animFast: TqMotion.fast
    readonly property int animNormal: TqMotion.normal
    readonly property int animPage: TqMotion.page
}
