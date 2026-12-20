// NINE contributors modified this file on 2026-12-20. See SOURCES.md.
// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

PC3.ScrollBar {
    id: bar
    property bool edgeHovered: false
    policy: PC3.ScrollBar.AsNeeded
    // Keep the hit area and the grid width stable while the handle fades.
    leftPadding: 3
    rightPadding: 3
    implicitWidth: 12 + leftPadding + rightPadding
    // A nonzero side inset asks the Plasma theme to draw a divider.
    leftInset: 0
    rightInset: 0
    opacity: hovered || edgeHovered || pressed ? 1 : 0
    Behavior on opacity {
        enabled: bar.visible && Kirigami.Units.shortDuration > 0
        NumberAnimation {
            duration: Math.min(120, Kirigami.Units.shortDuration)
            easing.type: Easing.OutQuad
        }
    }
}
