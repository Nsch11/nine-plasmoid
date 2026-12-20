// NINE contributors modified this file on 2026-12-20. See SOURCES.md.
// SPDX-License-Identifier: GPL-2.0-or-later
import QtQml
import QtQml.Models
import "AppOrder.js" as AppOrder

SortFilterProxyModel {
    id: proxy
    property int sortMode: 0
    property var dates: ({})
    readonly property var favoritesModel: model && "favoritesModel" in model ? model.favoritesModel : null

    function trigger(row, actionId, argument) {
        const source = mapToSource(index(row, 0));
        return source.valid && model && model.trigger(source.row, actionId, argument);
    }

    onSortModeChanged: if (model) invalidateSorter()
    onDatesChanged: if (model && (sortMode === 2 || sortMode === 3)) invalidateSorter()
    sorters: [
        FunctionSorter {
            component RoleData: QtObject {
                property string display
                property string description
                property string favoriteId
                property url url
            }
            function sort(lhs: RoleData, rhs: RoleData): int {
                return AppOrder.compare(lhs, rhs, proxy.sortMode, proxy.dates);
            }
        }
    ]
}
