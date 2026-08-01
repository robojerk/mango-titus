import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core

pragma ComponentBehavior: Bound

ClickAwayPopup {
    id: root

    required property NetworkModel networkModel
    required property var panelWindow

    readonly property int cardWidth: 620
    readonly property int cardHeight: 680
    readonly property int edgeMargin: Theme.rowSpacing

    visible: panelWindow !== null && panelWindow.screen !== null
        && networkModel.visible && !networkModel.wifiPasswordPromptVisible
    grabFocus: !networkModel.wifiPasswordPromptVisible
    targetWindow: panelWindow
    popupWidth: cardWidth
    popupHeight: cardHeight
    popupX: panelWindow ? Math.max(edgeMargin, panelWindow.width - cardWidth - edgeMargin) : edgeMargin
    popupY: Theme.panelHeight
    onDismissed: networkModel.close()

    onVisibleChanged: {
        if (visible) {
            Qt.callLater(function() {
                if (root.visible && content) {
                    content.forceActiveFocus();
                }
            });
        } else if (!root.networkModel.wifiPasswordPromptVisible) {
            root.networkModel.close();
        }
    }

    ShellSurface {
        id: content

        anchors.fill: parent
        focus: true
        enabled: !root.networkModel.wifiPasswordPromptVisible

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                if (root.networkModel.wifiPasswordPromptVisible) {
                    root.networkModel.cancelWifiPasswordPrompt();
                } else {
                    root.networkModel.close();
                }
                event.accepted = true;
            }
        }

        ColumnLayout {
            anchors.fill: parent
            enabled: !root.networkModel.wifiPasswordPromptVisible
            spacing: Theme.popupSpacing

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.rowSpacing

                Text {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: root.networkModel.statusText
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.titleFontSize
                    font.bold: true
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }

                ShellButton {
                    Layout.preferredWidth: implicitWidth
                    Layout.preferredHeight: Theme.buttonHeight
                    label: qsTr("Scan")
                    enabled: !root.networkModel.busy
                    onActivated: root.networkModel.refresh(true)
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.networkModel.message.length > 0
                text: root.networkModel.message
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.smallFontSize
                textFormat: Text.PlainText
                elide: Text.ElideRight
            }

            SectionLabel {
                label: qsTr("Active")
            }

            ListView {
                readonly property int rowHeight: Theme.confirmButtonHeight
                readonly property int rowCount: root.networkModel.activeConnections.length

                Layout.fillWidth: true
                Layout.preferredHeight: rowCount === 0 ? 0
                    : Math.min(150, rowCount * rowHeight + Math.max(0, rowCount - 1) * Theme.listSpacing)
                visible: rowCount > 0
                clip: true
                spacing: Theme.listSpacing
                model: root.networkModel.activeConnections

                delegate: NetworkProfileRow {
                    required property var modelData

                    width: ListView.view ? ListView.view.width : 0
                    profile: modelData
                    active: true
                    onDisconnectRequested: device => root.networkModel.disconnectDevice(device)
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.networkModel.activeConnections.length === 0
                text: qsTr("No active connections")
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.smallFontSize
                textFormat: Text.PlainText
            }

            SectionLabel {
                label: qsTr("Wi-Fi")
            }

            ListView {
                readonly property int rowHeight: 54
                readonly property int rowCount: root.networkModel.wifiNetworks.length

                Layout.fillWidth: true
                Layout.preferredHeight: rowCount === 0 ? 0
                    : Math.min(220, rowCount * rowHeight + Math.max(0, rowCount - 1) * Theme.listSpacing)
                visible: rowCount > 0
                clip: true
                spacing: Theme.listSpacing
                model: root.networkModel.wifiNetworks

                delegate: NetworkWifiRow {
                    required property int index
                    required property var modelData

                    width: ListView.view ? ListView.view.width : 0
                    network: modelData
                    selected: index === root.networkModel.selectedWifiIndex
                    busy: root.networkModel.busy
                    onSelectedRequested: root.networkModel.selectWifi(index)
                    onConnectRequested: network => {
                        root.networkModel.selectWifi(index);
                        root.networkModel.connectWifi(network);
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.networkModel.wifiNetworks.length === 0
                text: qsTr("No visible Wi-Fi networks")
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.smallFontSize
                textFormat: Text.PlainText
            }

            SectionLabel {
                label: qsTr("Saved")
            }

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.networkModel.savedProfiles.length > 0
                clip: true
                spacing: Theme.listSpacing
                model: root.networkModel.savedProfiles

                delegate: NetworkProfileRow {
                    required property var modelData

                    width: ListView.view ? ListView.view.width : 0
                    profile: modelData
                    active: false
                    onConnectRequested: profile => root.networkModel.connectProfile(profile)
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.networkModel.savedProfiles.length === 0
                text: qsTr("No saved Ethernet, Wi-Fi, or VPN profiles")
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.smallFontSize
                textFormat: Text.PlainText
            }

            ShellButton {
                Layout.fillWidth: true
                Layout.preferredHeight: root.networkModel.editorAvailable ? 36 : 0
                visible: root.networkModel.editorAvailable
                label: qsTr("Edit Connections")
                compact: false
                onActivated: root.networkModel.openEditor()
            }
        }
    }

    FloatingWindow {
        id: passwordPrompt

        property bool revealPassword: false

        title: qsTr("Wi-Fi password")
        screen: root.panelWindow ? root.panelWindow.screen : null
        visible: root.networkModel.wifiPasswordPromptVisible
        implicitWidth: 440
        implicitHeight: 210
        color: Theme.transparent

        onClosed: root.networkModel.cancelWifiPasswordPrompt()

        onVisibleChanged: {
            if (visible) {
                revealPassword = false;
                Qt.callLater(function() {
                    wifiPasswordInput.forceActiveFocus();
                });
            } else if (root.visible) {
                Qt.callLater(function() {
                    content.forceActiveFocus();
                });
            }
        }

        Rectangle {
            anchors.fill: parent
            focus: true
            color: Theme.surface
            border.color: Theme.accent
            border.width: 1
            radius: Theme.radius

            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    root.networkModel.cancelWifiPasswordPrompt();
                    event.accepted = true;
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.sectionSpacing
                spacing: Theme.popupSpacing

                Text {
                    Layout.fillWidth: true
                    text: {
                        const network = root.networkModel.selectedWifi;
                        return network ? qsTr("Connect to %1").arg(network.ssid) : qsTr("Connect to Wi-Fi");
                    }
                    color: Theme.textStrong
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.titleFontSize
                    font.bold: true
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Enter the network password.")
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.smallFontSize
                    textFormat: Text.PlainText
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    spacing: Theme.rowSpacing

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        color: Theme.bg
                        border.color: wifiPasswordInput.activeFocus ? Theme.accent : Theme.border
                        border.width: 1
                        radius: Theme.radius

                        TextInput {
                            id: wifiPasswordInput

                            anchors.fill: parent
                            anchors.leftMargin: Theme.rowSpacing
                            anchors.rightMargin: Theme.rowSpacing
                            text: root.networkModel.wifiPassword
                            echoMode: passwordPrompt.revealPassword ? TextInput.Normal : TextInput.Password
                            color: Theme.textStrong
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.accentText
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.inputFontSize
                            clip: true
                            verticalAlignment: TextInput.AlignVCenter
                            enabled: !root.networkModel.busy

                            onTextChanged: root.networkModel.wifiPassword = text
                            Keys.onPressed: function(event) {
                                if (event.key === Qt.Key_Escape) {
                                    root.networkModel.cancelWifiPasswordPrompt();
                                    event.accepted = true;
                                }
                            }
                            onAccepted: {
                                if (text.length > 0) {
                                    root.networkModel.connectSelectedWifi();
                                }
                            }
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.rowSpacing
                            anchors.verticalCenter: parent.verticalCenter
                            visible: wifiPasswordInput.text.length === 0
                            text: qsTr("Password")
                            color: Theme.placeholder
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.inputFontSize
                            textFormat: Text.PlainText
                        }
                    }

                    ShellButton {
                        Layout.preferredWidth: 62
                        Layout.fillHeight: true
                        label: passwordPrompt.revealPassword ? qsTr("Hide") : qsTr("Show")
                        enabled: !root.networkModel.busy
                        onActivated: {
                            passwordPrompt.revealPassword = !passwordPrompt.revealPassword;
                            wifiPasswordInput.forceActiveFocus();
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.rowSpacing

                    Item { Layout.fillWidth: true }

                    ShellButton {
                        Layout.preferredWidth: implicitWidth
                        Layout.preferredHeight: Theme.buttonHeight
                        label: qsTr("Cancel")
                        enabled: !root.networkModel.busy
                        onActivated: root.networkModel.cancelWifiPasswordPrompt()
                    }

                    ShellButton {
                        Layout.preferredWidth: implicitWidth
                        Layout.preferredHeight: Theme.buttonHeight
                        label: qsTr("Connect")
                        enabled: !root.networkModel.busy && wifiPasswordInput.text.length > 0
                        onActivated: root.networkModel.connectSelectedWifi()
                    }
                }
            }
        }
    }
}
