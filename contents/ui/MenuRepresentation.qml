// NINE contributors modified this file on 2026-12-21. See SOURCES.md.
/***************************************************************************
 *   Copyright (C) 2014 by Weng Xuetian <wengxt@gmail.com>
 *   Copyright (C) 2013-2017 by Eike Hein <hein@kde.org>                   *
 *                                                                         *
 *   This program is free software; you can redistribute it and/or modify  *
 *   it under the terms of the GNU General Public License as published by  *
 *   the Free Software Foundation; either version 2 of the License, or     *
 *   (at your option) any later version.                                   *
 *                                                                         *
 *   This program is distributed in the hope that it will be useful,       *
 *   but WITHOUT ANY WARRANTY; without even the implied warranty of        *
 *   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the         *
 *   GNU General Public License for more details.                          *
 *                                                                         *
 *   You should have received a copy of the GNU General Public License     *
 *   along with this program; if not, write to the                         *
 *   Free Software Foundation, Inc.,                                       *
 *   51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA .        *
 ***************************************************************************/

import QtQuick 2.15
import QtQuick.Layouts 1.15
import QtQuick.Window 2.15
import QtQuick.Controls 2.15
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.kicker 0.1 as Kicker
import org.kde.kquickcontrolsaddons 2.0

import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as Plasma5Support
import "AppOrder.js" as AppOrder
import "code/Calculator.js" as Calculator
import org.kde.kitemmodels 1.0 as KItemModels
import org.kde.coreaddons 1.0 as KCoreAddons
import "." as CustomUI

PlasmaCore.Dialog {
    id: root

    objectName: "popupWindow"
    flags: Qt.WindowStaysOnTopHint
    location: {
        if (Plasmoid.configuration.displayPosition === 1)
            return PlasmaCore.Types.Floating;
        else if (Plasmoid.configuration.displayPosition === 2)
            return PlasmaCore.Types.BottomEdge;
        else
            return Plasmoid.location;
    }
    hideOnWindowDeactivate: true

    // Ensure minimum dimensions to prevent empty dialog error
    width: Math.max(rootItem.width, 300)
    height: Math.max(rootItem.menuHeight, 200)

    property int iconSize: {
        switch (Plasmoid.configuration.appsIconSize) {
        case 0:
            return Kirigami.Units.iconSizes.smallMedium;
        case 1:
            return Kirigami.Units.iconSizes.medium;
        case 2:
            return Kirigami.Units.iconSizes.large;
        case 3:
            return Kirigami.Units.iconSizes.huge;
        default:
            return 64;
        }
    }

    property int docsIconSize: {
        switch (Plasmoid.configuration.docsIconSize) {
        case 0:
            return Kirigami.Units.iconSizes.smallMedium;
        case 1:
            return Kirigami.Units.iconSizes.medium;
        case 2:
            return Kirigami.Units.iconSizes.large;
        case 3:
            return Kirigami.Units.iconSizes.huge;
        default:
            return Kirigami.Units.iconSizes.medium;
        }
    }

    property int cellSizeHeight: iconSize + Kirigami.Units.gridUnit * 2 + (2 * Math.max(highlightItemSvg.margins.top + highlightItemSvg.margins.bottom, highlightItemSvg.margins.left + highlightItemSvg.margins.right))
    property int cellSizeWidth: cellSizeHeight + Kirigami.Units.gridUnit

    // Home view only. Search results and category lists keep their native metrics.
    readonly property int pageInset: 24
    readonly property int homeColumn: 164
    readonly property int pinnedIcon: [homeIcon, 48, 64, 72, 80][Plasmoid.configuration.pinnedIconSize] || homeIcon
    readonly property int pinnedRow: Math.max(104, pinnedIcon + 52)
    readonly property int homeRow: Math.max(104, homeIcon + 52)
    readonly property bool twoLineLabels: Plasmoid.configuration.labels2lines
    readonly property int homeIcon: [48, 64, 72, 80][Plasmoid.configuration.appsIconSize] || 64
    readonly property int stripIconSize: homeIcon - 4
    readonly property int stripCellHeight: stripIconSize + 48
    readonly property int homeIconY: 12
    readonly property int homeHeader: 32
    readonly property int homeGap: 4
    readonly property bool darkMenu: Kirigami.Theme.textColor.r > 0.5
    readonly property color menuInk: darkMenu ? "#f4f5f7" : Kirigami.Theme.textColor
    readonly property color menuSub: darkMenu ? "#bfc5cf" : root.colorWithAlpha(menuInk, 0.78)
    readonly property color appInk: darkMenu ? "#e5e8ed" : Kirigami.Theme.textColor
    readonly property color appHover: darkMenu ? "#2b2e34" : root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.12)
    readonly property color appFocus: darkMenu ? "#233449" : root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.18)
    readonly property color focusRing: darkMenu ? "#80bbff" : Kirigami.Theme.highlightColor
    readonly property int tileLabelHeight: Math.ceil(tileMetrics.height) * (twoLineLabels ? 2 : 1)
    readonly property int tileIconSize: Math.min(iconSize + 2 * Kirigami.Units.largeSpacing,
                                                 cellSizeHeight - tileLabelHeight - 3 * Kirigami.Units.smallSpacing)
    readonly property real sectionLabelSize: Kirigami.Theme.defaultFont.pointSize * 0.92
    readonly property real tileLabelSize: Math.max(8, Kirigami.Theme.defaultFont.pointSize - 1.5)
    readonly property int tileInset: Math.round((cellSizeHeight - tileIconSize - Kirigami.Units.smallSpacing - tileLabelHeight) / 2)
    // Absolute-path raster icons do not have the transparent margin of the icon theme.
    function appIconSide(source, size = homeIcon) {
        const path = String(source || "");
        return /^(?:file:|\/).*\.(png|jpg|webp)$/i.test(path) ? Math.round(size * 0.875) : size;
    }
    readonly property int recentAppsAreaHeight: Plasmoid.configuration.showRecentApps
        ? homeHeader + homeGap + rootItem.recentRows * homeRow : 0

    property bool searching: (searchField.text != "")

    onSearchingChanged: {
        if (searching) {
            view.clearSelection();
        } else {
            kicker.searchRunnerFilter = "all";
        }
    }
    onVisibleChanged: {
        if (visible) {
            var pos = popupPosition(width, height);
            x = pos.x;
            y = pos.y;
            reset();
            rootItem.loadFolders();
            rootItem.loadAllAppsFolders();
            rootItem.loadLaunchCounts();
            if (rootItem.hasAllApps && Plasmoid.configuration.allAppsViewMode >= 2) {
                ensureCategoryModel();
            }
        } else {
            searchField.clear();
            kicker.searchRunnerFilter = "all";
        }
    }

    onHeightChanged: {
        if (visible) {
            var pos = popupPosition(width, height);
            x = pos.x;
            y = pos.y;
        }
    }

    onWidthChanged: {
        if (visible) {
            var pos = popupPosition(width, height);
            x = pos.x;
            y = pos.y;
        }
    }

    function toggle() {
        root.visible = !root.visible;
    }

    function reset() {
        searchDebounce.stop();
        searchField.text = "";
        searchField.focus = true;
        categoryBar.selected = null;
        categoryBar.moveTo(0);
        view.currentIndex = rootItem.startPage;
        globalFavoritesGrid.currentIndex = -1;
        recentAppsListView.currentIndex = -1;
        recentAppsListView.positionViewAtBeginning();
        documentsGrid.currentIndex = -1;
        allAppsGrid.currentIndex = -1;
        rootItem.pinnedCurrentPage = 0;
        homeViewport.contentY = 0;
        kicker.searchRunnerFilter = "all";
        folderContentPopup.visible = false;
        createFolderOverlay.visible = false;
        folderRenameOverlay.visible = false;
        allAppsFolderPopup.visible = false;
        createAllAppsFolderOverlay.visible = false;
    }

    function popupPosition(width, height) {
        var screenAvail = kicker.availableScreenRect;
        var screenGeom = kicker.screenGeometry;
        var screen = Qt.rect(screenAvail.x + screenGeom.x, screenAvail.y + screenGeom.y, screenAvail.width, screenAvail.height);

        var offset = Kirigami.Units.smallSpacing;

        // Fall back to bottom-left of screen area when the applet is on the desktop or floating.
        var x = screen.x + offset;
        var y = screen.y + screen.height - height - offset;
        var appletTopLeft;
        var horizMidPoint;
        var vertMidPoint;

        if (Plasmoid.configuration.displayPosition === 3) {
            appletTopLeft = parent.mapToGlobal(0, 0);
            x = Math.max(screen.x, Math.min(appletTopLeft.x, screen.x + screen.width - width));
            y = screen.y + screen.height - height - offset - panelSvg.margins.top;
        } else if (Plasmoid.configuration.displayPosition === 1) {
            horizMidPoint = screen.x + (screen.width / 2);
            vertMidPoint = screen.y + (screen.height / 2);
            x = horizMidPoint - width / 2;
            y = vertMidPoint - height / 2;
        } else if (Plasmoid.configuration.displayPosition === 2) {
            horizMidPoint = screen.x + (screen.width / 2);
            vertMidPoint = screen.y + (screen.height / 2);
            x = horizMidPoint - width / 2;
            // The available screen already ends at the panel's upper edge.
            y = screen.y + screen.height - height;
        } else if (Plasmoid.location === PlasmaCore.Types.BottomEdge) {
            horizMidPoint = screen.x + (screen.width / 2);
            appletTopLeft = parent.mapToGlobal(0, 0);
            x = (appletTopLeft.x < horizMidPoint) ? screen.x + offset : (screen.x + screen.width) - width - offset;
            y = screen.y + screen.height - height - offset - panelSvg.margins.top;
        } else if (Plasmoid.location === PlasmaCore.Types.TopEdge) {
            horizMidPoint = screen.x + (screen.width / 2);
            var appletBottomLeft = parent.mapToGlobal(0, parent.height);
            x = (appletBottomLeft.x < horizMidPoint) ? screen.x + offset : (screen.x + screen.width) - width - offset;
            y = screen.y + panelSvg.margins.bottom + offset;
        } else if (Plasmoid.location === PlasmaCore.Types.LeftEdge) {
            vertMidPoint = screen.y + (screen.height / 2);
            appletTopLeft = parent.mapToGlobal(0, 0);
            x = screen.x + offset;
            y = (appletTopLeft.y < vertMidPoint) ? screen.y + offset : screen.y + screen.height - height - offset;
        } else if (Plasmoid.location === PlasmaCore.Types.RightEdge) {
            vertMidPoint = screen.y + (screen.height / 2);
            appletTopLeft = parent.mapToGlobal(0, 0);
            x = screen.x + screen.width - width - offset;
            y = (appletTopLeft.y < vertMidPoint) ? screen.y + offset : screen.y + screen.height - height - offset;
        }
        return Qt.point(Math.max(screen.x, Math.min(x, screen.x + screen.width - width)),
                        Math.max(screen.y, Math.min(y, screen.y + screen.height - height)));
    }

    function colorWithAlpha(color: color, alpha: real): color {
        return Qt.rgba(color.r, color.g, color.b, alpha);
    }

    mainItem: FocusScope {
        id: rootItem
        // Plasma supplies the translucent surface, its blur and the only outer frame.
        readonly property int widthComputed: columns * Math.min(root.homeColumn, Math.floor(usableWidth / columns))
        // Leave room for Plasma's frame. Never overwrite the preferences on a smaller display.
        readonly property bool pinsShown: Plasmoid.configuration.showPinned
        readonly property bool manualPins: Plasmoid.configuration.pinnedSortMode === 0
        readonly property bool hasHome: pinsShown || Plasmoid.configuration.showRecentApps
            || Plasmoid.configuration.showRecentDocs || Plasmoid.configuration.showWeather
        // Always leave a usable page, even if every section has been disabled.
        readonly property bool hasAllApps: !hasHome || Plasmoid.configuration.showAllApps
        readonly property bool canSwitchPage: hasHome && hasAllApps
        readonly property int startPage: !hasHome || (hasAllApps && Plasmoid.configuration.startView === 1) ? 1 : 0
        readonly property int frameAllowance: 16
        readonly property int usableWidth: Math.max(1, (kicker.availableScreenRect.width || 1280)
            - 2 * root.pageInset - frameAllowance)
        readonly property int columns: Math.max(1, Math.min(Plasmoid.configuration.numberColumns,
            Math.floor(usableWidth / 120)))
        readonly property bool hasCategories: hasAllApps && Plasmoid.configuration.allAppsViewMode >= 2
        readonly property int navSpace: canSwitchPage || hasCategories ? root.homeHeader + 4 : 0
        readonly property int bottomArea: navSpace + 12 + footer.height
        readonly property int pageLimit: Math.max(1, (kicker.availableScreenRect.height || 1000)
            - frameAllowance - view.y - bottomArea)
        readonly property int folderHeight: pinsShown && pinnedFoldersData.length
            ? Math.ceil(pinnedFoldersData.length / columns) * root.cellSizeHeight + root.homeGap : 0
        readonly property int fixedHomeHeight: (pinsShown ? root.homeHeader + root.homeGap + folderHeight : 0)
            + (Plasmoid.configuration.showWeather ? weatherCard.height + (pinsShown ? root.homeGap : 0) : 0)
        readonly property int paginationHeight: Kirigami.Units.gridUnit + root.homeGap
        readonly property int recentHeaderHeight: Plasmoid.configuration.showRecentApps ? root.homeHeader + root.homeGap : 0
        readonly property int docsHeaderHeight: butttonActionAllApps.implicitHeight + Kirigami.Units.largeSpacing * 2
        readonly property int docsCellHeight: root.docsIconSize + Kirigami.Units.largeSpacing * 2
        readonly property int recentGap: (pinsShown || Plasmoid.configuration.showWeather)
            && (Plasmoid.configuration.showRecentApps || Plasmoid.configuration.showRecentDocs) ? root.homeGap : 0
        readonly property int minimumRecent: recentHeaderHeight + (Plasmoid.configuration.showRecentApps ? root.homeRow : 0)

        // Reserve one row for each enabled section before allocating extra rows.
        readonly property int pinnedVisibleRows: {
            const total = Math.ceil(globalFavoritesGrid.count / columns);
            const wanted = Math.min(Plasmoid.configuration.numberRows, total);
            let budget = pageLimit - fixedHomeHeight - recentGap - minimumRecent
                - (Plasmoid.configuration.showRecentDocs ? docsHeaderHeight + docsCellHeight : 0);
            if (total > wanted || total * root.pinnedRow > budget) budget -= paginationHeight;
            return Math.max(1, Math.min(wanted, Math.floor(budget / root.pinnedRow)));
        }
        readonly property int topSectionsHeight: fixedHomeHeight + globalFavoritesGrid.height
            + (pinnedTotalPages > 1 ? paginationHeight : 0)
        readonly property int recentBudget: pageLimit - topSectionsHeight - recentGap
        readonly property int docsRows: Plasmoid.configuration.showRecentDocs
            ? Math.max(1, Math.min(3, Math.floor((recentBudget - minimumRecent - docsHeaderHeight) / docsCellHeight))) : 0
        readonly property int docsHeight: docsRows ? docsHeaderHeight + docsRows * docsCellHeight : 0
        readonly property int recentRows: Math.max(1, Math.min(3,
            Math.floor((recentBudget - docsHeight - recentHeaderHeight) / root.homeRow)))
        readonly property int minimumPageHeight: root.homeHeader + Math.max(
            root.cellSizeHeight + Kirigami.Units.largeSpacing * 2,
            root.stripCellHeight + 32 + Kirigami.Units.smallSpacing + 8 + 20)
        readonly property int naturalHomeHeight: topSectionsHeight + docsContainer.height + recentGap
        readonly property int pageHeight: Math.min(pageLimit, Math.max(minimumPageHeight,
            hasHome ? naturalHomeHeight : root.homeHeader + 5 * root.homeRow))

        property int pinnedCurrentPage: 0
        readonly property int pinnedItemsPerPage: columns * pinnedVisibleRows
        property bool ctrlHeld: false
        readonly property int pinnedTotalPages: pinsShown ? Math.max(1, Math.ceil(globalFavoritesGrid.count / pinnedItemsPerPage)) : 1

        function positionPins() {
            if (globalFavoritesGrid.count)
                globalFavoritesGrid.positionAtIndex(pinnedCurrentPage * pinnedItemsPerPage);
        }
        onPinnedCurrentPageChanged: positionPins()
        onPinnedItemsPerPageChanged: Qt.callLater(positionPins)

        onPinnedTotalPagesChanged: {
            if (pinnedCurrentPage >= pinnedTotalPages) {
                pinnedCurrentPage = Math.max(0, pinnedTotalPages - 1);
            }
        }

        width: widthComputed + 2 * root.pageInset
        readonly property int menuHeight: view.y + pageHeight + bottomArea
        height: menuHeight

        Layout.minimumWidth: width
        Layout.maximumWidth: width
        Layout.minimumHeight: menuHeight
        Layout.maximumHeight: menuHeight

        focus: true
        onFocusChanged: searchField.focus = true

        // Sorting is a view over the original KDE favorites. Never rewrite their manual order.
        KItemModels.KSortFilterProxyModel {
            id: sortedPins
            sourceModel: rootItem.manualPins ? null : globalFavorites
            sortRoleName: "display"
            sortOrder: Plasmoid.configuration.pinnedSortMode === 2 ? Qt.DescendingOrder : Qt.AscendingOrder
            readonly property var favoritesModel: sourceModel
            function trigger(row, actionId, argument) {
                const source = mapToSource(index(row, 0));
                return source.valid && sourceModel && sourceModel.trigger(source.row, actionId, argument);
            }
        }

        KCoreAddons.KUser { id: menuUser }

        property int greetingHour: new Date().getHours()
        readonly property string timeGreeting: {
            const h = greetingHour;
            if (h < 6) return i18n("Good night");
            if (h < 12) return i18n("Good morning");
            if (h < 18) return i18n("Good afternoon");
            return i18n("Good evening");
        }

        readonly property string greetingText: {
            const first = menuUser.fullName.trim().split(/\s+/)[0] || menuUser.loginName;
            return first ? timeGreeting + ", " + first : timeGreeting;
        }

        // The popup is reused. Refresh on every open and across time changes while open.
        Timer {
            running: root.visible
            triggeredOnStart: true
            repeat: true
            interval: 30000
            onTriggered: rootItem.greetingHour = new Date().getHours()
        }

        // ── Pinned Folders ──────────────────────────────────────────────────
        property var pinnedFoldersData: []

        function loadFolders() {
            var raw = Plasmoid.configuration.pinnedFolders;
            if (!raw || raw.length === 0) { pinnedFoldersData = []; return; }
            try { pinnedFoldersData = JSON.parse(raw); } catch(e) { pinnedFoldersData = []; }
        }

        function saveFolders() {
            Plasmoid.configuration.pinnedFolders = JSON.stringify(pinnedFoldersData);
        }

        // ── All Apps Folders ────────────────────────────────────────────────
        property var allAppsFoldersData: []

        function loadAllAppsFolders() {
            var raw = Plasmoid.configuration.allAppsFolders;
            if (!raw || raw.length === 0) { allAppsFoldersData = []; return; }
            try { allAppsFoldersData = JSON.parse(raw); } catch(e) { allAppsFoldersData = []; }
        }

        function saveAllAppsFolders() {
            Plasmoid.configuration.allAppsFolders = JSON.stringify(allAppsFoldersData);
        }

        function launchFolderApp(desktopId) {
            var favList = globalFavorites.favorites;
            for (var i = 0; i < favList.length; i++) {
                if (favList[i] === desktopId) {
                    rootItem.recordLaunch(desktopId);
                    globalFavorites.trigger(i, "", null);
                    root.toggle();
                    return;
                }
            }
        }

        function displayNameForId(id) {
            if (id.startsWith("preferred://")) {
                var s = id.slice(12);
                return s.charAt(0).toUpperCase() + s.slice(1);
            }
            var base = id.replace(/\.desktop$/, "");
            var name = base.split(".").pop();
            return name.split("-").map(function(w) {
                return w.length > 0 ? w.charAt(0).toUpperCase() + w.slice(1) : "";
            }).join(" ");
        }

        function iconForId(id) {
            return id.startsWith("preferred://") ? "emblem-default" : id.replace(/\.desktop$/, "");
        }

        property bool _needsComboRebuild: false

        onAllAppsFoldersDataChanged: {
            if (rootItem.flatAppsModel) {
                if (folderAppPickerPopup.visible) {
                    _needsComboRebuild = true
                } else {
                    buildAllAppsCombo()
                }
            }
        }

        function openFolderAppPicker(folderIdx, px, py) {
            folderAppPickerPopup.openForFolder(folderIdx, px, py)
        }

        // ── All Apps combo model helpers ─────────────────────────────────────
        // Kicker role IDs (from plasma-workspace/applets/kicker/actionlist.h)
        readonly property int kickerDisplayRole:     Qt.DisplayRole          // 0
        readonly property int kickerDecorationRole:  Qt.DecorationRole       // 1
        readonly property int kickerDescriptionRole: Qt.UserRole + 1         // 257
        readonly property int kickerFavoriteIdRole:  Qt.UserRole + 3         // 259
        readonly property int kickerNewRole: Qt.UserRole + 16
        readonly property int kickerUrlRole:         Qt.UserRole + 10        // 266

        function lookupAppInfo(favId) {
            for (var i = 0; i < rootItem.flatAppsModel.rowCount(); i++) {
                var midx = rootItem.flatAppsModel.index(i, 0);
                if (rootItem.flatAppsModel.data(midx, kickerFavoriteIdRole) === favId) {
                    return {
                        name:        rootItem.flatAppsModel.data(midx, kickerDisplayRole)    || displayNameForId(favId),
                        decoration:  rootItem.flatAppsModel.data(midx, kickerDecorationRole) || iconForId(favId),
                        description: rootItem.flatAppsModel.data(midx, kickerDescriptionRole) || "",
                        url: String(rootItem.flatAppsModel.data(midx, kickerUrlRole) || "")
                    };
                }
            }
            return { name: displayNameForId(favId), decoration: iconForId(favId), description: "", url: "" };
        }

        function buildAllAppsCombo() {
            allAppsComboModel.clear();
            if (!rootItem.flatAppsModel) return;

            var displayRole    = kickerDisplayRole;
            var decorationRole = kickerDecorationRole;
            var favoriteIdRole = kickerFavoriteIdRole;
            var descRole       = kickerDescriptionRole;
            var urlRole        = kickerUrlRole;
            var sortMode       = Plasmoid.configuration.allAppsSortMode;

            // Build set of foldered app IDs
            var folderedIds = {};
            for (var fi = 0; fi < allAppsFoldersData.length; fi++) {
                var fd0 = allAppsFoldersData[fi];
                if (fd0.items) {
                    for (var ai0 = 0; ai0 < fd0.items.length; ai0++) folderedIds[fd0.items[ai0]] = fi;
                }
            }

            // Non-foldered apps retain their original row for launch and context actions.
            var appRows = [];
            for (var i = 0; i < rootItem.flatAppsModel.rowCount(); i++) {
                var midx = rootItem.flatAppsModel.index(i, 0);
                var favId = favoriteIdRole !== undefined ? (rootItem.flatAppsModel.data(midx, favoriteIdRole) || "") : "";
                if (favId !== "" && folderedIds[favId] !== undefined) continue;
                appRows.push({
                    itemType:    "app",
                    isNewlyInstalled: !!rootItem.flatAppsModel.data(midx, kickerNewRole),
                    display:     rootItem.flatAppsModel.data(midx, displayRole)    || "",
                    decoration:  rootItem.flatAppsModel.data(midx, decorationRole) || "",
                    favoriteId:  favId,
                    description: descRole !== undefined ? (rootItem.flatAppsModel.data(midx, descRole) || "") : "",
                    // ListModel roles must keep the same type when a folder comes first.
                    url:         String(rootItem.flatAppsModel.data(midx, urlRole) || ""),
                    disabled: false, hasActionList: false,
                    sourceRow: i, folderIdx: -1, indented: false, expanded: false
                });
            }

            // Folder entries
            var folderRows = [];
            for (var fi2 = 0; fi2 < allAppsFoldersData.length; fi2++) {
                var fd2 = allAppsFoldersData[fi2];
                folderRows.push({
                    itemType:    "folder",
                    createdAt:   fd2.createdAt || 0,
                    display:     fd2.name,
                    decoration:  "folder",
                    favoriteId:  "",
                    description: i18np("%1 app", "%1 apps", fd2.items ? fd2.items.length : 0),
                    url: "",
                    disabled: false, hasActionList: true,
                    sourceRow: -1, folderIdx: fi2, indented: false, expanded: false
                });
            }

            const combined = folderRows.concat(appRows);
            const dates = shortcutDates.dates;
            combined.sort((a, b) => AppOrder.compare(a, b, sortMode, dates));
            for (var ci = 0; ci < combined.length; ci++) allAppsComboModel.append(combined[ci]);
        }

        function toggleFolderExpand(folderComboIdx) {
            if (folderComboIdx < 0 || folderComboIdx >= allAppsComboModel.count) return;
            var entry = allAppsComboModel.get(folderComboIdx);
            if (entry.itemType !== "folder") return;
            var fi = entry.folderIdx;
            if (fi < 0 || fi >= allAppsFoldersData.length) return;
            var folder = allAppsFoldersData[fi];

            if (!entry.expanded) {
                allAppsComboModel.set(folderComboIdx, { expanded: true });
                var items = folder.items || [];
                for (var i = 0; i < items.length; i++) {
                    var info = lookupAppInfo(items[i]);
                    allAppsComboModel.insert(folderComboIdx + 1 + i, {
                        itemType:    "app",
                        display:     info.name,
                        decoration:  info.decoration,
                        favoriteId:  items[i],
                        description: info.description,
                        url: info.url,
                        disabled: false, hasActionList: false,
                        sourceRow: -1, folderIdx: fi, indented: true, expanded: false
                    });
                }
            } else {
                allAppsComboModel.set(folderComboIdx, { expanded: false });
                while (folderComboIdx + 1 < allAppsComboModel.count) {
                    var next = allAppsComboModel.get(folderComboIdx + 1);
                    if (next.indented && next.folderIdx === fi) allAppsComboModel.remove(folderComboIdx + 1);
                    else break;
                }
            }
        }

        // ── Launch Frequency Tracking ───────────────────────────────────────
        property var launchCounts: ({})

        function loadLaunchCounts() {
            var raw = Plasmoid.configuration.appLaunchCounts;
            if (!raw || raw.length === 0) { launchCounts = ({}); return; }
            try { launchCounts = JSON.parse(raw); } catch(e) { launchCounts = ({}); }
        }

        function saveLaunchCounts() {
            Plasmoid.configuration.appLaunchCounts = JSON.stringify(launchCounts);
        }

        // Returns the current workflow bucket key: "day-slot"
        // day: 0=Sun…6=Sat, slot: 0=night(0-5h), 1=morning(6-11h), 2=afternoon(12-17h), 3=evening(18-23h)
        function currentBucket() {
            var now = new Date();
            var day = now.getDay();
            var h = now.getHours();
            var slot = h < 6 ? 0 : h < 12 ? 1 : h < 18 ? 2 : 3;
            return day + "-" + slot;
        }

        // Returns a 0-10 score for how strongly an app matches the current time/day slot
        function workflowScore(appId) {
            if (!appId) return 0;
            var entry = launchCounts[appId];
            if (!entry || typeof entry !== "object") return 0;
            var bucket = currentBucket();
            var bucketCount = (entry.buckets && entry.buckets[bucket]) || 0;
            var total = entry.total || 1;
            return Math.round((bucketCount / total) * 10);
        }

        function recordLaunch(appId) {
            if (!appId || appId === "") return;
            var updated = JSON.parse(JSON.stringify(launchCounts));
            var bucket = currentBucket();
            var prev = updated[appId];
            // Migrate legacy plain-number entries to the new schema
            var prevTotal = (typeof prev === "number") ? prev : (prev && prev.total ? prev.total : 0);
            var prevBuckets = (prev && typeof prev === "object" && prev.buckets) ? prev.buckets : {};
            prevBuckets[bucket] = (prevBuckets[bucket] || 0) + 1;
            updated[appId] = { total: prevTotal + 1, buckets: prevBuckets };
            launchCounts = updated;
            saveLaunchCounts();
        }

        // ── Smart Context ────────────────────────────────────────────────────
        property string contextLabel: {
            var counts = rootItem.launchCounts;
            // Check for workflow pattern: any app with bucket score >= 6
            var hasWorkflow = false;
            for (var id in counts) {
                if (rootItem.workflowScore(id) >= 6) { hasWorkflow = true; break; }
            }
            if (hasWorkflow) {
                var now = new Date();
                var days = [i18n("Sunday"), i18n("Monday"), i18n("Tuesday"),
                            i18n("Wednesday"), i18n("Thursday"), i18n("Friday"), i18n("Saturday")];
                var h = now.getHours();
                var dayName = days[now.getDay()];
                if (h < 6)  return i18n("%1 night session", dayName);
                if (h < 12) return i18n("%1 morning picks", dayName);
                if (h < 18) return i18n("%1 afternoon picks", dayName);
                return i18n("%1 evening picks", dayName);
            }
            // Frequency-based fallback
            var topCount = 0;
            for (var aid in counts) {
                var entry = counts[aid];
                var t = (entry && typeof entry === "object") ? (entry.total || 0) : (entry || 0);
                if (t > topCount) topCount = t;
            }
            if (topCount >= 10) return i18n("Your top picks");
            if (topCount >= 5)  return i18n("Frequently used");
            // Time-of-day fallback
            var hour = new Date().getHours();
            if (hour >= 5  && hour < 9)  return i18n("Your morning session");
            if (hour >= 9  && hour < 12) return i18n("Good morning apps");
            if (hour >= 12 && hour < 14) return i18n("Midday picks");
            if (hour >= 14 && hour < 18) return i18n("Afternoon session");
            if (hour >= 18 && hour < 21) return i18n("Evening apps");
            return i18n("Late night");
        }

        // ── Command Palette ──────────────────────────────────────────────────
        readonly property var paletteCommands: ([
            { name: "lock",       icon: "system-lock-screen",  desc: i18n("Lock the screen"),       session: "lock" },
            { name: "sleep",      icon: "system-suspend",      desc: i18n("Suspend to RAM"),         session: "sleep" },
            { name: "reboot",     icon: "system-reboot",       desc: i18n("Restart the computer"),   session: "reboot" },
            { name: "shutdown",   icon: "system-shutdown",     desc: i18n("Shut down the computer"), session: "shutdown" },
            { name: "screenshot", icon: "spectacle",           desc: i18n("Take a screenshot"),      cmd: "spectacle --gui" },
            { name: "settings",   icon: "preferences-system",  desc: i18n("Open System Settings"),   cmd: "systemsettings" },
            { name: "files",      icon: "system-file-manager", desc: i18n("Open file manager"),      cmd: "dolphin" },
            { name: "terminal",   icon: "utilities-terminal",  desc: i18n("Open a terminal"),        cmd: "konsole" },
            { name: "logout",     icon: "system-log-out",      desc: i18n("Log out"),                session: "logout" }
        ])

        function runPaletteCommand(command) {
            if (command.session) {
                footerContent.runSessionAction(command.session);
            } else if (command.cmd) {
                executable.exec(command.cmd);
                root.visible = false;
            }
        }

        TextInput { id: clipboardHelper; visible: false; maximumLength: 512 }
        function copyResult(result) {
            if (!result) return;
            clipboardHelper.text = result;
            clipboardHelper.selectAll();
            clipboardHelper.copy();
            clipboardHelper.clear();
        }

        Plasma5Support.DataSource {
            id: executable
            engine: "executable"
            connectedSources: []

            onNewData: function (source, data) {
                disconnectSource(source);
            }

            function exec(cmd) {
                connectSource(cmd);
            }

        }

        FontMetrics {
            id: tileMetrics
            font.family: Kirigami.Theme.defaultFont.family
            font.pointSize: root.tileLabelSize
        }

        Kirigami.Heading {
            id: dummyHeading
            visible: false
            width: 0
            level: 5
        }

        TextMetrics {
            id: headingMetrics
            font: dummyHeading.font
        }

        // Keep launch indices in the original Kicker model, independent of display order.
        property var flatAppsModel: null
        readonly property int appSortMode: Plasmoid.configuration.allAppsSortMode
        onAppSortModeChanged: if (flatAppsModel) Qt.callLater(buildAllAppsCombo)
        ShortcutDates {
            id: shortcutDates
            active: rootItem.appSortMode === 2 || rootItem.appSortMode === 3
            onDatesChanged: if (rootItem.flatAppsModel) Qt.callLater(rootItem.buildAllAppsCombo)
        }

        ListModel {
            id: allAppsComboModel
            // Exposes favoritesModel so delegates can Pin/Unpin via the same KActivities model
            property var favoritesModel: rootItem.flatAppsModel ? rootItem.flatAppsModel.favoritesModel : null
        }

        Item {
            id: profile
            x: root.pageInset
            readonly property int avatarSide: Plasmoid.configuration.showUserAvatar
                ? [24, 32, 44][Plasmoid.configuration.avatarSize] || 32 : 0
            readonly property int greetingGap: avatarSide && Plasmoid.configuration.showUserName ? 16 : 0
            y: height ? root.pageInset : 8
            height: Math.max(avatarSide, Plasmoid.configuration.showUserName ? 32 : 0)
            visible: height > 0
            width: Math.min(parent.width - 2 * root.pageInset, avatarSide + greetingGap
                + (Plasmoid.configuration.showUserName ? greetingLabel.implicitWidth : 0))
            Accessible.role: Accessible.Button
            Accessible.name: rootItem.greetingText
            Accessible.onPressAction: executable.exec("systemsettings kcm_users")

            Image {
                id: portrait
                anchors.verticalCenter: parent.verticalCenter
                width: profile.avatarSide
                height: width
                source: profile.avatarSide ? menuUser.faceIconUrl : ""
                sourceSize.width: Math.round(width * Screen.devicePixelRatio)
                sourceSize.height: Math.round(height * Screen.devicePixelRatio)
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                visible: status === Image.Ready
            }
            Kirigami.Icon {
                anchors.fill: portrait
                visible: profile.avatarSide > 0 && portrait.status !== Image.Ready
                source: "user-identity"
            }
            Text {
                id: greetingLabel
                visible: Plasmoid.configuration.showUserName
                anchors.left: portrait.right
                anchors.leftMargin: profile.greetingGap
                anchors.right: parent.right
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                text: rootItem.greetingText
                textFormat: Text.PlainText
                font.pixelSize: 17
                font.weight: Font.DemiBold
                color: root.menuInk
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: executable.exec("systemsettings kcm_users")
            }
        }

        CategoryBar {
            id: categoryBar
            anchors.left: parent.left
            anchors.leftMargin: root.pageInset
            anchors.right: rootItem.canSwitchPage ? butttonActionAllApps.left : parent.right
            anchors.rightMargin: rootItem.canSwitchPage ? 12 : root.pageInset
            anchors.verticalCenter: butttonActionAllApps.verticalCenter
            height: root.homeHeader
            browsing: view.currentIndex === 1
            sections: rootItem.hasCategories ? allAppsCategoryGrid.categories : []
            visible: browsing && !root.searching && rootItem.hasCategories && width >= 148 && sections.length > 0
            onPick: section => {
                selected = section;
                searchField.forceActiveFocus();
            }
            onBrowsingChanged: if (!browsing) { selected = null; moveTo(0); }
            onWidthChanged: if (width < 148) selected = null
        }

        PC3.Button {
            id: butttonActionAllApps
            readonly property bool back: view.currentIndex === 1
            anchors.bottom: footer.top
            anchors.bottomMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: root.pageInset
            visible: !root.searching && rootItem.canSwitchPage
            width: root.homeColumn
            implicitHeight: root.homeHeader
            height: implicitHeight
            text: back ? (rootItem.pinsShown ? i18n("Pinned") : i18n("Home page")) : i18n("All apps")
            background: Rectangle {
                radius: 8
                color: butttonActionAllApps.hovered || butttonActionAllApps.down ? root.appHover
                    : (root.darkMenu ? Qt.rgba(0.15, 0.16, 0.18, 0.60) : root.colorWithAlpha(Kirigami.Theme.backgroundColor, 0.75))
                border.color: butttonActionAllApps.visualFocus ? root.focusRing
                    : (root.darkMenu ? "#41454d" : root.colorWithAlpha(root.menuInk, 0.25))
            }
            contentItem: Item {
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    layoutDirection: butttonActionAllApps.back ? Qt.RightToLeft : Qt.LeftToRight
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: butttonActionAllApps.text
                        color: root.menuInk
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        width: Math.min(implicitWidth, butttonActionAllApps.width - 36)
                        elide: Text.ElideRight
                    }
                    Kirigami.Icon { source: butttonActionAllApps.back ? "go-previous" : "go-next"; width: 16; height: width; anchors.verticalCenter: parent.verticalCenter }
                }
            }
            onClicked: {
                view.currentIndex = back ? 0 : 1;
                searchField.forceActiveFocus();
            }
        }

        PC3.TextField {
            id: searchField
            parent: footerContent.searchSlot
            anchors.fill: parent
            focus: true
            placeholderText: i18n("Search apps and files")
            placeholderTextColor: root.darkMenu ? "#b0b7c1" : root.menuSub
            color: root.menuInk
            topPadding: 0
            bottomPadding: 0
            leftPadding: 36
            verticalAlignment: TextInput.AlignVCenter
            text: ""
            font.pixelSize: 13

            background: Rectangle {
                color: root.darkMenu ? Qt.rgba(0.18, 0.20, 0.23, 0.65) : root.colorWithAlpha(Kirigami.Theme.backgroundColor, 0.75)
                radius: 8
                border.width: 1
                border.color: root.searching ? root.focusRing : (root.darkMenu ? "#3d4149" : root.colorWithAlpha(root.menuInk, 0.22))
            }

            onTextChanged: {
                if (!text.length || text.startsWith('/') || text.startsWith('>')) {
                    searchDebounce.stop();
                    emptyStateDelay.stop();
                    runnerModel.query = "";
                } else {
                    emptyStateDelay.restart();
                    searchDebounce.restart();
                }
            }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    event.accepted = true;
                    if (root.searching) {
                        searchField.clear();
                    } else if (categoryBar.selected) {
                        categoryBar.selected = null;
                    } else if (view.currentIndex === 1 && rootItem.startPage === 0) {
                        view.currentIndex = 0;
                    } else {
                        root.toggle();
                    }
                    return;
                }
                // In '/' palette mode, Down focuses the palette list
                if (searchField.text.startsWith('/') && event.key === Qt.Key_Down) {
                    event.accepted = true;
                    commandPaletteList.currentIndex = 0;
                    commandPaletteList.forceActiveFocus();
                    return;
                }

                const upward = event.key === Qt.Key_Up || event.key === Qt.Key_Backtab;
                const downward = event.key === Qt.Key_Down || event.key === Qt.Key_Tab;
                if (!upward && !downward) return;
                event.accepted = true;
                if (root.searching) {
                    runnerGrid.tryActivate(upward ? -1 : 0, 0);
                } else if (view.currentIndex === 1 && Plasmoid.configuration.allAppsViewMode >= 2) {
                    allAppsPage.tryActivate(upward ? -1 : 0, 0);
                } else if (upward && view.currentIndex === 0 && recentAppsStrip.visible && recentAppsListView.count) {
                    recentAppsListView.currentIndex = Math.min(recentAppsListView.count,
                        rootItem.columns * rootItem.recentRows) - 1;
                    recentAppsListView.forceActiveFocus();
                } else {
                    view.currentItem.forceActiveFocus();
                    view.currentItem.tryActivate(0, 0);
                }
            }
            Keys.onReturnPressed: {
                if (root.searching && searchField.text.startsWith('>')) {
                    if (!Plasmoid.configuration.enableShellRunner) return;
                    var cmd = searchField.text.slice(1).trim();
                    if (cmd.length > 0) {
                        executable.exec(cmd);
                        root.toggle();
                        return;
                    }
                }
                if (root.searching && searchField.text.startsWith('/')) {
                    // Calculator result: copy to clipboard
                    if (commandPaletteContainer.calcResult !== "") {
                        rootItem.copyResult(commandPaletteContainer.calcResult);
                        root.toggle();
                        return;
                    }
                    const query = commandPaletteContainer.paletteQuery;
                    const first = commandPaletteContainer.filteredCmds[0];
                    // Do not infer destructive session actions from a partial command.
                    if (query && first && first.name.startsWith(query) && (!first.session || first.name === query))
                        rootItem.runPaletteCommand(first);
                    return;
                }
                if (root.searching) {
                    // On search results page, activate the first available item
                    runnerGrid.focus = true;

                    // Find the first grid with items and activate its first item
                    for (var i = 0; i < runnerGrid.count; i++) {
                        var grid = runnerGrid.subGridAt(i);
                        if (grid && grid.count > 0) {
                            grid.currentIndex = 0;
                            grid.focus = true;
                            grid.itemActivated(0, "", null);

                            if ("trigger" in grid.model) {
                                //console.log("Calling grid.model.trigger(0)");
                                grid.model.trigger(0, "", null);
                                root.toggle();
                            }
                            return;
                        }
                    }
                } else {
                    // Original logic for other pages
                    for (var i = 0; i < runnerGrid.count; i++) {
                        var grid = runnerGrid.subGridAt(i)
                        if (grid && grid.count > 0) {
                            grid.currentIndex = 0
                            grid.focus = true
                            grid.itemActivated(0, "", null)
                            return
                        }
                    }
                }
            }
            function backspace() {
                if (!root.visible) {
                    return;
                }
                focus = true;
                text = text.slice(0, -1);
            }

            function appendText(newText) {
                if (!root.visible) {
                    return;
                }
                focus = true;
                text = text + newText;
            }

            Kirigami.Icon {
                source: root.searching && searchField.text.startsWith('>')
                        ? 'utilities-terminal'
                        : root.searching && searchField.text.startsWith('/')
                        ? 'run-build'
                        : 'edit-find'
                anchors {
                    left: searchField.left
                    verticalCenter: searchField.verticalCenter
                    leftMargin: Kirigami.Units.smallSpacing * 2
                }
                height: 20
                width: height

                Behavior on opacity { NumberAnimation { duration: 120 } }
            }
        }

        // ── Quick Actions Bar ────────────────────────────────────────────────
        // Keep the popup height stable while search temporarily occupies this space.
        Item {
            id: quickActionsBar
            anchors.top: profile.bottom
            anchors.topMargin: profile.height > 0 ? 8 : 4
            anchors.left: parent.left
            anchors.leftMargin: root.pageInset
            anchors.right: parent.right
            anchors.rightMargin: root.pageInset
            clip: true
            height: Plasmoid.configuration.showQuickActions ? qaRow.implicitHeight + Kirigami.Units.smallSpacing : 0
            opacity: root.searching ? 0 : 1
            enabled: !root.searching && height > 0

            Row {
                id: qaRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: Kirigami.Units.smallSpacing / 2

                Repeater {
                    model: [
                        { icon: "spectacle",           tip: i18n("Screenshot"),     cmd: "spectacle --gui" },
                        { icon: "system-lock-screen",  tip: i18n("Lock Screen"),    session: "lock" },
                        { icon: "utilities-terminal",  tip: i18n("Open Terminal"),  cmd: "konsole" },
                        { icon: "system-file-manager", tip: i18n("Open Files"),     cmd: "dolphin" },
                        { icon: "accessories-calculator", tip: i18n("Calculator"),  cmd: "kcalc" },
                        { icon: "preferences-system",  tip: i18n("System Settings"), cmd: "systemsettings" }
                    ]

                    delegate: PC3.ToolButton {
                        icon.name: modelData.icon
                        display: AbstractButton.IconOnly
                        PC3.ToolTip.text: modelData.tip
                        PC3.ToolTip.visible: hovered
                        PC3.ToolTip.delay: 400
                        opacity: hovered ? 1.0 : 0.55
                        Behavior on opacity { NumberAnimation { duration: 100 } }
                        onClicked: {
                            rootItem.runPaletteCommand(modelData);
                        }
                    }
                }
            }
        }

        component AppSection: Item {
            id: section
            required property string title
            signal createRequested()
            width: parent.width
            height: root.homeHeader

            Text {
                anchors.left: parent.left
                anchors.right: addFolder.left
                height: parent.height
                text: section.title
                color: root.menuInk
                font.pixelSize: 15
                font.weight: Font.DemiBold
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                Accessible.role: Accessible.Heading
            }

            PC3.ToolButton {
                id: addFolder
                anchors.right: parent.right
                width: root.homeColumn
                height: parent.height
                text: i18n("New folder")
                contentItem: Item {
                    Row {
                        anchors.centerIn: parent
                        spacing: 8
                        Kirigami.Icon { source: "folder-new"; width: 20; height: width; opacity: 0.9 }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: addFolder.text
                            font.pixelSize: 13
                            color: root.menuSub
                            width: Math.min(implicitWidth, addFolder.width - 36)
                            elide: Text.ElideRight
                        }
                    }
                }
                onClicked: section.createRequested()
            }
        }

        SwipeView {
            id: view
            spacing: root.pageInset

            interactive: false
            currentIndex: 0
            clip: true
            // Keep the current browsing page laid out while the search layer is open.
            enabled: !root.searching
            opacity: root.searching ? 0 : 1

            anchors {
                top: quickActionsBar.bottom
                topMargin: 8
                left: parent.left
                leftMargin: root.pageInset
                right: parent.right
                rightMargin: root.pageInset
            }
            Connections {
                target: rootItem
                function onStartPageChanged() { view.currentIndex = rootItem.startPage; }
                function onHasCategoriesChanged() {
                    if (root.visible && rootItem.hasCategories) root.ensureCategoryModel();
                }
                function onHasAllAppsChanged() {
                    if (!rootItem.hasAllApps) view.currentIndex = 0;
                    else if (root.visible && Plasmoid.configuration.allAppsViewMode >= 2) root.ensureCategoryModel();
                }
            }
            onCurrentIndexChanged: clearSelection()
            function clearSelection() {
                globalFavoritesGrid.currentIndex = -1;
                documentsGrid.currentIndex = -1;
                recentAppsListView.currentIndex = -1;
            }

            // The dialog negotiates its size before the Column runs its first layout.
            height: rootItem.pageHeight

            // PAGE 1. Only scroll the whole page if even one row per section cannot fit.
            Flickable {
                id: homeViewport
                clip: true
                contentWidth: width
                contentHeight: rootItem.naturalHomeHeight
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height
                PC3.ScrollBar.vertical: MenuScrollBar {}
                function tryActivate(row, col) {
                    if (rootItem.pinsShown && globalFavoritesGrid.count) globalFavoritesGrid.tryActivate(row, col);
                    else if (recentAppsStrip.visible && recentAppsListView.count) {
                        recentAppsListView.currentIndex = 0;
                        recentAppsListView.forceActiveFocus();
                    } else if (documentsGrid.visible && documentsGrid.count) documentsGrid.tryActivate(row, col);
                    else searchField.forceActiveFocus();
                }
                function reveal(item) {
                    if (!interactive || !item.activeFocus) return;
                    const top = item.mapToItem(contentItem, 0, 0).y;
                    contentY = Math.max(0, Math.min(top, Math.max(contentY, top + item.height - height)));
                }
                onInteractiveChanged: if (!interactive) contentY = 0

                Column {
                id: homePage
                // The dialog frame can reduce the width Plasma actually gives the page.
                // Keep whole cells and split any spare pixels between the two edges.
                width: Math.floor(homeViewport.width / rootItem.columns) * rootItem.columns
                x: Math.floor((homeViewport.width - width) / 2)
                spacing: root.homeGap

                AppSection {
                    id: topRow
                    visible: rootItem.pinsShown
                    title: i18n("Pinned")
                    onCreateRequested: {
                        newFolderNameField.text = "";
                        appPickerListView.checkedIds = [];
                        createFolderOverlay.visible = true;
                    }
                }

                ItemGridView {
                    id: globalFavoritesGrid
                    visible: rootItem.pinsShown
                    model: rootItem.manualPins ? globalFavorites : sortedPins
                    onCurrentIndexChanged: {
                        if (currentIndex >= 0 && !pointerSelection)
                            rootItem.pinnedCurrentPage = Math.floor(currentIndex / rootItem.pinnedItemsPerPage);
                    }
                    onActiveFocusChanged: homeViewport.reveal(globalFavoritesGrid)
                    width: parent.width
                    height: rootItem.pinsShown ? root.pinnedRow * rootItem.pinnedVisibleRows : 0
                    homeTiles: true
                    itemColumns: 1
                    dragEnabled: true
                    dropEnabled: rootItem.manualPins
                    cellWidth: parent.width / rootItem.columns
                    cellHeight: root.pinnedRow
                    iconSize: root.pinnedIcon
                    onKeyNavUp: {
                        if (rootItem.pinnedCurrentPage > 0) {
                            rootItem.pinnedCurrentPage--;
                            globalFavoritesGrid.tryActivate(rootItem.pinnedVisibleRows - 1, 0);
                        } else {
                            globalFavoritesGrid.focus = false;
                            searchField.focus = true;
                        }
                    }
                    onKeyNavDown: {
                        if (rootItem.pinnedCurrentPage < rootItem.pinnedTotalPages - 1) {
                            rootItem.pinnedCurrentPage++;
                            globalFavoritesGrid.tryActivate(0, 0);
                        } else {
                            const col = globalFavoritesGrid.currentCol();
                            if (recentAppsStrip.visible && recentAppsListView.count > 0) {
                                recentAppsListView.forceActiveFocus();
                                recentAppsListView.currentIndex = Math.max(0, Math.min(col, recentAppsListView.count - 1));
                            } else if (documentsGrid.visible) {
                                documentsGrid.tryActivate(0, 0);
                            } else {
                                searchField.forceActiveFocus();
                            }
                        }
                    }
                    onKeyNavLeft: {
                        if (rootItem.pinnedCurrentPage > 0) {
                            rootItem.pinnedCurrentPage--;
                            globalFavoritesGrid.tryActivate(0, rootItem.columns - 1);
                        }
                    }
                    onKeyNavRight: {
                        if (rootItem.pinnedCurrentPage < rootItem.pinnedTotalPages - 1) {
                            rootItem.pinnedCurrentPage++;
                            globalFavoritesGrid.tryActivate(0, 0);
                        }
                    }
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Tab) {
                            event.accepted = true;
                            searchField.focus = true;
                            globalFavoritesGrid.focus = false;
                        } else if (event.key === Qt.Key_PageDown) {
                            event.accepted = true;
                            if (rootItem.pinnedCurrentPage < rootItem.pinnedTotalPages - 1) {
                                rootItem.pinnedCurrentPage++;
                                globalFavoritesGrid.tryActivate(0, 0);
                            }
                        } else if (event.key === Qt.Key_PageUp) {
                            event.accepted = true;
                            if (rootItem.pinnedCurrentPage > 0) {
                                rootItem.pinnedCurrentPage--;
                                globalFavoritesGrid.tryActivate(0, 0);
                            }
                        } else if (event.key === Qt.Key_Home) {
                            event.accepted = true;
                            rootItem.pinnedCurrentPage = 0;
                            globalFavoritesGrid.tryActivate(0, 0);
                        } else if (event.key === Qt.Key_End) {
                            event.accepted = true;
                            rootItem.pinnedCurrentPage = rootItem.pinnedTotalPages - 1;
                            globalFavoritesGrid.tryActivate(0, 0);
                        }
                    }
                }

                // Page indicator dots for pinned apps pagination
                Item {
                    width: parent.width
                    height: rootItem.pinnedTotalPages > 1 ? Kirigami.Units.gridUnit : 0
                    visible: rootItem.pinnedTotalPages > 1

                    Row {
                        anchors.centerIn: parent
                        spacing: Kirigami.Units.smallSpacing * 2
                        visible: rootItem.pinnedTotalPages > 1

                        Repeater {
                            model: rootItem.pinnedTotalPages
                            delegate: Item {
                                readonly property bool isCurrent: rootItem.pinnedCurrentPage === index
                                width: isCurrent ? 20 : 8
                                height: 8
                                anchors.verticalCenter: parent.verticalCenter

                                Behavior on width {
                                    NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: height / 2
                                    color: isCurrent
                                           ? Kirigami.Theme.highlightColor
                                           : root.colorWithAlpha(Kirigami.Theme.textColor, 0.3)

                                    Behavior on color {
                                        ColorAnimation { duration: 150 }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: rootItem.pinnedCurrentPage = index
                                }
                            }
                        }
                    }
                }

                // ── Pinned Folders strip ────────────────────────────────────────
                Flow {
                    id: folderStrip
                    width: parent.width
                    spacing: 0
                    visible: rootItem.pinsShown && rootItem.pinnedFoldersData.length > 0

                    Repeater {
                        id: folderTilesRepeater
                        model: rootItem.pinnedFoldersData

                        delegate: Item {
                            id: folderTile
                            width: Math.floor(folderStrip.width / rootItem.columns)
                            height: root.cellSizeHeight

                            property var fd: rootItem.pinnedFoldersData[index] || {name:"", items:[]}

                            focus: true
                            activeFocusOnTab: true
                            Accessible.role: Accessible.Button
                            Accessible.name: fd.name

                            Keys.onReturnPressed: {
                                var pos = mapToItem(rootItem, 0, 0);
                                folderContentPopup.showAt(index, pos.x, pos.y, width, height);
                            }
                            Keys.onSpacePressed: Keys.onReturnPressed

                            // Hover/focus background
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: Kirigami.Units.smallSpacing / 2
                                radius: Kirigami.Units.smallSpacing + 2
                                color: Kirigami.Theme.highlightColor
                                opacity: tileHover.containsMouse ? 0.12 : 0.0
                                Behavior on opacity { NumberAnimation { duration: 100 } }
                            }

                            // Keyboard focus ring
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 1
                                radius: Kirigami.Units.smallSpacing + 3
                                color: "transparent"
                                border.width: folderTile.activeFocus ? 2 : 0
                                border.color: Kirigami.Theme.highlightColor
                                opacity: 0.75
                                Behavior on border.width { NumberAnimation { duration: 80 } }
                            }

                            Column {
                                anchors.centerIn: parent
                                spacing: Kirigami.Units.smallSpacing

                                // Icon mosaic
                                Item {
                                    id: mosaicBox
                                    width: root.tileIconSize
                                    height: width
                                    anchors.horizontalCenter: parent.horizontalCenter

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: Kirigami.Units.smallSpacing
                                        color: root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.15)
                                        border.width: 1
                                        border.color: root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.35)
                                    }

                                    Grid {
                                        anchors.centerIn: parent
                                        columns: 2
                                        spacing: 2

                                        Repeater {
                                            model: Math.min(4, folderTile.fd.items.length)
                                            delegate: Kirigami.Icon {
                                                width: (mosaicBox.width - 10) / 2
                                                height: width
                                                source: rootItem.iconForId(folderTile.fd.items[index])
                                                animated: false
                                            }
                                        }
                                    }

                                    // Empty folder icon
                                    Kirigami.Icon {
                                        visible: folderTile.fd.items.length === 0
                                        anchors.centerIn: parent
                                        source: "folder"
                                        width: Kirigami.Units.iconSizes.small
                                        height: width
                                        animated: false
                                    }
                                }

                                // Folder name
                                Text {
                                    width: folderTile.width - Kirigami.Units.smallSpacing * 2
                                    text: folderTile.fd.name
                                    color: Kirigami.Theme.textColor
                                    font.pointSize: root.tileLabelSize
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                }
                            }

                            MouseArea {
                                id: tileHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.RightButton

                                onClicked: mouse => {
                                    if (mouse.button === Qt.RightButton) {
                                        folderContextMenu.targetIndex = index;
                                        folderContextMenu.popup();
                                    } else {
                                        var pos = mapToItem(rootItem, 0, 0);
                                        folderContentPopup.showAt(index, pos.x, pos.y, width, height);
                                    }
                                }
                            }

                            // Drag-to-folder drop target
                            DropArea {
                                id: folderDropTarget
                                anchors.fill: parent

                                onDropped: {
                                    var src = kicker.dragSource;
                                    if (!src || !src.favoriteId || src.favoriteId === "") return;
                                    var favId = src.favoriteId;
                                    var folders = rootItem.pinnedFoldersData.slice();
                                    var folder = folders[index];
                                    if (!folder || folder.items.indexOf(favId) >= 0) return;
                                    folders[index] = { name: folder.name, items: folder.items.concat([favId]) };
                                    rootItem.pinnedFoldersData = folders;
                                    rootItem.saveFolders();
                                }

                                // Drop-hover highlight ring
                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    radius: Kirigami.Units.smallSpacing + 3
                                    color: root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.22)
                                    border.width: 2
                                    border.color: Kirigami.Theme.highlightColor
                                    visible: folderDropTarget.containsDrag
                                             && typeof kicker.dragSource !== "undefined"
                                             && kicker.dragSource !== null
                                }
                            }
                        }
                    }
                }

                // ── Weather Card ────────────────────────────────────────────────
                Loader {
                    id: weatherCard
                    width: parent.width
                    active: Plasmoid.configuration.showWeather === true
                    visible: active
                    height: active ? 60 : 0
                    sourceComponent: Component { CustomUI.WeatherCard {} }
                }

                // Keep optional document rows below the visible recent apps.
                Item {
                    id: docsContainer
                    width: parent.width
                    visible: height > 0

                    readonly property int recentAppsStripHeight: root.recentAppsAreaHeight

                    height: recentAppsStripHeight + rootItem.docsHeight

                    Item {
                        id: recentAppsStrip
                        width: parent.width
                        height: docsContainer.recentAppsStripHeight
                        visible: height > 0

                        Text {
                            id: recentAppsHeader
                            width: parent.width
                            height: root.homeHeader
                            text: Plasmoid.configuration.recentOrdering === 1 ? i18n("Frequently used apps") : i18n("Recent applications")
                            color: root.menuInk
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                            Accessible.role: Accessible.Heading
                        }

                        GridView {
                            id: recentAppsListView
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: recentAppsHeader.bottom
                            anchors.topMargin: root.homeGap
                            anchors.bottom: parent.bottom
                            cellWidth: width / rootItem.columns
                            cellHeight: root.homeRow
                            interactive: count > rootItem.columns * rootItem.recentRows
                            keyNavigationEnabled: true
                            currentIndex: -1
                            onActiveFocusChanged: {
                                if (activeFocus) homeViewport.reveal(recentAppsListView);
                                else currentIndex = -1;
                            }
                            function launchAt(i) {
                                if (i >= 0 && i < count && model && "trigger" in model) {
                                    model.trigger(i, "", null);
                                    root.toggle();
                                }
                            }
                            Keys.onDownPressed: event => {
                                if (currentIndex + rootItem.columns < count)
                                    moveCurrentIndexDown();
                                else if (documentsGrid.visible && documentsGrid.count)
                                    documentsGrid.tryActivate(0, 0);
                                else
                                    searchField.forceActiveFocus();
                                event.accepted = true;
                            }
                            Keys.onReturnPressed: launchAt(currentIndex)
                            Keys.onEnterPressed: launchAt(currentIndex)
                            Keys.onUpPressed: event => {
                                if (currentIndex < rootItem.columns && rootItem.pinsShown && globalFavoritesGrid.count) {
                                    globalFavoritesGrid.tryActivate(globalFavoritesGrid.lastRow(), Math.max(0, currentIndex));
                                    globalFavoritesGrid.forceActiveFocus();
                                } else {
                                    moveCurrentIndexUp();
                                }
                                event.accepted = true;
                            }
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true

                            delegate: Item {
                                id: recentAppItem
                                width: recentAppsListView.cellWidth
                                height: recentAppsListView.cellHeight

                                readonly property string fullTitle: model.display || ""
                                readonly property int splitAt: fullTitle.indexOf(" — ")
                                readonly property bool hasVariant: root.twoLineLabels && splitAt > 0 && splitAt + 3 < fullTitle.length
                                readonly property bool chosen: GridView.isCurrentItem && recentAppsListView.activeFocus
                                Accessible.role: Accessible.MenuItem
                                Accessible.name: fullTitle
                                PC3.ToolTip.text: fullTitle
                                PC3.ToolTip.visible: recentAppHover.containsMouse && (recentAppLabel.truncated || variantLabel.truncated)
                                PC3.ToolTip.delay: 800

                                Rectangle {
                                    x: 4
                                    y: recentAppItem.hasVariant || recentAppLabel.lineCount > 1 ? 8 : 0
                                    width: parent.width - 8
                                    height: parent.height - 8
                                    radius: 8
                                    visible: recentAppHover.containsMouse || recentAppItem.chosen
                                    color: recentAppItem.chosen ? root.appFocus : root.appHover
                                    border.color: root.focusRing
                                    border.width: recentAppItem.chosen ? 2 : 0
                                }
                                Kirigami.Icon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    source: model.decoration || ""
                                    roundToIconSize: false
                                    width: root.appIconSide(model.decoration)
                                    height: width
                                    y: root.homeIconY + (root.homeIcon - width) / 2
                                    animated: false
                                }
                                Text {
                                    id: recentAppLabel
                                    x: 8
                                    y: root.homeIconY + root.homeIcon + 4
                                    width: parent.width - 16
                                    text: recentAppItem.hasVariant ? recentAppItem.fullTitle.slice(0, recentAppItem.splitAt) : recentAppItem.fullTitle
                                    color: root.appInk
                                    font.pixelSize: 12
                                    textFormat: Text.PlainText
                                    horizontalAlignment: Text.AlignHCenter
                                    lineHeightMode: Text.FixedHeight
                                    lineHeight: 16
                                    wrapMode: Text.WordWrap
                                    elide: Text.ElideRight
                                    maximumLineCount: root.twoLineLabels && !recentAppItem.hasVariant ? 2 : 1
                                }
                                Text {
                                    id: variantLabel
                                    x: 8
                                    y: recentAppLabel.y + 16
                                    width: parent.width - 16
                                    visible: recentAppItem.hasVariant
                                    text: visible ? recentAppItem.fullTitle.slice(recentAppItem.splitAt + 3) : ""
                                    color: root.menuSub
                                    font.pixelSize: 12
                                    textFormat: Text.PlainText
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                }

                                MouseArea {
                                    id: recentAppHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    property point pressPos
                                    property bool dragStarted: false

                                    onPressed: mouse => {
                                        pressPos = Qt.point(mouse.x, mouse.y);
                                        dragStarted = false;
                                        // Keep mouse drags even when the grid can scroll by touch.
                                        preventStealing = mouse.source === Qt.MouseEventNotSynthesized;
                                    }
                                    onPositionChanged: mouse => {
                                        if (!pressed || dragStarted || !dragHelper.isDrag(pressPos.x, pressPos.y, mouse.x, mouse.y)) {
                                            return;
                                        }
                                        // A cancelled drag must not launch the app on release.
                                        dragStarted = true;
                                        const url = model.url ? model.url.toString() : "";
                                        if (url) {
                                            const icon = typeof model.decoration === "string" ? model.decoration : "";
                                            dragHelper.startDrag(recentAppItem, url, icon);
                                        }
                                    }
                                    onClicked: {
                                        if (dragStarted) {
                                            return;
                                        }
                                        recentAppsListView.launchAt(index);
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        id: docsHeaderRow
                        width: parent.width
                        height: butttonActionAllApps.implicitHeight
                        y: docsContainer.recentAppsStripHeight
                        opacity: Plasmoid.configuration.showRecentDocs ? 1.0 : 0.0
                        enabled: Plasmoid.configuration.showRecentDocs

                        Kirigami.Icon {
                            source: 'tag-recents'
                            implicitHeight: Kirigami.Units.iconSizes.smallMedium
                            implicitWidth: Kirigami.Units.iconSizes.smallMedium
                        }

                        PlasmaExtras.Heading {
                            color: colorWithAlpha(Kirigami.Theme.textColor, 0.8)
                            level: 5
                            text: i18n("Recent documents")
                            Layout.leftMargin: Kirigami.Units.smallSpacing
                            font.weight: Font.Bold
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        AToolButton {
                            id: butttonActionRecentMore
                            flat: false
                            iconName: "go-next"
                            text: i18n("Show more")
                            buttonHeight: 25
                            onClicked: {
                                Qt.openUrlExternally("recentlyused:/files/");
                                root.toggle();
                            }
                        }
                    }

                    ItemGridView {
                        id: documentsGrid
                        onActiveFocusChanged: homeViewport.reveal(documentsGrid)
                        y: docsContainer.recentAppsStripHeight + butttonActionAllApps.implicitHeight + Kirigami.Units.largeSpacing * 2
                        width: parent.width
                        height: rootItem.docsRows * rootItem.docsCellHeight
                        verticalScrollBarPolicy: PC3.ScrollBar.AsNeeded
                        itemColumns: 2
                        dragEnabled: true
                        dropEnabled: true
                        cellWidth: width * 0.48
                        cellHeight: docsIconSize + Kirigami.Units.largeSpacing * 2
                        iconSize: docsIconSize
                        clip: true
                        visible: Plasmoid.configuration.showRecentDocs
                        onKeyNavUp: {
                            if (recentAppsStrip.visible && recentAppsListView.count) {
                                recentAppsListView.currentIndex = recentAppsListView.count - 1;
                                recentAppsListView.forceActiveFocus();
                            } else if (rootItem.pinsShown && globalFavoritesGrid.count) {
                                globalFavoritesGrid.tryActivate(rootItem.pinnedVisibleRows - 1, 0);
                            } else {
                                searchField.forceActiveFocus();
                            }
                        }
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Tab) {
                                event.accepted = true;
                                documentsGrid.focus = false;
                                footerContent.forceActiveFocus();
                            }
                        }
                    }
                }
            }
            }
            // PAGE 2
            Column {
                id: allAppsPage
                width: view.availableWidth
                spacing: 8

                // Keep 0–3 stable for saved layouts. Mode 4 uses the flat launcher
                // model including folders, then narrows to the chosen KDE category.
                readonly property bool categoryGridMode: Plasmoid.configuration.allAppsViewMode === 4
                readonly property bool grouped: Plasmoid.configuration.allAppsViewMode === 2
                    || Plasmoid.configuration.allAppsViewMode === 3

                function tryActivate(row, col) {
                    if (categoryBar.selected)
                        filteredAppsGrid.tryActivate(row < 0 ? filteredAppsGrid.lastRow() : row, col);
                    else if (grouped)
                        allAppsCategoryGrid.tryActivate(row, col);
                    else
                        allAppsGrid.tryActivate(row < 0 ? allAppsGrid.lastRow() : row, col);
                }

                readonly property int gridHeight: Math.max(1, view.height - allAppsHeader.height - spacing - 8)
                // Keep whole rows above the category buttons. Split spare space
                // between tile rows rather than showing an unlabelled bottom row.
                readonly property int tileRows: Math.max(1, Math.floor(gridHeight / root.stripCellHeight))
                readonly property int tileHeight: Math.min(root.stripCellHeight + 20, Math.floor(gridHeight / tileRows))
                readonly property int tileArea: tileRows * tileHeight
                function tileWidth(available) {
                    const columns = Math.max(1, Math.floor(available / 108));
                    return Math.max(1, Math.floor(available / columns));
                }

                AppSection {
                    id: allAppsHeader
                    title: categoryBar.selected ? categoryBar.selected.title : i18n("All apps")
                    onCreateRequested: {
                        newAllAppsFolderNameField.text = "";
                        createAllAppsFolderOverlay.visible = true;
                        newAllAppsFolderNameField.forceActiveFocus();
                    }
                }

                Item {
                    id: allAppsGridContainer
                    width: parent.width
                    height: allAppsGrid.height
                    visible: !allAppsPage.grouped && !categoryBar.selected

                    Row {
                        id: allAppsGridRow
                        width: parent.width
                        spacing: allAppsPage.categoryGridMode ? 0 : Kirigami.Units.smallSpacing

                        // Alphabet slider — LEFT side
                        Item {
                            id: alphabetSliderWrapper
                            visible: !allAppsPage.categoryGridMode
                            width: allAppsPage.categoryGridMode ? 0 : Kirigami.Units.gridUnit * 1.5
                            height: allAppsGrid.height

                            property string activeLetter: ""
                            // Keep all 27 hit zones, but thin out labels on short lists.
                            readonly property int labelStep: Math.max(1, Math.ceil(27 * 13 / Math.max(1, height)))

                            Column {
                                anchors.fill: parent

                                Repeater {
                                    id: letterRepeater
                                    model: ["#","A","B","C","D","E","F","G","H","I","J","K","L","M",
                                            "N","O","P","Q","R","S","T","U","V","W","X","Y","Z"]

                                    delegate: Item {
                                        width: alphabetSliderWrapper.width
                                        height: alphabetSliderWrapper.height / 27

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData
                                            visible: index % alphabetSliderWrapper.labelStep === Math.floor(alphabetSliderWrapper.labelStep / 2)
                                            font.pixelSize: Math.max(9, Math.min(11, parent.height * 0.72))
                                            color: alphabetSliderWrapper.activeLetter === modelData
                                                   ? Kirigami.Theme.highlightColor
                                                   : Kirigami.Theme.textColor
                                            opacity: alphabetSliderWrapper.activeLetter === modelData ? 1.0 : 0.5
                                            font.bold: alphabetSliderWrapper.activeLetter === modelData

                                            Behavior on color { ColorAnimation { duration: 80 } }
                                            Behavior on opacity { NumberAnimation { duration: 80 } }
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                hoverEnabled: true

                                function letterAtY(y) {
                                    var letters = ["#","A","B","C","D","E","F","G","H","I","J","K","L","M",
                                                   "N","O","P","Q","R","S","T","U","V","W","X","Y","Z"];
                                    var idx = Math.floor(y / height * letters.length);
                                    idx = Math.max(0, Math.min(letters.length - 1, idx));
                                    return letters[idx];
                                }

                                onClicked: {
                                    var letter = letterAtY(mouse.y);
                                    alphabetSliderWrapper.activeLetter = letter;
                                    root.scrollToLetter(letter);
                                }
                                onPositionChanged: {
                                    if (pressed) {
                                        var letter = letterAtY(mouse.y);
                                        alphabetSliderWrapper.activeLetter = letter;
                                        root.scrollToLetter(letter);
                                    }
                                }
                                onReleased: alphabetSliderWrapper.activeLetter = ""
                                onExited: alphabetSliderWrapper.activeLetter = ""
                            }
                        }

                        // App grid — RIGHT side
                        ItemGridView {
                            id: allAppsGrid
                            edgeHovered: scrollEdge.containsMouse && scrollEdge.activeGrid === allAppsGrid
                            width: parent.width - alphabetSliderWrapper.width - parent.spacing
                            categoryTiles: allAppsPage.categoryGridMode
                            height: categoryTiles ? allAppsPage.tileArea
                                : Math.floor((view.height - allAppsHeader.height - Kirigami.Units.largeSpacing * 2) / cellHeight) * cellHeight
                            itemColumns: categoryTiles || Plasmoid.configuration.allAppsViewMode === 1 ? 1 : 2
                            dragEnabled: true
                            dropEnabled: false
                            verticalScrollBarPolicy: PC3.ScrollBar.AsNeeded
                            cellWidth: categoryTiles ? allAppsPage.tileWidth(availableGridWidth)
                                : itemColumns === 1 ? Math.max(1, Math.floor(availableGridWidth / rootItem.columns))
                                : width - Kirigami.Units.gridUnit * 2
                            cellHeight: categoryTiles ? allAppsPage.tileHeight
                                : itemColumns === 1 ? root.cellSizeHeight : root.iconSize + Kirigami.Units.gridUnit + Kirigami.Units.largeSpacing
                            iconSize: categoryTiles ? root.stripIconSize : itemColumns === 1 ? root.tileIconSize : root.iconSize
                            onKeyNavDown: if (categoryTiles) searchField.forceActiveFocus()
                            clip: true
                            onKeyNavUp: {
                                searchField.focus = true;
                                allAppsGrid.focus = false;
                            }
                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Tab) {
                                    event.accepted = true;
                                    searchField.focus = true;
                                    allAppsGrid.focus = false;
                                }
                            }
                        }
                    }

                    // Large letter overlay — appears on alphabet slider use, then fades
                    Rectangle {
                        id: alphabetOverlay
                        anchors.centerIn: parent
                        width: Kirigami.Units.gridUnit * 10
                        height: width
                        radius: Kirigami.Units.smallSpacing * 3
                        color: Qt.rgba(Kirigami.Theme.backgroundColor.r,
                                       Kirigami.Theme.backgroundColor.g,
                                       Kirigami.Theme.backgroundColor.b, 0.92)
                        border.width: 1
                        border.color: colorWithAlpha(Kirigami.Theme.textColor, 0.12)
                        opacity: 0
                        visible: opacity > 0
                        z: 10

                        property string currentLetter: ""

                        Text {
                            anchors.centerIn: parent
                            text: parent.currentLetter
                            font.pixelSize: Kirigami.Units.gridUnit * 5
                            font.bold: true
                            color: Kirigami.Theme.highlightColor
                        }

                        Behavior on opacity { NumberAnimation { duration: 150 } }
                    }
                }

                Item {
                    id: categoryPages
                    visible: allAppsPage.grouped || !!categoryBar.selected
                    width: parent.width
                    height: visible ? allAppsPage.gridHeight : 0

                    ItemMultiGridView {
                        id: allAppsCategoryGrid
                        edgeHovered: scrollEdge.containsMouse && scrollEdge.activeGrid === allAppsCategoryGrid
                        sortMode: Plasmoid.configuration.allAppsSortMode
                        dates: shortcutDates.dates
                        horizontalRows: Plasmoid.configuration.allAppsViewMode === 3
                        indexOnly: !allAppsPage.grouped
                        opacity: categoryBar.selected ? 0 : 1
                        enabled: !categoryBar.selected
                        Accessible.ignored: !enabled
                        width: parent.width
                        height: parent.height
                        itemColumns: 2
                        cellWidth: Math.max(1, width - Kirigami.Units.gridUnit * 2)
                        cellHeight: horizontalRows ? root.stripCellHeight : Math.max(52, root.iconSize + 20)
                        grabFocus: false
                        onKeyNavUp: searchField.forceActiveFocus()
                        onKeyNavDown: searchField.forceActiveFocus()
                    }

                    // Filtering does not move the underlying rows or lose their scroll positions.
                    ItemGridView {
                        id: filteredAppsGrid
                        edgeHovered: scrollEdge.containsMouse && scrollEdge.activeGrid === filteredAppsGrid
                        visible: !!categoryBar.selected
                        width: parent.width
                        height: allAppsPage.tileArea
                        clip: true
                        categoryTiles: true
                        itemColumns: 1
                        dragEnabled: true
                        dropEnabled: false
                        verticalScrollBarPolicy: PC3.ScrollBar.AsNeeded
                        cellWidth: allAppsPage.tileWidth(availableGridWidth)
                        cellHeight: allAppsPage.tileHeight
                        iconSize: root.stripIconSize
                        model: categoryBar.selected ? categoryBar.selected.apps : null
                        sortMode: allAppsCategoryGrid.sortMode
                        dates: allAppsCategoryGrid.dates
                        onModelChanged: { currentIndex = -1; contentY = 0; }
                        onKeyNavUp: searchField.forceActiveFocus()
                        onKeyNavDown: searchField.forceActiveFocus()
                    }
                }
            }

        }

        // Search opens in place, without swiping past the other application pages.
        FocusScope {
            id: searchLayer
            anchors.left: view.left
            anchors.right: view.right
            anchors.top: quickActionsBar.top
            anchors.topMargin: 8
            anchors.bottom: footer.top
            anchors.bottomMargin: 12
            clip: true
            visible: root.searching
            opacity: root.searching ? 1 : 0
            Behavior on opacity {
                enabled: root.searching
                OpacityAnimator {
                    duration: Math.min(95, Kirigami.Units.shortDuration)
                    easing.type: Easing.OutCubic
                }
            }

            // PAGE 3 — Search Results
            Item {
                id: searchPage
                anchors.fill: parent

                function tryActivate(row, col) { runnerGrid.tryActivate(row, col); }

                // Reserve the entire filter row before laying out the first results.
                Item {
                    id: filterPillsWrapper
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    clip: true
                    height: (root.searching && !searchField.text.startsWith('>') && !searchField.text.startsWith('/'))
                            ? pillsRow.implicitHeight + Kirigami.Units.smallSpacing * 2
                            : 0

                    Row {
                        id: pillsRow
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: Kirigami.Units.smallSpacing
                        spacing: Kirigami.Units.smallSpacing

                        Repeater {
                            model: [
                                { key: "all",      label: i18n("All")      },
                                { key: "apps",     label: i18n("Apps")     },
                                { key: "files",    label: i18n("Files")    },
                                { key: "settings", label: i18n("Settings") },
                                { key: "actions",  label: i18n("Actions")  }
                            ]

                            delegate: Item {
                                id: pillDelegate
                                property bool isActive: kicker.searchRunnerFilter === modelData.key
                                height: Kirigami.Units.gridUnit * 2
                                width: pillText.implicitWidth + Kirigami.Units.gridUnit * 2

                                focus: true
                                activeFocusOnTab: true
                                Accessible.role: Accessible.Button
                                Accessible.name: modelData.label
                                Accessible.checked: isActive

                                function activate() {
                                    kicker.searchRunnerFilter = modelData.key;
                                    var q = searchField.text;
                                    runnerModel.query = "";
                                    runnerModel.query = q;
                                }

                                Keys.onReturnPressed: activate()
                                Keys.onSpacePressed:  activate()

                                // Fill background
                                Rectangle {
                                    anchors.fill: parent
                                    radius: height / 2
                                    color: isActive
                                           ? Kirigami.Theme.highlightColor
                                           : colorWithAlpha(Kirigami.Theme.textColor, 0.08)
                                    border.width: isActive ? 0 : 1
                                    border.color: colorWithAlpha(Kirigami.Theme.textColor, 0.12)
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                }

                                // Keyboard focus ring
                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: -2
                                    radius: height / 2 + 2
                                    color: "transparent"
                                    border.width: pillDelegate.activeFocus ? 2 : 0
                                    border.color: Kirigami.Theme.highlightColor
                                    opacity: 0.8
                                    Behavior on border.width { NumberAnimation { duration: 80 } }
                                }

                                Text {
                                    id: pillText
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: isActive
                                           ? "white"
                                           : colorWithAlpha(Kirigami.Theme.textColor, 0.75)
                                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.85
                                    font.bold: isActive
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: pillDelegate.activate()
                                }
                            }
                        }
                    }
                }

                // ── Command Palette (visible when text starts with '/') ──────
                Item {
                    id: commandPaletteContainer
                    anchors.top: filterPillsWrapper.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: Kirigami.Units.smallSpacing
                    anchors.bottom: parent.bottom
                    visible: root.searching && searchField.text.startsWith('/')

                    property string paletteQuery: searchField.text.startsWith('/')
                                                  ? searchField.text.slice(1).toLowerCase().trim()
                                                  : ""

                    // Inline calculator: /calc 2+2  or /= 2+2
                    property string calcQuery: {
                        var q = paletteQuery.trim();
                        if (q.startsWith("calc ")) return q.slice(5).trim();
                        if (q.startsWith("= "))    return q.slice(2).trim();
                        return "";
                    }

                    property string calcResult: {
                        var expr = calcQuery;
                        if (!expr) return "";
                        const value = Calculator.evaluate(expr);
                        return Number.isFinite(value) ? String(Number(value.toPrecision(14))) : "";
                    }

                    property var filteredCmds: {
                        var q = paletteQuery;
                        if (q === "") return rootItem.paletteCommands;
                        // Hide normal commands when in calc mode
                        if (calcQuery !== "") return [];
                        function fuzzyMatch(str, query) {
                            var qi = 0;
                            for (var ci = 0; ci < str.length && qi < query.length; ci++) {
                                if (str[ci] === query[qi]) qi++;
                            }
                            return qi === query.length;
                        }
                        var matches = rootItem.paletteCommands.filter(function(c) {
                            var searchStr = c.name + " " + c.desc.toLowerCase();
                            return c.name.startsWith(q) || fuzzyMatch(searchStr, q);
                        });
                        // Prefix matches first, then fuzzy-only
                        matches.sort(function(a, b) {
                            var aPrefix = a.name.startsWith(q) ? 0 : 1;
                            var bPrefix = b.name.startsWith(q) ? 0 : 1;
                            return aPrefix - bPrefix;
                        });
                        return matches;
                    }

                    // Calculator result card
                    Item {
                        id: calcResultItem
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: commandPaletteContainer.calcResult !== ""
                                ? Kirigami.Units.gridUnit * 3.5 : 0
                        clip: true
                        Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: Kirigami.Units.smallSpacing
                            color: root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.08)
                            border.width: 1
                            border.color: root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.22)
                        }

                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: Kirigami.Units.smallSpacing * 2
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Kirigami.Units.smallSpacing

                            Rectangle {
                                width: Kirigami.Units.gridUnit * 2; height: width
                                radius: width / 2
                                color: root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.18)
                                anchors.verticalCenter: parent.verticalCenter
                                Kirigami.Icon {
                                    source: "accessories-calculator"
                                    width: Kirigami.Units.iconSizes.small; height: width
                                    anchors.centerIn: parent; animated: false
                                }
                            }

                            Column {
                                spacing: 2
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    text: "= " + commandPaletteContainer.calcResult
                                    color: Kirigami.Theme.textColor
                                    font.bold: true
                                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1
                                }
                                Text {
                                    text: i18n("Enter or click to copy result")
                                    color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.55)
                                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.78
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                rootItem.copyResult(commandPaletteContainer.calcResult);
                            }
                        }
                    }

                    // Hint when nothing narrowed yet
                    Text {
                        visible: commandPaletteContainer.paletteQuery === ""
                        anchors.left: parent.left
                        anchors.leftMargin: Kirigami.Units.smallSpacing * 2
                        anchors.top: calcResultItem.bottom
                        anchors.topMargin: Kirigami.Units.smallSpacing
                        text: i18n("Type a command  ·  ↓ navigate  ·  /calc expr  ·  Enter run")
                        color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.42)
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.82
                    }

                    ListView {
                        id: commandPaletteList
                        anchors.top: calcResultItem.bottom
                        anchors.topMargin: Kirigami.Units.smallSpacing
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        clip: true
                        model: commandPaletteContainer.filteredCmds
                        currentIndex: -1
                        keyNavigationWraps: true

                        Keys.onReturnPressed: {
                            if (currentIndex >= 0 && currentIndex < model.length) {
                                rootItem.runPaletteCommand(model[currentIndex]);
                            }
                        }
                        Keys.onEscapePressed: {
                            currentIndex = -1;
                            searchField.forceActiveFocus();
                        }

                        highlight: Rectangle {
                            color: root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.18)
                            radius: Kirigami.Units.smallSpacing
                        }
                        highlightMoveDuration: 80

                        delegate: Item {
                            width: commandPaletteList.width
                            height: Kirigami.Units.gridUnit * 3

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 2
                                radius: Kirigami.Units.smallSpacing
                                color: cmdItemHover.containsMouse && commandPaletteList.currentIndex !== index
                                       ? root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.08)
                                       : "transparent"
                                Behavior on color { ColorAnimation { duration: 80 } }
                            }

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: Kirigami.Units.smallSpacing * 2
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Kirigami.Units.smallSpacing

                                Rectangle {
                                    width: Kirigami.Units.gridUnit * 2
                                    height: width
                                    radius: width / 2
                                    color: root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.15)
                                    anchors.verticalCenter: parent.verticalCenter

                                    Kirigami.Icon {
                                        source: modelData.icon
                                        width: Kirigami.Units.iconSizes.small
                                        height: width
                                        anchors.centerIn: parent
                                        animated: false
                                    }
                                }

                                Column {
                                    spacing: 1
                                    anchors.verticalCenter: parent.verticalCenter

                                    Text {
                                        text: "/" + modelData.name
                                        color: Kirigami.Theme.textColor
                                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.95
                                        font.bold: true
                                    }
                                    Text {
                                        text: modelData.desc
                                        color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.6)
                                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.82
                                    }
                                }
                            }

                            MouseArea {
                                id: cmdItemHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    rootItem.runPaletteCommand(modelData);
                                }
                            }
                        }
                    }
                }

                // ── Alt+1-9 hint (subtle, shown when results exist) ──
                Text {
                    anchors.right: parent.right
                    id: shortcutHint
                    anchors.verticalCenter: filterPillsWrapper.verticalCenter
                    anchors.rightMargin: 4
                    visible: root.searching && runnerGrid.count > 0
                             && filterPillsWrapper.height >= implicitHeight + 8
                             && pillsRow.x + pillsRow.implicitWidth + 16 <= x
                             && !searchField.text.startsWith('/')
                             && !searchField.text.startsWith('>')
                    text: i18n("Alt+1–9 to launch")
                    color: root.menuSub
                    font.pixelSize: 12
                }

                // ── Results grid ──
                ItemMultiGridView {
                    id: runnerGrid
                    edgeHovered: scrollEdge.containsMouse && scrollEdge.activeGrid === runnerGrid
                    anchors.top: filterPillsWrapper.bottom
                    anchors.topMargin: Kirigami.Units.smallSpacing
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    visible: !(root.searching && searchField.text.startsWith('/'))
                    clip: true
                    itemColumns: 3
                    cellWidth: Math.max(1, width - Kirigami.Units.gridUnit * 2)
                    cellHeight: root.iconSize + Kirigami.Units.gridUnit + Kirigami.Units.largeSpacing
                    model: runnerModel
                    grabFocus: true
                    focus: root.searching
                    onKeyNavUp: searchField.forceActiveFocus()
                    onKeyNavDown: searchField.forceActiveFocus()
                }

                // ── Empty state ──
                Column {
                    anchors.centerIn: parent
                    visible: root.searching && !emptyStateDelay.running
                             && !searchField.text.startsWith('/') && runnerGrid.count === 0
                    spacing: Kirigami.Units.largeSpacing

                    Kirigami.Icon {
                        source: searchField.text.startsWith('>') && Plasmoid.configuration.enableShellRunner
                                ? "utilities-terminal" : "edit-find-none"
                        width: Kirigami.Units.iconSizes.huge
                        height: width
                        anchors.horizontalCenter: parent.horizontalCenter
                        opacity: 0.4
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: {
                            if (searchField.text.startsWith('>')) {
                                if (!Plasmoid.configuration.enableShellRunner) return i18n("Shell commands are disabled");
                                var cmd = searchField.text.slice(1).trim();
                                return cmd.length > 0
                                    ? i18n("Press Enter to run: %1", cmd)
                                    : i18n("Type a shell command after '>'");
                            }
                            if (kicker.searchRunnerFilter !== "all") {
                                return i18n("No %1 results for \"%2\"",
                                            kicker.searchRunnerFilter, searchField.text);
                            }
                            return i18n("No results for \"%1\"", searchField.text);
                        }
                        color: Kirigami.Theme.textColor
                        opacity: 0.55
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.95
                    }
                }
            }
        }

        // The clipped pages end at the scrollbar. Include the blank margin to its right.
        MouseArea {
            id: scrollEdge
            hoverEnabled: true
            readonly property Item activeGrid: root.searching ? runnerGrid
                : view.currentIndex !== 1 ? null : categoryBar.selected ? filteredAppsGrid
                : allAppsPage.grouped ? allAppsCategoryGrid : allAppsGrid
            anchors.left: view.right
            anchors.right: parent.right
            anchors.top: root.searching ? searchLayer.top : view.top
            anchors.bottom: footer.top
            enabled: activeGrid !== null && activeGrid.visible
            acceptedButtons: Qt.NoButton
            scrollGestureEnabled: true
            onWheel: event => {
                if (activeGrid === allAppsGrid) allAppsGrid.scrollVerticalWheel(event, true);
                else activeGrid.scrollVerticalWheel(event);
            }
        }

        Item {
            id: footer
            width: parent.width
            height: 56
            anchors.bottom: parent.bottom
            clip: true
            Rectangle {
                anchors.fill: parent
                color: root.colorWithAlpha(root.menuInk, 0.035)
            }
            Rectangle {
                width: parent.width; height: 1
                color: root.colorWithAlpha(root.menuInk, 0.15)
            }
            Footer {
                id: footerContent
                anchors.fill: parent
                anchors.leftMargin: root.pageInset - 8
                anchors.rightMargin: root.pageInset - 8
                onTabOut: searchField.forceActiveFocus()
            }
        }

        NumberAnimation {
            id: letterScrollAnim
            target: allAppsGrid
            property: "contentY"
            duration: 220
            easing.type: Easing.OutCubic
        }

        Timer {
            id: overlayTimer
            interval: 700
            repeat: false
            onTriggered: alphabetOverlay.opacity = 0
        }

        Timer {
            id: searchDebounce
            interval: 75
            repeat: false
            onTriggered: {
                runnerModel.query = searchField.text;
            }
        }

        // Don't flash "No results" between the first keystroke and a runner's reply.
        Timer { id: emptyStateDelay; interval: 220 }

        // ── All Apps grid — activation dispatch ──────────────────────────────
        Connections {
            target: allAppsGrid
            function onItemActivated(index, actionId, argument) {
                if (index < 0 || index >= allAppsComboModel.count) return;
                var entry = allAppsComboModel.get(index);
                if (entry.itemType === "folder") {
                    rootItem.toggleFolderExpand(index);
                } else {
                    // App item (regular or indented folder child)
                    if (entry.sourceRow >= 0) {
                        rootItem.flatAppsModel.trigger(entry.sourceRow, "", null);
                        root.toggle();
                    } else {
                        // Indented child — look up row in rootItem.flatAppsModel by favoriteId
                        for (var i = 0; i < rootItem.flatAppsModel.rowCount(); i++) {
                            var midx = rootItem.flatAppsModel.index(i, 0);
                            if (rootItem.flatAppsModel.data(midx, rootItem.kickerFavoriteIdRole) === entry.favoriteId) {
                                rootItem.flatAppsModel.trigger(i, "", null);
                                root.toggle();
                                return;
                            }
                        }
                    }
                }
            }
        }

        // ── All Apps grid: folder edit button dispatch ───────────────────────
        Connections {
            target: allAppsGrid
            function onFolderEditRequested(index) {
                if (index < 0 || index >= allAppsComboModel.count) return
                var entry = allAppsComboModel.get(index)
                if (!entry || entry.itemType !== "folder") return
                var cols = allAppsGrid.visibleCells
                var row = Math.floor(index / cols)
                var itemY = row * allAppsGrid.cellHeight - allAppsGrid.contentY
                var p = allAppsGrid.mapToItem(rootItem, allAppsGrid.width * 0.55,
                                              itemY + allAppsGrid.cellHeight)
                rootItem.openFolderAppPicker(entry.folderIdx, p.x, p.y)
            }
        }

        // ── Folder content popup ─────────────────────────────────────────────
        // Click-outside dismiss layer
        MouseArea {
            id: folderPopupDismiss
            anchors.fill: parent
            z: 198
            visible: folderContentPopup.visible
            onClicked: folderContentPopup.visible = false
        }

        Item {
            id: folderContentPopup
            visible: false
            z: 200
            width: 240
            height: popupBg.height

            function showAt(idx, tileX, tileY, tileW, tileH) {
                folderContentPopup.property_folderIndex = idx;
                var h = popupBg.height;
                x = Math.max(0, Math.min(tileX, rootItem.width - width));
                y = tileY - h - Kirigami.Units.smallSpacing;
                if (y < 0) y = tileY + tileH + Kirigami.Units.smallSpacing;
                visible = true;
            }

            property int property_folderIndex: -1

            Rectangle {
                id: popupBg
                width: parent.width
                height: popupColumn.implicitHeight + Kirigami.Units.largeSpacing * 2
                radius: Kirigami.Units.smallSpacing * 2
                color: Kirigami.Theme.backgroundColor
                border.width: 1
                border.color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.15)

                Column {
                    id: popupColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Kirigami.Units.smallSpacing
                    spacing: 2

                    Text {
                        leftPadding: Kirigami.Units.smallSpacing
                        text: folderContentPopup.property_folderIndex >= 0 && folderContentPopup.property_folderIndex < rootItem.pinnedFoldersData.length
                              ? rootItem.pinnedFoldersData[folderContentPopup.property_folderIndex].name
                              : ""
                        font.bold: true
                        color: Kirigami.Theme.textColor
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.9
                    }

                    Repeater {
                        model: folderContentPopup.property_folderIndex >= 0 && folderContentPopup.property_folderIndex < rootItem.pinnedFoldersData.length
                               ? rootItem.pinnedFoldersData[folderContentPopup.property_folderIndex].items
                               : []

                        delegate: Item {
                            width: folderContentPopup.width - Kirigami.Units.smallSpacing * 2
                            height: Kirigami.Units.gridUnit * 2.5

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 2
                                radius: Kirigami.Units.smallSpacing
                                color: appEntryHover.containsMouse
                                       ? root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.12)
                                       : "transparent"
                                Behavior on color { ColorAnimation { duration: 80 } }
                            }

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: Kirigami.Units.smallSpacing * 2
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Kirigami.Units.smallSpacing

                                Kirigami.Icon {
                                    source: rootItem.iconForId(modelData)
                                    width: Kirigami.Units.iconSizes.small
                                    height: width
                                    animated: false
                                }

                                Text {
                                    text: rootItem.displayNameForId(modelData)
                                    color: Kirigami.Theme.textColor
                                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.9
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            MouseArea {
                                id: appEntryHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    folderContentPopup.visible = false;
                                    rootItem.launchFolderApp(modelData);
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── Create-folder overlay ────────────────────────────────────────────
        Item {
            id: createFolderOverlay
            anchors.fill: parent
            visible: false
            z: 202

            // Dim background
            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: 0.45
                MouseArea { anchors.fill: parent; onClicked: createFolderOverlay.visible = false }
            }

            // Dialog card
            Rectangle {
                id: createDialog
                width: Math.min(340, rootItem.width - Kirigami.Units.largeSpacing * 4)
                height: dialogCol.implicitHeight + Kirigami.Units.largeSpacing * 2
                anchors.centerIn: parent
                radius: Kirigami.Units.smallSpacing * 2
                color: Kirigami.Theme.backgroundColor
                border.width: 1
                border.color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.15)

                Column {
                    id: dialogCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Kirigami.Units.largeSpacing
                    spacing: Kirigami.Units.smallSpacing

                    Text {
                        text: i18n("New Folder")
                        color: Kirigami.Theme.textColor
                        font.bold: true
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1
                    }

                    PC3.TextField {
                        id: newFolderNameField
                        width: parent.width
                        placeholderText: i18n("Folder name")
                    }

                    Text {
                        text: i18n("Choose apps from Pinned:")
                        color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.7)
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.85
                        topPadding: Kirigami.Units.smallSpacing
                    }

                    // App picker list
                    Rectangle {
                        width: parent.width
                        height: 160
                        radius: Kirigami.Units.smallSpacing
                        color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.05)
                        clip: true

                        ListView {
                            id: appPickerListView
                            anchors.fill: parent
                            anchors.margins: 4
                            model: globalFavorites
                            clip: true

                            property var checkedIds: []

                            delegate: Item {
                                width: appPickerListView.width
                                height: Kirigami.Units.gridUnit * 2.5

                                property string favId: model.favoriteId !== undefined ? model.favoriteId : ""
                                property bool isChecked: appPickerListView.checkedIds.indexOf(favId) >= 0

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    radius: Kirigami.Units.smallSpacing
                                    color: pickHover.containsMouse
                                           ? root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.08)
                                           : "transparent"
                                }

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: Kirigami.Units.smallSpacing
                                    anchors.rightMargin: Kirigami.Units.smallSpacing
                                    spacing: Kirigami.Units.smallSpacing

                                    CheckBox {
                                        anchors.verticalCenter: parent.verticalCenter
                                        checked: isChecked
                                        onToggled: {
                                            if (!favId) return;
                                            var arr = appPickerListView.checkedIds.slice();
                                            var idx = arr.indexOf(favId);
                                            if (checked && idx < 0) arr.push(favId);
                                            else if (!checked && idx >= 0) arr.splice(idx, 1);
                                            appPickerListView.checkedIds = arr;
                                        }
                                    }

                                    Kirigami.Icon {
                                        source: model.decoration !== undefined ? model.decoration : ""
                                        width: Kirigami.Units.iconSizes.small
                                        height: width
                                        animated: false
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    Text {
                                        text: model.display !== undefined ? model.display : ""
                                        color: Kirigami.Theme.textColor
                                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.9
                                        elide: Text.ElideRight
                                        width: appPickerListView.width - Kirigami.Units.iconSizes.small
                                               - Kirigami.Units.gridUnit * 2 - Kirigami.Units.smallSpacing * 3
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }

                                MouseArea {
                                    id: pickHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        if (!favId) return;
                                        var arr = appPickerListView.checkedIds.slice();
                                        var idx = arr.indexOf(favId);
                                        if (idx >= 0) arr.splice(idx, 1);
                                        else arr.push(favId);
                                        appPickerListView.checkedIds = arr;
                                    }
                                }
                            }
                        }
                    }

                    // Action buttons
                    RowLayout {
                        width: parent.width

                        Item { Layout.fillWidth: true }

                        PC3.Button {
                            text: i18n("Cancel")
                            onClicked: createFolderOverlay.visible = false
                        }

                        PC3.Button {
                            text: i18n("Create")
                            highlighted: true
                            enabled: newFolderNameField.text.trim().length > 0
                                  && appPickerListView.checkedIds.length > 0
                            onClicked: {
                                var folders = rootItem.pinnedFoldersData.slice();
                                folders.push({
                                    name: newFolderNameField.text.trim(),
                                    items: appPickerListView.checkedIds.slice()
                                });
                                rootItem.pinnedFoldersData = folders;
                                rootItem.saveFolders();
                                createFolderOverlay.visible = false;
                            }
                        }
                    }
                }
            }
        }

        // ── Folder context menu (right-click on tile) ───────────────────────
        Menu {
            id: folderContextMenu
            property int targetIndex: -1

            MenuItem {
                text: i18n("Rename folder")
                icon.name: "edit-rename"
                onTriggered: {
                    var idx = folderContextMenu.targetIndex;
                    if (idx < 0 || idx >= rootItem.pinnedFoldersData.length) return;
                    folderRenameField.text = rootItem.pinnedFoldersData[idx].name;
                    folderRenameOverlay.targetIndex = idx;
                    folderRenameOverlay.visible = true;
                    folderRenameField.forceActiveFocus();
                    folderRenameField.selectAll();
                }
            }

            MenuItem {
                text: i18n("Delete folder")
                icon.name: "delete"
                onTriggered: {
                    var folders = rootItem.pinnedFoldersData.slice();
                    folders.splice(folderContextMenu.targetIndex, 1);
                    rootItem.pinnedFoldersData = folders;
                    rootItem.saveFolders();
                }
            }

            MenuItem {
                text: i18n("Unpin all apps in folder")
                icon.name: "bookmark-remove"
                onTriggered: {
                    if (folderContextMenu.targetIndex < 0) return;
                    var folder = rootItem.pinnedFoldersData[folderContextMenu.targetIndex];
                    if (!folder) return;
                    folder.items.forEach(function(id) {
                        if (globalFavorites.isFavorite(id))
                            globalFavorites.removeFavorite(id);
                    });
                    var folders = rootItem.pinnedFoldersData.slice();
                    folders.splice(folderContextMenu.targetIndex, 1);
                    rootItem.pinnedFoldersData = folders;
                    rootItem.saveFolders();
                }
            }
        }

        // ── Folder rename overlay ────────────────────────────────────────────
        Item {
            id: folderRenameOverlay
            anchors.fill: parent
            visible: false
            z: 202

            property int targetIndex: -1

            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: 0.45
                MouseArea { anchors.fill: parent; onClicked: folderRenameOverlay.visible = false }
            }

            Rectangle {
                width: Math.min(300, rootItem.width - Kirigami.Units.largeSpacing * 4)
                height: renameDialogCol.implicitHeight + Kirigami.Units.largeSpacing * 2
                anchors.centerIn: parent
                radius: Kirigami.Units.smallSpacing * 2
                color: Kirigami.Theme.backgroundColor
                border.width: 1
                border.color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.15)

                Column {
                    id: renameDialogCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Kirigami.Units.largeSpacing
                    spacing: Kirigami.Units.smallSpacing

                    Text {
                        text: i18n("Rename Folder")
                        color: Kirigami.Theme.textColor
                        font.bold: true
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.05
                    }

                    PC3.TextField {
                        id: folderRenameField
                        width: parent.width
                        Keys.onReturnPressed: renameSaveBtn.clicked()
                        Keys.onEscapePressed: folderRenameOverlay.visible = false
                    }

                    RowLayout {
                        width: parent.width
                        Item { Layout.fillWidth: true }
                        PC3.Button {
                            text: i18n("Cancel")
                            onClicked: folderRenameOverlay.visible = false
                        }
                        PC3.Button {
                            id: renameSaveBtn
                            text: i18n("Save")
                            highlighted: true
                            enabled: folderRenameField.text.trim().length > 0
                            onClicked: {
                                var folders = rootItem.pinnedFoldersData.slice();
                                if (folderRenameOverlay.targetIndex >= 0 && folderRenameOverlay.targetIndex < folders.length) {
                                    folders[folderRenameOverlay.targetIndex] = {
                                        name: folderRenameField.text.trim(),
                                        items: folders[folderRenameOverlay.targetIndex].items
                                    };
                                    rootItem.pinnedFoldersData = folders;
                                    rootItem.saveFolders();
                                }
                                folderRenameOverlay.visible = false;
                            }
                        }
                    }
                }
            }
        }

        // ── All Apps folder popup ────────────────────────────────────────────
        MouseArea {
            anchors.fill: parent
            z: 199
            visible: allAppsFolderPopup.visible
            onClicked: allAppsFolderPopup.visible = false
        }

        Item {
            id: allAppsFolderPopup
            visible: false
            z: 200
            width: 240
            height: aafPopupBg.height

            property int folderIndex: -1

            function showAt(idx, tileX, tileY, tileW, tileH) {
                folderIndex = idx;
                var h = aafPopupBg.height;
                x = Math.max(0, Math.min(tileX, rootItem.width - width));
                y = tileY - h - Kirigami.Units.smallSpacing;
                if (y < 0) y = tileY + tileH + Kirigami.Units.smallSpacing;
                visible = true;
            }

            Rectangle {
                id: aafPopupBg
                width: parent.width
                height: aafPopupCol.implicitHeight + Kirigami.Units.largeSpacing * 2
                radius: Kirigami.Units.smallSpacing * 2
                color: Kirigami.Theme.backgroundColor
                border.width: 1
                border.color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.15)

                Column {
                    id: aafPopupCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Kirigami.Units.smallSpacing
                    spacing: 2

                    Text {
                        leftPadding: Kirigami.Units.smallSpacing
                        text: allAppsFolderPopup.folderIndex >= 0
                              && allAppsFolderPopup.folderIndex < rootItem.allAppsFoldersData.length
                              ? rootItem.allAppsFoldersData[allAppsFolderPopup.folderIndex].name : ""
                        font.bold: true
                        color: Kirigami.Theme.textColor
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.9
                    }

                    Repeater {
                        model: allAppsFolderPopup.folderIndex >= 0
                               && allAppsFolderPopup.folderIndex < rootItem.allAppsFoldersData.length
                               ? rootItem.allAppsFoldersData[allAppsFolderPopup.folderIndex].items : []

                        delegate: Item {
                            width: allAppsFolderPopup.width - Kirigami.Units.smallSpacing * 2
                            height: Kirigami.Units.gridUnit * 2.5

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 2
                                radius: Kirigami.Units.smallSpacing
                                color: aafAppHover.containsMouse
                                       ? root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.12) : "transparent"
                                Behavior on color { ColorAnimation { duration: 80 } }
                            }

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: Kirigami.Units.smallSpacing * 2
                                anchors.right: removeFromFolderBtn.left
                                anchors.rightMargin: Kirigami.Units.smallSpacing
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Kirigami.Units.smallSpacing

                                Kirigami.Icon {
                                    source: rootItem.iconForId(modelData)
                                    width: Kirigami.Units.iconSizes.small; height: width
                                    animated: false
                                }
                                Text {
                                    text: rootItem.displayNameForId(modelData)
                                    color: Kirigami.Theme.textColor
                                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.9
                                    elide: Text.ElideRight
                                    width: allAppsFolderPopup.width - Kirigami.Units.iconSizes.small
                                           - Kirigami.Units.gridUnit * 3.5
                                }
                            }

                            // Remove-from-folder × button
                            Text {
                                id: removeFromFolderBtn
                                anchors.right: parent.right
                                anchors.rightMargin: Kirigami.Units.smallSpacing * 2
                                anchors.verticalCenter: parent.verticalCenter
                                text: "×"
                                color: removeHover.containsMouse
                                       ? Kirigami.Theme.negativeTextColor
                                       : root.colorWithAlpha(Kirigami.Theme.textColor, 0.35)
                                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1
                                visible: aafAppHover.containsMouse || removeHover.containsMouse

                                MouseArea {
                                    id: removeHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        var fi = allAppsFolderPopup.folderIndex;
                                        if (fi < 0 || fi >= rootItem.allAppsFoldersData.length) return;
                                        var folders = rootItem.allAppsFoldersData.slice();
                                        var folder = folders[fi];
                                        var idx = folder.items.indexOf(modelData);
                                        if (idx < 0) return;
                                        var newItems = folder.items.slice();
                                        newItems.splice(idx, 1);
                                        folders[fi] = { name: folder.name, items: newItems, createdAt: folder.createdAt || 0 };
                                        rootItem.allAppsFoldersData = folders;
                                        rootItem.saveAllAppsFolders();
                                    }
                                }
                            }

                            MouseArea {
                                id: aafAppHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    allAppsFolderPopup.visible = false;
                                    rootItem.launchFolderApp(modelData);
                                }
                            }
                        }
                    }

                    // Empty state
                    Text {
                        visible: allAppsFolderPopup.folderIndex >= 0
                                 && allAppsFolderPopup.folderIndex < rootItem.allAppsFoldersData.length
                                 && rootItem.allAppsFoldersData[allAppsFolderPopup.folderIndex].items.length === 0
                        leftPadding: Kirigami.Units.smallSpacing
                        topPadding: Kirigami.Units.smallSpacing
                        bottomPadding: Kirigami.Units.smallSpacing
                        text: i18n("Drag apps here to add them")
                        color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.45)
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.85
                        font.italic: true
                    }
                }
            }
        }

        // ── All Apps folder context menu ─────────────────────────────────────
        Menu {
            id: allAppsFolderContextMenu
            property int targetIndex: -1

            MenuItem {
                text: i18n("Rename folder")
                icon.name: "edit-rename"
                onTriggered: {
                    var idx = allAppsFolderContextMenu.targetIndex;
                    if (idx < 0 || idx >= rootItem.allAppsFoldersData.length) return;
                    aafRenameField.text = rootItem.allAppsFoldersData[idx].name;
                    aafRenameOverlay.targetIndex = idx;
                    aafRenameOverlay.visible = true;
                    aafRenameField.forceActiveFocus();
                    aafRenameField.selectAll();
                }
            }

            MenuItem {
                text: i18n("Delete folder")
                icon.name: "delete"
                onTriggered: {
                    var folders = rootItem.allAppsFoldersData.slice();
                    folders.splice(allAppsFolderContextMenu.targetIndex, 1);
                    rootItem.allAppsFoldersData = folders;
                    rootItem.saveAllAppsFolders();
                }
            }
        }

        // ── Create All Apps folder overlay ───────────────────────────────────
        Item {
            id: createAllAppsFolderOverlay
            anchors.fill: parent
            visible: false
            z: 202

            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: 0.45
                MouseArea { anchors.fill: parent; onClicked: createAllAppsFolderOverlay.visible = false }
            }

            Rectangle {
                width: Math.min(300, rootItem.width - Kirigami.Units.largeSpacing * 4)
                height: aafCreateCol.implicitHeight + Kirigami.Units.largeSpacing * 2
                anchors.centerIn: parent
                radius: Kirigami.Units.smallSpacing * 2
                color: Kirigami.Theme.backgroundColor
                border.width: 1
                border.color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.15)

                Column {
                    id: aafCreateCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Kirigami.Units.largeSpacing
                    spacing: Kirigami.Units.smallSpacing

                    Text {
                        text: i18n("New Folder")
                        color: Kirigami.Theme.textColor
                        font.bold: true
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1
                    }

                    PC3.TextField {
                        id: newAllAppsFolderNameField
                        width: parent.width
                        placeholderText: i18n("Folder name")
                        Keys.onReturnPressed: {
                            if (text.trim().length > 0) aafCreateBtn.clicked()
                        }
                        Keys.onEscapePressed: createAllAppsFolderOverlay.visible = false
                    }

                    Text {
                        text: i18n("Drag apps from the list onto this folder to add them.")
                        color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.6)
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.82
                        wrapMode: Text.Wrap
                        width: parent.width
                    }

                    RowLayout {
                        width: parent.width
                        Item { Layout.fillWidth: true }
                        PC3.Button {
                            text: i18n("Cancel")
                            onClicked: createAllAppsFolderOverlay.visible = false
                        }
                        PC3.Button {
                            id: aafCreateBtn
                            text: i18n("Create")
                            highlighted: true
                            enabled: newAllAppsFolderNameField.text.trim().length > 0
                            onClicked: {
                                var folders = rootItem.allAppsFoldersData.slice();
                                folders.push({
                                    name: newAllAppsFolderNameField.text.trim(),
                                    items: [],
                                    createdAt: Date.now()
                                });
                                rootItem.allAppsFoldersData = folders;
                                rootItem.saveAllAppsFolders();
                                createAllAppsFolderOverlay.visible = false;
                            }
                        }
                    }
                }
            }
        }

        // ── All Apps folder rename overlay ───────────────────────────────────
        Item {
            id: aafRenameOverlay
            anchors.fill: parent
            visible: false
            z: 202
            property int targetIndex: -1

            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: 0.45
                MouseArea { anchors.fill: parent; onClicked: aafRenameOverlay.visible = false }
            }

            Rectangle {
                width: Math.min(300, rootItem.width - Kirigami.Units.largeSpacing * 4)
                height: aafRenameCol.implicitHeight + Kirigami.Units.largeSpacing * 2
                anchors.centerIn: parent
                radius: Kirigami.Units.smallSpacing * 2
                color: Kirigami.Theme.backgroundColor
                border.width: 1
                border.color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.15)

                Column {
                    id: aafRenameCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Kirigami.Units.largeSpacing
                    spacing: Kirigami.Units.smallSpacing

                    Text {
                        text: i18n("Rename Folder")
                        color: Kirigami.Theme.textColor
                        font.bold: true
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1
                    }

                    PC3.TextField {
                        id: aafRenameField
                        width: parent.width
                        Keys.onReturnPressed: aafRenameConfirmBtn.clicked()
                        Keys.onEscapePressed: aafRenameOverlay.visible = false
                    }

                    RowLayout {
                        width: parent.width
                        Item { Layout.fillWidth: true }
                        PC3.Button {
                            text: i18n("Cancel")
                            onClicked: aafRenameOverlay.visible = false
                        }
                        PC3.Button {
                            id: aafRenameConfirmBtn
                            text: i18n("Rename")
                            highlighted: true
                            enabled: aafRenameField.text.trim().length > 0
                            onClicked: {
                                var idx = aafRenameOverlay.targetIndex;
                                var folders = rootItem.allAppsFoldersData.slice();
                                if (idx >= 0 && idx < folders.length) {
                                    folders[idx] = {
                                        name: aafRenameField.text.trim(),
                                        items: folders[idx].items,
                                        createdAt: folders[idx].createdAt || 0
                                    };
                                    rootItem.allAppsFoldersData = folders;
                                    rootItem.saveAllAppsFolders();
                                }
                                aafRenameOverlay.visible = false;
                            }
                        }
                    }
                }
            }
        }

        // ── All Apps folder app-picker popup ────────────────────────────────
        MouseArea {
            anchors.fill: parent
            z: 204
            visible: folderAppPickerPopup.visible
            onClicked: {
                folderAppPickerPopup.visible = false
                if (rootItem._needsComboRebuild) {
                    rootItem._needsComboRebuild = false
                    rootItem.buildAllAppsCombo()
                }
            }
        }

        Item {
            id: folderAppPickerPopup
            visible: false
            z: 205
            width: 300
            height: 400

            property int folderIndex: -1

            function openForFolder(idx, px, py) {
                folderIndex = idx
                pickerSearchField.text = ""
                rebuildPickerModel()
                var popW = width, popH = height
                x = Math.max(4, Math.min(px - popW / 2, rootItem.width - popW - 4))
                var yAbove = py - popH - 4
                y = yAbove >= 4 ? yAbove : Math.min(py + 4, rootItem.height - popH - 4)
                y = Math.max(4, y)
                visible = true
                pickerSearchField.forceActiveFocus()
            }

            function rebuildPickerModel() {
                pickerAppsModel.clear()
                if (folderIndex < 0 || folderIndex >= rootItem.allAppsFoldersData.length) return
                var folder = rootItem.allAppsFoldersData[folderIndex]
                var folderItems = folder.items || []
                var otherIds = {}
                for (var fi = 0; fi < rootItem.allAppsFoldersData.length; fi++) {
                    if (fi === folderIndex) continue
                    var f = rootItem.allAppsFoldersData[fi]
                    if (f.items) for (var j = 0; j < f.items.length; j++) otherIds[f.items[j]] = true
                }
                for (var i = 0; i < rootItem.flatAppsModel.rowCount(); i++) {
                    var midx = rootItem.flatAppsModel.index(i, 0)
                    var fid = rootItem.flatAppsModel.data(midx, rootItem.kickerFavoriteIdRole) || ""
                    if (!fid || otherIds[fid]) continue
                    pickerAppsModel.append({
                        appName: rootItem.flatAppsModel.data(midx, rootItem.kickerDisplayRole) || rootItem.displayNameForId(fid),
                        appIcon: rootItem.flatAppsModel.data(midx, rootItem.kickerDecorationRole) || rootItem.iconForId(fid),
                        appId: fid,
                        inFolder: folderItems.indexOf(fid) >= 0
                    })
                }
            }

            function toggleApp(appId) {
                if (folderIndex < 0 || folderIndex >= rootItem.allAppsFoldersData.length) return
                var folders = rootItem.allAppsFoldersData.slice()
                var folder = folders[folderIndex]
                var items = (folder.items || []).slice()
                var pos = items.indexOf(appId)
                var nowIn = pos < 0
                if (pos >= 0) items.splice(pos, 1)
                else items.push(appId)
                folders[folderIndex] = { name: folder.name, items: items, createdAt: folder.createdAt || 0 }
                rootItem.allAppsFoldersData = folders
                rootItem.saveAllAppsFolders()
                for (var i = 0; i < pickerAppsModel.count; i++) {
                    var e = pickerAppsModel.get(i)
                    if (e.appId === appId) {
                        pickerAppsModel.set(i, { appName: e.appName, appIcon: e.appIcon, appId: appId, inFolder: nowIn })
                        break
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: Kirigami.Units.smallSpacing * 2
                color: Kirigami.Theme.backgroundColor
                border.width: 1
                border.color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.18)

                Column {
                    id: pickerFrameCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Kirigami.Units.largeSpacing
                    spacing: Kirigami.Units.smallSpacing

                    Text {
                        width: parent.width
                        text: folderAppPickerPopup.folderIndex >= 0
                              && folderAppPickerPopup.folderIndex < rootItem.allAppsFoldersData.length
                              ? i18n("Add apps — %1", rootItem.allAppsFoldersData[folderAppPickerPopup.folderIndex].name)
                              : i18n("Add apps to folder")
                        color: Kirigami.Theme.textColor
                        font.bold: true
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.9
                        elide: Text.ElideRight
                    }

                    PC3.TextField {
                        id: pickerSearchField
                        width: parent.width
                        placeholderText: i18n("Filter…")
                        Keys.onEscapePressed: {
                            folderAppPickerPopup.visible = false
                            if (rootItem._needsComboRebuild) {
                                rootItem._needsComboRebuild = false
                                rootItem.buildAllAppsCombo()
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 310
                        color: root.colorWithAlpha(Kirigami.Theme.textColor, 0.04)
                        radius: Kirigami.Units.smallSpacing
                        clip: true

                        ListView {
                            id: pickerListView
                            anchors.fill: parent
                            anchors.margins: 2
                            model: pickerAppsModel
                            clip: true

                            PC3.ScrollBar.vertical: MenuScrollBar {
                                leftPadding: 0
                                rightPadding: 0
                                width: 6
                            }

                            delegate: Item {
                                readonly property bool matchesSearch: {
                                    var q = pickerSearchField.text.toLowerCase()
                                    return q === "" || model.appName.toLowerCase().indexOf(q) >= 0
                                }
                                width: pickerListView.width
                                height: matchesSearch ? Math.round(Kirigami.Units.gridUnit * 2.2) : 0
                                clip: true
                                visible: matchesSearch

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    radius: Kirigami.Units.smallSpacing
                                    color: pickerRowHover.containsMouse
                                           ? root.colorWithAlpha(Kirigami.Theme.highlightColor, 0.12)
                                           : "transparent"
                                    Behavior on color { ColorAnimation { duration: 80 } }
                                }

                                Kirigami.Icon {
                                    id: pickerAppIcon
                                    anchors.left: parent.left
                                    anchors.leftMargin: Kirigami.Units.smallSpacing * 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    source: model.appIcon
                                    width: Kirigami.Units.iconSizes.small
                                    height: width
                                    animated: false
                                }

                                Text {
                                    anchors.left: pickerAppIcon.right
                                    anchors.leftMargin: Kirigami.Units.smallSpacing
                                    anchors.right: pickerCheckRect.left
                                    anchors.rightMargin: Kirigami.Units.smallSpacing
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: model.appName
                                    color: Kirigami.Theme.textColor
                                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.9
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    id: pickerCheckRect
                                    anchors.right: parent.right
                                    anchors.rightMargin: Kirigami.Units.smallSpacing * 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Kirigami.Units.gridUnit
                                    height: width
                                    radius: 3
                                    border.width: 1.5
                                    border.color: model.inFolder
                                                  ? Kirigami.Theme.highlightColor
                                                  : root.colorWithAlpha(Kirigami.Theme.textColor, 0.35)
                                    color: model.inFolder ? Kirigami.Theme.highlightColor : "transparent"
                                    Behavior on color { ColorAnimation { duration: 80 } }
                                    Behavior on border.color { ColorAnimation { duration: 80 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "✓"
                                        color: "white"
                                        font.pixelSize: parent.width * 0.62
                                        visible: model.inFolder
                                    }
                                }

                                MouseArea {
                                    id: pickerRowHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: folderAppPickerPopup.toggleApp(model.appId)
                                }
                            }
                        }
                    }
                }
            }

            ListModel { id: pickerAppsModel }
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Control) {
                rootItem.ctrlHeld = true;
            }
            if (event.modifiers & Qt.ShiftModifier && event.text !== "") {
                searchField.focus = true;
                return;
            }
            // Ctrl+1..9 — quick-launch pinned apps on current page
            if (event.modifiers === Qt.ControlModifier) {
                var digit = event.key - Qt.Key_1;
                if (digit >= 0 && digit <= 8) {
                    var perPage = rootItem.pinnedItemsPerPage;
                    var appIdx = rootItem.pinnedCurrentPage * perPage + digit;
                    if (rootItem.pinsShown && !root.searching && view.currentIndex === 0 && digit < perPage && appIdx < globalFavoritesGrid.count) {
                        event.accepted = true;
                        const pins = globalFavoritesGrid.model;
                        const appId = pins.data(pins.index(appIdx, 0), rootItem.kickerFavoriteIdRole);
                        if (appId) rootItem.recordLaunch(appId);
                        pins.trigger(appIdx, "", null);
                        root.toggle();
                    }
                    return;
                }
            }
            // Alt+1-9 — quick-launch Nth search result
            if (root.searching && event.modifiers === Qt.AltModifier) {
                var altDigit = event.key - Qt.Key_1;
                if (altDigit >= 0 && altDigit <= 8) {
                    event.accepted = true;
                    var resultCount = 0;
                    for (var si = 0; si < runnerGrid.count; si++) {
                        var sg = runnerGrid.subGridAt(si);
                        if (!sg) continue;
                        if (resultCount + sg.count > altDigit) {
                            var localIdx = altDigit - resultCount;
                            if ("trigger" in sg.model) {
                                sg.model.trigger(localIdx, "", null);
                                root.toggle();
                            }
                            return;
                        }
                        resultCount += sg.count;
                    }
                    return;
                }
            }

            if (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_F) {
                event.accepted = true;
                searchField.focus = true;
                return;
            }
            if (event.key === Qt.Key_Escape) {
                event.accepted = true;
                if (root.searching) {
                    searchField.clear();
                    searchField.forceActiveFocus();
                } else if (categoryBar.selected) {
                    categoryBar.selected = null;
                    searchField.forceActiveFocus();
                } else if (view.currentIndex === 1 && rootItem.startPage === 0) {
                    view.currentIndex = 0;
                    searchField.focus = true;
                } else {
                    root.visible = false;
                }
                return;
            }

            if (searchField.focus) {
                return;
            }

            if (event.key === Qt.Key_Backspace) {
                event.accepted = true;
                searchField.backspace();
            } else if (event.text !== "") {
                event.accepted = true;
                searchField.appendText(event.text);
            }
        }

        Keys.onReleased: event => {
            if (event.key === Qt.Key_Control) {
                rootItem.ctrlHeld = false;
            }
        }
    }

    function setModels() {
        // Row order: [RecentApps(0), RecentDocs(1 if enabled), AllApps(1 or 2)]
        recentAppsListView.model = rootModel.modelForRow(0);
        var allAppsRow = Plasmoid.configuration.showRecentDocs ? 2 : 1;
        rootItem.flatAppsModel = rootModel.modelForRow(allAppsRow);
        allAppsGrid.model = allAppsComboModel;
        rootItem.buildAllAppsCombo();
        documentsGrid.model = Plasmoid.configuration.showRecentDocs ? rootModel.modelForRow(1) : null;
    }

    property bool categoryModelLoaded: false

    function setCategoryModel() {
        allAppsCategoryGrid.model = categoryRootModel;
    }

    function ensureCategoryModel() {
        if (!categoryModelLoaded) {
            categoryModelLoaded = true;
            categoryRootModel.appletInterface = kicker;
            categoryRootModel.refreshed.connect(setCategoryModel);
            categoryRootModel.refresh();
        }
    }

    function scrollToLetter(letter) {
        if (allAppsComboModel.count === 0) return;

        alphabetOverlay.currentLetter = letter;
        alphabetOverlay.opacity = 1;
        overlayTimer.restart();

        var targetIndex = -1;
        for (var i = 0; i < allAppsComboModel.count; i++) {
            var entry = allAppsComboModel.get(i);
            if (entry.indented) continue;  // skip expanded folder children
            var name = entry.display;
            if (name && name.length > 0) {
                var c = name[0].toUpperCase();
                if (letter === "#") {
                    if (c < "A" || c > "Z") { targetIndex = i; break; }
                } else if (c === letter) {
                    targetIndex = i; break;
                }
            }
        }
        if (targetIndex < 0) return;

        var columns = allAppsGrid.visibleCells;
        var targetY = Math.floor(targetIndex / columns) * allAppsGrid.cellHeight;
        var maxY = Math.max(0, allAppsGrid.contentHeight - allAppsGrid.height);
        targetY = Math.min(targetY, maxY);

        allAppsGrid.currentIndex = -1;
        letterScrollAnim.stop();
        letterScrollAnim.to = targetY;
        letterScrollAnim.start();
    }

    Component.onCompleted: {
        rootModel.refreshed.connect(setModels);
        reset();
        rootModel.refresh();
    }
}
