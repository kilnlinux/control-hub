// Kiln Hub: apps, modules, kernels and updates, all through kilnctl.
// An instrument panel on plain Qt Quick (no Kirigami or Breeze): dense rows, hairlines,
// mono labels, ember only for state and the one primary action. Same on every desktop.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl    // IconImage: theme icons by name
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 1120
    height: 760
    minimumWidth: 760
    minimumHeight: 480
    visible: true
    title: "Kiln Hub"
    color: obsidian

    // Kiln website palette, as in Kiln Welcome.
    readonly property color obsidian: "#090807"
    readonly property color panel: "#100d0b"
    readonly property color bone: "#f5f0e9"
    readonly property color muted: "#a79a91"
    readonly property color faint: "#6b5d55"
    readonly property color ember: "#e76b36"
    readonly property color amber: "#ff985f"
    readonly property color moss: "#a9c98a"
    readonly property color danger: "#ff5f4a"
    readonly property color ink: "#160d08"          // text on ember
    readonly property color line: Qt.rgba(245 / 255, 240 / 255, 233 / 255, 0.08)
    readonly property color lineStrong: Qt.rgba(245 / 255, 240 / 255, 233 / 255, 0.16)
    function tint(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    // Installed to /usr/share/fonts/kiln by install-theme.sh; fontconfig falls back if missing.
    readonly property string display: "Sora"
    readonly property string mono: "IBM Plex Mono"
    font.family: "Instrument Sans"

    palette.window: obsidian
    palette.windowText: bone
    palette.base: panel
    palette.text: bone
    palette.button: panel
    palette.buttonText: bone
    palette.highlight: ember
    palette.highlightedText: ink
    palette.placeholderText: faint
    palette.mid: lineStrong         // scroll bar handle
    palette.dark: muted             // pressed scroll bar handle
    palette.toolTipBase: panel
    palette.toolTipText: bone

    property var modules: []
    property var apps: []
    property var kernels: []
    property var updates: null          // null: not checked yet
    property bool checking: false
    property date checkedAt
    property string pending: ""         // "<kind>:<id>" of the change in progress
    property string pendingLabel: ""
    property string log: ""
    property string error: ""           // shown as a banner on every page
    property int current: 0             // 0 apps, 1 modules, 2 kernels, 3 updates
    property bool railOpen: true        // false: the rail shows only page numbers
    readonly property var pageNames: ["Apps", "Modules", "Kernels", "Updates"]

    function refresh(what) {
        if (what === "modules" || what === "all") runner.query("modules", ["module", "list"])
        if (what === "apps" || what === "all") runner.query("apps", ["app", "list"])
        if (what === "kernels" || what === "all") runner.query("kernels", ["kernel", "list"])
    }
    function checkUpdates() {
        checking = true
        runner.query("updates", ["update", "check"])
    }
    // One change at a time; the lists refresh when it ends.
    function change(kind, id, args, label) {
        log = ""
        error = ""
        pending = kind + ":" + id
        pendingLabel = label
        runner.change(kind, args)
    }
    function show(i) { current = i }
    function bytes(n) {
        return n === 0 ? "0 B" : n >= 1e9 ? (n / 1e9).toFixed(1) + " GB" : Math.max(1, Math.round(n / 1e6)) + " MB"
    }

    Shortcut { sequence: "Ctrl+B"; onActivated: win.railOpen = !win.railOpen }

    Component.onCompleted: {
        refresh("all")
        checkUpdates()
        show(initialTab)
    }

    Connections {
        target: runner
        function onOutput(line) { win.log += line + "\n" }
        function onFinished(tag, code, out, err) {
            if (tag === "doctor" || tag === "history") {
                if (code !== 0) { win.error = err.trim() || "Could not load report"; return }
                try {
                    const entries = JSON.parse(out)
                    health.title = tag === "history" ? "Recent package changes" : "System health"
                    health.report = tag === "history" ? (entries.join("\n") || "No package changes recorded.") : entries.map(r => r.name + "\n" +
                        (r.issues && r.issues.length ? r.issues.join("\n") : "OK")).join("\n\n")
                    health.open()
                } catch (e) { win.error = "Could not read system checks: " + e }
                return
            }
            if (tag === "plan") { planDialog.load(code, out, err); return }
            if (["modules", "apps", "kernels", "updates"].indexOf(tag) >= 0) {
                if (tag === "updates") { win.checking = false; win.checkedAt = new Date() }
                if (code !== 0) { win.error = err.trim() || ("kilnctl exited with " + code); return }
                try {
                    const v = JSON.parse(out)
                    if (tag === "modules") win.modules = v
                    else if (tag === "apps") win.apps = v
                    else if (tag === "kernels") win.kernels = v
                    else win.updates = v
                } catch (e) { win.error = "Could not read kilnctl output: " + e }
                return
            }
            // A change finished.
            const label = win.pendingLabel
            win.pending = ""
            if (code === 0) win.notice = label + ": done"
            else if (code === 126 || code === 127) win.notice = "Cancelled"
            else win.error = label + " failed (exit " + code + ")."
            if (tag === "update") { win.updates = null; win.checkUpdates() }
            win.refresh(tag === "kernel" ? "kernels" : tag === "app" ? "apps" : "all")
        }
    }
    property string notice: ""          // last finished change, shown in the status line
    onNoticeChanged: if (notice !== "") noticeTimer.restart()
    Timer { id: noticeTimer; interval: 5000; onTriggered: win.notice = "" }

    // ---- Building blocks ----

    // Mono caption: section labels, column heads, states.
    component Caption: Label {
        color: win.faint
        font.family: win.mono
        font.pixelSize: 11
        font.letterSpacing: 1.2
        font.capitalization: Font.AllUppercase
    }

    // Text action. primary: ember outline, filled on hover; otherwise plain text.
    component Act: AbstractButton {
        id: act
        property bool primary: false
        property color hoverColor: win.bone     // plain actions: text and underline on hover
        leftPadding: primary ? 12 : 4
        rightPadding: primary ? 12 : 4
        topPadding: 6
        bottomPadding: 6
        opacity: enabled ? 1 : 0.35
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        contentItem: Label {
            text: act.text
            font.family: win.mono
            font.pixelSize: 12
            font.letterSpacing: 1.2
            font.capitalization: Font.AllUppercase
            font.weight: Font.Medium
            color: act.primary ? (act.hovered ? win.ink : win.ember)
                 : act.hovered ? act.hoverColor : win.muted
            horizontalAlignment: Text.AlignHCenter
        }
        background: Rectangle {
            radius: 2
            color: act.primary && act.hovered ? win.ember : "transparent"
            border.color: act.primary ? win.ember : "transparent"
            // underline for plain actions
            Rectangle {
                visible: !act.primary && act.hovered
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 4
                anchors.bottomMargin: 2
                height: 1
                color: act.hoverColor
            }
        }
    }

    // Text spinner, so busy states read like the rest of the panel.
    component Busy: Label {
        id: busy
        property int frame: 0
        text: ["◐", "◓", "◑", "◒"][frame]
        color: win.ember
        font.pixelSize: 14
        Timer { interval: 120; repeat: true; running: busy.visible; onTriggered: busy.frame = (busy.frame + 1) % 4 }
    }

    // Square status lamp.
    component Lamp: Rectangle {
        property bool on: false
        property color tone: win.moss
        width: 6
        height: 6
        color: on ? tone : "transparent"
        border.color: on ? tone : win.faint
    }

    // A list row: hairline below, faint wash on hover.
    component ListRow: Rectangle {
        id: row
        default property alias content: rowLayout.data
        Layout.fillWidth: true
        implicitHeight: Math.max(52, rowLayout.implicitHeight + 24)
        color: hover.hovered ? Qt.rgba(1, 1, 1, 0.025) : "transparent"
        HoverHandler { id: hover }
        RowLayout { id: rowLayout; anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 8; spacing: 16 }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: win.line }
    }

    // Column heads above a list.
    component Heads: Rectangle {
        default property alias content: headLayout.data
        Layout.fillWidth: true
        implicitHeight: 30
        color: "transparent"
        RowLayout { id: headLayout; anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 8; spacing: 16 }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: win.lineStrong }
    }

    // Notice strip: coloured edge, mono tag, text.
    component Banner: Rectangle {
        id: bn
        property alias text: bnLabel.text
        property string tag
        property color tone: win.amber
        property string actionText: ""
        property bool closable: false
        signal action()
        signal closed()
        Layout.fillWidth: true
        color: win.tint(tone, 0.06)
        implicitHeight: bnRow.implicitHeight + 16
        Rectangle { width: 2; height: parent.height; color: bn.tone }
        RowLayout {
            id: bnRow
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 8
            spacing: 14
            Caption { text: bn.tag; color: bn.tone }
            Label { id: bnLabel; color: win.bone; wrapMode: Text.Wrap; font.pixelSize: 13; Layout.fillWidth: true }
            Act { visible: bn.actionText !== ""; text: bn.actionText; onClicked: bn.action() }
            Act { visible: bn.closable; text: "Dismiss"; onClicked: bn.closed() }
        }
    }

    // ON / OFF segmented switch; emits toggled() and lets the caller decide.
    component OnOff: AbstractButton {
        id: sw
        property bool on: false
        signal toggledByUser()
        onClicked: toggledByUser()
        opacity: enabled ? 1 : 0.4
        implicitWidth: 84
        implicitHeight: 26
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        background: Rectangle { radius: 2; color: "transparent"; border.color: sw.hovered ? win.muted : win.lineStrong }
        contentItem: RowLayout {
            spacing: 0
            Repeater {
                model: ["On", "Off"]
                delegate: Rectangle {
                    required property string modelData
                    required property int index
                    readonly property bool lit: (index === 0) === sw.on
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 2
                    radius: 1
                    color: lit ? (index === 0 ? win.ember : Qt.rgba(1, 1, 1, 0.08)) : "transparent"
                    Label {
                        anchors.centerIn: parent
                        text: modelData.toUpperCase()
                        font.family: win.mono
                        font.pixelSize: 11
                        font.letterSpacing: 1
                        font.weight: Font.Medium
                        color: parent.lit ? (index === 0 ? win.ink : win.bone) : win.faint
                    }
                }
            }
        }
    }

    // Row action with a spinner while this row's change runs.
    component RowAction: Item {
        id: ra
        property string key
        property string text
        property bool remove: false
        property bool allowed: true
        signal clicked()
        implicitWidth: Math.max(96, act.implicitWidth)
        implicitHeight: act.implicitHeight
        Busy { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; visible: win.pending === ra.key }
        Act {
            id: act
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: win.pending !== ra.key
            text: (ra.remove ? "− " : "+ ") + ra.text
            hoverColor: ra.remove ? win.danger : win.ember
            enabled: !runner.busy && ra.allowed
            onClicked: ra.clicked()
        }
    }

    component NavItem: AbstractButton {
        id: nav
        property int page
        property string count: ""
        property bool alert: false
        Layout.fillWidth: true
        implicitHeight: 36
        leftPadding: 18
        rightPadding: 18
        checked: win.current === page
        onClicked: win.show(page)
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        ToolTip.visible: !win.railOpen && hovered
        ToolTip.text: text + (count !== "" ? " · " + count : "")
        ToolTip.delay: 300
        background: Item {
            Rectangle { visible: nav.checked; width: 2; height: parent.height; color: win.ember }
        }
        contentItem: RowLayout {
            spacing: 12
            Label {
                text: "0" + (nav.page + 1)
                color: nav.checked || (!win.railOpen && nav.alert && nav.count !== "") ? win.ember : win.faint
                font.family: win.mono
                font.pixelSize: 11
            }
            Label {
                visible: win.railOpen
                text: nav.text
                color: nav.checked ? win.bone : nav.hovered ? win.bone : win.muted
                font.family: win.mono
                font.pixelSize: 12
                font.letterSpacing: 1.4
                font.capitalization: Font.AllUppercase
                font.weight: nav.checked ? Font.DemiBold : Font.Normal
                Layout.fillWidth: true
            }
            Label { visible: win.railOpen && nav.count !== ""; text: nav.count; color: nav.alert ? win.ember : win.faint; font.family: win.mono; font.pixelSize: 11 }
        }
    }

    component Tab: AbstractButton {
        id: tab
        property bool on: false
        topPadding: 6
        bottomPadding: 8
        leftPadding: 0
        rightPadding: 0
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        contentItem: Label {
            text: tab.text
            color: tab.on ? win.bone : tab.hovered ? win.muted : win.faint
            font.family: win.mono
            font.pixelSize: 11
            font.letterSpacing: 1.2
            font.capitalization: Font.AllUppercase
        }
        background: Item {
            Rectangle { visible: tab.on; anchors.bottom: parent.bottom; width: parent.width; height: 1; color: win.ember }
        }
    }

    component Empty: ColumnLayout {
        id: em
        property string title
        property string explanation
        property bool busy: false
        spacing: 8
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 10
            Busy { visible: em.busy }
            Lamp { visible: !em.busy; on: true }
            Caption { text: em.title; color: win.bone; font.pixelSize: 12 }
        }
        Caption { visible: text !== ""; text: em.explanation; Layout.alignment: Qt.AlignHCenter }
    }

    component Sheet: Popup {
        x: Math.round((win.width - width) / 2)
        y: Math.round((win.height - height) / 2)
        width: Math.min(win.width - 48, 520)
        modal: true
        focus: true
        padding: 0
        Overlay.modal: Rectangle { color: Qt.rgba(0, 0, 0, 0.65) }
        background: Rectangle { radius: 3; color: win.panel; border.color: win.lineStrong }
        enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 120 } }
        exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 90 } }
    }

    // ---- Layout ----

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // Rail
            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: win.railOpen ? 200 : 56
                Behavior on Layout.preferredWidth { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                clip: true
                color: win.panel
                Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: win.line }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.topMargin: 24
                    anchors.bottomMargin: 18
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: win.railOpen ? 18 : 11
                        Layout.rightMargin: 10
                        Layout.bottomMargin: 28
                        spacing: 10
                        Image {
                            visible: win.railOpen && status === Image.Ready
                            source: "file:///usr/share/icons/hicolor/scalable/apps/kiln.svg"
                            sourceSize: Qt.size(20, 20)
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                        }
                        Label { visible: win.railOpen; text: "Kiln Hub"; color: win.bone; font.family: win.display; font.pixelSize: 16; font.weight: Font.DemiBold; Layout.fillWidth: true }
                        // Sidebar toggle: a drawn panel icon, its left pane filled while the rail is open.
                        AbstractButton {
                            id: railToggle
                            implicitWidth: 34
                            implicitHeight: 34
                            Accessible.name: win.railOpen ? "Collapse sidebar" : "Expand sidebar"
                            ToolTip.visible: hovered
                            ToolTip.text: Accessible.name + " (Ctrl+B)"
                            ToolTip.delay: 300
                            onClicked: win.railOpen = !win.railOpen
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            background: Rectangle { radius: 3; color: railToggle.hovered ? Qt.rgba(1, 1, 1, 0.07) : "transparent" }
                            contentItem: Item {
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 20
                                    height: 16
                                    radius: 2
                                    color: "transparent"
                                    border.width: 1.5
                                    border.color: railToggle.hovered ? win.bone : win.muted
                                    Rectangle {
                                        x: 1.5; y: 1.5
                                        width: 6
                                        height: parent.height - 3
                                        color: win.railOpen ? (railToggle.hovered ? win.bone : win.muted) : "transparent"
                                    }
                                    Rectangle { x: 7.5; y: 1.5; width: 1.5; height: parent.height - 3; color: parent.border.color }
                                }
                            }
                        }
                    }
                    NavItem { text: "Apps"; page: 0; count: win.apps.length ? String(win.apps.filter(a => a.installed).length) + "/" + win.apps.length : "" }
                    NavItem { text: "Modules"; page: 1; count: win.modules.length ? String(win.modules.filter(m => m.enabled).length) + "/" + win.modules.length : "" }
                    NavItem { text: "Kernels"; page: 2; count: win.kernels.length ? String(kernelsPage.installedCount) : "" }
                    NavItem { text: "Updates"; page: 3; alert: true; count: win.updates && win.updates.length ? String(win.updates.length) : "" }
                    Item { Layout.fillHeight: true }
                    Caption { visible: win.railOpen; Layout.leftMargin: 18; text: "Kiln Linux · Mars" }
                }
            }

            // Page
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 36
                Layout.rightMargin: 36
                Layout.topMargin: 28
                spacing: 16

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 16
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Caption { text: "Kiln Hub / " + win.pageNames[win.current] }
                        Label {
                            text: win.pageNames[win.current]
                            color: win.bone
                            font.family: win.display
                            font.pixelSize: 26
                            font.weight: Font.DemiBold
                        }
                        Label {
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            color: win.muted
                            font.pixelSize: 13
                            text: [
                                "Curated apps, installed or removed with one click.",
                                "A module adds a whole feature: its packages, services and settings. Turning one off removes only what it installed.",
                                "Which kernels are installed, which one is running, and what each is for.",
                                "Full system upgrades, never partial ones."
                            ][win.current]
                        }
                    }
                    Act {
                        visible: win.current === 3
                        Layout.alignment: Qt.AlignBottom
                        text: "Check again"
                        enabled: !win.checking && !runner.busy
                        onClicked: win.checkUpdates()
                    }
                    Act {
                        visible: win.current === 3
                        Layout.alignment: Qt.AlignBottom
                        primary: true
                        text: "Update now"
                        enabled: !runner.busy && win.updates !== null && win.updates.length > 0
                        onClicked: win.change("update", "system", ["update", "apply"], "Updating the system")
                    }
                }

                // Banners shared by every page: live session note and the last error.
                Banner {
                    visible: runner.live
                    tag: "Live"
                    tone: win.muted
                    text: "You are running the live system. Changes are lost when it restarts; install Kiln to keep them."
                }
                Banner {
                    visible: win.current === 2 && win.kernels.length > 0 && kernelsPage.installedCount < 2
                    tag: "Warn"
                    tone: win.amber
                    text: "Only one kernel is installed. Install linux-lts as well, so there is something to boot if an update breaks it."
                }
                Banner {
                    visible: win.error !== ""
                    tag: "Error"
                    tone: win.danger
                    text: win.error
                    closable: true
                    actionText: win.log !== "" ? "Details" : ""
                    onAction: logDialog.open()
                    onClosed: win.error = ""
                }

                StackLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.rightMargin: -20        // scroll bars sit in the page margin
                    currentIndex: win.current

                    // Apps
                    ColumnLayout {
                        id: appsPage
                        spacing: 12
                        property string query: ""
                        property string category: "All"
                        readonly property var categories: {
                            const c = ["All"]
                            for (const a of win.apps) if (c.indexOf(a.category) < 0) c.push(a.category)
                            return c
                        }
                        readonly property var shown: win.apps.filter(a =>
                            (category === "All" || a.category === category) &&
                            (query === "" || (a.name + " " + a.description).toLowerCase().indexOf(query.toLowerCase()) >= 0))

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.rightMargin: 20
                            spacing: 24
                            // Prompt-style search
                            RowLayout {
                                Layout.preferredWidth: 260
                                spacing: 8
                                Label { text: ">"; color: search.activeFocus ? win.ember : win.faint; font.family: win.mono; font.pixelSize: 13 }
                                TextField {
                                    id: search
                                    Layout.fillWidth: true
                                    placeholderText: "search apps"
                                    color: win.bone
                                    placeholderTextColor: win.faint
                                    selectionColor: win.ember
                                    selectedTextColor: win.ink
                                    font.family: win.mono
                                    font.pixelSize: 13
                                    leftPadding: 0
                                    onTextChanged: appsPage.query = text
                                    background: Rectangle {
                                        implicitHeight: 32
                                        color: "transparent"
                                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: search.activeFocus ? win.ember : win.lineStrong }
                                    }
                                }
                            }
                            Flow {
                                Layout.fillWidth: true
                                spacing: 18
                                Repeater {
                                    model: appsPage.categories
                                    delegate: Tab {
                                        required property string modelData
                                        text: modelData
                                        on: appsPage.category === modelData
                                        onClicked: appsPage.category = modelData
                                    }
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            ScrollView {
                                id: appsScroll
                                anchors.fill: parent
                                contentWidth: availableWidth
                                ColumnLayout {
                                    width: appsScroll.availableWidth - 20
                                    spacing: 0
                                    Heads {
                                        Caption { text: "Name"; Layout.leftMargin: 40; Layout.fillWidth: true }
                                        Caption { text: "Category"; Layout.preferredWidth: 110 }
                                        Caption { text: "State"; Layout.preferredWidth: 100 }
                                        Item { Layout.preferredWidth: 96 }
                                    }
                                    Repeater {
                                        model: appsPage.shown
                                        delegate: ListRow {
                                            required property var modelData
                                            Item {
                                                Layout.preferredWidth: 24
                                                Layout.preferredHeight: 24
                                                // Initial until (or unless) the theme has an icon.
                                                Label {
                                                    anchors.centerIn: parent
                                                    visible: icon.status !== Image.Ready
                                                    text: modelData.name.charAt(0)
                                                    color: win.faint
                                                    font.family: win.mono
                                                    font.pixelSize: 13
                                                }
                                                IconImage { id: icon; anchors.fill: parent; name: modelData.id; sourceSize: Qt.size(24, 24) }
                                            }
                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 2
                                                Label { text: modelData.name; color: win.bone; font.pixelSize: 14; font.weight: Font.Medium; elide: Text.ElideRight; Layout.fillWidth: true }
                                                Label { text: modelData.description; color: win.muted; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
                                            }
                                            Caption { text: modelData.category; Layout.preferredWidth: 110; elide: Text.ElideRight }
                                            RowLayout {
                                                Layout.preferredWidth: 100
                                                spacing: 8
                                                opacity: modelData.installed ? 1 : 0     // keeps its column
                                                Lamp { on: true }
                                                Caption { text: "Installed"; color: win.moss }
                                            }
                                            RowAction {
                                                key: "app:" + modelData.id
                                                text: modelData.installed ? "Remove" : "Install"
                                                remove: modelData.installed
                                                onClicked: win.change("app", modelData.id, ["app", modelData.installed ? "remove" : "install", modelData.id],
                                                                      (modelData.installed ? "Removing " : "Installing ") + modelData.name)
                                            }
                                        }
                                    }
                                }
                            }
                            Empty {
                                anchors.centerIn: parent
                                visible: win.apps.length > 0 && appsPage.shown.length === 0
                                title: "No match for “" + appsPage.query + "”"
                            }
                        }
                    }

                    // Modules
                    ScrollView {
                        id: modulesScroll
                        contentWidth: availableWidth
                        ColumnLayout {
                            width: modulesScroll.availableWidth - 20
                            spacing: 0
                            Heads {
                                Caption { text: "Module"; Layout.fillWidth: true }
                                Caption { text: "State"; Layout.preferredWidth: 84 }
                            }
                            Repeater {
                                model: win.modules
                                delegate: ListRow {
                                    id: mod
                                    required property var modelData
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Label { text: mod.modelData.name; color: win.bone; font.pixelSize: 14; font.weight: Font.Medium }
                                        Label { text: mod.modelData.description; color: win.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                    }
                                    Item {
                                        Layout.preferredWidth: 84
                                        Layout.preferredHeight: 26
                                        Busy { anchors.centerIn: parent; visible: win.pending === "module:" + mod.modelData.id }
                                        OnOff {
                                            anchors.fill: parent
                                            visible: win.pending !== "module:" + mod.modelData.id
                                            on: mod.modelData.enabled
                                            enabled: !runner.busy
                                            // Ask for a plan first; the state only changes once the change succeeds.
                                            onToggledByUser: planDialog.ask(mod.modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Kernels
                    ScrollView {
                        id: kernelsPage
                        contentWidth: availableWidth
                        readonly property var about: ({
                            "linux": "The standard Arch Linux kernel.",
                            "linux-kiln": "Kiln's performance build: compiled with Clang and ThinLTO for x86-64-v3 CPUs (2015 and newer).",
                            "linux-lts": "Long-term support kernel. Changes slowly; the usual fallback if another kernel breaks.",
                            "linux-zen": "Tuned for desktop responsiveness by the Zen kernel project.",
                            "linux-hardened": "Extra security hardening. Some programs and games may not work."
                        })
                        readonly property int installedCount: win.kernels.filter(k => k.installed).length
                        ColumnLayout {
                            width: kernelsPage.availableWidth - 20
                            spacing: 0
                            Heads {
                                Caption { text: "Kernel"; Layout.fillWidth: true }
                                Caption { text: "Version"; Layout.preferredWidth: 100 }
                                Caption { text: "State"; Layout.preferredWidth: 100 }
                                Item { Layout.preferredWidth: 96 }
                            }
                            Repeater {
                                model: win.kernels
                                delegate: ListRow {
                                    required property var modelData
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Label { text: modelData.name; color: win.bone; font.family: win.mono; font.pixelSize: 14; font.weight: Font.Medium }
                                        Label { text: kernelsPage.about[modelData.name] || ""; color: win.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                        Label { visible: modelData.running; text: "In use now. Restart into another kernel to remove it."; color: win.faint; font.pixelSize: 12 }
                                    }
                                    Label { text: modelData.version || "—"; color: modelData.installed ? win.bone : win.faint; font.family: win.mono; font.pixelSize: 12; Layout.preferredWidth: 100 }
                                    RowLayout {
                                        Layout.preferredWidth: 100
                                        spacing: 8
                                        opacity: modelData.installed ? 1 : 0
                                        Lamp { on: true; tone: modelData.running ? win.moss : win.muted }
                                        Caption { text: modelData.running ? "Running" : "Installed"; color: modelData.running ? win.moss : win.muted }
                                    }
                                    RowAction {
                                        key: "kernel:" + modelData.name
                                        text: modelData.installed ? "Remove" : "Install"
                                        remove: modelData.installed
                                        allowed: !modelData.running && !(modelData.installed && kernelsPage.installedCount < 2)
                                        onClicked: win.change("kernel", modelData.name, ["kernel", modelData.installed ? "remove" : "install", modelData.name],
                                                              (modelData.installed ? "Removing " : "Installing ") + modelData.name)
                                    }
                                }
                            }
                        }
                    }

                    // Updates
                    Item {
                        ScrollView {
                            id: updatesScroll
                            anchors.fill: parent
                            contentWidth: availableWidth
                            visible: !empty.visible
                            ColumnLayout {
                                width: updatesScroll.availableWidth - 20
                                spacing: 0
                                Heads {
                                    Caption { text: "Package"; Layout.fillWidth: true }
                                    Caption { text: "Installed"; Layout.preferredWidth: 160 }
                                    Caption { text: "New"; Layout.preferredWidth: 160 }
                                }
                                Repeater {
                                    model: win.updates || []
                                    delegate: ListRow {
                                        required property var modelData
                                        implicitHeight: 40
                                        Label { text: modelData.name; color: win.bone; font.family: win.mono; font.pixelSize: 13; Layout.fillWidth: true; elide: Text.ElideRight }
                                        Label { text: modelData.from; color: win.faint; font.family: win.mono; font.pixelSize: 12; Layout.preferredWidth: 160; elide: Text.ElideRight }
                                        Label { text: modelData.to; color: win.amber; font.family: win.mono; font.pixelSize: 12; Layout.preferredWidth: 160; elide: Text.ElideRight }
                                    }
                                }
                            }
                        }
                        Empty {
                            id: empty
                            anchors.centerIn: parent
                            visible: win.checking || win.pending === "update:system" || (win.updates !== null && win.updates.length === 0)
                            busy: win.checking || win.pending === "update:system"
                            title: win.pending === "update:system" ? "Updating" : win.checking ? "Checking for updates" : "Up to date"
                            explanation: win.checking || win.pending !== "" ? "" : "Checked " + Qt.formatTime(win.checkedAt)
                        }
                    }
                }
            }
        }

        // Status line: what kilnctl is doing, always in view.
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 32
            color: win.panel
            Rectangle { width: parent.width; height: 1; color: win.line }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 12
                spacing: 18
                Busy { visible: win.pending !== "" || win.checking; font.pixelSize: 12 }
                Lamp { visible: win.pending === "" && !win.checking; on: true; tone: win.error !== "" ? win.danger : win.moss }
                Caption {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    color: win.pending !== "" ? win.bone : win.faint
                    text: win.pending !== "" ? win.pendingLabel
                        : win.notice !== "" ? win.notice
                        : win.checking ? "Checking for updates"
                        : (runner.live ? "Live session · " : "") + "kilnctl ready"
                          + (win.updates !== null ? " · " + (win.updates.length ? win.updates.length + " updates" : "up to date") + " · checked " + Qt.formatTime(win.checkedAt) : "")
                }
                Act {
                    visible: win.current === 3
                    text: "Arch news"
                    onClicked: Qt.openUrlExternally("https://archlinux.org/news/")
                }
                Act {
                    visible: win.current === 3
                    text: "History"
                    enabled: !runner.busy
                    onClicked: runner.query("history", ["update", "history"])
                }
                Act {
                    text: "System health"
                    enabled: !runner.busy
                    onClicked: runner.query("doctor", ["doctor"])
                }
                Act { visible: win.log !== ""; text: "Log"; onClicked: logDialog.open() }
            }
        }
    }

    // Shows what enabling or disabling a module will do, from kilnctl --dry-run,
    // before anything asks for a password.
    Sheet {
        id: planDialog
        objectName: "planDialog"
        property var target: null
        property bool enabling: true
        property var plan: null
        property string problem: ""
        function ask(m) {
            target = m
            enabling = !m.enabled
            plan = null
            problem = ""
            runner.query("plan", ["--dry-run", "module", enabling ? "enable" : "disable", m.id])
            open()
        }
        function load(code, out, err) {
            if (code !== 0) { problem = err.trim() || ("kilnctl exited with " + code); return }
            try { plan = JSON.parse(out) } catch (e) { problem = "Could not read kilnctl output: " + e }
        }
        function list(a) { return a && a.length ? a.join(", ") : "" }

        ColumnLayout {
            width: parent.width
            spacing: 0
            ColumnLayout {
                Layout.fillWidth: true
                Layout.margins: 24
                spacing: 16
                ColumnLayout {
                    spacing: 6
                    Caption { text: "Plan · kilnctl --dry-run" }
                    Label {
                        text: planDialog.target ? (planDialog.enabling ? "Turn on " : "Turn off ") + planDialog.target.name + "?" : ""
                        color: win.bone
                        font.family: win.display
                        font.pixelSize: 20
                        font.weight: Font.DemiBold
                    }
                }
                Busy { visible: planDialog.plan === null && planDialog.problem === "" }
                Label { visible: planDialog.problem !== ""; text: planDialog.problem; color: win.danger; wrapMode: Text.Wrap; Layout.fillWidth: true }
                Repeater {
                    model: {
                        const p = planDialog.plan
                        if (!p) return []
                        const rows = []
                        if (planDialog.enabling) {
                            if (p.modules && p.modules.length > 1) rows.push(["Also turns on", planDialog.list(p.modules.filter(x => x !== planDialog.target.id))])
                            rows.push(["Installs", p.install && p.install.length ? planDialog.list(p.install) : "Nothing new"])
                            if (p.install && p.install.length) rows.push(["With dependencies", win.bytes(p.download_size_bytes) + " download, ~" + win.bytes(p.installed_size_bytes) + " installed, excluding system updates"])
                            if (p.present && p.present.length) rows.push(["Already installed", planDialog.list(p.present)])
                        } else {
                            rows.push(["Removes", p.remove && p.remove.length ? planDialog.list(p.remove) : "Nothing"])
                            if (p.keep && p.keep.length) rows.push(["Keeps (still needed)", planDialog.list(p.keep)])
                        }
                        if (p.services && p.services.length) rows.push([planDialog.enabling ? "Starts services" : "Stops services", planDialog.list(p.services)])
                        return rows
                    }
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 16
                        Caption { text: modelData[0]; Layout.preferredWidth: 130; Layout.alignment: Qt.AlignTop; Layout.topMargin: 2 }
                        Label { text: modelData[1]; color: win.bone; font.family: win.mono; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }
                    }
                }
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: win.line }
            RowLayout {
                Layout.fillWidth: true
                Layout.margins: 12
                Layout.leftMargin: 24
                spacing: 12
                Caption { visible: planDialog.plan !== null; text: "Asks for your password"; Layout.fillWidth: true }
                Item { visible: planDialog.plan === null; Layout.fillWidth: true }
                Act { text: "Cancel"; onClicked: planDialog.close() }
                Act {
                    primary: true
                    text: planDialog.enabling ? "Turn on" : "Turn off"
                    enabled: planDialog.plan !== null && planDialog.problem === ""
                    onClicked: {
                        const m = planDialog.target
                        planDialog.close()
                        win.change("module", m.id, ["module", planDialog.enabling ? "enable" : "disable", m.id],
                                   (planDialog.enabling ? "Turning on " : "Turning off ") + m.name)
                    }
                }
            }
        }
    }

    component Report: Sheet {
        id: reportSheet
        property string report
        property string title
        width: Math.min(win.width - 48, 760)
        ColumnLayout {
            width: parent.width
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                Layout.margins: 12
                Layout.leftMargin: 20
                Caption { text: reportSheet.title; Layout.fillWidth: true }
                Act { text: "Close"; onClicked: reportSheet.close() }
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: win.line }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(440, win.height - 160)
                TextArea {
                    readOnly: true
                    text: reportSheet.report
                    textFormat: TextEdit.PlainText
                    color: win.bone
                    font.family: win.mono
                    font.pixelSize: 12
                    wrapMode: TextEdit.Wrap
                    selectionColor: win.ember
                    selectedTextColor: win.ink
                    padding: 20
                    background: Rectangle { color: win.obsidian }
                }
            }
        }
    }
    Report { id: logDialog; title: "Log · " + (win.pendingLabel || "kilnctl"); report: win.log }
    Report { id: health }
}
