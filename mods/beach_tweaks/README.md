# Beach Tweaks

Choose whether buildings break down. Needs OpenBeach 1.18.0 or newer.

## Changing the value
1. Open **Mods**, install and switch on **Beach Tweaks**.
2. Choose a scenario and press **Play**.
3. On **New game options**, use the arrows next to **Building breakdowns**.
4. Press **Play**.

| Option | Default | Effect |
|---|---|---|
| Building breakdowns | Off | Off: buildings never break down. On: the scenario's normal rules apply. |

The choice is fixed for that game and kept in its saves. To change it, start a new game.

## Updating from 1.0.0
Longer days (30 minutes) were removed; days have the normal length again. A save made with 1.0.0 does not match the mod any
more, so the game asks before loading it (and refuses where it cannot ask), and it loads with breakdowns off. Its clock is
then counted again on the shorter day, so it jumps ahead (1.5 times on `base`, 3 times on `l0`; a save on day 2 at 10:22
continues on day 3 at 15:34 on `base`), and a scenario with a deadline can be lost at once. Start a new game to keep the
clock and the day count.
