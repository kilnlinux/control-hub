// A theme icon as a single-colour glyph. Give it -symbolic names first:
// isMask recolours monochrome icons only, and shader tints would vanish on
// the software renderer (VMs without 3D).
import QtQuick
import org.kde.kirigami as Kirigami

Kirigami.Icon {
    property color tint: Tokens.text
    isMask: true
    color: tint
}
