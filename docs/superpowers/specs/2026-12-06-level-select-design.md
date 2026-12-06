# Level select and the menu backdrop — design (short; step 9, part 1)

## Why

The user (2026-12-06): the circle pick screen shouldn't tell you the boss. It should show the relic you can get
there, whether you have it, and your wins next to a trophy. "HOW DEEP TONIGHT?" is corny: "level select, or
nothing". The red brick background is ugly.

## Goals / non-goals / anti-goals

- Goal: the pick cards show the circle's number and name, its relic (lit with a check once obtained, a dark shadow
  with its name in grey until then), and a trophy sprite with the win count.
- Goal: the title reads "LEVEL SELECT".
- Goal: the shared backdrop (circle pick, weapon pick, run end, options, statistics, blackjack, plinko, slots) becomes
  the main menu's look: near-black with low hellfire and drifting embers.
- Non-goal: each circle's own look in the arena (the next part of step 9, still being talked through).
- Anti-goal: any boss sprite or boss name on the pick screen. The sin line goes too (not asked for).

## Approaches

1. **Change `src/ui/backdrop.lua` once** (picked): every screen that calls `backdrop.draw(t)` gets the new look, and
   no call site changes. The backdrop advances the shared hellfire itself from the change in `t`.
2. Give each screen its own background: eight edits for one look; rejected.
3. Keep the brick and darken it: still the brick the user called ugly; rejected.

## Design

- **Backdrop:** fill near-black (palette `k`), then `hellfire.draw` sunk low and dimmer than the menu's, so tables and
  cards stay readable. `hellfire.ensureLit()` on first draw; `hellfire.update(dt)` with dt taken from `t`'s change
  (clamped to 0–0.1 s, so a jump between screens doesn't race the fire).
- **Trophy sprite:** a new 12×12 gold pixel map, `trophy`, in `data/sprites.lua`.
- **Pick cards** (`src/scenes/pick_circle.lua`): "CIRCLE n" small, the circle's name, the relic icon large in the
  middle with its name under it and a check when held, the trophy with "× N" near the bottom.

## Left to the builder

Exact sink, alpha and card spacing, judged by screenshots of all eight screens.

## Changes after the first build (user, 2026-12-06)

- **A dynamic list:** level select shows a card for every circle in `data/circles.lua`, open or not. A locked circle
  shows "CIRCLE n", "???" for its name and relic, a "?" where the relic would be, and no trophy; it can't be picked
  (a click plays the disabled sound). Cards narrow to fit as circles are added.
- **The casino is plush:** blackjack, plinko and slots don't get the fire. They use `backdrop.casino(t)`, the casino
  floor's wallpaper, rail and carpet, dimmed, with the edges in shadow. The hellfire stays on the other five screens.
