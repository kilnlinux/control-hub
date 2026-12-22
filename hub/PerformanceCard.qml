// Power profile switch and read-only performance status, on the Kernels page.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: card
    property var profiles: []           // kilnctl profile list; empty: no power-profiles-daemon
    property bool profilesLoaded: false
    property var status: null           // kilnctl performance; null: not known
    property bool switching: false
    signal choose(string id)

    readonly property var all: [
        { id: "powersave", name: "Power Saver", about: "Uses less energy and runs cooler." },
        { id: "balanced", name: "Balanced", about: "Full speed when needed, saves energy when idle." },
        { id: "performance", name: "Performance", about: "Favours speed. Uses more energy and runs warmer." }
    ]
    readonly property var active: profiles.find(p => p.active) || null
    readonly property var missing: all.filter(a => !offers(a.id))
    function offers(id) { return profiles.some(p => p.id === id) }
    function summary() {
        if (!profilesLoaded) return "Reading the power profile…"
        if (!profiles.length) return "Power profiles are not available on this system."
        const a = active ? all.find(x => x.id === active.id).about : ""
        const m = missing.length ? "This machine does not offer " + missing.map(x => x.name).join(" or ") + "." : ""
        return [a, m].filter(x => x !== "").join(" ")
    }

    implicitHeight: body.implicitHeight + 32
    radius: Tokens.radiusCard
    color: Tokens.card
    border.width: 1
    border.color: Tokens.cardBorder

    ColumnLayout {
        id: body
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text { text: "Power profile"; color: Tokens.text; font.weight: Tokens.weightLabel }
            Text {
                Layout.fillWidth: true
                text: card.summary()
                color: Tokens.textSecondary
                font.pointSize: Tokens.secondary
                wrapMode: Text.Wrap
            }
        }
        Flow {
            Layout.fillWidth: true
            visible: card.profiles.length > 0
            spacing: Tokens.gap
            Accessible.role: Accessible.Grouping
            Accessible.name: "Power profile"
            Repeater {
                model: card.all
                delegate: FilterChip {
                    required property var modelData
                    text: modelData.name
                    // Not checkable: the chip follows the system, not the click.
                    checkable: false
                    checked: card.active !== null && card.active.id === modelData.id
                    enabled: card.offers(modelData.id) && !card.switching
                    opacity: card.offers(modelData.id) ? 1 : 0.45
                    Accessible.role: Accessible.RadioButton
                    Accessible.checkable: true
                    Accessible.checked: checked
                    onClicked: if (!checked) card.choose(modelData.id)
                }
            }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Tokens.cardBorder }
        GridLayout {
            Layout.fillWidth: true
            columns: width > 560 ? 4 : 2
            uniformCellWidths: true
            columnSpacing: 16
            rowSpacing: 10
            Repeater {
                model: {
                    const s = card.status
                    return [
                        ["Kernel in use", s ? s.kernel : "Unknown"],
                        ["Compressed swap", !s ? "Unknown" : s.zram_bytes > 0 ? (s.zram_bytes / 1073741824).toFixed(1) + " GiB zram" : "Off"],
                        ["CPU scheduler", !s ? "Unknown" : s.scheduler || "Kernel default"],
                        ["Low-memory guard", !s ? "Unknown" : s.oomd ? "On" : "Off"]
                    ]
                }
                delegate: ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    spacing: 2
                    Text { text: modelData[0]; color: Tokens.textSecondary; font.pointSize: Tokens.secondary }
                    Text {
                        Layout.fillWidth: true
                        text: modelData[1]
                        color: Tokens.text
                        wrapMode: Text.Wrap
                    }
                }
            }
        }
    }
}
