# Money Makers

A presentation mod for OpenBeach that ranks your resort's buildings by profit or income so you can spot your top earners and loss makers at a glance.

## Features

- **Per-building ledger:** Shows **Today**, **Yesterday**, **Avg/Day**, and **Total** for every active building.
- **Profit / Income toggle:** Switch between net profit and gross income with one click.
- **Sortable columns:** Click any column header to sort descending or ascending.
- **Loss-maker highlight:** Buildings with negative cumulative profit (or losing money on their first day) are highlighted in red.
- **Click to focus & select:** Clicking any row centers the camera on that building and opens its info dialog.
- **Save/load persistence:** Daily history is stored in the per-game presentation store, so totals survive saving and loading without affecting replays or world hashes.

## Controls

- Click the **Money Makers** button in the top-right corner of the HUD, or press **F6** to open or close the panel.
- Scroll with the mouse wheel over the table when you have more buildings than fit on screen.
- You can rebind the hotkey in `openbeach.ini` under `[Keys]` using `money_makers.toggle_panel`.

## Notes

- **Totals count from when the mod was enabled.** When enabled mid-save, previously completed days are not retroactively reconstructed; history builds from that point forward.
- Requires **OpenBeach 1.18.0** or newer. Works with both the `base` and `l0` packs.
