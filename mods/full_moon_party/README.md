# Full Moon Party

Host unforgettable night beach parties on your island resort.

## Requirements

- **OpenBeach 1.19.0** or newer
- **Pack:** `base`

## How to Play

1. **Build the Full Moon Stage** — Found in the **Leisure** build panel once your resort has a Rep Office (or immediately in Sandbox). Up to 60 guests at a time climb onto its wooden dance floor and dance under the stage lights.
2. **Open the Full Moon Party Planner** — Click the Full Moon button on the bottom HUD bar.
3. **Choose a Start Hour & Tier** — Pick a start hour (`20:00`–`23:00`) and book one of three party tiers (cancelling before showtime refunds 50%):
   - **Small Party ($1,200, 2 hours):** Moderate fireworks, +10% guest happiness, +8% attractiveness, +6% variety, and +15% arrivals for 1 day.
   - **Big Party ($2,800, 3 hours):** Bigger firework volleys, +18% guest happiness, +14% attractiveness, +12% variety, and +30% arrivals for 2 days.
   - **Legendary Party ($5,500, 4 hours):** Nonstop fireworks spectacle, +28% guest happiness, +22% attractiveness, +18% variety, and +50% arrivals for 3 days.
4. **Prepare Your Staff** — Wild parties come with side effects:
   - **Litter** piles up around the crowd (reduced by **Cleaners**).
   - **Rowdy fights** can break out among boozers (reduced by **Security Guards**).
   - **Overindulgence** can make boozers ill during Big or Legendary parties (reduced by **Security Guards**).
   - **Equipment wear** can break a building during Big or Legendary parties (reduced by **Mechanics**).
5. **Morning Report** — At 07:00 the next morning, a report summarizes crowd turnout, arrival bonus, and any aftermath from the night before.

## Notes

- The planner shows a live status line under the tier buttons: the booked tier, start hour and day, the price a tier needs when you cannot afford it, or why a click did nothing (no stage built, a party already running). The same outcome still appears in the HUD message feed.
- The stage is lit at night like the game's own buildings. The fireworks are drawn by a presentation script (`scripts/presentation/fireworks.lua`, mod API 1) after the night lighting, so they shine at full brightness above the stage.
- Includes a custom night house track (`music/night-full_moon.mp3`) that cues automatically when a party starts and joins the resort's night playlist.
- All artwork, sprites, audio, scripts, and data in this mod are original and licensed under `CC-BY-4.0`.
