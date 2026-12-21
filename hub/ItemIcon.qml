// Row icon. An app's own icon from the icon theme when one of names exists;
// a symbolic glyph on a tonal tile when tile is set (modules, kernels,
// updates); a letter on a coloured tile only when there is no icon at all.
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: i
    property var names: []
    property string label: ""          // the letter comes from here
    property bool tile: false
    property int size: Tokens.iconSize
    readonly property string found: look.icon(names)
    property color hue: {
        let h = 0
        for (let k = 0; k < label.length; ++k) h = (h * 31 + label.charCodeAt(k)) % 997
        return Tokens.tileHues[h % Tokens.tileHues.length]
    }
    implicitWidth: size
    implicitHeight: size
    Accessible.ignored: true

    Kirigami.Icon {
        visible: i.found !== "" && !i.tile
        anchors.fill: parent
        source: visible ? i.found : ""
    }
    Rectangle {
        visible: i.tile || i.found === ""
        anchors.fill: parent
        radius: Math.round(Tokens.radiusIcon * i.size / Tokens.iconSize)
        gradient: Gradient {
            GradientStop { position: 0; color: i.tile ? Tokens.primaryContainerHover : Qt.lighter(i.hue, 1.15) }
            GradientStop { position: 1; color: i.tile ? Tokens.primaryContainer : i.hue }
        }
        Glyph {
            visible: i.tile && i.found !== ""
            anchors.centerIn: parent
            width: Math.round(Tokens.glyphSize * i.size / Tokens.iconSize)
            height: width
            source: visible ? i.found : ""
            tint: Tokens.textOnNav
        }
        Text {
            visible: i.found === ""
            anchors.centerIn: parent
            text: i.label.charAt(0).toUpperCase()
            font.pixelSize: Math.round(i.size * 0.42)
            font.weight: Font.DemiBold
            color: "#ffffff"
        }
    }
}
