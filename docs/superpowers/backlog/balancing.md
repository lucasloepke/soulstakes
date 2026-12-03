# Balancing backlog

Collected on 2026-12-03, to pick up once step 6c (passives and evolutions) has landed. Nothing here is decided
beyond the targets; it is the starting point for the balancing pass's own spec.

## Targets (from the user)

- The level 1 boss should take a player 2–3 attempts. A first-try win should be possible for a good player.
- Balance should be checked by automated runs against set benchmarks, not by hand-playing every change.

## What the user reports

- **The late flood.** The run feels manageable until it suddenly isn't: a flood of enemies kills you and cuts
  off your escapes. Even fully maxed, a legitimate win on level 1 isn't possible.
- **Endless levelling.** Most of the run is spent on level-up picks after everything is maxed (only fallback
  cards left). 6c's five passive slots should take most of this away; re-check after.
- **Gambling rewards feel broken.**
- **Blackjack is far too strong.** You're almost guaranteed a starting level 4 quite quickly. Proposed cap: 1–2
  starting levels per weapon.

## What the numbers say (data as of 2026-12-03)

- Spawns per second by minute: 1.0, 1.8, 2.6, 3.4, 4.2 (`data/enemies.lua`: base 1.0, +0.8 a minute), enemy HP
  +15% a minute, tougher tiers mixing in, up to 400 alive.
- Enemy HP arriving per second, roughly: ~85 at minute 2, ~260 at minute 3, ~450 at minute 4.
- A maxed Deck does about 90 damage per second on one target (5 cards × 12.5 damage every 0.68 s), up to ~270
  if every card pierces into two more. So from about minute 3 enemies arrive faster than they can be killed and
  pile up — the flood is built into the curve, not a matter of upgrades.
- Weapon to Lv 8 plus one passive to Lv 5 is 12 picks (324 XP at 5 + 4 per pick so far). Every pick after that
  was filler before 6c.

## Ideas for the pass (not decided)

- A headless balance simulator is realistic: the enemy, chip, spawner, deal and Deck code already runs without
  the game window (that's how the tests run). A bot would kite and collect; runs would be played at high speed
  and reported against the benchmarks.
- Open question from the user's targets: what changes between attempts 1, 2 and 3 — the player's skill, the
  casino upgrades bought with banked chips (plinko, blackjack, slots), or both. If the casino, the simulator
  plays sequences of runs and spends chips in between.
