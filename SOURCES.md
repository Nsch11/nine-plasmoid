# NINE · Credits and changes

**NINE Is Not Eleven** is an independent fork, maintained by Nsch11. The original software and its contributors retain their copyright. See [LICENSE](LICENSE) for GPL-2.0-or-later terms. The source files retain their original notices.

## Changes dated 2026-12-21

Category sorting now uses Qt’s DelegateModel and keeps each visible cell linked to its original Kicker entry. A click checks the current cell even when the pointer has not moved. The source archive includes tests for sorting, layout changes and live model updates.

## Changes dated 2026-12-20

NINE adds a distinct package ID, a category strip and grid, a revised home page, edge scrolling, keyboard and search improvements, drag support for recent apps, folder URL handling, personalisation options, opt-in weather and updated translations. The upstream update checker, legacy plugin build and unrelated compiled catalogues are omitted.

## Lineage

- [Menu 11 Next by Eisteed](https://github.com/Eisteed/menu-11-next/tree/eda5490e4e0b66c2bf7fe1c9594ab9ba605545c7) is the upstream codebase, based on [OnzeMenuKDE by adhec](https://github.com/adhec/OnzeMenuKDE) and KDE launcher components.
- [Menu 11 Enhanced by kurojs](https://github.com/kurojs/Menu-11-Enhanced/tree/a46ffa2cf559096f494850d678402db0b9aeafdb) informed the pinned sort order, start page, icon sizing and section controls.
- [Menu 11 Next Level by dane-berryman](https://github.com/dane-berryman/menu-11-next-level/tree/9f68d00301) inspired avatar sizing, new app indicators and grouped session actions.
- [ThatByteGuy, Swin-11, PR 26](https://github.com/Eisteed/menu-11-next/pull/26) contributed the basis for the arithmetic parser, weather codes and model guards.
- [MineTech13, PR 25](https://github.com/Eisteed/menu-11-next/pull/25) contributed the German translation and deferred session actions.
- [Ella Menu by xenxaarn](https://github.com/xenxaarn/menu-11-next/tree/3ee9177fa7f4943e4a6226f29603b385718b40ed) informed recent and frequent application ordering.

The nine-tooth Rotor launcher icon was designed for NINE. Application icons follow the desktop icon theme. The screenshots use [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme), Breeze colors, a sample avatar and a demo application list.

Optional weather data comes from [Open-Meteo](https://open-meteo.com/).
