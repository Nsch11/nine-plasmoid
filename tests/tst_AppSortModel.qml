// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtQml.Models
import QtTest
import "../contents/ui"

Item {
    width: 360
    height: 360

    ListModel {
        id: apps
        property QtObject favoritesModel: QtObject {}
    }
    ListModel {
        id: replacement
        ListElement { display: "Able" }
        ListElement { display: "Zoom" }
    }
    component Entry: Item {
        readonly property int cell: DelegateModel.itemsIndex
        readonly property int row: model.index
        readonly property string label: model.display
    }
    Component { id: tiles; Entry {} }
    Component { id: columns; Entry {} }
    GridView {
        id: grid
        anchors.fill: parent
        cellWidth: 120
        cellHeight: 40
        model: AppSortModel {
            id: sorted
            sourceModel: apps
            sortMode: 1
            delegate: tiles
        }
    }

    TestCase {
        name: "AppSortModel"
        when: windowShown

        function init() {
            apps.clear();
            apps.append({display: "Bee", description: "Video", favoriteId: "applications:b.desktop", url: ""});
            apps.append({display: "Ace", description: "Audio", favoriteId: "a.desktop", url: ""});
            apps.append({display: "Zen", description: "Audio", favoriteId: "", url: "file:///z.desktop"});
            sorted.dates = {"b.desktop": 100, "z.desktop": 200};
            sorted.sourceModel = apps;
            sorted.sortMode = 1;
        }

        function checkOrder(expected) {
            tryVerify(() => {
                if (grid.count !== expected.length) return false;
                for (let i = 0; i < expected.length; ++i) {
                    const item = grid.itemAtIndex(i);
                    if (!item || item.cell !== i || item.row !== expected[i]) return false;
                    if (item.label !== sorted.sourceModel.get(item.row).display) return false;
                }
                return true;
            }, 1000, "Expected source rows " + expected);
        }

        function test_layoutChange() {
            checkOrder([2, 0, 1]);
            sorted.delegate = columns;
            wait(0);
            checkOrder([2, 0, 1]);
            sorted.delegate = tiles;
            wait(0);
            checkOrder([2, 0, 1]);
        }

        function test_modes() {
            checkOrder([2, 0, 1]);
            compare(sorted.favoritesModel, apps.favoritesModel);
            sorted.sortMode = 2;  // Newest first, unknown dates last in both directions.
            checkOrder([2, 0, 1]);
            sorted.sortMode = 3;
            checkOrder([0, 2, 1]);
            sorted.dates = {"a.desktop": 20, "b.desktop": 40};
            checkOrder([1, 0, 2]);
            sorted.sortMode = 4;
            checkOrder([1, 2, 0]);
            sorted.sortMode = 0;
            checkOrder([0, 1, 2]);
            apps.move(2, 0, 1);
            checkOrder([0, 1, 2]);
            compare(grid.itemAtIndex(0).label, "Zen");
        }

        function test_liveChanges() {
            checkOrder([2, 0, 1]);
            apps.setProperty(0, "display", "Zoo");
            checkOrder([0, 2, 1]);
            apps.insert(0, {display: "Zen"});
            checkOrder([1, 0, 3, 2]);
            apps.remove(1);
            checkOrder([0, 2, 1]);
            apps.move(0, 2, 1);
            checkOrder([1, 2, 0]);
            sorted.sourceModel = null;
            checkOrder([]);
            sorted.sourceModel = replacement;
            checkOrder([1, 0]);
            sorted.sortMode = -1;
            checkOrder([0, 1]);
        }
    }
}
