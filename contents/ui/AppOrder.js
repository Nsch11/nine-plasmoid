// NINE contributors modified this file on 2026-12-20. See SOURCES.md.
// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

function timestamp(row, dates) {
    if (row.itemType === "folder") return row.createdAt || 0;
    const key = String(row.favoriteId || "").replace(/^applications:/, "").split("/").pop();
    return dates[key] || dates[String(row.url || "").split("/").pop()] || 0;
}

function compare(a, b, mode, dates) {
    if (mode === 2 || mode === 3) {
        const left = timestamp(a, dates), right = timestamp(b, dates);
        if (!left !== !right) return left ? -1 : 1;
        if (left !== right) return (left < right ? -1 : 1) * (mode === 2 ? -1 : 1);
    }
    if (mode === 4) {
        if ((a.itemType === "folder") !== (b.itemType === "folder"))
            return a.itemType === "folder" ? -1 : 1;
        const byType = String(a.description || "").localeCompare(String(b.description || ""));
        if (byType) return byType;
    }
    const byName = String(a.display || "").localeCompare(String(b.display || ""));
    return mode === 1 ? -byName : byName;
}
