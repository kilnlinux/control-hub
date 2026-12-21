// A row card: icon, name, description, an optional detail line, then
// whatever the page puts at the end (status, button).
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: r
    property alias iconNames: ic.names
    property alias iconTile: ic.tile
    property string title
    property string subtitle
    property string detail
    default property alias trailing: trail.data

    implicitHeight: Math.max(64, body.implicitHeight + 24)
    radius: Tokens.radiusCard
    color: Tokens.card
    border.width: 1
    border.color: Tokens.cardBorder

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 14
        ItemIcon { id: ic; label: r.title; Layout.alignment: Qt.AlignVCenter }
        ColumnLayout {
            id: body
            Layout.fillWidth: true
            spacing: 2
            Text {
                text: r.title
                color: Tokens.text
                font.weight: Tokens.weightLabel
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                visible: text !== ""
                text: r.subtitle
                color: Tokens.textSecondary
                font.pointSize: Tokens.secondary
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                visible: text !== ""
                text: r.detail
                color: Tokens.textTertiary
                font.pointSize: Tokens.secondary
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }
        }
        RowLayout { id: trail; spacing: 14; Layout.alignment: Qt.AlignVCenter }
    }
}
