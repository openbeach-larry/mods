# Beach Tweaks

New-game switches for a calmer or busier resort. Needs OpenBeach 1.18.0 or newer.

## Changing the values
1. Open **Mods**, install and switch on **Beach Tweaks**.
2. Choose a scenario and press **Play**.
3. On **New game options**, use the arrows next to each row.
4. Press **Play**.

| Option | Default | Effect |
|---|---|---|
| Building breakdowns | Off | Off: buildings never break down. On: the scenario's normal rules apply. |
| Hazards | On | Off: no sharks, bad water, beer shortages, lightning or strikes. |
| Bad weather | On | Off: no heat waves, rain or storms. |
| Litter | On | Off: guests leave no litter. |
| Starting cash | Scenario | Extra cash at the start: +10,000, +25,000, +50,000 or +100,000. |
| Daily allowance | Off | Extra cash every midnight: 2,500, 5,000, 7,500 or 10,000. |
| Guest arrivals | Scenario | +50%, Double or Triple the guests each boat brings. |
| Guest mix | Balanced | More women or more men on the boats. |
| All buildings unlocked | Off | On: adds the catalog's locked buildings and drops the build order. |

Every option keeps the scenario's own rule at its default, except Building breakdowns, which is off by default. The choice
is fixed for that game and kept in its saves and replays. To change it, start a new game.

## Updating from 2.0.0
A save made with 2.0.0 does not match this version: the game asks before loading it (and refuses where it cannot ask). It
keeps the breakdowns choice that save recorded and gets the new options at their defaults. Start a new game to choose the
new options.

## Updating from 1.0.0
Longer days (30 minutes) were removed in 2.0.0; days have the normal length again. A save made with 1.0.0 does not match
the mod any more, so the game asks before loading it (and refuses where it cannot ask), and it loads with breakdowns off.
Its clock is then counted again on the shorter day, so it jumps ahead (1.5 times on `base`, 3 times on `l0`; a save on day 2
at 10:22 continues on day 3 at 15:34 on `base`), and a scenario with a deadline can be lost at once. Start a new game to
keep the clock and the day count.
