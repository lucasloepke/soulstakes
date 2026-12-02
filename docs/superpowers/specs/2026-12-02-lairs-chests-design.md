# Step 6b — Lair guardians and chests

The arena (6a) gets fights worth walking to. Two lairs on each map hold a sleeping guardian. You choose when
to wake it; beating it drops a chest of free level-ups. Step 6c (passives, evolution) adds evolutions to chests.

## Approaches

- **Lair guardian (picked by the user).** A boss waits at a marked spot and wakes when you walk in.
  Adds a place worth going to, and the player picks the moment.
- Roaming elite at ~2:30 that hunts you, Vampire Survivors style. Rejected: simpler, but takes the choice away.

How it gets built (my call): each guardian is a smaller Pit Boss. It uses the same bullet patterns
(`src/game/boss_patterns.lua`, rings and fans, no spiral) with its own numbers, and lairs are placed by
`arena.layout` like the cursed slot machines. A new chase system costs more for nothing; a plain beefy enemy
without bullets doesn't read as a boss.

## Lairs

- 2 per map, placed at layout: far from the start, away from the slot machines and each other, clear of
  landmarks and the wall. A ring of 8 candles and some bones, radius 90 px, the guardian asleep in the middle.
- Sealed at first: candles out, no arrow, walking in does nothing. Lair 1 opens at 1:30, lair 2 at 3:00.
  On opening the candles light (a light pool through the darkness) and a purple edge arrow points to it.
- Walking into the ring of an open lair wakes its guardian: a short roar, a name banner, and its health bar
  (the boss bar frame) under the luck bar.
- Once awake the guardian hunts you like the Pit Boss: it follows you anywhere and, if you outrun it, is brought
  back near you like the swarm. It never goes back to sleep or heals (changed after playtest feedback: an earlier
  version leashed it to the lair and put it back to sleep at full health). Guardian HP is fixed (not scaled by run time).
- The swarm keeps spawning normally throughout.
- A lair still open at 5:00 stays open during the Pit Boss fight; an awake guardian survives the Pit Boss's
  entrance (the swarm clear spares it). While the Pit Boss is alive, only his health bar shows.
- No breakable spawns inside a lair, and no vault is placed overlapping one.

| Lair | Guardian | HP | Speed | Contact | Ring | Fan |
| --- | --- | --- | --- | --- | --- | --- |
| 1 (1:30) | The Croupier | 600 | 30 | 20 | 10 bullets every 3.5 s, speed 70, 10 dmg | 3 at 30°, every 2.4 s, speed 120, 10 dmg |
| 2 (3:00) | The Collector | 1400 | 32 | 25 | 12 every 3.0 s, speed 80, 12 dmg | 4 at 36°, every 2.0 s, speed 130, 12 dmg |

## Chests

- A beaten guardian leaves a chest where it died (and a chip burst like an elite's). The lair's candles go out
  and its arrow now points to the chest until you take it.
- Owed card deals wait while the chest screen is open. The vault timer text moves below the guardian bar,
  as it does for the Pit Boss.
- Walking into the chest pauses the game and opens the big panel, played like a slot machine: the chest rattles
  and bursts open, a reel of 1 / 3 / 5 chips spins and slows (ticking) to a stop on the result (60 / 30 / 10%).
  The landing celebrates in proportion: a 1 dings, a 3 gets light rays and a chip burst, a 5 is a flashing
  JACKPOT with a shake. Enter skips to the landing, then to the end.
- Each level-up goes to a random weapon or passive that isn't maxed yet, drawn from the same candidates as the
  card deal (your weapon, owned passives, a new passive while a slot is free), re-checked after each one.
  Levels nothing can take become chips: a burst of 2 blue chips each at the chest's spot.
- The lines appear one by one; Enter skips to the end, then Enter closes and the game resumes.

```
 ┌──────────── CHEST ────────────┐
 │        [ 1 · 3 · 5 ]          │
 │   Deck of cards   Lv 4 → 5    │
 │   Sleight of Hand Lv 1 → 2    │
 │   Deck of cards   Lv 5 → 6    │
 │         ENTER  TAKE           │
 └───────────────────────────────┘
```

## Goals, non-goals

- Goal: two optional, visible, learnable fights per run that pay in power, not just chips.
- Non-goals: evolutions (6c), more passives (6c), guardian-specific attacks beyond ring and fan.
- Anti-goals: a guardian that can be cheesed from outside its lair (sleeping guardians are not enemies, so
  auto-aim ignores them), or a fight you can reset by walking away.

## Aiming (added with this step)

Options > Aim style has three settings, reachable from the main menu and the pause menu:
- **Movement** (default): weapons fire the way you last moved, shown by a small gold chevron.
- **Mouse**: weapons fire toward the cursor, drawn as a crosshair while you play.
- **Auto**: weapons pick the nearest enemy, as before.

With Movement or Mouse the deck fans cards along the aim, dice land 55% of their range ahead, and coins fly
straight until they hit something, then ricochet as before; the roulette aura is unchanged. A save from the
short-lived on/off Auto-aim switch carries over (on → Auto). R (gamepad Y) cycles the style mid-run and in
Options, where the row reads "Aim style (R)".

## Run start (added with this step)

The roulette wheel at the start of a run plays its own short carnival loop; the run music starts only once you
accept the wheel's result.

## Left to the builder

- All numbers in `data/arena.lua` (lairs, chest odds) and `data/enemies.lua` (guardian tiers); patterns in
  `data/lairs.lua`. Placeholder art (guardians, candles, chest) from the palette, meant to look finished.
- Palette gains a bright purple `P` for the lair arrow and candle trim (the existing `p` is too dark to read).
- Sounds reuse existing ones (roar pitched up, boss down, slot spin and stops).
- Dev flag `--at lair`: start next to lair 1, opened at 0:01.
