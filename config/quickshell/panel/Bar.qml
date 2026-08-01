import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import qs.controlcenter
import qs.controls
import qs.core
import qs.network
import qs.power
import qs.state

pragma ComponentBehavior: Bound

// qmllint disable uncreatable-type
PanelWindow {
    id: root

    required property WmState state
    required property SystemClock clock
    required property NetworkModel networkModel
    required property ControlsModel controlsModel
    required property BluetoothModel bluetoothModel
    required property ControlCenterModel controlCenterModel
    required property PowerMenuModel powerMenuModel
    required property BatteryModel batteryModel
    property bool showTray: true

    signal popupRequested(var panel, string popupId)

    implicitHeight: Theme.panelHeight
    color: Theme.transparent
    exclusiveZone: Theme.panelHeight
    aboveWindows: true

    anchors {
        top: true
        left: true
        right: true
    }

    Rectangle {
        id: island

        anchors.fill: parent
        anchors.leftMargin: Theme.panelEdgeMargin
        anchors.rightMargin: Theme.panelEdgeMargin
        anchors.topMargin: Theme.panelMargin
        anchors.bottomMargin: Theme.panelMargin
        color: Theme.barBackground
        border.color: Theme.border
        border.width: Theme.pillBorderWidth
        radius: Theme.barRadius

        PillShadow { cornerRadius: island.radius }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.panelGap
            anchors.rightMargin: Theme.panelGap
            spacing: Theme.panelGap

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0

                RowLayout {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width)
                    spacing: 6

                    LogoButton {
                        id: logoButton

                        onActivated: {
                            root.popupRequested(root, "controlcenter");
                            root.controlCenterModel.toggle();
                        }
                    }

                    PanelPill {
                        id: workspacePill

                        visible: root.controlCenterModel.showWorkspaceWidget
                        // Size from content only — never cap via parent.width (circular layout
                        // was clipping tags and hiding the menu button).
                        implicitWidth: workspaceRow.implicitWidth + 10
                        Layout.preferredWidth: implicitWidth
                        Layout.preferredHeight: Theme.pillHeight

                        RowLayout {
                            id: workspaceRow

                            anchors.centerIn: parent
                            spacing: 3

                            Repeater {
                                model: root.state.workspaceNames

                                delegate: WorkspaceButton {
                                    required property int index
                                    required property string modelData

                                    label: modelData
                                    selected: index === root.state.currentWorkspace
                                    occupied: root.state.workspaceOccupied(index)
                                    onClicked: root.state.switchWorkspace(index)
                                }
                            }
                        }
                    }

                    PanelPill {
                        implicitWidth: Math.min(260, Math.max(96, activeWindowLabel.implicitWidth + Theme.pillHorizontalPadding * 2))
                        Layout.preferredWidth: implicitWidth
                        Layout.preferredHeight: Theme.pillHeight

                        UiText {
                            id: activeWindowLabel

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: Theme.pillHorizontalPadding
                            anchors.rightMargin: Theme.pillHorizontalPadding
                            text: root.state.activeWindowTitle
                            color: Theme.text
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            PanelPill {
                Layout.preferredWidth: clockLabel.implicitWidth + Theme.pillHorizontalPadding * 2
                Layout.preferredHeight: Theme.pillHeight

                UiText {
                    id: clockLabel

                    anchors.centerIn: parent
                    text: Qt.formatDateTime(root.clock.date, "ddd dd MMM  HH:mm")
                    color: Theme.textStrong
                    font.bold: true
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0

                RowLayout {
                    anchors.fill: parent
                    spacing: Theme.panelGap

                    Item { Layout.fillWidth: true }

                    Repeater {
                        model: root.state.statusSegments

                        delegate: UiText {
                            required property string modelData
                            text: modelData
                            color: Theme.text
                        }
                    }

                    TrayArea {
                        visible: root.showTray && SystemTray.items.values.length > 0
                    }

                    PanelPill {
                        id: batteryPill

                        visible: root.batteryModel.available
                        Layout.preferredWidth: batteryRow.implicitWidth + Theme.pillHorizontalPadding * 2
                        Layout.preferredHeight: Theme.pillHeight
                        hovered: batteryHover.hovered

                        Accessible.role: Accessible.StaticText
                        Accessible.name: {
                            const status = root.batteryModel.status;
                            return status.length > 0
                                ? qsTr("Battery %1 percent, %2").arg(root.batteryModel.percent).arg(status)
                                : qsTr("Battery %1 percent").arg(root.batteryModel.percent);
                        }

                        HoverHandler {
                            id: batteryHover
                        }

                        RowLayout {
                            id: batteryRow

                            anchors.centerIn: parent
                            spacing: Theme.compactSpacing

                            IconText {
                                text: root.batteryModel.iconGlyph()
                                color: root.batteryModel.percent <= 15 && !root.batteryModel.charging
                                    ? Theme.accentSecondary
                                    : Theme.text
                            }
                            UiText {
                                text: qsTr("%1%").arg(root.batteryModel.percent)
                                color: Theme.text
                            }
                        }
                    }

                    PanelPill {
                        id: volumePill

                        visible: root.controlCenterModel.showVolumeWidget
                        Layout.preferredWidth: volumeRow.implicitWidth + Theme.pillHorizontalPadding * 2
                        Layout.maximumWidth: 120
                        Layout.preferredHeight: Theme.pillHeight
                        active: root.controlsModel.visible
                        hovered: volumeHover.hovered

                        Accessible.role: Accessible.Button
                        Accessible.name: qsTr("Volume")
                        Accessible.onPressAction: {
                            root.popupRequested(root, "controls");
                            root.controlsModel.toggle();
                        }
                        activeFocusOnTab: true

                        Keys.onPressed: function(event) {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                root.popupRequested(root, "controls");
                                root.controlsModel.toggle();
                                event.accepted = true;
                            }
                        }

                        HoverHandler {
                            id: volumeHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            acceptedButtons: Qt.LeftButton
                            onTapped: {
                                root.popupRequested(root, "controls");
                                root.controlsModel.toggle();
                            }
                        }

                        WheelHandler {
                            onWheel: function(event) {
                                if (event.angleDelta.y > 0) {
                                    root.controlsModel.volumeUp();
                                } else if (event.angleDelta.y < 0) {
                                    root.controlsModel.volumeDown();
                                }
                                event.accepted = true;
                            }
                        }

                        RowLayout {
                            id: volumeRow

                            anchors.centerIn: parent
                            spacing: Theme.compactSpacing + 2

                            Rectangle {
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 6
                                radius: 3
                                color: Theme.borderStrong

                                Rectangle {
                                    width: Math.max(4, parent.width * root.controlsModel.volumePercent / 100)
                                    height: parent.height
                                    radius: parent.radius
                                    color: Theme.accentSecondary
                                }
                            }

                            UiText {
                                text: root.controlsModel.volumeMuted ? qsTr("Muted") : qsTr("%1%").arg(root.controlsModel.volumePercent)
                                color: Theme.accentSecondary
                            }
                        }
                    }

                    PanelPill {
                        id: bluetoothPill

                        visible: root.controlCenterModel.showBluetoothWidget
                        Layout.preferredWidth: bluetoothRow.implicitWidth + Theme.pillHorizontalPadding * 2
                        Layout.preferredHeight: Theme.pillHeight
                        active: root.bluetoothModel.visible
                        hovered: bluetoothHover.hovered

                        Accessible.role: Accessible.Button
                        Accessible.name: qsTr("Bluetooth")
                        Accessible.onPressAction: {
                            root.popupRequested(root, "bluetooth");
                            root.bluetoothModel.toggle();
                        }
                        activeFocusOnTab: true

                        Keys.onPressed: function(event) {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                root.popupRequested(root, "bluetooth");
                                root.bluetoothModel.toggle();
                                event.accepted = true;
                            }
                        }

                        HoverHandler {
                            id: bluetoothHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            acceptedButtons: Qt.LeftButton
                            onTapped: {
                                root.popupRequested(root, "bluetooth");
                                root.bluetoothModel.toggle();
                            }
                        }

                        RowLayout {
                            id: bluetoothRow
                            anchors.centerIn: parent
                            spacing: Theme.compactSpacing

                            IconText { text: "󰂯" }
                            UiText { text: qsTr("BT") }
                        }
                    }

                    PanelPill {
                        id: networkPill

                        visible: root.controlCenterModel.showNetworkWidget
                        Layout.preferredWidth: networkRow.implicitWidth + Theme.pillHorizontalPadding * 2
                        Layout.preferredHeight: Theme.pillHeight
                        active: root.networkModel.visible
                        hovered: networkHover.hovered

                        Accessible.role: Accessible.Button
                        Accessible.name: qsTr("Network")
                        Accessible.onPressAction: {
                            root.popupRequested(root, "network");
                            root.networkModel.toggle();
                        }
                        activeFocusOnTab: true

                        Keys.onPressed: function(event) {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                root.popupRequested(root, "network");
                                root.networkModel.toggle();
                                event.accepted = true;
                            }
                        }

                        HoverHandler {
                            id: networkHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            acceptedButtons: Qt.LeftButton
                            onTapped: {
                                root.popupRequested(root, "network");
                                root.networkModel.toggle();
                            }
                        }

                        RowLayout {
                            id: networkRow
                            anchors.centerIn: parent
                            spacing: Theme.compactSpacing

                            UiText { text: qsTr("NET") }
                            IconText {
                                text: root.networkModel.networkOffline ? "󰤭" : "󰤨"
                            }
                        }
                    }

                    PanelPill {
                        id: powerPill

                        visible: root.controlCenterModel.showPowerWidget
                        Layout.preferredWidth: Theme.pillHeight
                        Layout.preferredHeight: Theme.pillHeight
                        active: root.powerMenuModel.visible
                        hovered: powerHover.hovered

                        Accessible.role: Accessible.Button
                        Accessible.name: qsTr("Power")
                        Accessible.onPressAction: {
                            root.popupRequested(root, "power");
                            root.powerMenuModel.toggle("panel");
                        }
                        activeFocusOnTab: true

                        Keys.onPressed: function(event) {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                root.popupRequested(root, "power");
                                root.powerMenuModel.toggle("panel");
                                event.accepted = true;
                            }
                        }

                        HoverHandler {
                            id: powerHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            acceptedButtons: Qt.LeftButton
                            onTapped: {
                                root.popupRequested(root, "power");
                                root.powerMenuModel.toggle("panel");
                            }
                        }

                        IconText {
                            anchors.centerIn: parent
                            text: "󰐥"
                            color: Theme.accentSecondary
                        }
                    }
                }
            }
        }
    }

    PanelTooltip {
        visible: logoButton.hovered
        anchorWindow: root
        anchorItem: logoButton
        label: qsTr("Control Center")
        anchorY: Theme.panelHeight
    }

    PanelTooltip {
        visible: root.batteryModel.available && batteryHover.hovered
        anchorWindow: root
        anchorItem: batteryPill
        label: {
            const status = root.batteryModel.status;
            return status.length > 0
                ? qsTr("%1% - %2").arg(root.batteryModel.percent).arg(status)
                : qsTr("%1%").arg(root.batteryModel.percent);
        }
        anchorY: Theme.panelHeight
        rightAligned: true
    }

    PanelTooltip {
        visible: volumeHover.hovered
        anchorWindow: root
        anchorItem: volumePill
        label: root.controlsModel.volumeDisplayText
        anchorY: Theme.panelHeight
        rightAligned: true
    }

    PanelTooltip {
        visible: bluetoothHover.hovered
        anchorWindow: root
        anchorItem: bluetoothPill
        label: root.bluetoothModel.statusText
        anchorY: Theme.panelHeight
        rightAligned: true
    }

    PanelTooltip {
        visible: networkHover.hovered
        anchorWindow: root
        anchorItem: networkPill
        label: root.networkModel.statusText
        anchorY: Theme.panelHeight
        rightAligned: true
    }

    PanelTooltip {
        visible: powerHover.hovered
        anchorWindow: root
        anchorItem: powerPill
        label: qsTr("Power")
        anchorY: Theme.panelHeight
        rightAligned: true
    }
}
