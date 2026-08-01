import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property bool available: false
    property int percent: 0
    property string status: ""
    readonly property bool charging: {
        const s = root.status.toLowerCase();
        return s.indexOf("charg") >= 0 && s.indexOf("discharg") < 0;
    }

    function refresh() {
        if (!batteryProcess.running) {
            batteryProcess.running = true;
        }
    }

    function iconGlyph() {
        if (!root.available) {
            return "";
        }
        if (root.charging) {
            return "󰂄";
        }
        if (root.percent >= 90) {
            return "󰁹";
        }
        if (root.percent >= 70) {
            return "󰂀";
        }
        if (root.percent >= 50) {
            return "󰁾";
        }
        if (root.percent >= 30) {
            return "󰁼";
        }
        if (root.percent >= 15) {
            return "󰁻";
        }
        return "󰁺";
    }

    function applyText(text) {
        const lines = text.trim().length > 0 ? text.trim().split("\n") : [];
        let nextAvailable = false;
        let nextPercent = 0;
        let nextStatus = "";

        for (let i = 0; i < lines.length; i++) {
            const fields = lines[i].split("\t");
            if (fields.length < 2) {
                continue;
            }
            if (fields[0] === "available") {
                nextAvailable = fields[1] === "1" || fields[1] === "true";
            } else if (fields[0] === "percent") {
                const parsed = parseInt(fields[1], 10);
                nextPercent = isNaN(parsed) ? 0 : Math.max(0, Math.min(100, parsed));
            } else if (fields[0] === "status") {
                nextStatus = fields[1];
            }
        }

        root.available = nextAvailable;
        root.percent = nextPercent;
        root.status = nextStatus;
    }

    Component.onCompleted: root.refresh()

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: batteryProcess

        // Real /sys first; then optional overlay for test VMs (host BAT forward).
        // Overlay: $XDG_RUNTIME_DIR/mango-titus/power_supply/BAT0/{type,capacity,status}
        command: [
            "sh", "-c",
            "available=0; percent=0; status=; " +
            "scan() { " +
            "  for d in \"$1\"/*; do " +
            "    [ -f \"$d/type\" ] || continue; " +
            "    [ \"$(cat \"$d/type\" 2>/dev/null)\" = Battery ] || continue; " +
            "    available=1; " +
            "    [ -f \"$d/capacity\" ] && percent=$(cat \"$d/capacity\" 2>/dev/null || echo 0); " +
            "    [ -f \"$d/status\" ] && status=$(cat \"$d/status\" 2>/dev/null || true); " +
            "    break; " +
            "  done; " +
            "}; " +
            "scan /sys/class/power_supply; " +
            "if [ \"$available\" = 0 ]; then " +
            "  overlay=\"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/mango-titus/power_supply\"; " +
            "  [ -d \"$overlay\" ] && scan \"$overlay\"; " +
            "fi; " +
            "printf 'available\\t%s\\n' \"$available\"; " +
            "printf 'percent\\t%s\\n' \"$percent\"; " +
            "printf 'status\\t%s\\n' \"$status\""
        ]
        running: false

        stdout: StdioCollector {
            onStreamFinished: root.applyText(this.text)
        }
    }
}
