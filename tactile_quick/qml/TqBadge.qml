import QtQuick

Rectangle {
    id: badge

    property string text: ""
    // "neutral" | "ok" | "warn" | "danger" | "accent"
    property string tone: "neutral"

    radius: TqTheme.radiusPill
    implicitHeight: 24
    implicitWidth: Math.max(52, label.implicitWidth + 18)
    color: {
        if (tone === "ok") return TqTheme.okSoft
        if (tone === "warn") return TqTheme.warnSoft
        if (tone === "danger") return TqTheme.dangerSoft
        if (tone === "accent") return TqTheme.accentSoft
        return TqTheme.surfaceAlt
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: badge.text
        font.family: TqTheme.fontFamily
        font.pixelSize: TqTheme.sp(12)
        font.weight: Font.Medium
        color: {
            if (badge.tone === "ok") return TqTheme.ok
            if (badge.tone === "warn") return TqTheme.warn
            if (badge.tone === "danger") return TqTheme.danger
            if (badge.tone === "accent") return TqTheme.accent
            return TqTheme.textMuted
        }
    }
}
