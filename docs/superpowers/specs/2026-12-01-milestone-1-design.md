# Soulstakes — Milestone 1 design (build steps 1–3)

Source: the Soulstakes Game Design Doc (Claude Docs), "Prototype build order" steps 1–3.

## Intent

Build the first full loop — **run → plinko → run** — so it can be judged by the doc's milestone:
play 10 full runs; if run plus plinko isn't fun yet, fix that before adding anything else.
Everything else in the design doc (tiers, blackjack, bosses, slots, maps, back room) is out of scope.

## Goals

1. **Core run:** movement only (WASD / arrows / gamepad stick). Deck of cards auto-fires a fan at the
   nearest enemies. Grey imps swarm (walkers and side-to-side oscillators), denser every minute.
   5:00 timer: surviving it wins the run (no boss yet). Death ends the run.
2. **Chips and the deal:** imps drop grey chips (value 1). Walk over them; a magnet pulls nearby ones.
   Chips also fill a luck meter; when full, the run pauses and you pick 1 of 3 cards.
   Cards: deck of cards level-up (fixed 8-level path), two passives — Sleight of Hand (fire rate) and
   Loaded Pockets (magnet) — with 1 passive slot. Run-end screen shows the haul; death keeps 50%.
3. **Plinko:** spend chips per ball, choose where to drop it, real peg physics, every bucket pays a base
   stat (damage, fire rate, area, health, speed, magnet, chip drops). Price = base × 1.2^(balls bought).
   Chips and upgrades persist between sessions.
4. **Navigable menus:** main menu (Start Run, Play Plinko, Stats, Quit), pause menu in runs, a chip
   counter on every non-run screen. Keyboard, gamepad, and mouse all work.

## Non-goals

Enemy tiers above grey, blackjack, slots, roulette, bosses, double or nothing, maps/objectives,
chests/evolutions, cheat tree, sound, real art, juice beyond basic hit flash and button press.

## Constraints

- Love2D 11.5, plain Lua, no third-party libraries.
- Fixed internal resolution 640×360, integer scaling, nearest-neighbor filtering.
- Sprite sizes: 16×16 regular enemies, 32×32 player. Placeholder sprites drawn from text pixel maps at
  startup; if `assets/sprites/<name>.png` exists it is used instead.
- Data-driven: weapons, passives, enemies, spawn curve, plinko buckets and prices live in `data/`.
- One module per system; small files.
- Debug keys from day one: god mode, time scale, +chips, skip to 4:50.

## Approaches

Only one sensible approach: Love2D + plain Lua, as the design doc already decided. Libraries
(bump, hump, classic) were considered and skipped — the spatial hash, pool, and scene stack are each
under ~60 lines and keep the code fully readable for AI-assisted work.

## Left to the builder

All numeric values are starting points (see the plan); tune them in playtesting.
