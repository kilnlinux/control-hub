import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

ListView {
    id: page
    required property var windowState
    signal planRequested(var module)
    signal warningRequested()
    property var states: ({})
    readonly property var flatpak: windowState.modules.find(m => m.id === "flatpak")
    clip: true
    spacing: Tokens.gap
    Controls.ScrollBar.vertical: Controls.ScrollBar {}

    function command(key, action) {
        return key === "repo" ? [key, action, "multilib"] : [key, action]
    }
    function refresh() {
        states = {}
        for (const key of ["notify", "aur", "repo"])
            runner.query("setting:" + key, command(key, "status"))
    }
    onVisibleChanged: if (visible) refresh()

    function result(key, code, out, err) {
        try {
            if (code !== 0) throw Error(err.trim() || "Could not read " + key)
            const value = JSON.parse(out)
            if (typeof value.enabled !== "boolean") throw Error("Invalid status for " + key)
            const updated = Object.assign({}, states)
            updated[key] = value
            states = updated
        } catch (e) {
            windowState.error = e.message
        }
    }
    function apply(key, on) {
        const args = command(key, on ? "enable" : "disable")
        const label = (on ? "Enabling " : "Disabling ") + model.find(row => row.key === key).title
        if (key === "notify") {
            windowState.error = ""
            windowState.log = ""
            windowState.pending = "settings:notify"
            windowState.pendingLabel = label
            runner.query("settings", args)
        } else {
            windowState.change("settings", key, args, label)
        }
    }

    model: [
        {key: "notify", title: "Automatic update checks", icon: "appointment-new", hint: "Check daily and notify me. Updates stay manual."},
        {key: "flatpak", title: "Flatpak", icon: "flatpak", hint: "Enable the Flatpak module for sandboxed apps from Flathub."},
        {key: "aur", title: "Arch User Repository (AUR)", icon: "utilities-terminal", hint: "Install or remove paru for use in a terminal."},
        {key: "repo", title: "Arch [multilib]", icon: "package-x-generic", hint: "Enable 32-bit libraries and run a full system upgrade."}
    ]
    delegate: ItemRow {
        id: row
        required property var modelData
        readonly property string key: modelData.key
        readonly property var status: key === "flatpak" ? page.flatpak : page.states[key]
        readonly property bool working: page.windowState.pending === (key === "flatpak" ? "module:flatpak" : "settings:" + key)
        width: page.width
        title: modelData.title
        subtitle: modelData.hint
        iconNames: [modelData.icon, "preferences-system"]
        detail: working ? page.windowState.pendingLabel + "…" : status && status.last ? "Last triggered " + status.last : ""
        Spinner { visible: row.working }
        Controls.Switch {
            id: toggle
            Accessible.name: row.title
            visible: !row.working
            enabled: !!row.status && page.windowState.pending === "" && !runner.busy
            checked: !!row.status && row.status.enabled
            checkable: false
            indicator: Rectangle {
                implicitWidth: 48
                implicitHeight: 28
                radius: height / 2
                color: toggle.checked ? Tokens.primary : Tokens.pane
                border.color: toggle.visualFocus ? Tokens.focus : Tokens.outlineStrong
                border.width: toggle.visualFocus ? 2 : 1
                opacity: toggle.enabled ? 1 : 0.55
                Rectangle {
                    width: 20; height: 20; radius: 10
                    y: 4; x: toggle.checked ? 24 : 4
                    color: toggle.checked ? Tokens.textOnPrimary : Tokens.textSecondary
                }
            }
            onClicked: {
                if (row.key === "flatpak") page.planRequested(row.status)
                else if (row.key === "aur" && !checked) page.warningRequested()
                else page.apply(row.key, !checked)
            }
        }
    }
}
