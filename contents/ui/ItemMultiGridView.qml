// NINE contributors modified this file on 2026-12-20. See SOURCES.md.
/*
SPDX-FileCopyrightText: 2015 Eike Hein <hein@kde.org>

SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts

import org.kde.ksvg 1.0 as KSvg
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras 2.0 as PlasmaExtras
import org.kde.kirigami 2.20 as Kirigami
import org.kde.plasma.plasmoid

FocusScope {
    id: itemMultiGrid

    width: parent.width

    implicitHeight: itemColumn.implicitHeight
    clip: true

    signal keyNavUp
    signal keyNavDown

    property bool grabFocus: false
    property bool horizontalRows: false
    property bool edgeHovered: false
    // In the flat grid only the category labels and models are needed.
    property bool indexOnly: false
    // Keep search ranking and Kicker's default A-Z order intact.
    property int sortMode: -1
    property var dates: ({})
    onHorizontalRowsChanged: {
        categorySlide.stop();
        Qt.callLater(function() { flickable.contentY = 0; });
    }

    property alias model: repeater.model
    property alias count: repeater.count
    // Reuse the live Kicker sections and their sort proxies. Empty categories
    // disappear from navigation and a rebuilt model invalidates the selection.
    readonly property var categories: {
        const result = [];
        for (const section of itemColumn.children) {
            if (section && "rawApps" in section && section.rawApps && section.rawApps.count > 0 && section.title)
                result.push(section);
        }
        return result;
    }
    property alias flickableItem: flickable

    property int itemColumns
    property int cellWidth
    property int cellHeight

    // Discrete steps accumulate at the destination. Dragging and touchpad pixels
    // follow the pointer directly, without a second layer of inertia.
    readonly property real scrollTarget: categorySlide.running ? categorySlide.to : flickable.contentY
    function scrollCategoriesTo(y, animate) {
        const end = Math.max(0, flickable.contentHeight - flickable.height);
        const target = Math.max(0, Math.min(end, y));
        if (animate && target === scrollTarget) return;
        categorySlide.stop();
        flickable.cancelFlick();
        if (!animate || !Kirigami.Units.longDuration || target === flickable.contentY) {
            flickable.contentY = target;
            return;
        }
        categorySlide.from = flickable.contentY;
        categorySlide.to = target;
        categorySlide.start();
    }

    NumberAnimation {
        id: categorySlide
        target: flickable
        property: "contentY"
        duration: Math.min(170, Kirigami.Units.longDuration)
        easing.type: Easing.OutCubic
    }

    onVisibleChanged: if (!visible && categorySlide.running) categorySlide.complete()
    onEnabledChanged: if (!enabled && categorySlide.running) categorySlide.complete()

    function subGridAt(index) {
        const section = repeater.itemAt(index);
        return section ? section.itemGrid : null;
    }

    // Skip empty and collapsed categories. Leave focus in search for no matches.
    function tryActivate(row, col) {
        const fromEnd = row < 0;
        for (let i = 0; i < repeater.count; ++i) {
            const grid = subGridAt(fromEnd ? repeater.count - i - 1 : i);
            if (!grid || !grid.visible || !grid.count) continue;
            if (horizontalRows) {
                grid.selectInRow(col);
                return true;
            }
            grid.tryActivate(fromEnd ? grid.lastRow() : row, col);
            grid.forceActiveFocus();
            return true;
        }
        return false;
    }

    onFocusChanged: {
        if (!focus) {
            for (var i = 0; i < repeater.count; i++) {
                const grid = subGridAt(i);
                if (grid) grid.focus = false;
            }
        }
    }

    Flickable {
        id: flickable

        anchors.fill: parent
        clip: true

        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        contentHeight: itemColumn.implicitHeight
        contentWidth: width
        onDraggingChanged: if (dragging) categorySlide.stop()
        onContentHeightChanged: if (categorySlide.running) categorySlide.stop()
        onHeightChanged: if (categorySlide.running) categorySlide.stop()

        PlasmaComponents.ScrollBar.vertical: MenuScrollBar {
            id: categoryScrollBar
            anchors.right: parent.right
            edgeHovered: itemMultiGrid.edgeHovered
            onPressedChanged: if (pressed) categorySlide.stop()
            z: 3
        }

        Column {
            id: itemColumn

            readonly property int gutter: categoryScrollBar.width + Kirigami.Units.smallSpacing
            x: itemMultiGrid.horizontalRows ? gutter : 0
            width: Math.max(0, flickable.width - gutter - x)

            Repeater {
                id: repeater

                delegate: Item {
                    id: itemTest
                    width: itemColumn.width
                    height: visible ? sectionLayout.implicitHeight : 0
                    visible: gridView.count > 0

                    property Item itemGrid: gridView
                    readonly property alias title: categoryLabel.text
                    readonly property var apps: sortedCategory.item || rawApps
                    property bool sectionCollapsed: false
                    readonly property var rawApps: repeater.model ? repeater.model.modelForRow(index) : null
                    Loader {
                        id: sortedCategory
                        active: itemMultiGrid.sortMode > 0 && !!itemTest.rawApps
                        sourceComponent: AppSortModel {
                            model: itemTest.rawApps
                            sortMode: itemMultiGrid.sortMode
                            dates: itemMultiGrid.dates
                        }
                    }

                    Column {
                        id: sectionLayout
                        width: parent.width
                        spacing: 0

                        // A shared category header for results and the application list.
                        Item {
                            id: sectionHeader
                            width: parent.width
                            height: 32
                            Accessible.role: Accessible.Button
                            Accessible.name: categoryLabel.text
                            Accessible.onPressAction: itemTest.sectionCollapsed = !itemTest.sectionCollapsed
                            Rectangle {
                                anchors.fill: parent
                                radius: 6
                                color: root.colorWithAlpha(root.menuInk, headerHover.containsMouse ? 0.1 : 0.045)
                            }

                            // Category icon
                            Kirigami.Icon {
                                id: categoryIcon
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20
                                height: width
                                source: {
                                    if (!repeater.model) return ""
                                    var idx = repeater.model.index(index, 0)
                                    var icon = repeater.model.data(idx, Qt.DecorationRole)
                                    return icon || ""
                                }
                                visible: source !== ""
                            }

                            // Category name
                            Text {
                                id: categoryLabel
                                anchors.left: categoryIcon.visible ? categoryIcon.right : parent.left
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.right: collapseChevron.left
                                anchors.rightMargin: Kirigami.Units.smallSpacing

                                text: {
                                    if (!repeater.model) return ""
                                    var idx = repeater.model.index(index, 0)
                                    var name = repeater.model.data(idx, Qt.DisplayRole)
                                    return name || (itemTest.rawApps && itemTest.rawApps.description) || ""
                                }
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                textFormat: Text.PlainText
                                color: root.menuInk
                                elide: Text.ElideRight
                            }

                            // Collapse/expand chevron
                            Kirigami.Icon {
                                id: collapseChevron
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: Kirigami.Units.iconSizes.small
                                height: width
                                source: itemTest.sectionCollapsed ? "go-next-symbolic" : "go-down-symbolic"
                                isMask: true
                                color: Kirigami.Theme.textColor
                                opacity: headerHover.containsMouse ? 1.0 : 0.8

                                Behavior on opacity { NumberAnimation { duration: 100 } }
                            }

                            MouseArea {
                                id: headerHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: itemTest.sectionCollapsed = !itemTest.sectionCollapsed
                            }
                        }

                        // Spacing between header and grid
                        Item {
                            width: parent.width
                            height: Kirigami.Units.smallSpacing
                            visible: !itemTest.sectionCollapsed
                        }

                        Item {
                            id: strip
                            visible: !itemTest.sectionCollapsed
                            width: parent.width
                            height: itemMultiGrid.horizontalRows ? itemMultiGrid.cellHeight : gridView.count * itemMultiGrid.cellHeight
                            // Keep the row capacity stable when balancing the scrollbar gutter.
                            readonly property int tileCount: Math.max(1, Math.floor((width + itemColumn.x - 64) / 108))
                            readonly property int tileWidth: Math.max(1, Math.floor((width - 64) / tileCount))

                            Repeater {
                                model: itemMultiGrid.horizontalRows && gridView.count > strip.tileCount ? 2 : 0
                                delegate: PlasmaComponents.ToolButton {
                                    required property int index
                                    width: 32
                                    height: 40
                                    x: index === 0 ? 0 : strip.width - width
                                    anchors.verticalCenter: parent.verticalCenter
                                    enabled: index === 0 ? gridView.firstCell > 0 : gridView.firstCell < gridView.lastFirstCell
                                    icon.name: index === 0 ? "go-previous" : "go-next"
                                    icon.width: 18
                                    icon.height: 18
                                    Accessible.name: index === 0 ? i18n("Previous") : i18n("Next")
                                    onClicked: gridView.stepRow(index === 0 ? -1 : 1, true)
                                }
                            }
                            ItemGridView {
                                id: gridView

                                Connections {
                                    target: gridView

                                    function onKeyNavDown() {
                                        if (!horizontalRows && gridView.currentIndex < gridView.count - 1) {
                                            gridView.currentIndex += 1
                                            return
                                        }

                                        var i = index
                                        for (var j = i + 1; j < repeater.count; j++) {
                                            var nextDelegate = repeater.itemAt(j)
                                            if (!nextDelegate) continue
                                            var next = nextDelegate.itemGrid
                                            if (next.count > 0 && !nextDelegate.sectionCollapsed) {
                                                if (horizontalRows) next.selectInRow(gridView.currentIndex - gridView.firstCell)
                                                else { next.currentIndex = 0; next.focus = true }
                                                return
                                            }
                                        }
                                        itemMultiGrid.keyNavDown()
                                    }

                                    function onKeyNavUp() {
                                        if (!horizontalRows && gridView.currentIndex > 0) {
                                            gridView.currentIndex -= 1
                                            return
                                        }

                                        var i = index
                                        for (var j = i - 1; j >= 0; j--) {
                                            var prevDelegate = repeater.itemAt(j)
                                            if (!prevDelegate) continue
                                            var prev = prevDelegate.itemGrid
                                            if (prev.count > 0 && !prevDelegate.sectionCollapsed) {
                                                if (horizontalRows) prev.selectInRow(gridView.currentIndex - gridView.firstCell)
                                                else { prev.currentIndex = prev.count - 1; prev.focus = true }
                                                return
                                            }
                                        }

                                        itemMultiGrid.keyNavUp()
                                    }
                                }

                                horizontalRow: itemMultiGrid.horizontalRows
                                width: horizontalRow ? strip.tileCount * strip.tileWidth : parent.width
                                x: Math.round((parent.width - width) / 2)
                                height: parent.height
                                itemColumns: horizontalRow ? 1 : 2
                                cellWidth: horizontalRow ? strip.tileWidth : Math.max(1, width)
                                cellHeight: itemMultiGrid.cellHeight
                                iconSize: horizontalRow ? root.stripIconSize : root.iconSize
                                verticalScrollBarPolicy: PlasmaComponents.ScrollBar.AlwaysOff
                                bypassArrowNav: true
                                model: itemMultiGrid.indexOnly ? null : itemTest.apps

                                onFocusChanged: {
                                    if (focus) {
                                        itemMultiGrid.focus = true;
                                    }
                                }

                                onCountChanged: {
                                    if (itemMultiGrid.grabFocus && index == 0 && count > 0) {
                                        currentIndex = 0;
                                        focus = true;
                                    }
                                }

                                onCurrentItemChanged: {
                                    if (!currentItem || pointerSelection) {
                                        return;
                                    }

                                    if (horizontalRow) {
                                        if (pointerSelection || itemMultiGrid.width <= 0) return;
                                        const top = itemTest.y;
                                        const bottom = top + itemTest.height;
                                        const dest = itemMultiGrid.scrollTarget;
                                        if (top < dest) itemMultiGrid.scrollCategoriesTo(top, true);
                                        else if (bottom > dest + flickable.height)
                                            itemMultiGrid.scrollCategoriesTo(bottom - flickable.height, true);
                                        return;
                                    }

                                    if (index == 0 && currentRow() === 0) {
                                        flickable.contentY = 0;
                                        return;
                                    }

                                    var y = currentItem.y;
                                    y = contentItem.mapToItem(flickable.contentItem, 0, y).y;

                                    if (y < flickable.contentY) {
                                        flickable.contentY = y;
                                    } else {
                                        y += itemMultiGrid.cellHeight;
                                        y -= flickable.contentY;
                                        y -= itemMultiGrid.height;

                                        if (y > 0) {
                                            flickable.contentY += y;
                                        }
                                    }
                                }
                            }

                        }

                        // Bottom gap between sections
                        Item {
                            width: parent.width
                            height: itemTest.sectionCollapsed ? 4 : (itemMultiGrid.horizontalRows ? 8 : 12)
                        }
                    }
                }
            }
        }

    }

    function scrollVerticalWheel(event) {
        const delta = event.pixelDelta.y || event.angleDelta.y / 120 * (horizontalRows ? cellHeight + 44 : cellHeight);
        if (!delta) {
            event.accepted = false;
            return;
        }
        const animate = horizontalRows && !event.pixelDelta.y;
        if (!categoryScrollBar.pressed && !flickable.dragging) {
            const start = animate ? scrollTarget : flickable.contentY;
            scrollCategoriesTo(start - delta, animate);
        }
        event.accepted = true;
    }

    // One wheel owner for the entire category list. Nested app grids must not
    // redirect wheel events back into a ScrollView's private event handlers.
    MouseArea {
        anchors.fill: parent
        anchors.rightMargin: !itemMultiGrid.horizontalRows && categoryScrollBar.visible ? categoryScrollBar.width : 0
        z: 2
        acceptedButtons: Qt.NoButton
        scrollGestureEnabled: true

        onWheel: event => {
            // In row mode reserve the scrollbar and its gutter for vertical scrolling.
            // A short row or an end stop must never scroll the surrounding list.
            if (itemMultiGrid.horizontalRows && event.x >= itemColumn.x && event.x < itemColumn.x + itemColumn.width) {
                const pt = mapToItem(itemColumn, event.x, event.y);
                const section = itemColumn.childAt(pt.x, pt.y);
                const grid = section && section.itemGrid;
                if (grid && grid.visible && grid.lastFirstCell > 0) {
                    const pixels = event.pixelDelta;
                    const angle = event.angleDelta;
                    grid.scrollRow(Math.abs(pixels.x) > Math.abs(pixels.y) ? pixels.x : pixels.y,
                                   Math.abs(angle.x) > Math.abs(angle.y) ? angle.x : angle.y);
                }
                event.accepted = true;
                return;
            }
            itemMultiGrid.scrollVerticalWheel(event);
        }
    }
}
