// Kiln Hub: apps, modules, kernels and updates, all through kilnctl.
// The Kiln look (glass, minimal, Material 3); every colour and size comes
// from Tokens.qml. Kirigami supplies icons, units and the window.
import QtQuick
import QtCore as Core
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

Kirigami.AbstractApplicationWindow {
    id: win
    width: 980
    height: 680
    minimumWidth: 720
    minimumHeight: 480
    title: "Kiln Hub"
    // Glass where KWin blurs behind the window, otherwise solid (see Look).
    color: look.glass ? Tokens.glassWindow : Tokens.solidWindow

    property var modules: []
    property var apps: []
    property var kernels: []
    property var profiles: []           // power profiles; empty if the daemon is missing
    property bool profilesLoaded: false
    property bool switchingProfile: false
    property var performance: null      // kernel, zram, scheduler, oomd
    property var updates: null          // null: not checked yet
    property bool checking: false
    property date checkedAt
    property string pending: ""         // "<kind>:<id>" of the change in progress
    property string pendingLabel: ""
    property string log: ""
    property string error: ""           // shown as a banner on every page
    property int page: 0
    // Per module, for its row: services and package count (module show) and
    // what turning it on would install (--dry-run). Read-only kilnctl calls.
    property var moduleInfo: ({})
    property var infoQueue: []

    function refresh(what) {
        if (what === "modules" || what === "all") runner.query("modules", ["module", "list"])
        if (what === "apps" || what === "all") runner.query("apps", ["app", "list"])
        if (what === "kernels" || what === "all") runner.query("kernels", ["kernel", "list"])
        if (what === "performance" || what === "all") {
            runner.query("profiles", ["profile", "list"])
            runner.query("performance", ["performance"])
        }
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
    function show(i) {
        page = i
        if (i === 2) refresh("performance")
    }
    // No password: power-profiles-daemon lets the logged-in user switch.
    function setProfile(id) {
        switchingProfile = true
        runner.query("setprofile", ["profile", "set", id])
    }
    // Plasma's battery applet switches the same profiles.
    onActiveChanged: if (active && page === 2) refresh("performance")
    function bytes(n) {
        return n >= 1e9 ? (n / 1e9).toFixed(1) + " GB" : Math.max(1, Math.round(n / 1e6)) + " MB"
    }
    // Module details, one query at a time so startup stays light.
    function loadModuleInfo() {
        const q = []
        for (const m of modules) {
            q.push(["show:" + m.id, ["module", "show", m.id]])
            if (!m.enabled) q.push(["size:" + m.id, ["--dry-run", "module", "enable", m.id]])
        }
        infoQueue = q
        nextModuleInfo()
    }
    function nextModuleInfo() {
        if (!infoQueue.length) return
        const q = infoQueue.slice()
        const [tag, args] = q.shift()
        infoQueue = q
        runner.query(tag, args)
    }
    function storeModuleInfo(tag, code, out) {
        const [what, id] = tag.split(":")
        const info = Object.assign({}, moduleInfo)
        const m = Object.assign({}, info[id] || {})
        if (code === 0) {
            try {
                const v = JSON.parse(out)
                if (what === "show") {
                    m.services = (v.Services && v.Services.Enable) || []
                    m.packages = ((v.Packages && v.Packages.Required) || []).length
                } else {
                    m.size = v.installed_size_bytes || 0
                    m.newPackages = (v.install || []).length
                }
            } catch (e) {}
        }
        info[id] = m
        moduleInfo = info
        nextModuleInfo()
    }
    function moduleDetail(mod) {
        const i = moduleInfo[mod.id]
        if (!i) return ""
        const parts = []
        if (mod.enabled && i.packages !== undefined) parts.push(i.packages + (i.packages === 1 ? " package" : " packages"))
        else if (i.size !== undefined) parts.push(i.newPackages ? "Adds " + bytes(i.size) : "Nothing new to install")
        if (i.services !== undefined)
            parts.push(i.services.length ? (i.services.length === 1 ? "Service " : "Services ") + i.services.join(", ") : "No services")
        return parts.join(" · ")
    }
    function updatesSummary() {
        if (pending === "update:system") return "Updating…"
        if (checking) return "Checking for updates…"
        if (updates === null) return "Updates not checked yet"
        const t = " · checked " + Qt.formatTime(checkedAt, "hh:mm")
        return updates.length === 0 ? "Up to date" + t
            : updates.length + (updates.length === 1 ? " update ready" : " updates ready") + t
    }

    Component.onCompleted: {
        refresh("all")
        checkUpdates()
        show(initialTab)
    }

    Connections {
        target: runner
        function onOutput(line) { win.log += line + "\n" }
        function onFinished(tag, code, out, err) {
            if (tag.startsWith("setting:")) { settings.result(tag.slice(8), code, out, err); return }
            if (tag === "plan") { planDialog.load(code, out, err); return }
            if (tag.startsWith("show:") || tag.startsWith("size:")) { win.storeModuleInfo(tag, code, out); return }
            if (tag === "setprofile") {
                win.switchingProfile = false
                if (code !== 0) win.error = err.trim() || "Could not switch the power profile."
                win.refresh("performance")
                return
            }
            // Missing status is shown in the card, not as an error on every page.
            if (tag === "profiles" || tag === "performance") {
                let v = null
                try { if (code === 0) v = JSON.parse(out) } catch (e) {}
                if (tag === "performance") win.performance = v
                else { win.profiles = v || []; win.profilesLoaded = true }
                return
            }
            if (["modules", "apps", "kernels", "updates"].indexOf(tag) >= 0) {
                if (tag === "updates") { win.checking = false; win.checkedAt = new Date() }
                if (code !== 0) { win.error = err.trim() || ("kilnctl exited with " + code); return }
                try {
                    const v = JSON.parse(out)
                    if (tag === "modules") { win.modules = v; win.loadModuleInfo() }
                    else if (tag === "apps") win.apps = v
                    else if (tag === "kernels") win.kernels = v
                    else win.updates = v
                } catch (e) { win.error = "Could not read kilnctl output: " + e }
                return
            }
            // A change finished.
            if (tag === "settings") {
                win.log += err
                settings.refresh()
            }
            const label = win.pendingLabel
            win.pending = ""
            if (code === 0) showPassiveNotification(label + ": done")
            else if (code === 126 || code === 127) showPassiveNotification("Cancelled")
            else win.error = label + " failed (exit " + code + ")."
            if (tag === "settings" && code !== 0 && win.error && win.log.trim())
                win.error = win.log.trim().split("\n").pop()
            if (tag === "update") { win.updates = null; win.checkUpdates() }
            win.refresh(tag === "kernel" ? "kernels" : tag === "app" ? "apps" : "all")
        }
    }

    Shortcut { sequences: ["Ctrl+1"]; onActivated: win.show(0) }
    Shortcut { sequences: ["Ctrl+2"]; onActivated: win.show(1) }
    Shortcut { sequences: ["Ctrl+3"]; onActivated: win.show(2) }
    Shortcut { sequences: ["Ctrl+4"]; onActivated: win.show(3) }
    Shortcut { sequences: [StandardKey.Find]; onActivated: { win.show(0); search.forceActiveFocus() } }

    // Solid fallback: a gentle ember fall-off instead of a flat fill.
    Rectangle {
        anchors.fill: parent
        visible: !look.glass
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Tokens.solidWindow }
            GradientStop { position: 1.0; color: Tokens.solidWindowEnd }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Tokens.paneMargin
        spacing: Tokens.paneMargin
        // Kirigami pieces (passive notifications, icons) use the Kiln colours too.
        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.Window
        Kirigami.Theme.textColor: Tokens.text
        Kirigami.Theme.backgroundColor: Tokens.dialog
        Kirigami.Theme.highlightColor: Tokens.primary
        Kirigami.Theme.highlightedTextColor: Tokens.textOnPrimary

        // Sidebar: brand, pages, then the status card at the bottom.
        ColumnLayout {
            id: sidebar
            Core.Settings {
                id: preferences
                location: Core.StandardPaths.writableLocation(Core.StandardPaths.AppConfigLocation) + "/sidebar.ini"
                property bool collapsed: false
            }
            property real extent: preferences.collapsed ? Tokens.navHeight + Tokens.gap : Tokens.sidebarWidth
            Behavior on extent {
                NumberAnimation { duration: Tokens.motion; easing.type: Easing.InOutQuad }
            }
            readonly property bool compact: extent < Tokens.sidebarWidth
            Layout.minimumWidth: extent
            Layout.maximumWidth: extent
            Layout.preferredWidth: extent
            Layout.fillHeight: true
            Layout.topMargin: 8
            spacing: 4

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Tokens.navHeight
                Layout.bottomMargin: 12
                Row {
                    visible: !sidebar.compact
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Tokens.gap
                    ItemIcon { names: ["kiln"]; label: "Kiln"; size: 28; hue: Tokens.accent }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Tokens.sidebarWidth - Tokens.navHeight - 56
                        elide: Text.ElideRight
                        text: "Kiln Hub"
                        color: Tokens.text
                        font.weight: Tokens.weightTitle
                        font.pointSize: Tokens.body * 1.1
                    }
                }
                NavItem {
                    objectName: "sidebarToggle"
                    width: Tokens.navHeight
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: sidebar.compact ? (parent.width - width) / 2 : 0
                    compact: true
                    Accessible.role: Accessible.Button
                    text: preferences.collapsed ? "Expand sidebar" : "Collapse sidebar"
                    icon.name: look.icon([preferences.collapsed ? "sidebar-expand-left-symbolic" : "sidebar-collapse-left-symbolic", "application-menu"])
                    onClicked: preferences.collapsed = !preferences.collapsed
                }
            }
            Repeater {
                model: [
                    { text: "Apps", icon: "view-app-grid-symbolic", fallback: "applications-all" },
                    { text: "Modules", icon: "hexagon-shape-symbolic", fallback: "preferences-plugin" },
                    { text: "Kernels", icon: "show-gpu-effects-symbolic", fallback: "cpu" },
                    { text: "Updates", icon: "download-symbolic", fallback: "download" },
                    { text: "Settings", icon: "settings-configure-symbolic", fallback: "configure" }
                ]
                delegate: NavItem {
                    compact: sidebar.compact
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    text: modelData.text
                    icon.name: look.icon([modelData.icon, modelData.fallback]) || modelData.fallback
                    checked: win.page === index
                    badge: index === 3 && win.updates ? win.updates.length : 0
                    onClicked: win.show(index)
                }
            }
            Item { Layout.fillHeight: true }

            NavItem {
                Layout.fillWidth: true
                compact: true
                visible: sidebar.compact && win.pending !== ""
                text: win.pendingLabel + " — Details"
                icon.name: "view-list-details"
                Accessible.role: Accessible.Button
                onClicked: logDialog.open()
            }
            Notice {
                Layout.fillWidth: true
                visible: runner.live && !sidebar.compact
                text: "Live system: changes are lost when it restarts."
            }
            // Status: the change in progress, otherwise the update check.
            Rectangle {
                Layout.fillWidth: true
                visible: !sidebar.compact
                implicitHeight: status.implicitHeight + 24
                radius: 16
                color: Tokens.card
                ColumnLayout {
                    id: status
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 6
                    RowLayout {
                        spacing: 8
                        Spinner { visible: win.pending !== "" || win.checking; size: 14 }
                        Rectangle {
                            visible: win.pending === "" && !win.checking
                            implicitWidth: 7; implicitHeight: 7; radius: 3.5
                            color: win.updates === null ? Tokens.textTertiary : win.updates.length ? Tokens.accent : Tokens.success
                        }
                        Text {
                            Layout.fillWidth: true
                            text: win.pending !== "" ? win.pendingLabel + "…" : win.updatesSummary()
                            color: Tokens.textSecondary
                            font.pointSize: Tokens.secondary
                            wrapMode: Text.Wrap
                        }
                    }
                    PillButton {
                        visible: win.pending !== ""
                        kind: "outlined"
                        text: "Details"
                        onClicked: logDialog.open()
                    }
                }
            }
        }

        // Content pane.
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Tokens.radiusPane
            color: Tokens.pane
            border.width: 1
            border.color: Tokens.cardBorder

            StackLayout {
                anchors.fill: parent
                anchors.margins: Tokens.pagePadding
                anchors.bottomMargin: 0
                currentIndex: win.page

                // Apps
                Page {
                    id: appsPage
                    title: "Apps"
                    subtitle: "Install or remove in one click."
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
                    SearchBox {
                        id: search
                        Layout.fillWidth: true
                        placeholderText: "Search apps"
                        onTextChanged: appsPage.query = text
                    }
                    Flow {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: Tokens.gap
                        Repeater {
                            model: appsPage.categories
                            delegate: FilterChip {
                                required property string modelData
                                text: modelData
                                checkable: false
                                Accessible.role: Accessible.RadioButton
                                Accessible.checkable: true
                                Accessible.checked: checked
                                checked: appsPage.category === modelData
                                onClicked: appsPage.category = modelData
                            }
                        }
                    }
                    RowList {
                        model: appsPage.shown
                        empty: win.apps.length > 0 && appsPage.shown.length === 0
                        emptyIcon: "edit-find-symbolic"
                        emptyText: "No apps match “" + appsPage.query + "”"
                        delegate: ItemRow {
                            required property var modelData
                            width: ListView.view.width
                            iconNames: modelData.icons || [modelData.id]
                            title: modelData.name
                            subtitle: modelData.description
                            StatusPill { visible: modelData.installed; text: "Installed" }
                            RowAction {
                                key: "app:" + modelData.id
                                text: modelData.installed ? "Remove" : "Install"
                                primary: !modelData.installed
                                onClicked: win.change("app", modelData.id, ["app", modelData.installed ? "remove" : "install", modelData.id],
                                                      (modelData.installed ? "Removing " : "Installing ") + modelData.name)
                            }
                        }
                    }
                }

                // Modules
                Page {
                    id: modulesPage
                    title: "Modules"
                    subtitle: "Whole features: packages, services and settings. Turning one off removes only what it installed."
                    readonly property var iconNames: ({
                        "bluetooth": ["network-bluetooth-symbolic", "preferences-system-bluetooth"],
                        "development": ["applications-development-symbolic", "applications-development"],
                        "docker": ["utilities-terminal-symbolic", "utilities-terminal"],
                        "flatpak": ["package-symbolic", "package-x-generic"],
                        "gaming": ["applications-games-symbolic", "input-gaming"],
                        "podman": ["utilities-terminal-symbolic", "utilities-terminal"],
                        "printing": ["printer-symbolic", "printer"],
                        "scanning": ["document-scan-symbolic", "scanner"],
                        "virtualization": ["computer-symbolic", "computer"]
                    })
                    RowList {
                        model: win.modules
                        delegate: ItemRow {
                            required property var modelData
                            width: ListView.view.width
                            iconTile: true
                            iconNames: (modulesPage.iconNames[modelData.id] || []).concat(["preferences-plugin"])
                            title: modelData.name
                            subtitle: modelData.description
                            detail: win.moduleDetail(modelData)
                            StatusPill { visible: modelData.enabled; text: "On" }
                            RowAction {
                                key: "module:" + modelData.id
                                text: modelData.enabled ? "Disable" : "Enable"
                                primary: !modelData.enabled
                                // Shows the plan first; nothing changes until it is confirmed.
                                onClicked: planDialog.ask(modelData)
                            }
                        }
                    }
                }

                // Kernels
                Page {
                    id: kernelsPage
                    title: "Kernels"
                    subtitle: "Keep a second kernel installed so there is always something to boot."
                    readonly property var about: ({
                        "linux": "The standard Arch Linux kernel.",
                        "linux-kiln": "Kiln's performance build: compiled with Clang and ThinLTO for x86-64-v3 CPUs (2015 and newer).",
                        "linux-lts": "Long-term support kernel. Changes slowly; the usual fallback if another kernel breaks.",
                        "linux-zen": "Tuned for desktop responsiveness by the Zen kernel project.",
                        "linux-hardened": "Extra security hardening. Some programs and games may not work."
                    })
                    readonly property int installedCount: win.kernels.filter(k => k.installed).length
                    Notice {
                        Layout.fillWidth: true
                        visible: win.kernels.length > 0 && kernelsPage.installedCount < 2
                        kind: "warning"
                        text: "Only one kernel is installed. Install linux-lts as well, so there is something to boot if an update breaks it."
                    }
                    RowList {
                        model: win.kernels
                        // Scrolls with the list, so small windows still show the kernels.
                        header: Item {
                            width: ListView.view.width
                            height: perf.implicitHeight + Tokens.gap
                            PerformanceCard {
                                id: perf
                                width: parent.width
                                height: implicitHeight
                                profiles: win.profiles
                                profilesLoaded: win.profilesLoaded
                                status: win.performance
                                switching: win.switchingProfile
                                onChoose: id => win.setProfile(id)
                            }
                        }
                        delegate: ItemRow {
                            required property var modelData
                            width: ListView.view.width
                            iconTile: true
                            iconNames: ["show-gpu-effects-symbolic", "cpu"]
                            title: modelData.name
                            subtitle: kernelsPage.about[modelData.name] || ""
                            detail: modelData.running ? "In use now. Restart into another kernel to remove it." : ""
                            StatusPill {
                                visible: modelData.running || modelData.installed
                                text: (modelData.running ? "Running" : "Installed") + (modelData.version ? " · " + modelData.version : "")
                                color: modelData.running ? Tokens.success : Tokens.textTertiary
                            }
                            RowAction {
                                key: "kernel:" + modelData.name
                                text: modelData.installed ? "Remove" : "Install"
                                primary: !modelData.installed
                                allowed: !modelData.running && !(modelData.installed && kernelsPage.installedCount < 2)
                                onClicked: win.change("kernel", modelData.name, ["kernel", modelData.installed ? "remove" : "install", modelData.name],
                                                      (modelData.installed ? "Removing " : "Installing ") + modelData.name)
                            }
                        }
                    }
                }

                // Updates
                Page {
                    id: updatesPage
                    title: "Updates"
                    subtitle: win.updatesSummary()
                    actions: [
                        PillButton {
                            kind: "outlined"
                            text: "Check again"
                            icon.name: "view-refresh"
                            enabled: !win.checking && !runner.busy
                            onClicked: win.checkUpdates()
                        },
                        PillButton {
                            kind: "filled"
                            text: "Update now"
                            enabled: !runner.busy && win.updates !== null && win.updates.length > 0
                            onClicked: win.change("update", "system", ["update", "apply"], "Updating the system")
                        }
                    ]
                    RowList {
                        model: win.checking || win.pending === "update:system" ? [] : (win.updates || [])
                        empty: win.checking || win.pending === "update:system" || (win.updates !== null && win.updates.length === 0)
                        busy: win.checking || win.pending === "update:system"
                        emptyIcon: "checkmark-symbolic"
                        emptyText: win.pending === "update:system" ? "Updating…" : win.checking ? "Checking for updates…" : "Your system is up to date"
                        emptyExplanation: win.checking || win.pending !== "" ? "The full upgrade runs as one step, never partially." : "Checked " + Qt.formatTime(win.checkedAt, "hh:mm")
                        delegate: ItemRow {
                            required property var modelData
                            width: ListView.view.width
                            iconTile: true
                            iconNames: ["package-symbolic", "package-x-generic"]
                            title: modelData.name
                            subtitle: modelData.from + "  →  " + modelData.to
                        }
                    }
                }

                Page {
                    title: "Settings"
                    subtitle: "Manage update checks and software sources."
                    Settings {
                        id: settings
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        windowState: win
                        onPlanRequested: m => planDialog.ask(m)
                        onWarningRequested: aurWarning.open()
                    }
                }
            }
        }
    }

    // A page: title, subtitle, optional actions, the shared banners, then content.
    component Page: ColumnLayout {
        id: pg
        property string title
        property string subtitle
        property list<Item> actions
        spacing: 12
        Accessible.role: Accessible.Pane
        Accessible.name: title

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.gap
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Text {
                    text: pg.title
                    color: Tokens.text
                    font.pointSize: Tokens.title
                    font.weight: Tokens.weightTitle
                    Accessible.role: Accessible.Heading
                }
                Text {
                    Layout.fillWidth: true
                    text: pg.subtitle
                    color: Tokens.textSecondary
                    wrapMode: Text.Wrap
                }
            }
            Row {
                spacing: Tokens.gap
                Layout.alignment: Qt.AlignVCenter
                data: pg.actions
            }
        }
        Banners { Layout.fillWidth: true }
    }

    // The scrolling list of row cards that ends every page, with an empty state.
    component RowList: ListView {
        id: rl
        property bool empty: false
        property bool busy: false
        property string emptyIcon: ""
        property string emptyText: ""
        property string emptyExplanation: ""
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.topMargin: 6
        spacing: Tokens.gap
        clip: true
        bottomMargin: Tokens.pagePadding
        boundsBehavior: Flickable.StopAtBounds
        reuseItems: true
        T.ScrollBar.vertical: T.ScrollBar {
            id: sb
            policy: T.ScrollBar.AsNeeded
            implicitWidth: 6
            contentItem: Rectangle {
                radius: 3
                color: Tokens.outlineStrong
                opacity: sb.active ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Tokens.motion } }
            }
        }
        ColumnLayout {
            visible: rl.empty
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 380)
            spacing: 10
            Spinner { visible: rl.busy; size: 28; Layout.alignment: Qt.AlignHCenter }
            Glyph {
                visible: !rl.busy && rl.emptyIcon !== ""
                source: rl.emptyIcon
                implicitWidth: 40; implicitHeight: 40
                tint: Tokens.textSecondary
                Layout.alignment: Qt.AlignHCenter
            }
            Text {
                text: rl.emptyText
                color: Tokens.text
                font.pointSize: Tokens.body * 1.15
                font.weight: Tokens.weightLabel
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }
            Text {
                visible: text !== ""
                text: rl.emptyExplanation
                color: Tokens.textSecondary
                font.pointSize: Tokens.secondary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }
        }
    }

    // The last error, shown on every page.
    component Banners: Notice {
        visible: win.error !== ""
        kind: "error"
        text: win.error
        closable: true
        actionText: win.log !== "" ? "Show details" : ""
        onAction: logDialog.open()
        onClosed: win.error = ""
    }

    // Action button for a row: spinner while this row is changing.
    component RowAction: Item {
        id: ra
        property string key
        property string text
        property bool primary: false
        property bool allowed: true
        signal clicked()
        implicitWidth: btn.implicitWidth
        implicitHeight: btn.implicitHeight
        Spinner {
            anchors.centerIn: parent
            visible: win.pending === ra.key
        }
        PillButton {
            id: btn
            visible: win.pending !== ra.key
            text: ra.text
            kind: ra.primary ? "tonal" : "outlined"
            enabled: !runner.busy && ra.allowed
            onClicked: ra.clicked()
        }
    }

    // Right-aligned dialog buttons with the dialog's padding.
    component DialogButtons: Item {
        default property alias buttons: row.data
        implicitHeight: row.implicitHeight + 32
        Row {
            id: row
            anchors.right: parent.right
            anchors.rightMargin: 24
            anchors.top: parent.top
            anchors.topMargin: 8
            spacing: Tokens.gap
        }
    }

    // Glass dialog frame shared by the plan and details dialogs.
    component GlassDialog: T.Dialog {
        id: gd
        parent: T.Overlay.overlay
        anchors.centerIn: parent
        modal: true
        padding: 24
        topPadding: 8
        width: Math.min(win.width - 48, 460)
        implicitHeight: Math.min(win.height - 48, implicitHeaderHeight + implicitContentHeight + implicitFooterHeight + topPadding + bottomPadding)
        enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Tokens.motion } }
        exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Tokens.motion } }
        T.Overlay.modal: Rectangle { color: Tokens.scrim }
        background: Rectangle {
            radius: Tokens.radiusDialog
            color: Tokens.dialog
            border.width: 1
            border.color: Tokens.windowBorder
        }
        header: Text {
            text: gd.title
            color: Tokens.text
            font.pointSize: Tokens.dialogTitle
            font.weight: Tokens.weightTitle
            wrapMode: Text.Wrap
            leftPadding: 24
            rightPadding: 24
            topPadding: 24
            bottomPadding: 8
            Accessible.role: Accessible.Heading
        }
    }

    GlassDialog {
        id: aurWarning
        objectName: "aurWarning"
        title: "Enable AUR access?"
        contentItem: ColumnLayout {
            spacing: Tokens.gap
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: Tokens.text
                text: "Anyone can upload AUR packages. They are not reviewed by Arch or Kiln and can run harmful commands. Read the build files before installing."
            }
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: Tokens.textSecondary
                text: "This runs a full system upgrade and installs paru from [kiln]. Use paru in a terminal. Hub does not search or install AUR packages."
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                PillButton { text: "Cancel"; onClicked: aurWarning.close() }
                PillButton {
                    text: "Install paru"
                    kind: "filled"
                    onClicked: { aurWarning.close(); settings.apply("aur", true) }
                }
            }
        }
    }

    // Shows what enabling or disabling a module will do, from kilnctl --dry-run,
    // before anything asks for a password.
    GlassDialog {
        id: planDialog
        objectName: "planDialog"
        property var target: null
        property bool enabling: true
        property var plan: null
        property string problem: ""
        title: target ? (enabling ? "Turn on " : "Turn off ") + target.name + "?" : ""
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
        onOpened: cancelButton.forceActiveFocus()

        contentItem: ColumnLayout {
            spacing: 10
            Spinner { visible: planDialog.plan === null && planDialog.problem === ""; size: 28; Layout.alignment: Qt.AlignHCenter }
            Notice { visible: planDialog.problem !== ""; kind: "error"; text: planDialog.problem; Layout.fillWidth: true }
            Repeater {
                model: {
                    const p = planDialog.plan
                    if (!p) return []
                    const rows = []
                    if (planDialog.enabling) {
                        if (p.modules && p.modules.length > 1) rows.push(["Also turns on", planDialog.list(p.modules.filter(x => x !== planDialog.target.id)), ""])
                        rows.push(["Installs", p.install && p.install.length ? planDialog.list(p.install) : "Nothing new",
                                   p.install && p.install.length ? win.bytes(p.installed_size_bytes) : ""])
                        if (p.present && p.present.length) rows.push(["Already installed", planDialog.list(p.present), ""])
                    } else {
                        rows.push(["Removes", p.remove && p.remove.length ? planDialog.list(p.remove) : "Nothing", ""])
                        if (p.keep && p.keep.length) rows.push(["Keeps (still needed)", planDialog.list(p.keep), ""])
                    }
                    if (p.services && p.services.length) rows.push([planDialog.enabling ? "Starts services" : "Stops services", planDialog.list(p.services), ""])
                    return rows
                }
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: sec.implicitHeight + 24
                    radius: 16
                    color: Tokens.card
                    border.width: 1
                    border.color: Tokens.cardBorder
                    RowLayout {
                        id: sec
                        anchors.fill: parent
                        anchors.margins: 12
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 12
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: modelData[0]; color: Tokens.textSecondary; font.pointSize: Tokens.secondary }
                            Text { text: modelData[1]; color: Tokens.text; wrapMode: Text.Wrap; Layout.fillWidth: true }
                        }
                        Text {
                            visible: text !== ""
                            text: modelData[2]
                            color: Tokens.primary
                            font.weight: Tokens.weightLabel
                        }
                    }
                }
            }
            Text {
                visible: planDialog.plan !== null
                text: "You will be asked for your password."
                color: Tokens.textTertiary
                font.pointSize: Tokens.secondary
                Layout.topMargin: 4
            }
        }
        footer: DialogButtons {
            PillButton {
                id: cancelButton
                kind: "outlined"
                text: "Cancel"
                onClicked: planDialog.close()
            }
            PillButton {
                kind: "filled"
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

    // Live output of the change in progress.
    GlassDialog {
        id: logDialog
        title: "Details"
        width: Math.min(win.width - 48, 640)
        height: Math.min(win.height - 48, 440)
        contentItem: QQC2.ScrollView {
            T.TextArea {
                readOnly: true
                text: win.log || "No output yet."
                color: Tokens.textSecondary
                font.family: "monospace"     // command output, not a label
                font.pointSize: Tokens.secondary
                wrapMode: TextEdit.Wrap
                selectByMouse: true
                selectionColor: Tokens.primaryContainerHover
            }
        }
        footer: DialogButtons {
            PillButton { kind: "tonal"; text: "Close"; onClicked: logDialog.close() }
        }
    }
}
