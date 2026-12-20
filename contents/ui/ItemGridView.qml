// NINE contributors modified this file on 2026-12-21. See SOURCES.md.
/*
    SPDX-FileCopyrightText: 2015 Eike Hein <hein@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick 2.15

import org.kde.kquickcontrolsaddons 2.0
import org.kde.ksvg 1.0 as KSvg
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras 2.0 as PlasmaExtras
import org.kde.kirigami 2.20 as Kirigami

FocusScope {
    id: itemGrid

    signal keyNavLeft
    signal keyNavRight
    signal keyNavUp
    signal keyNavDown

    signal itemActivated(int index, string actionId, string argument)
    signal folderEditRequested(int index)

    property bool _folderEditPressed: false
    property bool dragEnabled: true
    property bool dropEnabled: false
    property bool showLabels: true
    property bool labels2lines: root.twoLineLabels
    property bool homeTiles: false
    property bool horizontalRow: false
    property bool categoryTiles: false
    property bool edgeHovered: false

    // Snapshot both indices before launching. The popup may close and release
    // the delegate during trigger(). Only the view uses the sorted cell number.
    function activateItem(item) {
        const cell = item.itemIndex;
        const row = item.m.index;
        if (cell < 0 || row < 0) return;
        if (item.favoriteId && typeof rootItem !== "undefined") {
            rootItem.recordLaunch(item.favoriteId);
        }
        if (itemGrid.model && "trigger" in itemGrid.model) {
            itemGrid.model.trigger(row, "", null);
            root.toggle();
        }
        itemGrid.itemActivated(cell, "", null);
    }

    // A wheel step is one row. Trackpads retain their own pixel movement.
    function scrollVerticalWheel(event, fromEdge = false) {
        const delta = event.pixelDelta.y || event.angleDelta.y / 120 * cellHeight;
        if ((!categoryTiles && !fromEdge) || !delta) { event.accepted = false; return; }
        event.accepted = true;
        if (gridView.dragging || hoverArea.pressed || gridBar.pressed) return;
        const top = gridView.originY;
        const end = top + Math.max(0, gridView.contentHeight - gridView.height);
        const smooth = !event.pixelDelta.y && Kirigami.Units.longDuration > 0;
        const from = smooth && verticalSlide.running ? verticalSlide.to : gridView.contentY;
        const target = Math.max(top, Math.min(end, from - delta));
        if (smooth && target === from) return;
        verticalSlide.stop();
        gridView.cancelFlick();
        if (pointerSelection) gridView.currentIndex = -1;
        if (!smooth) { gridView.contentY = target; return; }
        verticalSlide.from = gridView.contentY;
        verticalSlide.to = target;
        verticalSlide.start();
    }

    NumberAnimation {
        id: verticalSlide
        target: gridView
        property: "contentY"
        duration: Math.min(165, Kirigami.Units.longDuration)
        easing.type: Easing.OutCubic
        onFinished: {
            if (itemGrid.visible && itemGrid.enabled && itemGrid.pointerInside) {
                hoverArea.lastX = hoverArea.lastY = -1;
                hoverArea.updatePositionProperties(hoverArea.mouseX, hoverArea.mouseY);
            }
        }
    }

    onCategoryTilesChanged: verticalSlide.stop()
    onHeightChanged: if (verticalSlide.running) verticalSlide.stop()
    onWidthChanged: if (verticalSlide.running) verticalSlide.stop()

    readonly property bool pointerInside: hoverArea.containsMouse && !hoverArea.pressed && !actionMenu.opened
    readonly property int visibleCells: Math.max(1, Math.floor(
        (categoryTiles ? availableGridWidth : width) / Math.max(cellWidth, 1)))
    // Consecutive wheel events build on the destination, even between frames.
    readonly property int firstCell: rowSlide.running ? rowSlide.destination :
        Math.max(0, Math.round((gridView.contentX - gridView.originX) / Math.max(cellWidth, 1)))
    readonly property int lastFirstCell: Math.max(0, count - visibleCells)
    property real wheelRemainder: 0

    NumberAnimation {
        id: rowSlide
        property int destination: 0
        target: gridView
        property: "contentX"
        easing.type: Easing.OutCubic
        onFinished: {
            // Hit-test the new icon even if the pointer hasn't moved.
            if (itemGrid.visible && itemGrid.enabled && itemGrid.pointerInside) {
                hoverArea.lastX = hoverArea.lastY = -1;
                hoverArea.updatePositionProperties(hoverArea.mouseX, hoverArea.mouseY);
            }
        }
    }

    onHorizontalRowChanged: if (!horizontalRow) rowSlide.stop()
    onVisibleChanged: {
        if (!visible && rowSlide.running) rowSlide.complete();
        if (!visible && verticalSlide.running) verticalSlide.complete();
    }
    onLastFirstCellChanged: {
        if (rowSlide.running && rowSlide.destination > lastFirstCell) {
            rowSlide.stop();
            gridView.contentX = gridView.originX + lastFirstCell * cellWidth;
        }
    }

    function scrollRow(pixels, angle) {
        // Collect fine wheel and touchpad movement per category, in whole tiles.
        const change = pixels ? -pixels / Math.max(1, cellWidth / 2) : -angle / 120;
        if (change * wheelRemainder < 0) wheelRemainder = 0;
        wheelRemainder += change;
        const steps = Math.trunc(wheelRemainder);
        if (steps) {
            wheelRemainder -= steps;
            stepRow(steps, false);
        }
    }

    function stepRow(direction, page) {
        if (!horizontalRow || !lastFirstCell || hoverArea.pressed) return;
        if (page) wheelRemainder = 0;
        const delta = direction * (page ? visibleCells : 1);
        const target = Math.max(0, Math.min(lastFirstCell, firstCell + delta));
        if (target === firstCell) return;
        rowSlide.stop();
        gridView.cancelFlick();
        currentIndex = -1;
        hoverArea.lastX = hoverArea.lastY = -1;
        slideToCell(target, page ? 195 : 150);
    }

    function slideToCell(target, duration) {
        rowSlide.destination = target;
        rowSlide.from = gridView.contentX;
        rowSlide.to = gridView.originX + target * cellWidth;
        rowSlide.duration = Math.min(duration, Kirigami.Units.longDuration);
        rowSlide.start();
    }
    function selectInRow(column) {
        if (!count) return;
        if (rowSlide.running) rowSlide.complete();
        pointerSelection = false;
        currentIndex = Math.min(count - 1, firstCell + Math.max(0, column));
        forceActiveFocus();
    }
    property bool pointerSelection: false
    property int itemColumns

    property alias currentIndex: gridView.currentIndex
    property alias currentItem: gridView.currentItem
    property alias contentItem: gridView.contentItem
    property alias count: gridView.count
    property alias model: displayModel.sourceModel
    property alias sortMode: displayModel.sortMode
    property alias dates: displayModel.dates

    property alias cellWidth: gridView.cellWidth
    property alias cellHeight: gridView.cellHeight
    property int iconSize

    property alias contentY: gridView.contentY
    property alias contentHeight: gridView.contentHeight

    property var horizontalScrollBarPolicy: PlasmaComponents.ScrollBar.AlwaysOff
    property var verticalScrollBarPolicy: PlasmaComponents.ScrollBar.AlwaysOff
    // Reserve the same space on both sides even when a short category hides the scrollbar.
    readonly property real availableGridWidth: categoryTiles
        ? Math.max(1, width - 2 * scrollArea.reservedWidth) : scrollArea.availableWidth
    property bool bypassArrowNav: false
    onDropEnabledChanged: {
        if (!dropEnabled && model && "dropPlaceholderIndex" in model) {
            model.dropPlaceholderIndex = -1;
        }
    }

    onFocusChanged: {
        //if (!focus && !root.keyEventProxy.activeFocus) {
        if (!focus) {
            currentIndex = -1;
        }
    }

    function currentRow() {
        if (currentIndex === -1) {
            return -1;
        }

        return Math.floor(currentIndex / itemGrid.visibleCells);
    }

    function currentCol() {
        if (currentIndex === -1) {
            return -1;
        }

        return currentIndex - (currentRow() * itemGrid.visibleCells);
    }

    function lastRow() {
        var columns = itemGrid.visibleCells;
        return Math.ceil(count / columns) - 1;
    }

    function tryActivate(row, col) {
        pointerSelection = false;
        if (count) {
            var columns = itemGrid.visibleCells;
            if (homeTiles) {
                row = Math.min(row, rootItem.pinnedVisibleRows - 1)
                    + rootItem.pinnedCurrentPage * rootItem.pinnedVisibleRows;
            }
            var rows = Math.ceil(count / columns);
            row = Math.min(row, rows - 1);
            col = Math.min(col, columns - 1);
            currentIndex = Math.min(row ? ((Math.max(1, row) * columns) + col)
                                        : col,
                                    count - 1);

            forceActiveFocus();
        }
    }

    function forceLayout() {
        gridView.forceLayout();
    }

    function positionAtIndex(idx) {
        gridView.positionViewAtIndex(idx, GridView.Beginning);
    }

    ActionMenu {
        id: actionMenu

        onActionClicked: {
            visualParent.actionTriggered(actionId, actionArgument);
        }
    }

    DropArea {
        id: dropArea

        width: itemGrid.width
    height: itemGrid.height
        //anchors.fill: parent

        onPositionChanged: event => {
                               if (kicker.dragSource) {
                                   var ez = 52
                                   if (event.y < ez) {
                                       dragScrollTimer.direction = -1
                                       if (!dragScrollTimer.running) dragScrollTimer.start()
                                   } else if (event.y > height - ez) {
                                       dragScrollTimer.direction = 1
                                       if (!dragScrollTimer.running) dragScrollTimer.start()
                                   } else {
                                       dragScrollTimer.stop()
                                       dragScrollTimer.direction = 0
                                   }
                               }
                               if (!itemGrid.dropEnabled || !itemGrid.model || gridView.animating || !kicker.dragSource || !kicker.dragSource.GridView.view) {
                                   return;
                               }

                               var x = Math.max(0, event.x - (width % itemGrid.cellWidth));
                               var cPos = mapToItem(gridView.contentItem, x, event.y);
                               var item = gridView.itemAt(cPos.x, cPos.y);

                               if (item) {
                                   if (kicker.dragSource.parent === gridView.contentItem) {
                                       if (item !== kicker.dragSource && "moveRow" in itemGrid.model) {
                                           itemGrid.model.moveRow(kicker.dragSource.itemIndex, item.itemIndex);
                                       }
                                   } else if (kicker.dragSource.GridView.view.model.favoritesModel === itemGrid.model
                                              && !itemGrid.model.isFavorite(kicker.dragSource.favoriteId)) {
                                       var hasPlaceholder = (itemGrid.model.dropPlaceholderIndex !== -1);

                                       itemGrid.model.dropPlaceholderIndex = item.itemIndex;

                                       if (!hasPlaceholder) {
                                           gridView.currentIndex = (item.itemIndex - 1);
                                       }
                                   }
                               } else if (kicker.dragSource.parent !== gridView.contentItem
                                          && kicker.dragSource.GridView.view.model.favoritesModel === itemGrid.model
                                          && !itemGrid.model.isFavorite(kicker.dragSource.favoriteId)) {
                                   var hasPlaceholder = (itemGrid.model.dropPlaceholderIndex !== -1);

                                   itemGrid.model.dropPlaceholderIndex = hasPlaceholder ? itemGrid.model.count - 1 : itemGrid.model.count;

                                   if (!hasPlaceholder) {
                                       gridView.currentIndex = (itemGrid.model.count - 1);
                                   }
                               } else if ("dropPlaceholderIndex" in itemGrid.model) {
                                   itemGrid.model.dropPlaceholderIndex = -1;
                                   gridView.currentIndex = -1;
                               }
                           }


        onExited: {
            dragScrollTimer.stop()
            dragScrollTimer.direction = 0
            if (itemGrid.model && "dropPlaceholderIndex" in itemGrid.model) {
                itemGrid.model.dropPlaceholderIndex = -1;
                gridView.currentIndex = -1;
            }
        }

        onDropped: {
            if (itemGrid.dropEnabled && itemGrid.model && kicker.dragSource && kicker.dragSource.parent !== gridView.contentItem && kicker.dragSource.GridView.view && kicker.dragSource.GridView.view.model.favoritesModel === itemGrid.model) {
                itemGrid.model.addFavorite(kicker.dragSource.favoriteId, itemGrid.model.dropPlaceholderIndex);
                gridView.currentIndex = -1;
            }
        }

        Timer {
            id: resetAnimationDurationTimer

            interval: 120
            repeat: false

            onTriggered: {
                gridView.animationDuration = interval - 20;
            }
        }

        Timer {
            id: dragScrollTimer
            interval: 16
            repeat: true
            property int direction: 0
            onTriggered: {
                var maxY = Math.max(0, gridView.contentHeight - gridView.height)
                if (direction === -1) gridView.contentY = Math.max(0, gridView.contentY - 8)
                else if (direction === 1) gridView.contentY = Math.min(maxY, gridView.contentY + 8)
            }
        }

        Component{
            id: aItemGridDelegate2
            ItemGridDelegateColumns {
                showLabel: showLabels
                labels2lines: itemGrid.labels2lines
                itemColumns: itemGrid.itemColumns
                iconSize: itemGrid.iconSize
            }
        }
        Component{
            id: aItemGridDelegate
            ItemGridDelegate {
                showLabel: itemGrid.showLabels
                labels2lines: itemGrid.labels2lines
                itemColumns: itemGrid.itemColumns
                iconSize: itemGrid.iconSize
            }
        }

        PlasmaComponents.ScrollView {
            id: scrollArea

            //anchors.fill: parent
            width: itemGrid.width
            height: itemGrid.height


            focus: true

            PlasmaComponents.ScrollBar.horizontal.policy: itemGrid.horizontalScrollBarPolicy
            PlasmaComponents.ScrollBar.vertical: MenuScrollBar {
                id: gridBar
                parent: scrollArea
                x: scrollArea.mirrored ? 0 : scrollArea.width - width
                y: scrollArea.topPadding
                height: scrollArea.availableHeight
                policy: itemGrid.verticalScrollBarPolicy
                edgeHovered: itemGrid.edgeHovered
                leftPadding: itemGrid.categoryTiles ? 6 : 3
                rightPadding: leftPadding
                onPressedChanged: if (pressed) verticalSlide.stop()
            }
            // Avoid changing the number of columns as the scrollbar appears.
            readonly property real reservedWidth: itemGrid.verticalScrollBarPolicy === PlasmaComponents.ScrollBar.AlwaysOff
                ? 0 : gridBar.width
            readonly property int tileGutter: Math.max(0, Math.floor(
                (width - itemGrid.visibleCells * itemGrid.cellWidth) / 2))
            leftPadding: itemGrid.categoryTiles ? tileGutter : mirrored ? reservedWidth : 0
            rightPadding: itemGrid.categoryTiles ? tileGutter : mirrored ? 0 : reservedWidth

            GridView {
                id: gridView
                flow: itemGrid.horizontalRow ? GridView.FlowTopToBottom : GridView.FlowLeftToRight
                // Allow the last, partially filled page of pinned icons to start at the top.
                bottomMargin: itemGrid.homeTiles
                    ? Math.max(0, rootItem.pinnedTotalPages * height - contentHeight) : 0
                snapMode: itemGrid.horizontalRow ? GridView.SnapToRow : GridView.NoSnap
                clip: itemGrid.horizontalRow

                width: itemGrid.categoryTiles ? scrollArea.availableWidth : itemGrid.width
                height: itemGrid.height

                signal itemContainsMouseChanged(bool containsMouse)

                property int iconSize: Kirigami.Units.iconSizes.huge

                property bool animating: false
                property int animationDuration: itemGrid.dropEnabled ? resetAnimationDurationTimer.interval : 0

                focus: true

                currentIndex: -1

                move: Transition {
                    enabled: itemGrid.dropEnabled

                    SequentialAnimation {
                        PropertyAction { target: gridView; property: "animating"; value: true }

                        NumberAnimation {
                            duration: gridView.animationDuration
                            properties: "x, y"
                            easing.type: Easing.OutQuad
                        }

                        PropertyAction { target: gridView; property: "animating"; value: false }
                    }
                }

                moveDisplaced: Transition {
                    enabled: itemGrid.dropEnabled

                    SequentialAnimation {
                        PropertyAction { target: gridView; property: "animating"; value: true }

                        NumberAnimation {
                            duration: gridView.animationDuration
                            properties: "x, y"
                            easing.type: Easing.OutQuad
                        }

                        PropertyAction { target: gridView; property: "animating"; value: false }
                    }
                }

                keyNavigationWraps: false
                boundsBehavior: Flickable.StopAtBounds

                model: AppSortModel {
                    id: displayModel
                    delegate: itemGrid.itemColumns === 1 ? aItemGridDelegate : aItemGridDelegate2
                }
                highlight: Item {
                    Rectangle {
                        anchors.fill: parent
                        anchors.leftMargin: itemGrid.homeTiles || itemGrid.horizontalRow || itemGrid.categoryTiles ? 4 : 0
                        anchors.rightMargin: anchors.leftMargin
                        anchors.bottomMargin: itemGrid.homeTiles ? 8 : 0
                        radius: itemGrid.homeTiles ? 8 : 6
                        color: itemGrid.homeTiles || itemGrid.horizontalRow || itemGrid.categoryTiles
                            ? (itemGrid.pointerSelection ? root.appHover : root.appFocus)
                            : Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g,
                                      Kirigami.Theme.highlightColor.b, 0.18)
                        border.width: (itemGrid.homeTiles || itemGrid.horizontalRow || itemGrid.categoryTiles) && !itemGrid.pointerSelection ? 2 : 0
                        border.color: itemGrid.homeTiles || itemGrid.horizontalRow || itemGrid.categoryTiles ? root.focusRing : "transparent"
                    }
                }
                Keys.onPressed: event => {
                    itemGrid.pointerSelection = false;
                    event.accepted = false;
                }

                highlightFollowsCurrentItem: true
                highlightMoveDuration: itemGrid.horizontalRow && !itemGrid.pointerSelection
                    ? Math.min(120, Kirigami.Units.shortDuration) : 0

                onCurrentIndexChanged: {
                    if (currentIndex !== -1) {
                        hoverArea.hoverEnabled = itemGrid.horizontalRow || itemGrid.categoryTiles
                        focus = true;
                    }
                }

                onDraggingChanged: if (dragging) verticalSlide.stop()
                onCountChanged: {
                    verticalSlide.stop();
                    animationDuration = 0;
                    resetAnimationDurationTimer.start();
                }

                onModelChanged: {
                    verticalSlide.stop();
                    currentIndex = -1;
                }

                Keys.onLeftPressed: event => {
                                        if (itemGrid.horizontalRow && count) {
                                            if (rowSlide.running) rowSlide.complete();
                                            itemGrid.pointerSelection = false;
                                            currentIndex = currentIndex < 0 ? itemGrid.firstCell : Math.max(0, currentIndex - 1);
                                            event.accepted = true;
                                            return;
                                        }
                                        if (itemGrid.currentCol() !== 0) {
                                            event.accepted = true;
                                            moveCurrentIndexLeft();
                                        } else {
                                            itemGrid.keyNavLeft();
                                        }
                                    }

                Keys.onRightPressed: event => {
                                        if (itemGrid.horizontalRow && count) {
                                            if (rowSlide.running) rowSlide.complete();
                                            itemGrid.pointerSelection = false;
                                            currentIndex = currentIndex < 0 ? itemGrid.firstCell : Math.min(count - 1, currentIndex + 1);
                                            event.accepted = true;
                                            return;
                                        }
                                        var columns = itemGrid.visibleCells;
                                        if (itemGrid.currentCol() !== columns - 1 && currentIndex !== count -1) {
                                            event.accepted = true;
                                            moveCurrentIndexRight();
                                        } else {
                                            itemGrid.keyNavRight();
                                        }
                                    }

                Keys.onUpPressed: event => {
                    if (bypassArrowNav) {
                        keyNavUp()
                        event.accepted = true
                    } else if (currentRow() !== 0) {
                        moveCurrentIndexUp()
                        event.accepted = true
                    } else {
                        keyNavUp()
                    }
                }

                Keys.onDownPressed: event => {
                    if (bypassArrowNav) {
                        keyNavDown()
                        event.accepted = true
                    } else if (currentRow() < lastRow()) {
                        var columns = itemGrid.visibleCells
                        var newIndex = currentIndex + columns
                        currentIndex = Math.min(newIndex, count - 1)
                        positionViewAtIndex(currentIndex, GridView.Contain)
                        event.accepted = true
                    } else {
                        keyNavDown()
                    }
                }

                onItemContainsMouseChanged: containsMouse => {
                                                if (!containsMouse) {
                                                    if (!actionMenu.opened) {
                                                        gridView.currentIndex = -1;
                                                    }

                                                    hoverArea.pressX = -1;
                                                    hoverArea.pressY = -1;
                                                    hoverArea.lastX = -1;
                                                    hoverArea.lastY = -1;
                                                    hoverArea.pressedItem = null;
                                                    hoverArea.hoverEnabled = true;
                                                }
                                            }
            }
        }

        MouseArea {
            id: hoverArea
            onExited: {
                if ((itemGrid.horizontalRow || itemGrid.categoryTiles) && !pressed && itemGrid.pointerSelection && !actionMenu.opened) {
                    gridView.currentIndex = -1;
                    lastX = lastY = -1;
                }
            }
            cursorShape: gridView.currentIndex !== -1 ? Qt.PointingHandCursor : Qt.ArrowCursor

            //anchors.fill: parent
            width: itemGrid.categoryTiles ? itemGrid.width - scrollArea.reservedWidth
                : itemGrid.width - (itemGrid.homeTiles || itemGrid.horizontalRow ? 0 : Kirigami.Units.gridUnit)
            onWheel: event => itemGrid.scrollVerticalWheel(event)
            height: itemGrid.height

            property int pressX: -1
            property int pressY: -1
            property int lastX: -1
            property int lastY: -1
            property Item pressedItem: null
            property bool alignAfterPress: false

            onPressedChanged: {
                if (!pressed && alignAfterPress) {
                    alignAfterPress = false;
                    if (itemGrid.horizontalRow) itemGrid.slideToCell(itemGrid.firstCell, 85);
                }
            }

            acceptedButtons: Qt.LeftButton | Qt.RightButton

            hoverEnabled: true

            function updatePositionProperties(x, y, force = false) {
                // Prevent hover event synthesis in QQuickWindow interfering
                // with keyboard navigation by ignoring repeated events with
                // identical coordinates. As the work done here would be re-
                // dundant in any case, these are safe to ignore.
                if (!force && lastX === x && lastY === y) {
                    return;
                }

                lastX = x;
                lastY = y;

                itemGrid.pointerSelection = true;
                var cPos = mapToItem(gridView.contentItem, x, y);
                var item = gridView.itemAt(cPos.x, cPos.y);

                if (!item) {
                    gridView.currentIndex = -1;
                    pressedItem = null;
                } else {
                    itemGrid.focus = (item.itemIndex !== -1)
                    itemGrid.forceActiveFocus() //<>
                    gridView.currentIndex = item.itemIndex;
                }

                return item;
            }

            onPressed: mouse => {
                           mouse.accepted = true;

                           // A click belongs to the icon under the pointer at press time.
                           verticalSlide.stop();
                           if (rowSlide.running) {
                               rowSlide.stop();
                               alignAfterPress = true;
                           }
                           // A sort or keyboard selection may have changed the cell under a stationary mouse.
                           updatePositionProperties(mouse.x, mouse.y, true);

                           pressX = mouse.x;
                           pressY = mouse.y;

                           if (mouse.button === Qt.RightButton) {
                               if (gridView.currentItem) {
                                   if (gridView.currentItem.hasActionList) {
                                       var mapped = mapToItem(gridView.currentItem, mouse.x, mouse.y);
                                       gridView.currentItem.openActionMenu(mapped.x, mapped.y);
                                   }
                               } else {
                                   var mapped = mapToItem(rootItem, mouse.x, mouse.y);
                                   contextMenu.open(mapped.x, mapped.y);
                               }
                           } else {
                               var ci = gridView.currentItem;
                               if (ci && ("folderEditZoneHovered" in ci) && ci.folderEditZoneHovered) {
                                   itemGrid._folderEditPressed = true;
                                   pressedItem = null;
                               } else {
                                   itemGrid._folderEditPressed = false;
                                   pressedItem = ci;
                               }
                           }
                       }

            onReleased: mouse => {
                            mouse.accepted = true;
                            updatePositionProperties(mouse.x, mouse.y);

                            if (itemGrid._folderEditPressed) {
                                itemGrid._folderEditPressed = false;
                                if (!dragHelper.dragging) {
                                    var editCI = gridView.currentItem;
                                    if (editCI && ("isFolderItem" in editCI) && editCI.isFolderItem) {
                                        itemGrid.folderEditRequested(editCI.itemIndex);
                                    }
                                }
                                pressX = pressY = -1;
                                pressedItem = null;
                                return;
                            }

                            if (!dragHelper.dragging) {
                                if (pressedItem) {
                                    itemGrid.activateItem(pressedItem);
                                } else if (mouse.button === Qt.LeftButton) {
                                    root.toggle();
                                }
                            }

                            pressX = pressY = -1;
                            pressedItem = null;
                        }

            onPositionChanged: mouse => {
                                   if (rowSlide.running || verticalSlide.running) return;
                                   var item = pressedItem? pressedItem : updatePositionProperties(mouse.x, mouse.y);

                                   if (gridView.currentIndex !== -1) {
                                       if (itemGrid.dragEnabled && pressX !== -1 && dragHelper.isDrag(pressX, pressY, mouse.x, mouse.y)) {
                                           if ("pluginName" in item.m) {
                                               dragHelper.startDrag(kicker, item.url, item.icon,
                                                                    "text/x-plasmoidservicename", item.m.pluginName);
                                           } else {
                                               // console.log(kicker, item.url, item.icon);
                                               // dragHelper.startDrag(kicker, item.url, item.icon);
                                               dragHelper.startDrag(kicker,item.url);
                                           }
                                           kicker.dragSource = item;
                                           pressX = -1;
                                           pressY = -1;
                                       }
                                   }
                               }
        }
    }
}
