// Kiln look: glass, minimal, Material 3 (dark scheme from the Kiln logo orange #f94c01,
// tones from Kiln-Linux scripts/palette.py).
// Every colour, radius and size Kiln Hub draws with lives here, so the distro
// theme (Plasma colours, login screen, Kiln Welcome) can match one list.
pragma Singleton
import QtQuick
import org.kde.kirigami as Kirigami

QtObject {
    // Window. glassWindow is used when KWin blurs behind the window; when it
    // cannot (no compositor, other desktops, X11 without blur), the window is
    // solid so text never sits on an unblurred wallpaper.
    readonly property color glassWindow: Qt.rgba(28 / 255, 14 / 255, 12 / 255, 0.42)
    readonly property color solidWindow: "#22130f"
    readonly property color solidWindowEnd: "#2c1610"   // gentle ember fall-off, bottom right
    readonly property color windowBorder: Qt.rgba(1, 220 / 255, 200 / 255, 0.14)

    // Surfaces, from back to front.
    readonly property color pane: Qt.rgba(1, 235 / 255, 225 / 255, 0.06)
    readonly property color card: Qt.rgba(1, 240 / 255, 232 / 255, 0.07)
    readonly property color cardHover: Qt.rgba(1, 240 / 255, 232 / 255, 0.10)
    readonly property color cardBorder: Qt.rgba(1, 220 / 255, 200 / 255, 0.07)
    readonly property color dialog: "#2a1813"          // dialogs stay opaque: they sit over content
    readonly property color scrim: Qt.rgba(10 / 255, 4 / 255, 3 / 255, 0.55)

    // Text.
    readonly property color text: "#fff4ee"
    readonly property color textSecondary: "#d6b8ac"
    readonly property color textTertiary: "#cdb0a4"

    // Tonal palette.
    readonly property color primary: "#ffb599"         // tone 80
    readonly property color textOnPrimary: "#5a1b00"         // tone 20
    readonly property color primaryContainer: Qt.rgba(1, 160 / 255, 120 / 255, 0.24)
    readonly property color primaryContainerHover: Qt.rgba(1, 160 / 255, 120 / 255, 0.32)
    readonly property color textOnPrimaryContainer: "#fff3ec"
    readonly property color navSelected: Qt.rgba(1, 160 / 255, 120 / 255, 0.22)
    readonly property color textOnNav: "#ffe2d4"
    readonly property color hover: Qt.rgba(1, 235 / 255, 225 / 255, 0.06)
    readonly property color accent: "#fe8c60"         // count badge, tone 70
    readonly property color textOnAccent: "#321200"         // tone 10
    readonly property color outline: Qt.rgba(1, 210 / 255, 190 / 255, 0.22)
    readonly property color outlineStrong: Qt.rgba(1, 210 / 255, 190 / 255, 0.32)
    readonly property color focus: primary            // keyboard focus ring
    readonly property color success: "#9fe8b0"
    readonly property color warning: "#ffd08a"
    readonly property color warningContainer: Qt.rgba(1, 200 / 255, 120 / 255, 0.12)
    readonly property color error: "#ffb4a6"
    readonly property color errorContainer: Qt.rgba(1, 110 / 255, 90 / 255, 0.16)
    readonly property color info: "#ffd9c8"
    readonly property color infoContainer: Qt.rgba(1, 235 / 255, 225 / 255, 0.08)

    // Letter tiles for apps without an icon: tonal hues picked by name.
    readonly property var tileHues: ["#4f7be8", "#5f8ff0", "#7c6ff0", "#9a6ad8", "#d9774f", "#3fa58a"]

    // Radii.
    readonly property int radiusWindow: 28
    readonly property int radiusPane: 22
    readonly property int radiusCard: 20
    readonly property int radiusSearch: 22
    readonly property int radiusNav: 20
    readonly property int radiusButton: 16
    readonly property int radiusChip: 15
    readonly property int radiusIcon: 13
    readonly property int radiusDialog: 28

    // Sizes.
    readonly property int sidebarWidth: 190
    readonly property int navHeight: 40
    readonly property int searchHeight: 44
    readonly property int buttonHeight: 32
    readonly property int chipHeight: 30
    readonly property int iconSize: 40
    readonly property int glyphSize: 22                // symbolic icon inside a tonal tile
    readonly property int focusWidth: 2

    // Spacing.
    readonly property int gap: 8
    readonly property int gapLarge: 16
    readonly property int paneMargin: 16
    readonly property int pagePadding: 22

    // Type: one family, the desktop's UI font (the distro theme picks it), and
    // sizes relative to the user's font size so scaling settings still work.
    readonly property string fontFamily: Kirigami.Theme.defaultFont.family
    readonly property real body: Kirigami.Theme.defaultFont.pointSize        // ~13.5px at 96 dpi
    readonly property real secondary: Math.max(body * 0.9, 8.5)              // ~12px, never tiny
    readonly property real title: body * 1.8                                 // ~24px
    readonly property real dialogTitle: body * 1.4
    readonly property int weightTitle: Font.DemiBold
    readonly property int weightLabel: Font.DemiBold

    readonly property int motion: Kirigami.Units.shortDuration
}
