# NINE 0.1.1 Beta 2

NINE is an application menu for KDE Plasma 6. It includes pinned and recent apps, keyboard search and five layouts. English, Russian and German are included.

## What changed

- Category sorting now works on Qt 6.8. The menu keeps each icon linked to the original application when you change layouts or switch sorting modes.
- Clicking after a layout change selects the app under the pointer, even if the mouse has stayed in the same place.

## Try the beta

1. Download `nine-0.1.1.plasmoid`.
2. Open **Add Widgets → Get New Widgets → Install Widget From Local File** and choose the package.
3. Add **NINE** to the panel alongside your existing menu. Settings are separate.

To upgrade an existing NINE installation, run `kpackagetool6 --type Plasma/Applet --upgrade ./nine-0.1.1.plasmoid`.

The menu views passed offscreen checks with Plasma 6.3 and Qt 6.8.2, and with Plasma 6.6 and Qt 6.10.2. Standalone sorting tests also passed on Qt 6.6.3. Full desktop sessions on older Plasma versions remain untested.

[Installation guide](https://github.com/Nsch11/nine-plasmoid#install) · [Инструкция на русском](https://github.com/Nsch11/nine-plasmoid/blob/main/README.ru.md) · [Report a bug](https://github.com/Nsch11/nine-plasmoid/issues)

The matching build sources are in `nine-plasmoid-0.1.1.zip`. Use `SHA256SUMS` to verify both files.

NINE is an independent fork of Menu 11 Next by Eisteed. [Full credits](https://github.com/Nsch11/nine-plasmoid/blob/main/SOURCES.md) · GPL-2.0-or-later.
