# Step 6a — The arena: bounded map, breakables, vaults, cursed slot machines

Runs move from an endless floor to one open, dark arena with things worth walking to. Steps 6b (local boss,
chests) and 6c (passives, evolution) build on it.

## Approaches

- **One open arena (picked by the user).** No interior walls, so the swarm logic stays as it is.
- Rooms and corridors. Rejected: needs pathfinding and slows the swarm genre's flow.
- Keep the endless floor and only add objectives. Rejected: the doc wants learnable landmarks and edges.

## The arena

- 2400×1600 px. A rock wall with a lava glow beyond it rings the edge; the player is clamped inside it,
  the camera stops at it, enemies spawn and get repositioned inside it.
- Fixed landmarks (decoration you walk over): a ruined roulette table in the middle, broken pillars,
  candelabras, bones and scattered chips. Floor and wall tiles come from `tools/gen_arena_art.py`
  (palette-only stone with cracks and variation); props are hand-drawn pixel maps.
- Darkness everywhere except the candle-light pool around the player; objectives glow through it.

## Objectives

- **Breakables:** crates, urns and coffins come and go around the player, like light sources in a swarm
  game: about 8 stay within reach. New ones appear only outside the view and far ones are removed only
  outside it, so nothing ever pops in or out on screen. Walking into one smashes it.
  Drops: chips (most), a health potion, a chip vacuum, or a 15 s power-up (double damage or +50% speed).
- **Vaults:** 2–3 per run, the first around 1:00, each 250–500 px from the player. Standing in the ring for
  8 s (time spent inside, not continuous) opens it for a chip burst; the swarm spawns 2.5× faster while it is
  active. It expires after 60 s. A vault still up when the boss arrives stays and can still be opened;
  no new vaults appear during the boss fight.
- **Cursed slot machines:** 3 per map. Near one, Enter pays chips from this run's haul for a short spin:
  ~75% a run-long buff (damage, fire rate, speed, magnet, max HP, a weapon level), ~25% a curse.
  Cost doubles per pull of that machine (100, 200, 400…).

## Off-screen arrows

A small arrow at the screen edge points to each important off-screen thing, like Vampire Survivors:
vaults (gold, pulsing), cursed slot machines you can afford (green, faint) and the boss (red).

## Left to the builder

All numbers in `data/arena.lua`. Art is v1 placeholder, but meant to look finished.
