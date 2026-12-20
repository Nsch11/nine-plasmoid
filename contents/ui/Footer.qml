// NINE contributors modified this file on 2026-12-20. See SOURCES.md.
import QtQuick 2.15
import QtQuick.Layouts 1.15
import QtQuick.Window 2.15
import QtQuick.Controls 2.15
import QtCore

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras

import org.kde.plasma.private.kicker 0.1 as Kicker
import org.kde.plasma.private.shell

import org.kde.kwindowsystem
import org.kde.kquickcontrolsaddons

import org.kde.plasma.components as PlasmaComponents3


import org.kde.kirigami as Kirigami
import org.kde.plasma.private.sessions

RowLayout {
    id: bar

    spacing: 8
    property alias searchSlot: searchSpace

    signal tabOut

    Keys.onTabPressed: event => {
        event.accepted = true;
        tabOut();
    }

    SessionManagement { id: sessionManager }

    // Adapted from MineTech13, PR 25. Let the popup release focus before Plasma asks.
    function runSessionAction(action) {
        if (sessionTimer.running || !root.visible) return;
        sessionTimer.action = action;
        root.visible = false;
        sessionTimer.start();
    }

    Timer {
        id: sessionTimer
        interval: 250
        property string action
        onTriggered: {
            if (root.visible) return;
            switch (action) {
            case "lock": if (sessionManager.canLock) sessionManager.lock(); break;
            case "logout": if (sessionManager.canLogout) sessionManager.requestLogout(); break;
            case "sleep": if (sessionManager.canSuspend) sessionManager.suspend(); break;
            case "reboot": if (sessionManager.canReboot) sessionManager.requestReboot(); break;
            case "shutdown": if (sessionManager.canShutdown) sessionManager.requestShutdown(); break;
            }
        }
    }

    readonly property bool logoutAllowed: sessionManager.canLogout && Plasmoid.configuration.footerShowLogout
    readonly property bool sleepAllowed: sessionManager.canSuspend && Plasmoid.configuration.showSleepButton
    readonly property bool rebootAllowed: sessionManager.canReboot && Plasmoid.configuration.showRestartButton
    readonly property bool shutdownAllowed: sessionManager.canShutdown && Plasmoid.configuration.showShutdownButton
    readonly property bool compact: Plasmoid.configuration.compactPower

    component BarButton: PlasmaComponents3.ToolButton {
        required property string label
        Layout.preferredWidth: 36
        Layout.preferredHeight: 36
        icon.width: 22
        icon.height: 22
        Accessible.name: label
        PlasmaComponents3.ToolTip.delay: 450
        PlasmaComponents3.ToolTip.visible: hovered
        PlasmaComponents3.ToolTip.text: label
    }

    BarButton {
        label: i18n("User Home")
        icon.name: "user-home"
        visible: Plasmoid.configuration.footerShowHome
        onClicked: {
            root.visible = false;
            Qt.openUrlExternally(StandardPaths.writableLocation(StandardPaths.HomeLocation));
        }
    }

    BarButton {
        label: i18n("System Preferences")
        icon.name: "configure"
        visible: Plasmoid.configuration.footerShowSettings
        onClicked: {
            root.visible = false;
            executable.exec("systemsettings");
        }
    }

    Item {
        id: searchSpace
        Layout.fillWidth: true
        Layout.preferredHeight: 32
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        Layout.alignment: Qt.AlignVCenter
    }

    BarButton {
        label: i18n("Logout")
        icon.name: "system-log-out"
        visible: !bar.compact && bar.logoutAllowed
        onClicked: bar.runSessionAction("logout")
    }

    BarButton {
        label: i18n("Sleep")
        icon.name: "system-suspend"
        visible: !bar.compact && bar.sleepAllowed
        onClicked: bar.runSessionAction("sleep")
    }

    BarButton {
        label: i18n("Restart")
        icon.name: "system-reboot"
        visible: !bar.compact && bar.rebootAllowed
        onClicked: bar.runSessionAction("reboot")
    }

    BarButton {
        label: i18n("Shutdown")
        icon.name: "system-shutdown"
        visible: !bar.compact && bar.shutdownAllowed
        onClicked: bar.runSessionAction("shutdown")
    }

    BarButton {
        label: i18n("Session actions")
        icon.name: "system-shutdown"
        visible: bar.compact && (bar.logoutAllowed || bar.sleepAllowed || bar.rebootAllowed || bar.shutdownAllowed)
        onClicked: powerMenu.open()
        Menu {
            id: powerMenu
            y: -height
            x: parent.width - width
            MenuItem {
                text: i18n("Logout")
                icon.name: "system-log-out"
                visible: bar.logoutAllowed
                enabled: visible
                height: visible ? implicitHeight : 0
                onTriggered: bar.runSessionAction("logout")
            }
            MenuItem {
                text: i18n("Sleep")
                icon.name: "system-suspend"
                visible: bar.sleepAllowed
                enabled: visible
                height: visible ? implicitHeight : 0
                onTriggered: bar.runSessionAction("sleep")
            }
            MenuItem {
                text: i18n("Restart")
                icon.name: "system-reboot"
                visible: bar.rebootAllowed
                enabled: visible
                height: visible ? implicitHeight : 0
                onTriggered: bar.runSessionAction("reboot")
            }
            MenuItem {
                text: i18n("Shutdown")
                icon.name: "system-shutdown"
                visible: bar.shutdownAllowed
                enabled: visible
                height: visible ? implicitHeight : 0
                onTriggered: bar.runSessionAction("shutdown")
            }
        }
    }
}
