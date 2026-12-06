# Full Moon Party

Host unforgettable night beach parties on your island resort.

## Requirements

- **OpenBeach 1.18.0** or newer
- **Pack:** `base`

## How to Play

1. **Build the Full Moon Stage** — Found in the **Leisure** build panel once your resort has a Rep Office (or immediately in Sandbox). Up to 60 guests at a time climb onto its wooden dance floor and dance under the stage lights.
2. **Open the Full Moon Party Planner** — Click the Full Moon button on the bottom HUD bar.
3. **Choose a Start Hour & Tier** — Pick a start hour (`20:00`–`23:00`) and book one of three party tiers:
   - **Small Party ($1,500, 2 hours):** Moderate fireworks, +10% guest happiness, +8% attractiveness, +6% variety, and +15% arrivals the next day.
   - **Big Party ($3,500, 3 hours):** Bigger firework volleys, +18% guest happiness, +14% attractiveness, +12% variety, and +30% arrivals the next day.
   - **Legendary Party ($7,000, 4 hours):** Nonstop fireworks spectacle, +28% guest happiness, +22% attractiveness, +18% variety, and +50% arrivals the next day.
4. **Prepare Your Staff** — Wild parties come with side effects:
   - **Litter** piles up around the crowd (reduced by **Cleaners**).
   - **Rowdy fights** can break out among boozers (reduced by **Security Guards**).
   - **Overindulgence** can make some boozers ill.
   - **Equipment wear** can break a building during Big or Legendary parties (reduced by **Mechanics**).
5. **Morning Report** — At 07:00 the next morning, a report summarizes crowd turnout, arrival bonus, and any aftermath from the night before.

## Notes

- The stage is lit at night like the game's own buildings. The fireworks are drawn by a presentation script (`scripts/presentation/fireworks.lua`, mod API 1) after the night lighting, so they shine at full brightness above the stage.
- Custom party music is optional; the mod currently cues a standard night playlist track (`night1.mp3`) when a party starts.
- All artwork, sprites, scripts, and data in this mod are original and licensed under `CC-BY-4.0`.
