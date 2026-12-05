# Step 8 — Circles 1 to 3, their bosses, boss relics, and the intro panels

The build order's step 8: "circles 1 to 3 with a boss each, boss relics, and placeholder intro panels." Until now
the game has one circle: one map, one enemy mix, one boss (the Pit Boss). This step makes the descent real.
Balancing work that was waiting on the cheat tree is folded in.

## Intent

From the design doc: "The nine circles lie below the casino." "The first win in each circle opens the next,
deeper circle and awards that circle's boss relic." "Each circle mixes a different set, so circles feel distinct
without new mechanics." "Deeper circles bring new kinds and raise every tier's base size, speed, and health,
rather than adding new chip tiers, so the economy stays readable." The main pacing target: "a circle's boss
beatable after 3 to 5 runs in that circle." Boss relics are "the progress reward" and "replace character
unlocks", so each one should change how a run plays, not just add a percent.

Story arc = progression arc: going deeper is the story moving forward, so each new circle gets a moment (a panel,
a line from the devil), and the game's opening finally tells how you lost your soul.

## What the user decided

- Circle 1 the way it is, three weapon slots included, should be enough to win circle 1 comfortably; an eager
  player with slot 3 winning nearly every circle 1 run is fine. **The weapon slots are meant for the stronger
  circles**: circles 2 and 3 are tuned assuming a player who has bought them.
- The themes, bosses and relics below are proposals (the user asked for them), for the user to react to.
- Folded in: the Aura's crowd (B6), the three-slot benchmark, and Second Ball's value.

## Approaches

- **Circles as data (picked).** A new `data/circles.lua` lists each circle: name, boss, enemy kinds and mix,
  stat scaling, map look, music, relic. The run, the spawner, the arena view and the balance sim take a circle
  instead of reading circle 1's tables directly. Same pattern as cheats and lairs; circles 4–9 later are data
  plus art.
- A scene or module per circle. Rejected: three copies of the run for differences that are numbers and art.
- One endless run that descends at each boss. Rejected: the design doc has a run be one night in one circle.

## The circles (proposed)

Circles follow Dante's order (Limbo, Lust, Gluttony), each dressed as part of the devil's casino.

| | Circle 1 — **Limbo: The Pit** | Circle 2 — **Lust: The Velvet Room** | Circle 3 — **Gluttony: The Buffet** |
| --- | --- | --- | --- |
| Look | as now: grey flagstones, ruins, pillars, candelabras, bones and spilled chips, red lava | the floor tinted plum and rose, velvet-rope posts and heart-shaped mirrors among the pillars, pink-lit lava, lipstick-red decals | the floor tinted sickly green and gold, long banquet tables and toppled goblets, bubbling green bile instead of lava |
| Swarm | imps, hellhounds, ghosts, skeletons, wraiths, demons (as now) | **cherubs** (fallen, grey tier, swaying), **banshees** (green tier, swaying), plus hellhounds, skeletons, wraiths, demons | **ghouls** (grey tier, the hungry dead), **gluttons** (red tier: huge, slow, tough), plus hellhounds, banshees, skeletons, demons |
| Boss | **The Pit Boss** (as now) | **Lady Luck**, a faceless croupier in a red gown | **The Whale**, a bloated high roller who eats chips |
| Boss relic (first win) | **Pit Boss's Keyring**: every chest grants one extra level | **Lady Luck's Favor**: every deal offers 4 cards instead of 3 (a weapon pick 3 instead of 2) | **The Whale's Wallet**: +25% to every run's haul |

**Bosses.** The existing patterns (ring, fan, spiral) are data, and the lair guardians already reuse them. Each new
boss adds one signature pattern, so it feels different without new mechanics:
- **Lady Luck** — *the wheel*: a ring of bullets with 2 gaps that rotates as it expands, so you have to find the
  gap. Her fan is a spread of hearts. Phase 2 adds a spiral that turns the other way from the first, crossing it.
- **The Whale** — *the feast*: every few seconds he heaves and spits a burst of slow, heavy chips that splash into
  smaller bullets. Below half health he also *summons*, spitting a ring of ghouls out of his belly. He's slow
  and very tough; the fight is about the room he takes up.

Every boss keeps the shared rules: double or nothing at 5:00, the swarm thinning to a trickle, and a gold chip
on every win.

**Enemy scaling.** Every tier gets a per-circle multiplier on HP, speed, size and contact damage, and the minute
mix shifts toward the higher tiers. Proposed starting values, for the builder to tune against the benchmarks:

| | HP | Speed | Size | Damage | Mix |
| --- | --- | --- | --- | --- | --- |
| Circle 2 | ×2.2 | ×1.1 | ×1.1 | ×1.3 | each minute's mix one step later (minute 0 looks like circle 1's minute 1) |
| Circle 3 | ×4 | ×1.2 | ×1.2 | ×1.6 | two steps later |

Past the last row of today's mix (minute 4), a circle uses its own extra rows, heavier in blue and red; each
circle's mix lives in its data. Chip values stay the same: income rises because more of the swarm is blue and
red. Bosses and guardians scale
the same way, and lair guardians appear in every circle.

## Descending

- **Choosing a circle.** Start Run opens a circle pick once circle 2 is open: one card per open circle showing
  its name, boss, how many times you've beaten it, and its relic (won or not). It defaults to the deepest open
  circle, and the choice is remembered. Then the weapon pick, as now. With only circle 1 open, nothing changes.
- **First win in a circle.** After the victory, the boss relic is awarded on its own beat: the relic, its name
  and effect. Then, for circles 1 and 2, "The way down is open", followed by the next circle's intro panel. Beating
  circle 3 shows the devil's line that the way below is sealed, for now.
- **Circle intro panels.** The first time you enter a circle, a placeholder panel shows its name and a line from
  the devil before the roulette spin. It appears once, and can be replayed from the gallery.
- **The opening.** A new save, after the title, plays 4–6 placeholder pixel-art panels with text: the gambler on a
  winning streak, the devil's table, the last hand, the lost soul, waking up in hell's casino. Any button
  advances and skipping is allowed. It can be replayed from the gallery. It stands in for the playable cutscene
  the design doc wants later.
- **Saves.** The save records the deepest open circle, wins per circle, the boss relics held, and the last
  circle picked. **An existing save that has beaten the Pit Boss opens circle 2 and gets the Keyring.**
- **The floor.** The devil gets lines for each newly opened circle and for each boss relic. Stats show wins per
  circle.

## Balancing (folded in)

The sim (`tools/balance/`) learns to run any circle, and the report gets per-circle benchmarks:
- **B6 passes.** The Aura's crowd (median peak alive ≤ 160) is tuned without breaking B1–B5, B8 or B9.
- **The three-slot benchmark.** A "holstered" player bot holds 2 and 3 weapons, buys the Sleeve and Hidden
  Holsters as the campaign affords them, and starts with the extra weapons. On circle 1, winning almost every
  run is fine and is only measured, not failed.
- **Circle 2 and 3 pacing.** A typical campaign that arrives the way a player would (the circle 1 campaign carried
  on, buying holsters and plinko/blackjack upgrades from its haul) wins circle 2, and then circle 3, by attempts
  3–5 in most seeds. Without slot 3 it should be clearly harder. Exact thresholds are the builder's, in the
  spirit of B2.
- **Second Ball.** B9 (haul vs plinko balls) is checked per circle, and Second Ball's doubling is logged against
  circle 2 and 3 income in `backlog/balancing.md`.
- The circle 1 benchmarks don't move.

## My calls (not discussed)

- The three themes, bosses, kinds and relics above.
- Boss relics apply to every circle's runs once won (they're permanent, like other relics).
- The circle pick comes before the weapon pick, and defaults to the deepest open circle.
- Chip values never change by circle; only the mix and the enemies do.
- Lady Luck's Favor's 4th card uses the same deal rules (no duplicates, the weapon-pick count rises by one).
- The Whale's Wallet multiplies the run's haul before it's banked, so double or nothing and a death's kept share
  both use the bigger number.
- Art is placeholder, code-drawn like the current swarm (`data/sprites.lua`). The floors are tinted versions of
  today's tiles, with a few new landmark and decal sprites. PixelLab art can replace any of it later.
- Each circle gets a variation of the run music (a new key or lead) in `data/music.lua`, and its boss a sting.

## Non-goals

Circles 4–9 and the devil's fight. The playable intro cutscene. New chip tiers. New run mechanics beyond the two
boss patterns. Final art. Rebalancing blackjack or the back room's prices.

## Left to the builder

All numbers past the starting values: multipliers, mixes, boss HP and patterns, tuned to the benchmarks. Sprites,
tints, landmark layouts per circle, panel art and text, the devil's lines, music variations, sounds, and the circle
pick's layout.
