// Sidebar entry: icon, label and an optional count badge in a 40 px pill.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import QtQuick.Templates as T

T.ItemDelegate {
    id: n
    property bool compact: false
    hoverEnabled: true
    Controls.ToolTip.visible: compact && (hovered || visualFocus)
    Controls.ToolTip.text: Accessible.name
    Controls.ToolTip.delay: visualFocus ? 0 : 400
    property int badge: 0
    checkable: false
    implicitHeight: Tokens.navHeight
    leftPadding: compact ? 0 : 14
    rightPadding: compact ? 0 : 12
    font.weight: checked ? Tokens.weightLabel : Font.Normal
    Accessible.role: Accessible.PageTab
    Accessible.name: badge > 0 ? text + ", " + badge : text

    contentItem: RowLayout {
        spacing: 12
        Glyph {
            Layout.alignment: Qt.AlignCenter
            source: n.icon.name
            implicitWidth: 18
            implicitHeight: 18
            tint: n.checked ? Tokens.textOnNav : Tokens.textSecondary
        }
        Text {
            visible: !n.compact
            text: n.text
            font: n.font
            color: n.checked ? Tokens.textOnNav : Tokens.text
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        Rectangle {
            visible: !n.compact && n.badge > 0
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
