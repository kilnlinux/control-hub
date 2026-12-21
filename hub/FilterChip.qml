// Material 3 filter chip: outlined, filled with the primary colour when chosen.
import QtQuick
import QtQuick.Templates as T

T.Button {
    id: c
    checkable: true
    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: Math.max(Tokens.chipHeight, implicitContentHeight + topPadding + bottomPadding)
    leftPadding: 14
    rightPadding: 14
    topPadding: 5
    bottomPadding: 5
    font.pointSize: Tokens.secondary
    font.weight: checked ? Tokens.weightLabel : Font.Normal
    Accessible.role: Accessible.CheckBox

    contentItem: Text {
        text: c.text
        font: c.font
        color: c.checked ? Tokens.textOnPrimary : Tokens.text
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        radius: Tokens.radiusChip
        color: c.checked ? Tokens.primary : c.hovered ? Tokens.hover : "transparent"
        border.width: c.checked ? 0 : 1
        border.color: c.hovered ? Tokens.outlineStrong : Tokens.outline
        Behavior on color { ColorAnimation { duration: Tokens.motion } }
        Rectangle {
            visible: c.visualFocus
            anchors.fill: parent
            anchors.margins: -3
            radius: parent.radius + 3
            color: "transparent"
            border.width: Tokens.focusWidth
            border.color: Tokens.focus
        }
    }
}
