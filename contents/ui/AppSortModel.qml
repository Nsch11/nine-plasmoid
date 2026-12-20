// NINE contributors modified this file on 2026-12-21. See SOURCES.md.
// SPDX-License-Identifier: GPL-2.0-or-later
import QtQml
import QtQml.Models
import "AppOrder.js" as AppOrder

// Reorder delegates only. Kicker keeps the source rows, lazy action lists and icons.
// model.index remains the source row. DelegateModel.itemsIndex is the visible cell.
DelegateModel {
    id: viewModel

    property var sourceModel: null
    model: sourceModel
    property int sortMode: -1
    property var dates: ({})
    readonly property var favoritesModel: sourceModel && "favoritesModel" in sourceModel ? sourceModel.favoritesModel : null

    // After a group move, Qt can retain its ordering even when the source
    // moves a row. Keep following source moves after restoring default order.
    property bool movedItems: false

    function reorder() {
        if (!sourceModel || items.count < 2) return;
        const rows = [];
        for (let i = 0; i < items.count; ++i)
            rows.push(items.get(i));

        const mode = sortMode;
        const stamps = dates;
        rows.sort((a, b) => {
            const order = mode > 0 ? AppOrder.compare(a.model, b.model, mode, stamps) : 0;
            return order || a.model.index - b.model.index;
        });

        // The group handles track moves, so every source role stays live.
        for (let i = 0; i < rows.length; ++i) {
            const from = rows[i].itemsIndex;
            if (from !== i) {
                movedItems = true;
                items.move(from, i);
            }
        }
    }

    onDelegateChanged: if (sortMode > 0) Qt.callLater(reorder)
    onSortModeChanged: if (sortMode > 0 || movedItems) Qt.callLater(reorder)
    onSourceModelChanged: {
        movedItems = false;
        if (sortMode > 0) Qt.callLater(reorder);
    }
    onDatesChanged: if (sortMode === 2 || sortMode === 3) Qt.callLater(reorder)

    // Coalesce updates after the source model has finished notifying the view.
    readonly property Connections sourceChanges: Connections {
        target: viewModel.sortMode > 0 || viewModel.movedItems ? viewModel.sourceModel : null
        function onRowsInserted() { Qt.callLater(viewModel.reorder); }
        function onRowsRemoved() { Qt.callLater(viewModel.reorder); }
        function onRowsMoved() { Qt.callLater(viewModel.reorder); }
        function onModelReset() { Qt.callLater(viewModel.reorder); }
        function onLayoutChanged() { Qt.callLater(viewModel.reorder); }
        function onDataChanged() { if (viewModel.sortMode > 0) Qt.callLater(viewModel.reorder); }
    }
}
