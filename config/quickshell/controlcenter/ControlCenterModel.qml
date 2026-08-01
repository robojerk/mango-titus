import Quickshell
import Quickshell.Io
import qs.core

Scope {
    id: root

    property bool visible: false
    property bool busy: false
    property string page: "overview"
    property bool utilityVisible: false
    property string utilityPage: ""
    property bool showVolumeWidget: true
    property bool showBluetoothWidget: true
    property bool showNetworkWidget: true
    property bool showPowerWidget: true
    property bool showWorkspaceWidget: true
    property string message: ""
    property var infoRows: []
    property var themeRows: []
    property var keybindRows: []
    readonly property var actions: [
        { "id": "restart-quickshell", "label": qsTr("Restart Quickshell") },
        { "id": "reload-wallpaper", "label": qsTr("Reload Wallpaper") },
        { "id": "restart-networkmanager", "label": qsTr("Restart NetworkManager") },
        { "id": "dependency-check", "label": qsTr("Dependency Check") },
        { "id": "install-missing-deps", "label": qsTr("Install Missing Deps") },
        { "id": "open-wallpapers", "label": qsTr("Wallpaper Folder") },
        { "id": "gtk-settings", "label": qsTr("GTK Settings") }
    ]
    property var powerRows: []
    property bool powerDpmsAvailable: false
    property bool powerDpmsEnabled: false
    property int powerDpmsTimeout: 600
    property bool powerLockAvailable: false
    property bool powerLockEnabled: false
    property bool powerLockRunning: false
    property int powerLockTimeout: 300
    property string powerConfigFile: ""
    readonly property var powerPresets: [
        { "label": qsTr("5m"), "seconds": 300 },
        { "label": qsTr("10m"), "seconds": 600 },
        { "label": qsTr("15m"), "seconds": 900 },
        { "label": qsTr("30m"), "seconds": 1800 },
        { "label": qsTr("1h"), "seconds": 3600 }
    ]
    property bool effectsBlurLayer: true
    property bool effectsShadows: true
    property int effectsBorderRadius: 5
    property string effectsAnimOpen: "slide"
    property string effectsAnimClose: "slide"
    readonly property var effectsAnimChoices: ["slide", "zoom", "fade", "none"]
    readonly property var effectsRadiusChoices: [0, 3, 5, 8, 10, 15]

    function openPage(name, message, process) {
        root.page = name;
        root.message = message;
        if (process && !process.running) {
            process.running = true;
        }
    }

    function open() {
        root.visible = true;
        root.openOverview();
    }

    function close() {
        root.closeUtility();
        root.dismissMenu();
        root.busy = false;
    }

    // Hide the control-center popup only. Utility detail windows stay open.
    function dismissMenu() {
        root.visible = false;
    }

    function closeUtility() {
        root.utilityVisible = false;
        root.utilityPage = "";
        root.message = "";
        root.busy = false;
        themeSetProcess.running = false;
        powerActionProcess.running = false;
        effectsActionProcess.running = false;
    }

    function widgetEnabled(name) {
        if (name === "Volume") return root.showVolumeWidget;
        if (name === "Bluetooth") return root.showBluetoothWidget;
        if (name === "Network") return root.showNetworkWidget;
        if (name === "Power") return root.showPowerWidget;
        return root.showWorkspaceWidget;
    }

    function toggleWidget(name) {
        if (name === "Volume") root.showVolumeWidget = !root.showVolumeWidget;
        else if (name === "Bluetooth") root.showBluetoothWidget = !root.showBluetoothWidget;
        else if (name === "Network") root.showNetworkWidget = !root.showNetworkWidget;
        else if (name === "Power") root.showPowerWidget = !root.showPowerWidget;
        else if (name === "Workspaces") root.showWorkspaceWidget = !root.showWorkspaceWidget;
    }

    function toggle() {
        // Menu and utility are separate surfaces; treat either as "open".
        if (root.visible || root.utilityVisible) {
            root.close();
        } else {
            root.open();
        }
    }

    function refresh() {
        root.refreshCurrentPage();
    }

    function openOverview() {
        root.openPage("overview", "", null);
    }

    function openWidgets() {
        root.openPage("widgets", "", null);
    }

    function openActions() {
        root.openPage("actions", "", null);
    }

    function openAppearance() {
        // In-menu page (dwm chrome) — not the floating utility window.
        root.utilityVisible = false;
        root.utilityPage = "";
        root.visible = true;
        root.message = qsTr("Loading themes...");
        root.page = "appearance";
        if (themesProcess.running) {
            themesProcess.running = false;
        }
        themesProcess.command = Commands.controlCenterHelperCommand("themes");
        themesProcess.running = true;
    }

    function openKeybinds() {
        root.utilityVisible = false;
        root.utilityPage = "";
        root.visible = true;
        root.openPage("keybinds", qsTr("Loading keybinds..."), keybindsProcess);
    }

    function openPower() {
        // In-menu page (dwm chrome) — not the floating utility window.
        root.utilityVisible = false;
        root.utilityPage = "";
        root.visible = true;
        root.message = qsTr("Loading power settings...");
        root.page = "power";
        if (powerStatusProcess.running) {
            powerStatusProcess.running = false;
        }
        powerStatusProcess.command = Commands.controlCenterHelperCommand("power-status");
        powerStatusProcess.running = true;
    }

    function openEffects() {
        root.utilityVisible = false;
        root.utilityPage = "";
        root.visible = true;
        root.message = qsTr("Loading effects...");
        root.page = "effects";
        if (effectsStatusProcess.running) {
            effectsStatusProcess.running = false;
        }
        effectsStatusProcess.command = Commands.controlCenterHelperCommand("effects-status");
        effectsStatusProcess.running = true;
    }

    function formatDuration(seconds) {
        if (seconds >= 3600 && seconds % 3600 === 0) {
            return qsTr("%1h").arg(seconds / 3600);
        }
        if (seconds >= 60 && seconds % 60 === 0) {
            return qsTr("%1m").arg(seconds / 60);
        }
        return qsTr("%1s").arg(seconds);
    }

    function openInfo() {
        root.utilityVisible = false;
        root.utilityPage = "";
        root.visible = true;
        root.openPage("info", qsTr("Loading system info..."), infoProcess);
    }

    function refreshCurrentPage() {
        if (root.page === "appearance" && root.visible) {
            root.openAppearance();
            return;
        }
        if (root.page === "power" && root.visible) {
            root.openPower();
            return;
        }
        if (root.page === "effects" && root.visible) {
            root.openEffects();
            return;
        }
        if (root.page === "keybinds" && root.visible) {
            root.openKeybinds();
            return;
        }
        if (root.page === "info" && root.visible) {
            root.openInfo();
            return;
        }
        if (!root.utilityVisible) {
            return;
        }
    }

    function parseRows(text, names) {
        const rows = [];
        const lines = text.trim().split("\n");

        for (let i = 0; i < lines.length; i++) {
            if (lines[i].trim().length === 0) {
                continue;
            }

            const fields = lines[i].split("\t");
            const row = {};
            for (let f = 0; f < names.length; f++) {
                row[names[f]] = fields.length > f ? fields[f] : "";
            }
            rows.push(row);
        }

        return rows;
    }

    function rowValue(rows, key, fallback) {
        for (let i = 0; i < rows.length; i++) {
            if (rows[i].key === key) {
                return rows[i].value;
            }
        }

        return fallback;
    }

    function boolValue(value) {
        return value === "1" || value === "true" || value === "yes" || value === "enabled";
    }

    function intValue(value, fallback) {
        const parsed = parseInt(value, 10);
        return isNaN(parsed) ? fallback : parsed;
    }

    function applyPowerRows(rows) {
        root.powerRows = rows;
        root.powerDpmsAvailable = root.boolValue(root.rowValue(rows, "dpms_available", "0"));
        root.powerDpmsEnabled = root.boolValue(root.rowValue(rows, "dpms_enabled", "0"));
        root.powerDpmsTimeout = root.intValue(root.rowValue(rows, "dpms_timeout", "600"), 600);
        root.powerLockAvailable = root.boolValue(root.rowValue(rows, "lock_available", "0"));
        root.powerLockEnabled = root.boolValue(root.rowValue(rows, "lock_enabled", "0"));
        root.powerLockRunning = root.boolValue(root.rowValue(rows, "lock_running", "0"));
        root.powerLockTimeout = root.intValue(root.rowValue(rows, "lock_timeout", "600"), 600);
        root.powerConfigFile = root.rowValue(rows, "config_file", "");
    }

    function applyEffectsRows(rows) {
        root.effectsBlurLayer = root.boolValue(root.rowValue(rows, "effects-blur-layer", "1"));
        root.effectsShadows = root.boolValue(root.rowValue(rows, "effects-shadows", "1"));
        root.effectsBorderRadius = Math.max(0, Math.min(15, root.intValue(root.rowValue(rows, "effects-border-radius", "5"), 5)));
        root.effectsAnimOpen = root.normalizeEffectsAnim(root.rowValue(rows, "effects-anim-open", "slide"));
        root.effectsAnimClose = root.normalizeEffectsAnim(root.rowValue(rows, "effects-anim-close", "slide"));
        root.message = "";
    }

    function normalizeEffectsAnim(value) {
        const v = (value || "").toString().toLowerCase();
        if (root.effectsAnimChoices.indexOf(v) >= 0) {
            return v;
        }
        return "slide";
    }

    function runAction(action) {
        if (root.busy) {
            return;
        }

        root.busy = true;
        root.message = qsTr("Running %1...").arg(action);
        // Hide the control popup so a polkit/terminal dialog is not covered.
        root.dismissMenu();
        actionProcess.command = Commands.controlCenterHelperCommand("action", [action]);
        actionProcess.running = true;
    }

    function setTheme(name) {
        if (root.busy) {
            return;
        }

        // Move Active immediately; helper refresh confirms after apply.
        const next = [];
        for (let i = 0; i < root.themeRows.length; i++) {
            const row = root.themeRows[i];
            next.push({
                "status": row.name === name ? "active" : "available",
                "name": row.name
            });
        }
        if (next.length > 0)
            root.themeRows = next;

        root.busy = true;
        root.message = qsTr("Applying %1...").arg(name);
        themeSetProcess.command = Commands.controlCenterHelperCommand("theme-set", [name]);
        themeSetProcess.running = true;
    }

    function runPowerAction(action, args) {
        if (root.busy) {
            return;
        }

        root.busy = true;
        root.message = qsTr("Updating power settings...");
        powerActionProcess.command = Commands.controlCenterHelperCommand(action, args || []);
        powerActionProcess.running = true;
    }

    function refreshPowerStatus() {
        if (powerStatusProcess.running)
            powerStatusProcess.running = false;
        powerStatusProcess.command = Commands.controlCenterHelperCommand("power-status");
        powerStatusProcess.running = true;
    }

    function setPowerDpms(enabled) {
        root.powerDpmsEnabled = enabled;
        root.runPowerAction("power-dpms", [enabled ? "on" : "off"]);
    }

    function setPowerDpmsTimeout(seconds) {
        root.powerDpmsTimeout = seconds;
        root.powerDpmsEnabled = true;
        root.runPowerAction("power-dpms-timeout", [seconds.toString()]);
    }

    function setPowerLock(enabled) {
        root.powerLockEnabled = enabled;
        root.runPowerAction("power-lock", [enabled ? "on" : "off"]);
    }

    function setPowerLockTimeout(seconds) {
        root.powerLockTimeout = seconds;
        root.powerLockEnabled = true;
        root.runPowerAction("power-lock-timeout", [seconds.toString()]);
    }

    function runEffectsAction(args) {
        if (root.busy) {
            return;
        }

        root.busy = true;
        root.message = qsTr("Updating effects...");
        effectsActionProcess.command = Commands.controlCenterHelperCommand("effects-set", args || []);
        effectsActionProcess.running = true;
    }

    function refreshEffectsStatus() {
        if (effectsStatusProcess.running)
            effectsStatusProcess.running = false;
        effectsStatusProcess.command = Commands.controlCenterHelperCommand("effects-status");
        effectsStatusProcess.running = true;
    }

    function setEffectsBlurLayer(enabled) {
        root.effectsBlurLayer = enabled;
        root.runEffectsAction(["blur_layer", enabled ? "1" : "0"]);
    }

    function setEffectsShadows(enabled) {
        root.effectsShadows = enabled;
        root.runEffectsAction(["shadows", enabled ? "1" : "0"]);
    }

    function setEffectsBorderRadius(radius) {
        root.effectsBorderRadius = radius;
        root.runEffectsAction(["border_radius", radius.toString()]);
    }

    function setEffectsAnimOpen(value) {
        root.effectsAnimOpen = root.normalizeEffectsAnim(value);
        root.runEffectsAction(["animation_type_open", root.effectsAnimOpen]);
    }

    function setEffectsAnimClose(value) {
        root.effectsAnimClose = root.normalizeEffectsAnim(value);
        root.runEffectsAction(["animation_type_close", root.effectsAnimClose]);
    }

    Process {
        id: infoProcess

        command: Commands.controlCenterHelperCommand("info")
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                root.infoRows = root.parseRows(this.text, ["label", "value"]);
                root.message = "";
            }
        }
    }

    Process {
        id: themesProcess

        command: Commands.controlCenterHelperCommand("themes")
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                root.themeRows = root.parseRows(this.text, ["status", "name"]);
                root.message = root.themeRows.length + " themes";
            }
        }
    }

    Process {
        id: keybindsProcess

        command: Commands.controlCenterHelperCommand("keybinds")
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                root.keybindRows = root.parseRows(this.text, ["keys", "description"]);
                root.message = root.keybindRows.length + " keybinds";
            }
        }
    }

    Process {
        id: powerStatusProcess

        command: Commands.controlCenterHelperCommand("power-status")
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const rows = root.parseRows(this.text, ["key", "value"]);
                root.applyPowerRows(rows);
                root.message = "";
            }
        }
    }

    Process {
        id: actionProcess

        command: ["sh", "-c", "exit 0"]
        running: false

        onRunningChanged: {
            if (!running && root.busy) {
                root.busy = false;
                root.message = qsTr("Action dispatched");
                root.refreshCurrentPage();
            }
        }
    }

    Process {
        id: themeSetProcess

        command: ["sh", "-c", "exit 0"]
        running: false

        onRunningChanged: {
            if (!running && root.busy) {
                root.busy = false;
                root.message = qsTr("Theme applied");
                // Appearance is an in-menu page now (not utilityVisible).
                if (root.visible && root.page === "appearance") {
                    if (themesProcess.running)
                        themesProcess.running = false;
                    themesProcess.command = Commands.controlCenterHelperCommand("themes");
                    themesProcess.running = true;
                }
            }
        }
    }

    Process {
        id: powerActionProcess

        command: ["sh", "-c", "exit 0"]
        running: false

        onRunningChanged: {
            if (!running && root.busy) {
                root.busy = false;
                root.message = qsTr("Power settings updated");
                if (root.visible && root.page === "power")
                    root.refreshPowerStatus();
            }
        }
    }

    Process {
        id: effectsStatusProcess

        command: Commands.controlCenterHelperCommand("effects-status")
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const rows = root.parseRows(this.text, ["key", "value"]);
                root.applyEffectsRows(rows);
                root.message = "";
            }
        }
    }

    Process {
        id: effectsActionProcess

        command: ["sh", "-c", "exit 0"]
        running: false

        onRunningChanged: {
            if (!running && root.busy) {
                root.busy = false;
                root.message = qsTr("Effects updated");
                if (root.visible && root.page === "effects")
                    root.refreshEffectsStatus();
            }
        }
    }
}
