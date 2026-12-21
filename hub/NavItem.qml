// Sidebar entry: icon, label and an optional count badge in a 40 px pill.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

T.ItemDelegate {
    id: n
    property int badge: 0
    checkable: false
    implicitHeight: Tokens.navHeight
    leftPadding: 14
    rightPadding: 12
    font.weight: checked ? Tokens.weightLabel : Font.Normal
    Accessible.role: Accessible.PageTab
    Accessible.name: badge > 0 ? text + ", " + badge : text

    contentItem: RowLayout {
        spacing: 12
        Glyph {
            source: n.icon.name
            implicitWidth: 18
            implicitHeight: 18
            tint: n.checked ? Tokens.textOnNav : Tokens.textSecondary
        }
        Text {
            text: n.text
            font: n.font
            color: n.checked ? Tokens.textOnNav : Tokens.text
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        Rectangle {
            visible: n.badge > 0
            implicitHeight: 20
            implicitWidth: Math.max(20, count.implicitWidth + 10)
            radius: 10
            color: Tokens.accent
            Text {
                id: count
                anchors.centerIn: parent
                text: n.badge
                font.pointSize: Tokens.secondary
                font.weight: Font.Bold
                color: Tokens.textOnAccent
            }
        }
    }
    background: Rectangle {
        radius: Tokens.radiusNav
        color: n.checked ? Tokens.navSelected : n.hovered ? Tokens.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Tokens.motion } }
        Rectangle {
            visible: n.visualFocus
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.width: Tokens.focusWidth
            border.color: Tokens.focus
        }
    }
}
