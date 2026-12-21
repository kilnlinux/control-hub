// Inline notice for errors, warnings and the live-session note.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: n
    property string kind: "info"       // info, warning, error
    property alias text: t.text
    property string actionText: ""
    property bool closable: false
    signal action()
    signal closed()
    readonly property color fg: kind === "error" ? Tokens.error : kind === "warning" ? Tokens.warning : Tokens.info

    implicitHeight: row.implicitHeight + 20
    radius: 16
    color: kind === "error" ? Tokens.errorContainer : kind === "warning" ? Tokens.warningContainer : Tokens.infoContainer
    Accessible.role: Accessible.AlertMessage
    Accessible.name: text

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 8
        spacing: 10
        Rectangle {
            implicitWidth: 18; implicitHeight: 18; radius: 9
            color: n.fg
            Text {
                anchors.centerIn: parent
                text: n.kind === "info" ? "i" : "!"
                color: Tokens.textOnPrimary
                font.pointSize: Tokens.secondary
                font.weight: Font.Bold
            }
        }
        Text {
            id: t
            color: Tokens.text
            font.pointSize: Tokens.secondary
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
        PillButton { visible: n.actionText !== ""; kind: "outlined"; text: n.actionText; onClicked: n.action() }
        PillButton { visible: n.closable; kind: "outlined"; text: "Dismiss"; onClicked: n.closed() }
    }
}
