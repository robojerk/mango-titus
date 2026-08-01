import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.health
import qs.launcher
import qs.power

pragma ComponentBehavior: Bound

ClickAwayPopup {
    id: root

    required property ControlCenterModel controlCenterModel
    required property SystemHealthModel healthModel
    required property LauncherModel launcherModel
    required property var panelWindow
    required property PowerMenuModel powerMenuModel
    required property var settingsModel

    readonly property int cardWidth: Theme.controlCenterWidth
    readonly property int maximumHeight: panelWindow && panelWindow.screen
        ? Math.max(240, panelWindow.screen.height - Theme.panelHeight - Theme.popupMargin)
        : 240

    function openApplications() {
        // Open first — LazyLoader destroys this window when the menu dismisses.
        root.launcherModel.open();
        root.controlCenterModel.dismissMenu();
    }

    function openSessionPower() {
        root.powerMenuModel.open("controlcenter");
        root.controlCenterModel.dismissMenu();
    }

    function openSystemHealth() {
        const targetScreen = root.panelWindow ? root.panelWindow.screen : null;
        if (targetScreen)
            root.healthModel.openOnScreen(targetScreen);
        else
            root.healthModel.open();
        root.controlCenterModel.dismissMenu();
    }

    function openSettings() {
        const targetScreen = root.panelWindow ? root.panelWindow.screen : null;
        if (targetScreen)
            root.settingsModel.openOnScreen(targetScreen);
        else
            root.settingsModel.open();
        root.controlCenterModel.dismissMenu();
    }

    function pageTitle() {
        if (controlCenterModel.page === "widgets")
            return qsTr("Bar Widgets");
        if (controlCenterModel.page === "actions")
            return qsTr("Quick Actions");
        if (controlCenterModel.page === "appearance")
            return qsTr("Appearance");
        if (controlCenterModel.page === "power")
            return qsTr("Power Settings");
        if (controlCenterModel.page === "effects")
            return qsTr("Effects");
        if (controlCenterModel.page === "keybinds")
            return qsTr("Keybinds");
        if (controlCenterModel.page === "info")
            return qsTr("System Info");
        return qsTr("Control Center");
    }

    visible: panelWindow !== null && controlCenterModel.visible
    targetWindow: panelWindow
    popupWidth: cardWidth
    popupHeight: Math.min(Math.max(240, controlCard.implicitHeight), maximumHeight)
    popupX: Theme.controlCenterX
    popupY: Theme.panelHeight
    onDismissed: controlCenterModel.dismissMenu()

    onVisibleChanged: {
        if (visible) {
            root.powerMenuModel.close();
            const page = root.controlCenterModel.page;
            if (page !== "overview" && page !== "widgets" && page !== "actions"
                    && page !== "appearance" && page !== "power"
                    && page !== "effects" && page !== "keybinds" && page !== "info") {
                root.controlCenterModel.openOverview();
            }
            Qt.callLater(function() {
                if (root.visible && controlCard)
                    controlCard.forceActiveFocus();
            });
        } else if (root.controlCenterModel.visible) {
            root.controlCenterModel.dismissMenu();
        }
    }

    component PresetButton: Rectangle {
        id: presetButton

        property string label: ""
        property bool active: false
        signal activated()

        Accessible.role: Accessible.Button
        Accessible.name: presetButton.label
        Accessible.onPressAction: {
            if (presetButton.enabled)
                presetButton.activated();
        }
        activeFocusOnTab: true

        implicitHeight: 28
        radius: Theme.smallRadius
        color: active ? Theme.surfaceActive : (presetHover.hovered ? Theme.surfaceHover : Theme.surface)
        border.color: active ? Theme.accentSecondary
            : (presetHover.hovered ? Theme.borderStrong : Theme.border)
        border.width: Theme.pillBorderWidth

        Keys.onPressed: function(event) {
            if (!presetButton.enabled)
                return;
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                presetButton.activated();
                event.accepted = true;
            }
        }

        HoverHandler {
            id: presetHover
            enabled: presetButton.enabled
            cursorShape: presetButton.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }

        TapHandler {
            enabled: presetButton.enabled
            acceptedButtons: Qt.LeftButton
            onTapped: presetButton.activated()
        }

        UiText {
            anchors.centerIn: parent
            text: presetButton.label
            color: presetButton.active ? Theme.accentSecondary : Theme.text
        }
    }

    Connections {
        target: root.controlCenterModel

        function onPageChanged() {
            menuFlick.contentY = 0;
            Qt.callLater(function() {
                if (controlCard)
                    controlCard.forceActiveFocus();
            });
        }
    }

    ShellSurface {
        id: controlCard

        anchors.fill: parent
        implicitHeight: menuColumn.implicitHeight + margin * 2
        margin: 10
        focus: true

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                if (root.controlCenterModel.page === "overview")
                    root.controlCenterModel.dismissMenu();
                else
                    root.controlCenterModel.openOverview();
                event.accepted = true;
            }
        }

        Flickable {
            id: menuFlick

            anchors.fill: parent
            contentWidth: width
            contentHeight: menuColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: menuColumn

                width: menuFlick.width
                spacing: 4

                MenuHeader {
                    Layout.fillWidth: true
                    title: root.pageTitle()
                    showBack: root.controlCenterModel.page !== "overview"
                    titleLetterSpacing: root.controlCenterModel.page === "overview" ? 2 : 1
                    onBackRequested: root.controlCenterModel.openOverview()
                    onCloseRequested: root.controlCenterModel.dismissMenu()
                }

                UiText {
                    Layout.fillWidth: true
                    visible: root.controlCenterModel.message.length > 0
                    text: root.controlCenterModel.message
                    color: Theme.textMuted
                    elide: Text.ElideRight
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Theme.border
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.controlCenterModel.page === "overview"
                    spacing: 2

                    SectionLabel { label: qsTr("Launch") }

                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("Applications")
                        onActivated: root.openApplications()
                    }
                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("Power")
                        navigates: true
                        onActivated: root.openSessionPower()
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        Layout.topMargin: 3
                        Layout.bottomMargin: 3
                        color: Theme.border
                    }

                    SectionLabel { label: qsTr("Desktop") }

                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("Bar Widgets")
                        navigates: true
                        onActivated: root.controlCenterModel.openWidgets()
                    }
                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("Quick Actions")
                        navigates: true
                        onActivated: root.controlCenterModel.openActions()
                    }
                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("Appearance")
                        navigates: true
                        onActivated: root.controlCenterModel.openAppearance()
                    }
                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("Effects")
                        navigates: true
                        onActivated: root.controlCenterModel.openEffects()
                    }
                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("Power Settings")
                        navigates: true
                        onActivated: root.controlCenterModel.openPower()
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        Layout.topMargin: 3
                        Layout.bottomMargin: 3
                        color: Theme.border
                    }

                    SectionLabel { label: qsTr("Utilities") }

                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("Settings")
                        onActivated: root.openSettings()
                    }
                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("System Health")
                        onActivated: root.openSystemHealth()
                    }
                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("Keybinds")
                        onActivated: root.controlCenterModel.openKeybinds()
                    }
                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("System Info")
                        onActivated: root.controlCenterModel.openInfo()
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.controlCenterModel.page === "widgets"
                    spacing: 2

                    Repeater {
                        model: ["Volume", "Bluetooth", "Network", "Power", "Workspaces"]

                        delegate: MenuRow {
                            required property string modelData

                            Layout.fillWidth: true
                            label: qsTr(modelData)
                            detail: root.controlCenterModel.widgetEnabled(modelData) ? qsTr("On") : qsTr("Off")
                            active: root.controlCenterModel.widgetEnabled(modelData)
                            onActivated: root.controlCenterModel.toggleWidget(modelData)
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.controlCenterModel.page === "actions"
                    spacing: 2

                    Repeater {
                        model: root.controlCenterModel.actions

                        delegate: MenuRow {
                            required property var modelData

                            Layout.fillWidth: true
                            label: modelData.label
                            enabled: !root.controlCenterModel.busy
                            onActivated: root.controlCenterModel.runAction(modelData.id)
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.controlCenterModel.page === "appearance"
                    spacing: 2

                    Repeater {
                        model: root.controlCenterModel.themeRows

                        delegate: MenuRow {
                            required property var modelData

                            Layout.fillWidth: true
                            label: modelData.name
                            detail: modelData.status === "active" ? qsTr("Active") : ""
                            active: modelData.status === "active"
                            enabled: !root.controlCenterModel.busy
                            onActivated: root.controlCenterModel.setTheme(modelData.name)
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.controlCenterModel.page === "power"
                    spacing: 6

                    UiText {
                        Layout.fillWidth: true
                        text: root.controlCenterModel.powerDpmsEnabled
                            ? qsTr("Screen off after %1").arg(root.controlCenterModel.formatDuration(root.controlCenterModel.powerDpmsTimeout))
                            : qsTr("Screen timeout disabled")
                        color: Theme.textMuted
                    }
                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("Screen Timeout")
                        detail: root.controlCenterModel.powerDpmsEnabled ? qsTr("On") : qsTr("Off")
                        active: root.controlCenterModel.powerDpmsEnabled
                        enabled: root.controlCenterModel.powerDpmsAvailable && !root.controlCenterModel.busy
                        onActivated: root.controlCenterModel.setPowerDpms(!root.controlCenterModel.powerDpmsEnabled)
                    }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 3
                        columnSpacing: 6
                        rowSpacing: 6

                        Repeater {
                            model: root.controlCenterModel.powerPresets

                            delegate: PresetButton {
                                required property var modelData

                                Layout.fillWidth: true
                                label: modelData.label
                                active: root.controlCenterModel.powerDpmsEnabled
                                    && root.controlCenterModel.powerDpmsTimeout === modelData.seconds
                                enabled: root.controlCenterModel.powerDpmsAvailable && !root.controlCenterModel.busy
                                onActivated: root.controlCenterModel.setPowerDpmsTimeout(modelData.seconds)
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        Layout.topMargin: 3
                        Layout.bottomMargin: 3
                        color: Theme.border
                    }

                    UiText {
                        Layout.fillWidth: true
                        text: root.controlCenterModel.powerLockEnabled
                            ? qsTr("Lock after %1").arg(root.controlCenterModel.formatDuration(root.controlCenterModel.powerLockTimeout))
                            : qsTr("Auto lock disabled")
                        color: Theme.textMuted
                    }
                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("Auto Lock")
                        detail: root.controlCenterModel.powerLockEnabled ? qsTr("On") : qsTr("Off")
                        active: root.controlCenterModel.powerLockEnabled
                        enabled: root.controlCenterModel.powerLockAvailable && !root.controlCenterModel.busy
                        onActivated: root.controlCenterModel.setPowerLock(!root.controlCenterModel.powerLockEnabled)
                    }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 3
                        columnSpacing: 6
                        rowSpacing: 6

                        Repeater {
                            model: root.controlCenterModel.powerPresets

                            delegate: PresetButton {
                                required property var modelData

                                Layout.fillWidth: true
                                label: modelData.label
                                active: root.controlCenterModel.powerLockEnabled
                                    && root.controlCenterModel.powerLockTimeout === modelData.seconds
                                enabled: root.controlCenterModel.powerLockAvailable && !root.controlCenterModel.busy
                                onActivated: root.controlCenterModel.setPowerLockTimeout(modelData.seconds)
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.controlCenterModel.page === "effects"
                    spacing: 6

                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("Layer Blur")
                        detail: root.controlCenterModel.effectsBlurLayer ? qsTr("On") : qsTr("Off")
                        active: root.controlCenterModel.effectsBlurLayer
                        enabled: !root.controlCenterModel.busy
                        onActivated: root.controlCenterModel.setEffectsBlurLayer(!root.controlCenterModel.effectsBlurLayer)
                    }
                    MenuRow {
                        Layout.fillWidth: true
                        label: qsTr("Shadows")
                        detail: root.controlCenterModel.effectsShadows ? qsTr("On") : qsTr("Off")
                        active: root.controlCenterModel.effectsShadows
                        enabled: !root.controlCenterModel.busy
                        onActivated: root.controlCenterModel.setEffectsShadows(!root.controlCenterModel.effectsShadows)
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        Layout.topMargin: 3
                        Layout.bottomMargin: 3
                        color: Theme.border
                    }

                    SectionLabel { label: qsTr("Corner radius") }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 3
                        columnSpacing: 6
                        rowSpacing: 6

                        Repeater {
                            model: root.controlCenterModel.effectsRadiusChoices

                            delegate: PresetButton {
                                required property var modelData

                                Layout.fillWidth: true
                                label: Number(modelData).toString()
                                active: root.controlCenterModel.effectsBorderRadius === Number(modelData)
                                enabled: !root.controlCenterModel.busy
                                onActivated: root.controlCenterModel.setEffectsBorderRadius(Number(modelData))
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        Layout.topMargin: 3
                        Layout.bottomMargin: 3
                        color: Theme.border
                    }

                    SectionLabel { label: qsTr("Open animation") }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 6
                        rowSpacing: 6

                        Repeater {
                            model: root.controlCenterModel.effectsAnimChoices

                            delegate: PresetButton {
                                required property string modelData

                                Layout.fillWidth: true
                                label: modelData
                                active: root.controlCenterModel.effectsAnimOpen === modelData
                                enabled: !root.controlCenterModel.busy
                                onActivated: root.controlCenterModel.setEffectsAnimOpen(modelData)
                            }
                        }
                    }

                    SectionLabel { label: qsTr("Close animation") }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 6
                        rowSpacing: 6

                        Repeater {
                            model: root.controlCenterModel.effectsAnimChoices

                            delegate: PresetButton {
                                required property string modelData

                                Layout.fillWidth: true
                                label: modelData
                                active: root.controlCenterModel.effectsAnimClose === modelData
                                enabled: !root.controlCenterModel.busy
                                onActivated: root.controlCenterModel.setEffectsAnimClose(modelData)
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.controlCenterModel.page === "keybinds"
                    spacing: 2

                    Repeater {
                        model: root.controlCenterModel.keybindRows

                        delegate: MenuRow {
                            required property var modelData

                            Layout.fillWidth: true
                            label: modelData.keys
                            detail: modelData.description
                            enabled: false
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.controlCenterModel.page === "info"
                    spacing: 2

                    Repeater {
                        model: root.controlCenterModel.infoRows

                        delegate: MenuRow {
                            required property var modelData

                            Layout.fillWidth: true
                            label: modelData.label
                            detail: modelData.value
                            enabled: false
                        }
                    }
                }
            }
        }
    }
}
