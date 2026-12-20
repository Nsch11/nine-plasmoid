// NINE contributors modified this file on 2026-12-20. See SOURCES.md.
// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_startView: startViewControl.currentIndex
    property alias cfg_showPinned: showPinnedControl.checked
    property alias cfg_showAllApps: showAllAppsControl.checked
    property alias cfg_pinnedIconSize: pinnedIconSizeControl.currentIndex
    property alias cfg_pinnedSortMode: pinnedSortModeControl.currentIndex
    property alias cfg_showDescriptions: showDescriptionsControl.checked
    property alias cfg_showUserName: showUserNameControl.checked
    property alias cfg_showUserAvatar: showUserAvatarControl.checked
    property alias cfg_avatarSize: avatarSizeControl.currentIndex
    property alias cfg_recentOrdering: recentOrderingControl.currentIndex
    property alias cfg_highlightNewApps: highlightNewAppsControl.checked
    property alias cfg_footerShowHome: footerShowHomeControl.checked
    property alias cfg_footerShowSettings: footerShowSettingsControl.checked
    property alias cfg_footerShowLogout: footerShowLogoutControl.checked
    property alias cfg_compactPower: compactPowerControl.checked

    Kirigami.FormLayout {
        anchors.left: parent.left
        anchors.right: parent.right

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Pages")
        }
        ComboBox {
            id: startViewControl
            Kirigami.FormData.label: i18n("Open on:")
            Layout.fillWidth: true
            model: [i18n("Home page"), i18n("All apps")]
            currentIndex: 0
            enabled: showAllAppsControl.checked
        }
        CheckBox {
            id: showPinnedControl
            text: i18n("Show pinned apps and folders")
            checked: true
        }
        CheckBox {
            id: showAllAppsControl
            text: i18n("Show All apps page")
            checked: true
        }
        ComboBox {
            id: pinnedIconSizeControl
            Kirigami.FormData.label: i18n("Pinned icons:")
            Layout.fillWidth: true
            model: [i18n("Same as apps"), i18n("Small"), i18n("Medium"), i18n("Large"), i18n("Huge")]
            currentIndex: 0
            enabled: showPinnedControl.checked
        }
        ComboBox {
            id: pinnedSortModeControl
            Kirigami.FormData.label: i18n("Pinned order:")
            Layout.fillWidth: true
            model: [i18n("Manual (drag to reorder)"), i18n("A → Z"), i18n("Z → A")]
            currentIndex: 0
            enabled: showPinnedControl.checked
        }
        ComboBox {
            id: recentOrderingControl
            Kirigami.FormData.label: i18n("Activity order:")
            Layout.fillWidth: true
            model: [i18n("Most recent"), i18n("Most used")]
            currentIndex: 0
        }
        CheckBox {
            id: showDescriptionsControl
            text: i18n("Show descriptions in app lists")
            checked: true
        }
        CheckBox {
            id: highlightNewAppsControl
            text: i18n("Mark new applications")
            checked: false
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Profile")
        }
        CheckBox {
            id: showUserNameControl
            text: i18n("Show greeting and name")
            checked: true
        }
        CheckBox {
            id: showUserAvatarControl
            text: i18n("Show avatar")
            checked: true
        }
        ComboBox {
            id: avatarSizeControl
            Kirigami.FormData.label: i18n("Avatar size:")
            Layout.fillWidth: true
            model: [i18n("Small"), i18n("Medium"), i18n("Large")]
            currentIndex: 1
            enabled: showUserAvatarControl.checked
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Bottom bar")
        }
        CheckBox {
            id: footerShowHomeControl
            text: i18n("Home folder")
            checked: true
        }
        CheckBox {
            id: footerShowSettingsControl
            text: i18n("System Settings")
            checked: true
        }
        CheckBox {
            id: footerShowLogoutControl
            text: i18n("Logout")
            checked: true
        }
        CheckBox {
            id: compactPowerControl
            text: i18n("Group session actions under one button")
            checked: false
        }
    }
}
