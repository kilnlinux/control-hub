// Dot and short label: "Installed", "Running · 6.12", "On".
import QtQuick
import QtQuick.Layouts

RowLayout {
    property alias text: t.text
    property color color: Tokens.success
    spacing: 6
    Rectangle { implicitWidth: 8; implicitHeight: 8; radius: 4; color: parent.color }
    Text { id: t; color: parent.color; font.pointSize: Tokens.secondary; font.weight: Font.Medium }
}
