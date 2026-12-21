// 44 px rounded search field with a leading search icon.
import QtQuick
import QtQuick.Templates as T

T.TextField {
    id: f
    implicitWidth: 240
    implicitHeight: Tokens.searchHeight
    leftPadding: 44
    rightPadding: 16
    verticalAlignment: TextInput.AlignVCenter
    color: Tokens.text
    selectionColor: Tokens.primaryContainerHover
    selectedTextColor: Tokens.text
    placeholderTextColor: Tokens.textTertiary
    Accessible.name: placeholderText

    Text {
        x: f.leftPadding
        width: f.width - f.leftPadding - f.rightPadding
        height: f.height
        verticalAlignment: Text.AlignVCenter
        visible: f.text === "" && !f.preeditText
        text: f.placeholderText
        font: f.font
        color: f.placeholderTextColor
        elide: Text.ElideRight
    }
    background: Rectangle {
        radius: Tokens.radiusSearch
        color: Tokens.card
        border.width: f.activeFocus ? Tokens.focusWidth : 1
        border.color: f.activeFocus ? Tokens.focus : Tokens.cardBorder
        Glyph {
            source: "search"
            fallback: "edit-find"
            width: 18; height: 18
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            tint: Tokens.textSecondary
        }
    }
}
