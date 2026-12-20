<h1 align="center">
  <img src="contents/images/nine.svg" width="80" height="80" alt=""><br>
  NINE
</h1>
<p align="center">
  <strong>An application menu for KDE Plasma 6</strong><br>
  Keep pinned and recent apps together, or open straight into a grid you can filter by category.
</p>
<p align="center">
  <a href="https://github.com/Nsch11/nine-plasmoid/releases"><strong>Beta downloads</strong></a> ·
  <a href="#install">Install</a> ·
  <a href="README.ru.md">Русский</a> ·
  <a href="https://github.com/Nsch11/nine-plasmoid/issues">Report a bug</a>
</p>

<p align="center">
  <a href="docs/screenshots/home-en.png"><img src="docs/screenshots/home-en.png" width="49%" alt="Pinned and recent applications in the dark theme"></a>
  <a href="docs/screenshots/grid-en.png"><img src="docs/screenshots/grid-en.png" width="49%" alt="All apps in the light theme, with a category strip below the grid"></a>
</p>

**Plasma 6 · English, Russian and German**<br>
NINE uses Plasma’s private Kicker module, Plasma5Support and Qt’s FolderListModel. We tested the menu views offscreen on Plasma 6.3 with Qt 6.8.2 and Plasma 6.6 with Qt 6.10.2. The sorting tests also pass on Qt 6.6.3.

## Find and organize apps

- **Five layouts.** Choose a list, a grid, categories, horizontal rows or a grid with a category strip. Press <kbd>Esc</kbd> to leave a category and return to the same spot in the grid.
- **From recents to the panel.** Drag a recent app onto a Plasma task manager that accepts launchers.
- **Pins and folders.** Group shortcuts, sort them alphabetically and switch back to your manual order.
- **Keyboard search.** Start typing anywhere in the menu, filter results and navigate with the arrow keys. Try `/calc 6*7`.
- **Personal settings.** Adjust icon sizes, labels, the greeting and session buttons. Choose which page appears first.

<details>
<summary><strong>See horizontal category rows</strong></summary>

Scroll over a row to move sideways. Move to the right edge to scroll through categories. Scrolling stops at each end.

<p align="center"><a href="docs/screenshots/rows-en.png"><img src="docs/screenshots/rows-en.png" width="560" alt="Separate horizontal rows for Graphics, Internet, Multimedia and Office"></a></p>

</details>

The screenshots show NINE’s QML views rendered with demo data, Breeze colors and [Papirus icons](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme). Your desktop theme controls the final appearance.

## Install

1. [Build](#build-and-contribute) `nine-0.1.1.plasmoid` or check [Releases](https://github.com/Nsch11/nine-plasmoid/releases) for a prebuilt package. The older 0.1.0 package requires Qt 6.10.
2. In Plasma, open **Add Widgets → Get New Widgets → Install Widget From Local File** and select the downloaded package.
3. Search for **NINE** and add it to your panel. Keep your current launcher while trying the beta.

NINE has its own widget ID. It leaves the previous launcher’s settings in place. Plasma manages favorites and recent activity, so some entries can appear in both menus.

<details>
<summary>Terminal installation, upgrade and removal</summary>

Run the command you need from the directory containing the package.

```sh
# Install
kpackagetool6 --type Plasma/Applet --install ./nine-0.1.1.plasmoid
# Upgrade an older NINE release
kpackagetool6 --type Plasma/Applet --upgrade ./nine-0.1.1.plasmoid
# Remove NINE after taking it off the panel
kpackagetool6 --type Plasma/Applet --remove io.github.nsch11.nine
```

</details>

## Privacy and optional features

Launch counts stay in local settings. Search uses KDE runners. Weather and the `>` command runner are off by default. If you enable weather, NINE sends the selected coordinates to [Open-Meteo](https://open-meteo.com/) using `/usr/bin/curl`. Coordinates can appear in process arguments. NINE does not poll the upstream project for updates.

## Build and contribute

Run `python3 scripts/build.py` with Python 3.9+ and GNU gettext (`msgfmt`). The script creates the installer, matching source archive and SHA-256 checksums in `dist/` without starting Plasma.

To test sorting, run `qmltestrunner -platform offscreen -input tests` from the project directory with Qt 6 and the QtTest QML module installed.

[Report an issue](https://github.com/Nsch11/nine-plasmoid/issues) with your Plasma and Qt versions, display scale, layout and steps to reproduce it. Please remove private details from screenshots.

**NINE Is Not Eleven** is an independent fork of [Menu 11 Next](https://github.com/Eisteed/menu-11-next) by Eisteed. [Credits and changes](SOURCES.md) · [GPL-2.0-or-later](LICENSE)
