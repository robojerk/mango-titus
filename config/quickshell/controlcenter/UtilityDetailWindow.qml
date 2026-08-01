import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core

pragma ComponentBehavior: Bound

FloatingWindow {
    id: root

    required property ControlCenterModel controlCenterModel

    readonly property bool isAppearance: controlCenterModel.utilityPage === "appearance"
    readonly property bool isPower: controlCenterModel.utilityPage === "power"
    readonly property bool isEffects: controlCenterModel.utilityPage === "effects"
    readonly property bool isFormPage: isAppearance || isPower || isEffects
    readonly property bool isListPage: !isFormPage
    readonly property int pageIndex: isAppearance ? 0 : (isPower ? 1 : (isEffects ? 2 : 3))
    readonly property string pageTitle: controlCenterModel.utilityPage === "keybinds" ? qsTr("Keybinds")
        : controlCenterModel.utilityPage === "appearance" ? qsTr("Appearance")
        : controlCenterModel.utilityPage === "power" ? qsTr("Power Settings")
        : controlCenterModel.utilityPage === "effects" ? qsTr("Effects")
        : qsTr("System Info")
    readonly property var pageRows: controlCenterModel.utilityPage === "keybinds" ? controlCenterModel.keybindRows
        : controlCenterModel.utilityPage === "appearance" ? controlCenterModel.themeRows
        : controlCenterModel.infoRows

    visible: controlCenterModel.utilityVisible
    implicitWidth: root.isFormPage ? 360 : 680
    implicitHeight: isPower ? 560 : (isEffects ? 560 : (isAppearance ? 520 : 500))
    color: Theme.transparent
    // The prefix keeps this window compatible with preserved user rules that
    // already float the dwm control center by title substring.
    title: qsTr("dwm control center utility")

    onVisibleChanged: {
        if (!visible) {
            root.controlCenterModel.closeUtility();
        }
    }

    component PowerTile: Rectangle {
        id: powerTile

        property string label: ""
        property bool active: false
        property bool tileEnabled: true
        signal activated()

        Accessible.role: Accessible.Button
        Accessible.name: powerTile.label
        Accessible.onPressAction: {
            if (powerTile.tileEnabled)
                powerTile.activated();
        }
        activeFocusOnTab: true

        Layout.fillWidth: true
        implicitHeight: 32
        radius: Theme.smallRadius
        color: active ? Theme.surfaceActive : (powerHover.hovered ? Theme.surfaceHover : Theme.surface)
        border.color: !powerTile.tileEnabled ? Theme.border
            : (active || powerHover.hovered ? Theme.accentSecondary : Theme.border)
        border.width: Theme.pillBorderWidth

        Keys.onPressed: function(event) {
            if (!powerTile.tileEnabled)
                return;
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                powerTile.activated();
                event.accepted = true;
            }
        }

        HoverHandler {
            id: powerHover
            enabled: powerTile.tileEnabled
            cursorShape: powerTile.tileEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }

        TapHandler {
            enabled: powerTile.tileEnabled
            acceptedButtons: Qt.LeftButton
            onTapped: powerTile.activated()
        }

        UiText {
            anchors.centerIn: parent
            text: powerTile.label
            color: !powerTile.tileEnabled ? Theme.textMuted
                : (powerTile.active || powerHover.hovered ? Theme.accentSecondary : Theme.text)
        }
    }

    ShellSurface {
        anchors.fill: parent
        focus: true

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                root.controlCenterModel.closeUtility();
                event.accepted = true;
            }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: Theme.popupSpacing

            MenuHeader {
                Layout.fillWidth: true
                title: root.pageTitle
                onCloseRequested: root.controlCenterModel.closeUtility()
            }

            UiText {
                Layout.fillWidth: true
                visible: root.controlCenterModel.message.length > 0
                text: root.controlCenterModel.message
                color: Theme.textMuted
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: root.pageIndex

                // Theme picker (Appearance)
                ListView {
                    clip: true
                    spacing: Theme.listSpacing
                    model: root.controlCenterModel.themeRows

                    delegate: Rectangle {
                        id: themeTile
                        required property var modelData
                        width: ListView.view ? ListView.view.width : 0
                        height: 36
                        radius: Theme.smallRadius
                        color: root.controlCenterModel.busy ? Theme.surface
                            : (modelData.status === "active" ? Theme.surfaceActive : (themeHover.hovered ? Theme.surfaceHover : Theme.surface))
                        border.color: root.controlCenterModel.busy ? Theme.border
                            : (modelData.status === "active" || themeHover.hovered ? Theme.accentSecondary : Theme.border)
                        border.width: Theme.pillBorderWidth

                        Accessible.role: Accessible.Button
                        Accessible.name: themeTile.modelData.name
                        Accessible.onPressAction: {
                            if (!root.controlCenterModel.busy)
                                root.controlCenterModel.setTheme(themeTile.modelData.name);
                        }
                        activeFocusOnTab: true

                        Keys.onPressed: function(event) {
                            if (root.controlCenterModel.busy)
                                return;
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                root.controlCenterModel.setTheme(themeTile.modelData.name);
                                event.accepted = true;
                            }
                        }

                        HoverHandler {
                            id: themeHover
                            enabled: !root.controlCenterModel.busy
                            cursorShape: !root.controlCenterModel.busy ? Qt.PointingHandCursor : Qt.ArrowCursor
                        }

                        TapHandler {
                            enabled: !root.controlCenterModel.busy
                            acceptedButtons: Qt.LeftButton
                            onTapped: root.controlCenterModel.setTheme(themeTile.modelData.name)
                        }

                        UiText {
                            anchors.centerIn: parent
                            text: (modelData.status === "active" ? "● " : "") + modelData.name
                            color: modelData.status === "active" || themeHover.hovered ? Theme.accentSecondary : Theme.text
                        }
                    }

                    UiText {
                        anchors.centerIn: parent
                        visible: root.controlCenterModel.themeRows.length === 0
                        text: root.controlCenterModel.message.length > 0
                            ? root.controlCenterModel.message
                            : qsTr("No themes found")
                        color: Theme.textMuted
                    }
                }

                // Power settings (mangowm: swayidle lock + optional monitor sleep)
                Flickable {
                    id: powerFlickable

                    clip: true
                    contentWidth: width
                    contentHeight: powerColumn.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: powerColumn
                        width: powerFlickable.width
                        spacing: 8

                        UiText {
                            Layout.fillWidth: true
                            text: root.controlCenterModel.powerLockEnabled
                                ? qsTr("Lock after %1").arg(root.controlCenterModel.formatDuration(root.controlCenterModel.powerLockTimeout))
                                : qsTr("Auto lock disabled")
                            color: Theme.textMuted
                        }
                        PowerTile {
                            label: root.controlCenterModel.powerLockEnabled ? qsTr("Disable Auto Lock") : qsTr("Enable Auto Lock")
                            active: root.controlCenterModel.powerLockEnabled
                            tileEnabled: root.controlCenterModel.powerLockAvailable && !root.controlCenterModel.busy
                            onActivated: root.controlCenterModel.setPowerLock(!root.controlCenterModel.powerLockEnabled)
                        }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 3
                            columnSpacing: 6
                            rowSpacing: 6
                            Repeater {
                                model: root.controlCenterModel.powerPresets
                                delegate: PowerTile {
                                    required property var modelData
                                    label: modelData.label
                                    active: root.controlCenterModel.powerLockEnabled
                                        && root.controlCenterModel.powerLockTimeout === modelData.seconds
                                    tileEnabled: root.controlCenterModel.powerLockAvailable && !root.controlCenterModel.busy
                                    onActivated: root.controlCenterModel.setPowerLockTimeout(modelData.seconds)
                                }
                            }
                        }

                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.border }

                        UiText {
                            Layout.fillWidth: true
                            text: root.controlCenterModel.powerDpmsEnabled
                                ? qsTr("Monitor sleep after %1").arg(root.controlCenterModel.formatDuration(root.controlCenterModel.powerDpmsTimeout))
                                : qsTr("Monitor sleep disabled (default)")
                            color: Theme.textMuted
                        }
                        PowerTile {
                            label: root.controlCenterModel.powerDpmsEnabled ? qsTr("Disable Monitor Sleep") : qsTr("Enable Monitor Sleep")
                            active: root.controlCenterModel.powerDpmsEnabled
                            tileEnabled: root.controlCenterModel.powerDpmsAvailable && !root.controlCenterModel.busy
                            onActivated: root.controlCenterModel.setPowerDpms(!root.controlCenterModel.powerDpmsEnabled)
                        }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 3
                            columnSpacing: 6
                            rowSpacing: 6
                            Repeater {
                                model: root.controlCenterModel.powerPresets
                                delegate: PowerTile {
                                    required property var modelData
                                    label: modelData.label
                                    active: root.controlCenterModel.powerDpmsEnabled
                                        && root.controlCenterModel.powerDpmsTimeout === modelData.seconds
                                    tileEnabled: root.controlCenterModel.powerDpmsAvailable && !root.controlCenterModel.busy
                                    onActivated: root.controlCenterModel.setPowerDpmsTimeout(modelData.seconds)
                                }
                            }
                        }

                        UiText {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: root.controlCenterModel.powerLockAvailable
                                ? qsTr("Uses swayidle + swaylock. Monitor sleep uses mmsg (opt-in).")
                                : qsTr("Idle helpers unavailable — is mango-titus installed?")
                            color: Theme.textMuted
                            font.pixelSize: Theme.smallFontSize
                        }
                    }
                }

                // Effects (mangowm SceneFX via setoption)
                Flickable {
                    id: effectsFlickable

                    clip: true
                    contentWidth: width
                    contentHeight: effectsColumn.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: effectsColumn
                        width: effectsFlickable.width
                        spacing: 8

                        UiText {
                            Layout.fillWidth: true
                            text: root.controlCenterModel.effectsBlurLayer
                                ? qsTr("Layer blur on")
                                : qsTr("Layer blur off")
                            color: Theme.textMuted
                        }
                        PowerTile {
                            label: root.controlCenterModel.effectsBlurLayer
                                ? qsTr("Disable Layer Blur")
                                : qsTr("Enable Layer Blur")
                            active: root.controlCenterModel.effectsBlurLayer
                            tileEnabled: !root.controlCenterModel.busy
                            onActivated: root.controlCenterModel.setEffectsBlurLayer(!root.controlCenterModel.effectsBlurLayer)
                        }

                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.border }

                        UiText {
                            Layout.fillWidth: true
                            text: root.controlCenterModel.effectsShadows
                                ? qsTr("Shadows on")
                                : qsTr("Shadows off")
                            color: Theme.textMuted
                        }
                        PowerTile {
                            label: root.controlCenterModel.effectsShadows
                                ? qsTr("Disable Shadows")
                                : qsTr("Enable Shadows")
                            active: root.controlCenterModel.effectsShadows
                            tileEnabled: !root.controlCenterModel.busy
                            onActivated: root.controlCenterModel.setEffectsShadows(!root.controlCenterModel.effectsShadows)
                        }

                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.border }

                        UiText {
                            Layout.fillWidth: true
                            text: qsTr("Corner radius %1").arg(radiusSlider.displayRadius)
                            color: Theme.textMuted
                        }
                        Item {
                            id: radiusSlider

                            property int pendingRadius: root.controlCenterModel.effectsBorderRadius
                            readonly property int displayRadius: radiusMouse.pressed
                                ? pendingRadius
                                : root.controlCenterModel.effectsBorderRadius
                            readonly property int maxRadius: 15

                            Accessible.role: Accessible.Slider
                            Accessible.name: qsTr("Corner radius")
                            Accessible.description: qsTr("%1 pixels").arg(radiusSlider.displayRadius)
                            activeFocusOnTab: true

                            Layout.fillWidth: true
                            Layout.preferredHeight: 28

                            function radiusFromX(x) {
                                return Math.max(0, Math.min(maxRadius, Math.round((x / Math.max(1, width)) * maxRadius)));
                            }

                            function setPendingFromX(x) {
                                pendingRadius = radiusFromX(x);
                            }

                            Keys.onPressed: function(event) {
                                if (root.controlCenterModel.busy)
                                    return;
                                if (event.key === Qt.Key_Left || event.key === Qt.Key_Down) {
                                    root.controlCenterModel.setEffectsBorderRadius(Math.max(0, root.controlCenterModel.effectsBorderRadius - 1));
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Up) {
                                    root.controlCenterModel.setEffectsBorderRadius(Math.min(maxRadius, root.controlCenterModel.effectsBorderRadius + 1));
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Home) {
                                    root.controlCenterModel.setEffectsBorderRadius(0);
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_End) {
                                    root.controlCenterModel.setEffectsBorderRadius(maxRadius);
                                    event.accepted = true;
                                }
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                height: 8
                                color: Theme.surface
                                radius: Theme.radius

                                Rectangle {
                                    width: Math.round((radiusSlider.displayRadius / radiusSlider.maxRadius) * parent.width)
                                    height: parent.height
                                    color: root.controlCenterModel.busy ? Theme.textMuted : Theme.accent
                                    radius: parent.radius
                                }
                            }

                            Rectangle {
                                width: 18
                                height: 18
                                x: Math.max(0, Math.min(parent.width - width, Math.round((radiusSlider.displayRadius / radiusSlider.maxRadius) * parent.width) - width / 2))
                                y: parent.height / 2 - height / 2
                                color: radiusMouse.enabled ? Theme.text : Theme.textMuted
                                border.color: Theme.border
                                border.width: 1
                                radius: height / 2
                            }

                            MouseArea {
                                id: radiusMouse

                                anchors.fill: parent
                                enabled: !root.controlCenterModel.busy
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onPressed: function(mouse) {
                                    radiusSlider.setPendingFromX(mouse.x);
                                }
                                onPositionChanged: function(mouse) {
                                    if (pressed)
                                        radiusSlider.setPendingFromX(mouse.x);
                                }
                                onReleased: function(mouse) {
                                    radiusSlider.setPendingFromX(mouse.x);
                                    root.controlCenterModel.setEffectsBorderRadius(radiusSlider.pendingRadius);
                                }
                            }
                        }

                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.border }

                        UiText {
                            Layout.fillWidth: true
                            text: qsTr("Open animation: %1").arg(root.controlCenterModel.effectsAnimOpen)
                            color: Theme.textMuted
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: root.controlCenterModel.effectsAnimChoices

                                delegate: PowerTile {
                                    required property string modelData

                                    label: modelData
                                    active: root.controlCenterModel.effectsAnimOpen === modelData
                                    tileEnabled: !root.controlCenterModel.busy
                                    onActivated: root.controlCenterModel.setEffectsAnimOpen(modelData)
                                }
                            }
                        }

                        UiText {
                            Layout.fillWidth: true
                            text: qsTr("Close animation: %1").arg(root.controlCenterModel.effectsAnimClose)
                            color: Theme.textMuted
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: root.controlCenterModel.effectsAnimChoices

                                delegate: PowerTile {
                                    required property string modelData

                                    label: modelData
                                    active: root.controlCenterModel.effectsAnimClose === modelData
                                    tileEnabled: !root.controlCenterModel.busy
                                    onActivated: root.controlCenterModel.setEffectsAnimClose(modelData)
                                }
                            }
                        }

                        UiText {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: qsTr("mangowm SceneFX settings. Changes apply live; no restart needed.")
                            color: Theme.textMuted
                            font.pixelSize: Theme.smallFontSize
                        }
                    }
                }

                // Keybinds / System Info
                ListView {
                    clip: true
                    spacing: Theme.listSpacing
                    model: root.pageRows

                    delegate: ControlCenterRow {
                        required property var modelData
                        width: ListView.view ? ListView.view.width : 0
                        title: root.controlCenterModel.utilityPage === "keybinds" ? modelData.keys : (modelData.label || "")
                        detail: root.controlCenterModel.utilityPage === "keybinds" ? modelData.description : (modelData.detail || modelData.value || "")
                        status: modelData.status || ""
                    }
                }
            }
        }
    }
}
