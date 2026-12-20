// NINE contributors modified this file on 2026-12-20. See SOURCES.md.
// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtCore
import Qt.labs.folderlistmodel

Item {
    id: cache
    visible: false
    property bool active: false
    property var dates: ({})
    onActiveChanged: if (!active) dates = ({})

    // One asynchronous directory listing per local application path, shared across views.
    Instantiator {
        id: directories
        model: cache.active ? StandardPaths.standardLocations(StandardPaths.ApplicationsLocation) : []
        delegate: FolderListModel {
            required property url modelData
            folder: modelData
            showDirs: false
            nameFilters: ["*.desktop"]
            onCountChanged: refresh.restart()
            onStatusChanged: if (status === FolderListModel.Ready) refresh.restart()
            onDataChanged: refresh.restart()
        }
    }

    Timer {
        id: refresh
        interval: 80
        onTriggered: {
            if (!cache.active) return;
            const result = Object.create(null);
            for (let i = 0; i < directories.count; ++i) {
                const dir = directories.objectAt(i);
                if (!dir || dir.status !== FolderListModel.Ready || dir.folder.toString() !== dir.modelData.toString()) continue;
                for (let n = 0; n < dir.count; ++n) {
                    const name = dir.get(n, "fileName");
                    const modified = dir.get(n, "fileModified");
                    if (!result[name] && modified) result[name] = modified.getTime();
                }
            }
            cache.dates = result;
        }
    }
}
