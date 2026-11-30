pragma Singleton
import QtQuick

QtObject {
    id: theme

    property bool darkMode: true

    // Telegram WebK-aligned Light / Dark semantic palette
    readonly property color canvas: darkMode ? "#0F0F0F" : "#EFEFF4"
    readonly property color surface: darkMode ? "#212121" : "#FFFFFF"
    readonly property color surfaceAlt: darkMode ? "#2C2C2C" : "#F4F4F5"
    readonly property color surfaceHover: darkMode ? "#323232" : "#EBECEF"
    readonly property color surfacePressed: darkMode ? "#3A3A3A" : "#E0E2E7"
    readonly property color outline: darkMode ? "#313131" : "#E2E5EA"
    readonly property color divider: darkMode ? "#2B2B2B" : "#EAECEF"

    readonly property color textPrimary: darkMode ? "#F5F5F5" : "#111315"
    readonly property color textMuted: darkMode ? "#AAAAAA" : "#707579"
    readonly property color textDisabled: darkMode ? "#666666" : "#AEB4BA"

    readonly property color accent: darkMode ? "#8774E1" : "#3390EC"
    readonly property color accentHover: darkMode ? "#9684EA" : "#2B85DF"
    readonly property color accentPressed: darkMode ? "#7662D4" : "#2276CC"
    readonly property color accentSoft: darkMode ? "#2E2845" : "#E7F3FD"
    readonly property color accentText: "#FFFFFF"

    readonly property color badgeMutedBg: darkMode ? "#4A4A4A" : "#C4C9CC"
    readonly property color badgeMutedText: darkMode ? "#E0E0E0" : "#FFFFFF"

    readonly property color ok: darkMode ? "#4CD964" : "#2E9E47"
    readonly property color okSoft: darkMode ? "#1A3321" : "#E4F6E8"

    readonly property color warn: darkMode ? "#FFB84D" : "#C97A00"
    readonly property color warnSoft: darkMode ? "#382B16" : "#FEF3DC"

    readonly property color danger: darkMode ? "#FF595A" : "#DF3F40"
    readonly property color dangerHover: darkMode ? "#FF7070" : "#CC3132"
    readonly property color dangerPressed: darkMode ? "#E04647" : "#B32627"
    readonly property color dangerSoft: darkMode ? "#3A1D1E" : "#FDE8E8"

    readonly property color overlayScrim: darkMode ? "#99000000" : "#52000000"
    readonly property color rippleColor: darkMode ? "#22FFFFFF" : "#18000000"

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
