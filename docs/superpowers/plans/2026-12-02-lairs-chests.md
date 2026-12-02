# Lair Guardians and Chests (Step 6b) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (user's standing choice: Native). Steps use checkbox (`- [ ]`) syntax.

**Goal:** Two lairs per map hold a sleeping guardian; beating it drops a chest of 1/3/5 free level-ups.

**Architecture:** Pure logic in `src/game/` (lair placement in `arena.layout`, the lair state machine, chest rolls on
top of `deal`), leash support in the enemy manager, thin draw/UI modules in `src/run/`, numbers in `data/`.
Guardians reuse `src/game/boss_patterns.lua` with their own defs. `src/scenes/run.lua` wires it in.

**Tech Stack:** Lua / LÖVE 11.5, tests with `luajit tests/run.lua`.

**Spec:** `docs/superpowers/specs/2026-12-02-lairs-chests-design.md`

## Global Constraints

- 2 lairs per map, radius 90 px, 8 candles; lair 1 opens at 1:30 (90 s), lair 2 at 3:00 (180 s).
- Guardian leash 60 px from the lair centre; sleeps after 5 s straight outside the ring; HP fixed, not scaled by time.
- Croupier: HP 600, speed 30, contact 20; ring 10 / 3.5 s / speed 70 / 10 dmg; fan 3 at 30° / 2.4 s / speed 120 / 10 dmg.
- Collector: HP 1400, speed 32, contact 25; ring 12 / 3.0 s / speed 80 / 12 dmg; fan 4 at 36° / 2.0 s / speed 130 / 12 dmg.
- Chest: 1 / 3 / 5 level-ups at 60 / 30 / 10 %; a level nothing can take = 2 blue chips at the chest.
- Lair arrow and candle trim use a new palette colour `P` (bright purple). Art palette-only, every sprite replaceable by a PNG.
- No corny UI copy.

## Review Focus

1. The Pit Boss's swarm clear at 5:00 must spare an awake guardian (test: `clear_spares_kept`).
2. A chest must never push a weapon or passive past its max level, nor add a passive with no free slot
   (tests: `chest_respects_max_levels`, `chest_new_passive_only_with_free_slot`).
3. Lairs must not overlap the start, the slot machines, each other or the wall, and vaults must not land on a lair
   (tests: `layout_places_two_lairs`, `vault_avoids_lairs`).
4. A guardian is never repositioned like the swarm and never leaves its 60 px circle, knockback included
   (test: `leashed_enemy_stays_home`).
5. Stepping back into the ring resets the 5 s sleep timer; a re-woken guardian is a fresh spawn at full HP
   (tests: `sleep_needs_five_seconds_straight`, `wakes_again_after_sleep`).

---

### Task 1: Data, palette and lair placement
**Files:** Modify `data/arena.lua`, `data/enemies.lua`, `data/palette.lua`, `src/game/arena.lua`, `tests/test_arena.lua`; create `data/lairs.lua`.
**Produces:**
- `data/arena.lua`: `lairs = { count = 2, opens = {90, 180}, radius = 90, leash = 60, sleepAfter = 5, startClear = 600, slotGap = 300, gap = 900, wallMargin = 140, candles = 8 }`,
  `chest = { odds = { {1, 60}, {3, 30}, {5, 10} }, radius = 12, fallback = { color = "blue", n = 2 } }`.
- `data/enemies.lua`: tiers `croupier = { hp = 600, speed = 30, damage = 20, radius = 18, chip = "red" }`,
  `collector = { hp = 1400, speed = 32, damage = 25, radius = 20, chip = "red" }`; kinds `croupier` / `collector`
  with `guardian = true`, sprites `guardian_croupier` / `guardian_collector` (never in `mix`).
- `data/lairs.lua`: `{ { kind = "croupier", name = "THE CROUPIER", ring = {...}, fan = {...}, phase2 = -1, spiral = { every = 1, arms = 0, turn = 0, speed = 0, damage = 0 }, drop = { red = 2, blue = 4 } }, { kind = "collector", ... drop = { red = 4, blue = 6 } } }`
  (index = lair number; `phase2 = -1` means the spiral never starts).
- `palette.P = hex("b06ad0")`.
- `arena.layout(rng) -> { slots = {...}, lairs = { {x, y}, {x, y} } }`: lairs sampled after the slots with `lairs.wallMargin`,
  ≥ `startClear` from the start, ≥ `slotGap` from every slot, ≥ `gap` from each other, clear of landmarks by `radius`.
- [ ] Test `layout_places_two_lairs`: over 200 seeds (one shared rng), exactly 2 lairs, each satisfying every distance above and `arena.inside(x, y, 140)`.
- [ ] Run, watch it fail; implement; run `luajit tests/run.lua`, all pass. Commit `feat(lairs): lair placement and guardian data`.

### Task 2: Lair state machine
**Files:** Create `src/game/lairs.lua`, `tests/test_lairs.lua`; modify `src/game/vaults.lua`, `tests/test_vaults.lua`.
**Consumes:** `arena.layout(rng).lairs`, `data/arena.lua` `lairs`.
**Produces:**
- `lairs.new(spots) -> st` with `st.list[i] = { i, x, y, state = "sealed", outT = 0, chest = nil }`.
- `lairs.update(st, dt, t, px, py) -> events` (reused table of `{ kind, lair }`): `"opened"` when `t >= opens[i]`
  (sealed → open); `"woke"` when an open lair has the player within `radius` (open → awake); `"slept"` after
  `sleepAfter` s straight outside an awake lair (awake → open, `outT` resets on any frame inside).
- `lairs.beat(st, lair, x, y)`: awake → `"beaten"`, `lair.chest = { x, y }`.
- `lairs.takeChest(st, px, py) -> lair|nil`: returns and clears the first chest within `chest.radius + 8` of the player.
- `lairs.leash(lair, x, y) -> x, y`: clamps to `leash` px from the centre.
- `lairs.avoid(st) -> { {x, y, r = radius} }` for every lair.
- `vaults.update(st, dt, t, px, py, rng, canSpawn, avoid)` / `vaults.spot(px, py, rng, avoid)`: a spot whose ring would
  overlap an avoid circle (distance < `r + V.radius + 20`) is re-rolled.
- [ ] Tests: `sealed_until_open_time` (inside at 89 s: no event; 90 s: `opened` for lair 1 only), `wake_only_when_open`,
  `sleep_needs_five_seconds_straight` (4.9 s out, 0.1 s in, 4.9 s out: still awake; 5.0 s straight: `slept`),
  `wakes_again_after_sleep`, `beaten_lair_leaves_chest_and_never_wakes`, `take_chest_once`, `leash_clamps`,
  `vault_avoids_lairs` (avoid circle at every spot the rng could pick around the player: 300 rolls, none overlap).
- [ ] Run, watch them fail; implement; all tests pass. Commit `feat(lairs): lair states, chests, vaults keep clear`.

### Task 3: Chest rolls
**Files:** Create `src/game/chest.lua`, `tests/test_chest.lua`; modify `src/game/deal.lua`.
**Produces:**
- `deal.candidates(state) -> list` (the existing local, now public; `deal.draw` unchanged).
- `deal.levelUp(state, rng) -> card|nil`: picks one candidate uniformly (`rng(n)`), applies it with `deal.apply`, returns it; nil when none.
- `chest.roll(rng) -> 1|3|5` from `chest.odds` using `rng()` in [0, 1).
- `chest.open(dealState, rng) -> { count, lines = { {title, icon, level} }, fallback = n }`: rolls, then calls
  `deal.levelUp` `count` times; each nil adds 1 to `fallback`.
- [ ] Tests: `roll_odds` (20 000 rolls, shares within ±2% of 60/30/10), `chest_respects_max_levels` (weapon one below max,
  passives maxed, no free slot, `constRng` forcing 5: one weapon line, fallback 4, weapon at max),
  `chest_new_passive_only_with_free_slot` (passiveSlots = 1 already used: no "NEW" line ever over 200 opens),
  `levels_rechecked_each_step` (weapon at max − 2, 5 levels, only weapon available: 2 lines, fallback 3).
- [ ] Run, watch them fail; implement; all tests pass. Commit `feat(chest): 1/3/5 level-up rolls on top of the deal`.

### Task 4: Leashed enemies
**Files:** Modify `src/run/enemies.lua`; create `tests/test_enemies_leash.lua`.
**Produces:**
- An enemy with `e.home = { x, y, r }` is never repositioned by the >500 px rule and, after movement and separation,
  is clamped to within `r` of `home`.
- `Manager:remove(e)`: releases one enemy without kill credit.
- `Manager:clear(keep, onEach)`: `keep` may be an enemy or a function `keep(e) -> bool`.
- [ ] Tests (stub `love`-free manager with `seededRng`): `leashed_enemy_stays_home` (player 800 px away for 10 s with hits
  applying knockback every frame: always within r), `clear_spares_kept` (predicate keeps the guardian, releases the rest),
  `remove_releases_one`.
- [ ] Run, watch them fail; implement; all tests pass. Commit `feat(enemies): leashed enemies, remove, clear predicate`.

### Task 5: Lair art, view and the guardian fight
**Files:** Modify `tools/gen_arena_art.py`, `data/sprites.lua`, `src/scenes/run.lua`, `src/run/hud.lua`, `src/devshot.lua` (or wherever `--at` is parsed); create `src/run/lair_view.lua`.
**Consumes:** Tasks 1, 2, 4.
- [ ] Art: generate `arena_candle_out`, `arena_candle_lit` (P trim), `arena_chest` (wood, gold lock, P trim) in the generator;
  hand-drawn pixel maps `guardian_croupier` (~32 px, a dealer in a visor with a rake) and `guardian_collector`
  (~36 px, a hooded figure with a ledger and chain) in `data/sprites.lua`.
- [ ] `lair_view.draw(st, t)` (world pass, under the darkness): bones, 8 candles on the ring (lit unless sealed or beaten),
  the sleeping guardian (dimmed, slow bob) while `open`, and the chest while one waits.
  `lair_view.drawRing(st, t)` (above the darkness): a faint dashed P ring on open lairs. `lair_view.lights(st, t, out)`: candle light on open/awake lairs, a glow on a waiting chest.
- [ ] Run wiring: `self.lairs = lairs.new(layout.lairs)`; update in `fight` and `boss` phases. `"opened"`: chime + arrow.
  `"woke"`: spawn the lair's kind at the centre with `hp × 1`, set `e.home`, `e.lair`, `e.maxHp`, `e.pat = boss_patterns.new()`
  (first volley after 1.5 s), roar pitched 1.3, banner. Fire its patterns each frame like the boss.
  `"slept"`: `Manager:remove(e)`. On kill (`e.lair`): `lairs.beat`, chip burst from `data/lairs.lua` `drop`, `boss_down` sound, shake.
  `startBoss` clears with `function(e) return e.lair ~= nil end`. `breakableAvoid` adds the lairs; vaults get `lairs.avoid`.
- [ ] HUD: the guardian's bar via `hud.bossBar` when no Pit Boss is alive; the vault text moves to TOP+66 while either bar shows.
  Arrows: open lair `P` 0.9 size 8; waiting chest `P` pulsing.
- [ ] Dev flag `--at lair`: player 30 px below lair 1, lair 1 opens at 1 s.
- [ ] Screenshots: sealed lair, open lair with arrow, the fight with the bar, a beaten lair with the chest. Fix what looks wrong.
  Full test run passes. Commit `feat(lairs): lairs in the arena, guardian fights`.

### Task 6: The chest screen
**Files:** Create `src/run/chest_screen.lua`, `tests/test_chest_screen.lua`; modify `src/scenes/run.lua`.
**Consumes:** `chest.open`, `lairs.takeChest`, `button.panel`.
**Produces:** `chest_screen.new(result) -> cs`; `chest_screen.update(cs, dt)`; `chest_screen.action(cs, a) -> "closed"|nil`;
`chest_screen.shown(cs) -> n` (lines visible); `chest_screen.draw(cs)`. Timing: the count spins 1.0 s (cycling 1·3·5), then
one line every 0.25 s, then "ENTER  TAKE". Confirm before the end skips to the end; confirm at the end closes.
- [ ] Tests: `confirm_skips_then_closes`, `lines_appear_in_order` (no `love` calls outside `draw`).
- [ ] Run wiring: after the picking check, `lairs.takeChest` → `chest.open(self.deal, self.rng)` → `self.chestScreen`; the game
  pauses while it's open (update returns early, deals wait); on close `recompute()`, `hud.slotFlash()`, and drop
  `fallback × 2` blue chips at the chest. Panel ~300×200 centred, `button.panel`; title "CHEST", lines with icon,
  name and "Lv a → b". Sounds: `slot_pull` on open, `slot_stop` per line, `slot_win` at the end.
- [ ] Screenshot the screen mid-reveal and at the end. Full test run passes. Commit `feat(chest): the chest screen`.

### Task 7: Verify and ship
- [ ] README: lairs and chests under Controls, `--at lair`, `data/lairs.lua` in the tuning list.
- [ ] Play through with `--at lair`: wake, leave for 5 s (sleeps), return, beat it, open the chest.
- [ ] Full test run, self-review against Review Focus, final review, push, PR stacked on `feature/arena` (PR #8).
