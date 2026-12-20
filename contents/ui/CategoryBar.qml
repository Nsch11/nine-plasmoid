// NINE contributors modified this file on 2026-12-20. See SOURCES.md.
// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

// A single row. Only whole buttons are shown, even with long translated labels.
FocusScope {
    id: bar
    required property var sections
    required property bool browsing
    property Item selected: null
    signal pick(Item section)
    readonly property int gap: 6
    readonly property int arrow: 26
    readonly property int room: Math.max(0, width - (all.visible ? all.width + gap : 0))
    readonly property bool overflow: total > room
    readonly property int span: Math.max(1, room - (overflow ? 2 * arrow : 0))
    readonly property var offsets: {
        const points = [0];
        for (const section of sections)
            points.push(points[points.length - 1] + Math.ceil(metrics.advanceWidth(section.title)) + 22 + gap);
        return points;
    }
    readonly property int total: offsets[offsets.length - 1] - gap
    property int first: 0
    readonly property int last: {
        let i = first;
        while (i + 1 < sections.length && offsets[i+2] - offsets[first] - gap <= span) ++i;
        return i;
    }
    // Backfill the final page. Do not wrap at either end.
    function moveTo(i) {
        i = Math.max(0, Math.min(i, sections.length - 1));
        while (i > 0 && total - offsets[i-1] <= span) --i;
        first = i;
    }
    function reveal() {
        const i = sections.indexOf(selected);
        if (i < 0) { moveTo(0); return; }
        if (i < first || i > last) moveTo(i);
    }
    onSpanChanged: Qt.callLater(reveal)
    onSelectedChanged: Qt.callLater(reveal)
    onSectionsChanged: {
        if (selected && !sections.includes(selected)) selected = null;
        if (first >= sections.length) first = 0;
        Qt.callLater(reveal);
    }

    FontMetrics {
        id: metrics
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    component Chip: PC3.Button {
        id: chip
        property bool active: false
        height: 28
        font: metrics.font
        Accessible.name: text
        Accessible.checkable: true
        Accessible.checked: active
        background: Rectangle {
            radius: height / 2
            color: chip.active ? root.colorWithAlpha(Kirigami.Theme.highlightColor, root.darkMenu ? 0.32 : 0.20)
                : root.colorWithAlpha(root.menuInk, chip.down ? 0.18 : chip.hovered ? 0.14 : 0.075)
            border.width: chip.visualFocus ? 2 : chip.active ? 1 : 0
            border.color: chip.visualFocus ? root.focusRing : root.colorWithAlpha(root.focusRing, 0.48)
        }
        leftPadding: 9
        rightPadding: 9
        topPadding: 0
        bottomPadding: 0
        contentItem: Text {
            text: chip.text
            textFormat: Text.PlainText
            font: chip.font
            color: root.menuInk
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        PC3.ToolTip.text: text
        PC3.ToolTip.visible: hovered && contentItem.truncated
    }

    Chip {
        id: all
        visible: bar.browsing
        anchors.verticalCenter: parent.verticalCenter
        width: Math.ceil(metrics.advanceWidth(text)) + 22
        text: i18n("All")
        active: !bar.selected
        onClicked: { bar.moveTo(0); bar.pick(null); }
    }

    component Arrow: PC3.ToolButton {
        required property int direction
        width: bar.arrow
        height: 28
        anchors.verticalCenter: parent.verticalCenter
        visible: bar.overflow
        icon.name: direction < 0 ? "go-previous" : "go-next"
        icon.width: 16
        icon.height: 16
        enabled: direction < 0 ? bar.first > 0 : bar.last < bar.sections.length - 1
        Accessible.name: direction < 0 ? i18n("Previous") : i18n("Next")
        onClicked: bar.moveTo(bar.first + direction)
    }
    Arrow { direction: -1; x: bar.width - bar.room }
    Arrow { direction: 1; anchors.right: parent.right }

    Item {
        x: bar.width - bar.room + (bar.overflow ? bar.arrow : 0)
        width: bar.span
        height: parent.height
        clip: true
        Repeater {
            model: bar.sections
            delegate: Chip {
                required property int index
                required property var modelData
                anchors.verticalCenter: parent.verticalCenter
                x: bar.offsets[index] - bar.offsets[bar.first]
                width: Math.min(bar.span, bar.offsets[index+1] - bar.offsets[index] - bar.gap)
                text: modelData ? modelData.title : ""
                active: bar.selected === modelData
                readonly property bool inside: index >= bar.first && index <= bar.last
                opacity: inside ? 1 : 0
                enabled: inside
                visible: inside || opacity > 0
                onClicked: bar.pick(active ? null : modelData)
                Behavior on x { NumberAnimation { duration: Math.min(140, Kirigami.Units.longDuration); easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: Math.min(95, Kirigami.Units.shortDuration) } }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        scrollGestureEnabled: true
        property real remainder: 0
        onWheel: event => {
            const pixels = event.pixelDelta;
            const angle = event.angleDelta;
            const delta = Math.abs(pixels.x) > Math.abs(pixels.y) ? pixels.x / 48
                : pixels.y ? pixels.y / 48 : (Math.abs(angle.x) > Math.abs(angle.y) ? angle.x : angle.y) / 120;
            if (delta * remainder < 0) remainder = 0;
            remainder += delta;
            const steps = Math.trunc(remainder);
            remainder -= steps;
            if (steps) bar.moveTo(bar.first - steps);
            event.accepted = true;
        }
    }
}
