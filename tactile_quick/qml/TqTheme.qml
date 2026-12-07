pragma Singleton
import QtQuick

QtObject {
    id: theme

    property bool darkMode: true
    property real uiScale: 1.0
    // "default" | "blue" | "purple" | "teal" | "amber"
    property string accentPreset: "default"

    function sp(px) {
        var clamped = Math.max(0.85, Math.min(1.30, uiScale))
        return Math.round(px * clamped)
    }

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
        if (accentPreset === "blue") return darkMode ? "#40A7FF" : "#1A7FE8"
        if (accentPreset === "purple") return darkMode ? "#8B78F6" : "#6B4CE6"
        if (accentPreset === "teal") return darkMode ? "#14C8B4" : "#00897B"
        if (accentPreset === "amber") return darkMode ? "#F5A623" : "#C87000"
        return darkMode ? "#8B78F6" : "#1A7FE8"
    }
    readonly property color accentHover: {
        if (accentPreset === "blue") return darkMode ? "#5BB5FF" : "#136FD0"
        if (accentPreset === "purple") return darkMode ? "#9D8DFA" : "#5B3BD6"
        if (accentPreset === "teal") return darkMode ? "#2BD8C5" : "#00766A"
        if (accentPreset === "amber") return darkMode ? "#FFB944" : "#AE6000"
        return darkMode ? "#9D8DFA" : "#136FD0"
    }
    readonly property color accentPressed: {
        if (accentPreset === "blue") return darkMode ? "#2692F0" : "#0E5EB5"
        if (accentPreset === "purple") return darkMode ? "#745EEB" : "#4B2CC0"
        if (accentPreset === "teal") return darkMode ? "#0DA897" : "#006359"
        if (accentPreset === "amber") return darkMode ? "#DC8E10" : "#945000"
        return darkMode ? "#745EEB" : "#0E5EB5"
    }
    readonly property color accentSoft: {
        if (accentPreset === "blue") return darkMode ? "#16324F" : "#DCEEFF"
        if (accentPreset === "purple") return darkMode ? "#2A2352" : "#EAE4FF"
        if (accentPreset === "teal") return darkMode ? "#113836" : "#D8F3EF"
        if (accentPreset === "amber") return darkMode ? "#3F2C10" : "#FFEED4"
        return darkMode ? "#2A2352" : "#DCEEFF"
    }
    readonly property color accentText: "#FFFFFF"

    readonly property color selectionBg: accent
    readonly property color selectionText: "#FFFFFF"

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

    property string fontFamily: "Microsoft YaHei UI"
    property string monoFontFamily: "JetBrains Mono"

    // Motion aliases (follow TqMotion.reduceAnimations)
    readonly property int animFast: TqMotion.fast
    readonly property int animNormal: TqMotion.normal
    readonly property int animPage: TqMotion.page
}
