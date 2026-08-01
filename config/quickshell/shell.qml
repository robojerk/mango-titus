//@ pragma UseQApplication
//@ pragma ShellId mango-titus
//@ pragma AppId mango-titus

import QtQuick
import Quickshell
import qs.controlcenter
import qs.controls
import qs.core
import qs.health
import qs.launcher
import qs.network
import qs.notifications
import qs.panel
import qs.power
import qs.settings
import qs.state

pragma ComponentBehavior: Bound

ShellRoot {
    id: root

    property var selectedPanelWindow: null
    readonly property var defaultPanelWindow: panelVariants.instances.length > 0
        ? panelVariants.instances[0]
        : null
    readonly property var activePanelWindow: {
        const selected = root.selectedPanelWindow;
        if (selected && selected.screen)
            return selected;
        return root.defaultPanelWindow;
    }
    readonly property var activePanelScreen: activePanelWindow
        ? activePanelWindow.screen
        : (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)

    function selectPanelPopup(panel, popupId) {
        if (!panel || !panel.screen)
            return;

        if (popupId !== "bluetooth")
            bluetoothModel.close();
        if (popupId !== "controlcenter")
            controlCenterModel.close();
        if (popupId !== "controls")
            controlsModel.close();
        if (popupId !== "network")
            networkModel.close();
        if (popupId !== "power")
            powerMenuModel.close();
        root.selectedPanelWindow = panel;
    }

    WmState {
        id: wmState
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    LauncherModel {
        id: launcherModel
    }

    PowerMenuModel {
        id: powerMenuModel
    }

    NetworkModel {
        id: networkModel
    }

    ControlsModel {
        id: controlsModel
    }

    BluetoothModel {
        id: bluetoothModel
    }

    ControlCenterModel {
        id: controlCenterModel
    }

    SystemHealthModel {
        id: systemHealthModel
    }

    NotificationModel {
        id: notificationModel
    }

    BatteryModel {
        id: batteryModel
    }

    SettingsModel {
        id: settingsModel
    }

    Component.onCompleted: {
        networkModel.refresh();
        controlsModel.refresh();
    }

    Variants {
        id: panelVariants

        model: Quickshell.screens

        Bar {
            required property var modelData

            screen: modelData
            state: wmState
            clock: clock
            networkModel: networkModel
            controlsModel: controlsModel
            bluetoothModel: bluetoothModel
            controlCenterModel: controlCenterModel
            powerMenuModel: powerMenuModel
            batteryModel: batteryModel
            // Keep a single tray host to avoid duplicate StatusNotifier items.
            showTray: Quickshell.screens.length > 0 && modelData === Quickshell.screens[0]
            onPopupRequested: (panel, popupId) => root.selectPanelPopup(panel, popupId)
        }
    }

    IpcBridge {
        launcherModel: launcherModel
        powerMenuModel: powerMenuModel
        networkModel: networkModel
        controlsModel: controlsModel
        notificationModel: notificationModel
        controlCenterModel: controlCenterModel
        systemHealthModel: systemHealthModel
        settingsModel: settingsModel
        panelWindow: root.activePanelWindow
    }

    // Keep toasts eager so the first notification is not delayed by Loader.
    NotificationPopupWindow {
        notificationModel: notificationModel
        panelWindow: root.defaultPanelWindow
    }

    LazyLoader {
        active: launcherModel.visible

        component: LauncherWindow {
            launcherModel: launcherModel
        }
    }

    LazyLoader {
        active: powerMenuModel.visible

        component: PowerMenuWindow {
            powerMenuModel: powerMenuModel
            panelWindow: root.activePanelWindow
        }
    }

    LazyLoader {
        active: networkModel.visible

        component: NetworkWindow {
            networkModel: networkModel
            panelWindow: root.activePanelWindow
        }
    }

    LazyLoader {
        active: notificationModel.historyVisible

        component: NotificationHistoryWindow {
            notificationModel: notificationModel
        }
    }

    LazyLoader {
        active: controlsModel.visible

        component: ControlsWindow {
            controlsModel: controlsModel
            panelWindow: root.activePanelWindow
        }
    }

    LazyLoader {
        active: bluetoothModel.visible

        component: BluetoothWindow {
            bluetoothModel: bluetoothModel
            panelWindow: root.activePanelWindow
        }
    }

    LazyLoader {
        active: controlCenterModel.visible

        component: ControlCenterWindow {
            controlCenterModel: controlCenterModel
            panelWindow: root.activePanelWindow
            powerMenuModel: powerMenuModel
            healthModel: systemHealthModel
            settingsModel: settingsModel
            launcherModel: launcherModel
        }
    }

    LazyLoader {
        active: settingsModel.visible

        component: SettingsWindow {
            settingsModel: settingsModel
        }
    }

    LazyLoader {
        active: controlCenterModel.utilityVisible

        component: UtilityDetailWindow {
            controlCenterModel: controlCenterModel
        }
    }

    LazyLoader {
        active: systemHealthModel.visible

        component: SystemHealthWindow {
            healthModel: systemHealthModel
            screen: systemHealthModel.targetScreen ? systemHealthModel.targetScreen : root.activePanelScreen
        }
    }
}
