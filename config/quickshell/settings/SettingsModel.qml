import Quickshell
import Quickshell.Io
import qs.core

Scope {
    id: root

    property bool visible: false
    property bool busy: false
    property string searchQuery: ""
    property string selectedSectionId: "displays"
    property string discoveryState: "idle"
    property string message: ""
    property string platformId: "unknown"
    property string platformFamily: "unknown"
    property string platformName: "Unknown Linux"
    property var targetScreen: null
    property var capabilities: []
    property int selectedIndex: 0

    readonly property var sections: [
        { "id": "displays", "label": qsTr("Displays"), "description": qsTr("Monitors, layouts, and profiles") },
        { "id": "input", "label": qsTr("Input"), "description": qsTr("Keyboard, pointer, and touchpad") },
        { "id": "network", "label": qsTr("Network"), "description": qsTr("Connections and VPN providers") },
        { "id": "bluetooth", "label": qsTr("Bluetooth"), "description": qsTr("Adapters and devices") },
        { "id": "audio", "label": qsTr("Audio"), "description": qsTr("Outputs, inputs, and streams") },
        { "id": "power", "label": qsTr("Power"), "description": qsTr("Idle, locking, and session policy") },
        { "id": "defaults", "label": qsTr("Defaults"), "description": qsTr("Applications and autostart") },
        { "id": "appearance", "label": qsTr("Appearance"), "description": qsTr("Themes and accessibility") },
        { "id": "system", "label": qsTr("System"), "description": qsTr("Health and administration") }
    ]

    readonly property var filteredSections: {
        const query = root.searchQuery.trim().toLowerCase();
        if (query.length === 0)
            return root.sections;
        return root.sections.filter(function(section) {
            return section.label.toLowerCase().indexOf(query) >= 0
                || section.description.toLowerCase().indexOf(query) >= 0;
        });
    }

    function sectionById(id) {
        for (let i = 0; i < root.sections.length; i++) {
            if (root.sections[i].id === id)
                return root.sections[i];
        }
        return root.sections[0];
    }

    function selectedSection() {
        return root.sectionById(root.selectedSectionId);
    }

    function capabilitiesForSection(id) {
        return root.capabilities.filter(function(capability) {
            return capability.section === id;
        });
    }

    function setSearch(value) {
        root.searchQuery = value;
        root.selectedIndex = 0;
        if (root.filteredSections.length > 0) {
            root.selectedSectionId = root.filteredSections[0].id;
        }
    }

    function selectSection(id) {
        const exists = root.sections.some(function(section) {
            return section.id === id;
        });
        if (!exists)
            return;
        if (root.searchQuery.length > 0 && !root.filteredSections.some(function(section) {
            return section.id === id;
        })) {
            root.searchQuery = "";
        }
        for (let index = 0; index < root.filteredSections.length; index++) {
            if (root.filteredSections[index].id === id) {
                root.selectedIndex = index;
                root.selectedSectionId = id;
                return;
            }
        }
    }

    function selectRelative(delta) {
        const sections = root.filteredSections;
        if (sections.length === 0)
            return;
        root.selectedIndex = (root.selectedIndex + delta + sections.length) % sections.length;
        root.selectedSectionId = sections[root.selectedIndex].id;
    }

    function parseDiscovery(text) {
        const nextCapabilities = [];
        const lines = text.trim().length > 0 ? text.trim().split("\n") : [];
        let validProtocol = false;

        for (let i = 0; i < lines.length; i++) {
            const fields = lines[i].split("\t");
            if (fields[0] === "settings-protocol" && fields[1] === "1") {
                validProtocol = true;
            } else if (fields[0] === "platform" && fields.length >= 4) {
                root.platformId = fields[1];
                root.platformFamily = fields[2];
                root.platformName = fields[3];
            } else if (fields[0] === "capability" && fields.length >= 8) {
                nextCapabilities.push({
                    "section": fields[1],
                    "id": fields[2],
                    "label": fields[3],
                    "status": fields[4],
                    "capabilityClass": fields[5],
                    "provider": fields[6],
                    "detail": fields[7]
                });
            }
        }

        root.busy = false;
        if (!validProtocol) {
            root.discoveryState = "failure";
            root.message = qsTr("Capability provider returned an unsupported response");
            root.capabilities = [];
            return;
        }

        root.capabilities = nextCapabilities;
        root.discoveryState = "ready";
        root.message = qsTr("%1 capabilities discovered").arg(nextCapabilities.length);
    }

    function refresh() {
        if (!root.visible || providerProcess.running)
            return;
        root.busy = true;
        root.discoveryState = "loading";
        root.message = qsTr("Discovering capabilities...");
        providerProcess.running = true;
    }

    function openWindow() {
        root.visible = true;
        root.searchQuery = "";
        root.selectedIndex = 0;
        root.selectedSectionId = root.sections[0].id;
        root.refresh();
    }

    function open() {
        root.targetScreen = null;
        root.openWindow();
    }

    function openOnScreen(screen) {
        root.targetScreen = screen;
        root.openWindow();
    }

    function close() {
        providerProcess.running = false;
        root.visible = false;
        root.busy = false;
        root.searchQuery = "";
        root.selectedIndex = 0;
    }

    function toggle() {
        if (root.visible)
            root.close();
        else
            root.open();
    }

    Process {
        id: providerProcess

        command: Commands.settingsProviderCommand("discover")
        running: false

        stdout: StdioCollector {
            onStreamFinished: root.parseDiscovery(this.text)
        }

        stderr: StdioCollector {
            onStreamFinished: {
                const error = this.text.trim();
                if (error.length > 0)
                    root.message = error;
            }
        }
    }
}
