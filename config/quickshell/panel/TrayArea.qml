import QtQuick
import QtQuick.Layouts
import Quickshell.Services.SystemTray
import qs.core

pragma ComponentBehavior: Bound

RowLayout {
    id: root

    // Applets superseded by Quickshell NET/BT pills (Wayland SNI makes them
    // visible; X11/dwm often did not show them in this tray host).
    readonly property var hiddenIdSubstrings: [
        "nm-applet",
        "networkmanager",
        "nm_",
        "blueman"
    ]

    function trayHaystack(item) {
        if (!item)
            return "";
        return [
            item.id || "",
            item.title || "",
            item.tooltipTitle || "",
            item.icon || ""
        ].join(" ").toLowerCase();
    }

    function isHiddenTrayItem(item) {
        const hay = root.trayHaystack(item);
        if (hay.length === 0)
            return false;
        for (let i = 0; i < root.hiddenIdSubstrings.length; i++) {
            if (hay.indexOf(root.hiddenIdSubstrings[i]) >= 0)
                return true;
        }
        return false;
    }

    visible: SystemTray.items.values.length > 0
    spacing: Theme.compactSpacing

    Repeater {
        model: SystemTray.items.values

        delegate: TrayItem {
            required property var modelData

            trayItem: modelData
            visible: !root.isHiddenTrayItem(modelData)
            Layout.preferredWidth: visible ? Theme.trayItemSize : 0
            Layout.preferredHeight: visible ? Theme.trayItemSize : 0
        }
    }
}
