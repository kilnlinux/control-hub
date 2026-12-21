// Material 3 button: "filled", "tonal" (default) or "outlined". 32 px, pill shaped.
import QtQuick
import QtQuick.Templates as T

T.Button {
    id: b
    property string kind: "tonal"
    readonly property color fg: kind === "filled" ? Tokens.textOnPrimary
        : kind === "tonal" ? Tokens.textOnPrimaryContainer : Tokens.text

    implicitWidth: Math.max(implicitBackgroundWidth, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(Tokens.buttonHeight, implicitContentHeight + topPadding + bottomPadding)
    leftPadding: icon.name !== "" ? 12 : 16
    rightPadding: 16
    topPadding: 6
    bottomPadding: 6
    spacing: 6
    font.weight: Tokens.weightLabel
    opacity: enabled ? 1 : 0.45
    Accessible.name: text

    contentItem: Row {
        spacing: b.spacing
        Glyph {
            visible: b.icon.name !== ""
            source: b.icon.name
            width: 16; height: 16
            anchors.verticalCenter: parent.verticalCenter
            tint: b.fg
        }
        Text {
            text: b.text
            font: b.font
            color: b.fg
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    background: Rectangle {
        implicitHeight: Tokens.buttonHeight
        radius: Tokens.radiusButton
        color: b.kind === "filled" ? (b.down ? Qt.darker(Tokens.primary, 1.1) : b.hovered ? Qt.lighter(Tokens.primary, 1.06) : Tokens.primary)
            : b.kind === "tonal" ? (b.hovered || b.down ? Tokens.primaryContainerHover : Tokens.primaryContainer)
            : (b.hovered || b.down ? Tokens.hover : "transparent")
        border.width: b.kind === "outlined" ? 1 : 0
        border.color: b.hovered ? Tokens.outlineStrong : Tokens.outline
        Behavior on color { ColorAnimation { duration: Tokens.motion } }
        FocusRing { visible: b.visualFocus }
    }

    component FocusRing: Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: parent.radius + 3
        color: "transparent"
        border.width: Tokens.focusWidth
        border.color: Tokens.focus
    }
}
