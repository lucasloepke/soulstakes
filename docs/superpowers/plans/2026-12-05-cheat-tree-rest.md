# Cheat Tree, Part 2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fill the back room's plinko, slots and roulette branches with ten cheats that change those games, and let the devil's mood follow how much you've cheated.

**Architecture:** Nodes are data in `data/cheats.lua` (the 7a pattern). Each game's pure module takes a small `rig` table built from the save by `cheats.rig(save, game)`, so the modules stay testable without a save: `src/plinko/board.lua`, `src/game/slots.lua`, `src/game/roulette.lua` + `src/run/roulette_spin.lua`. Scenes read the rig and draw what's bought.

**Tech Stack:** Lua 5.1 / LuaJIT, LÖVE 11, `luajit tests/run.lua [filter]`.

**Spec:** `docs/superpowers/specs/2026-12-05-cheat-tree-rest-design.md`

## Global Constraints

- Costs: Magnet 1500; Bumper Pegs 4000 (needs Magnet); Gold Buckets 9000 (needs Bumper Pegs); Second Ball 18000 (needs Gold Buckets); Held Reel 2000; Nudge 5000 (needs Held Reel); Extra Reel 10000 (needs Nudge); Weighted Wheel 1500 / 4000 / 9000; Re-spin 6000 (needs Weighted Wheel); Rip the Curses 12000 (needs Re-spin).
- Gold Buckets: buckets 2 and 8 pay twice their amount. Held Reel: pity 3 → 2. Extra Reel: +500 chips a spin. Weighted Wheel: blessing weight `1 + 0.25 × level`. Rip the Curses removes kind "curse" only.
- Devil mood by total cheat levels bought: 0 none, 1–3 suspicious, 4–8 annoyed, 9+ furious. Flavour only.
- No cheats bought → every game behaves exactly as today (same rng calls, same results).

## Review Focus

1. Leaving the slots screen (Back, Esc, quitting the game) while a nudge is on offer must still pay the shown result: the gold chip is already spent.
2. A nudge on the save's first spin can't happen (it always pays a weapon), and a nudge never rerolls a weapon or jackpot.
3. With Rip the Curses and a forced wedge (`F7` debug / `--wedge`) naming a removed curse, the wheel must not crash: the forced id is ignored.
4. Weighted wheel: the drawn wedge under the pointer when it stops must be the picked wedge, at every level.
5. Second Ball when the player can only just afford a ball: one purchase, two balls, charged once.

---

### Task 1: The new nodes and the rig

**Files:**
- Modify: `data/cheats.lua` (replace the three stubs with the ten nodes; tree positions from the hub)
- Modify: `src/game/cheats.lua` (add `rig`, `total`)
- Test: `tests/test_cheats.lua`

**Interfaces:**
- Produces: `cheats.rig(save, game) -> table` where game is "plinko" | "slots" | "roulette":
  - plinko: `{ magnet = bool, bumpers = bool, gold = bool, second = bool }`
  - slots: `{ pity = 3|2, nudge = bool, extra = bool }`
  - roulette: `{ weight = 0..3, respin = bool, noCurses = bool }`
- Produces: `cheats.total(save) -> int` (sum of all bought levels).
- Node ids: `magnet`, `bumper_pegs`, `gold_buckets`, `second_ball`, `held_reel`, `nudge`, `extra_reel`, `weighted_wheel`, `respin`, `rip_curses`. Icons: `cheat_<id>`.

- [ ] **Step 1: Tests**

```lua
  no_stubs_left = function() for _, n in ipairs(defs.nodes) do T.ok(not n.stub, n.id) end end,
  the_ten_new_cheats_cost_what_the_spec_says = function()
    local want = { magnet = {1500}, bumper_pegs = {4000}, gold_buckets = {9000}, second_ball = {18000},
      held_reel = {2000}, nudge = {5000}, extra_reel = {10000}, weighted_wheel = {1500, 4000, 9000}, respin = {6000}, rip_curses = {12000} }
    for id, costs in pairs(want) do
      local n = defs.byId[id]; T.ok(n, id); T.eq(#n.costs, #costs, id)
      for i, c in ipairs(costs) do T.eq(n.costs[i], c, id) end
    end
    T.eq(defs.byId.bumper_pegs.requires, "magnet"); T.eq(defs.byId.rip_curses.requires, "respin")
  end,
  an_empty_rig_changes_nothing = function()
    local s = save.defaults()
    local p, sl, r = cheats.rig(s, "plinko"), cheats.rig(s, "slots"), cheats.rig(s, "roulette")
    T.eq(p.magnet, false); T.eq(p.second, false); T.eq(sl.pity, 3); T.eq(sl.nudge, false); T.eq(r.weight, 0); T.eq(r.noCurses, false)
  end,
  the_rig_follows_what_you_bought = function()
    local s = rich(); cheats.buy(s, "held_reel"); cheats.buy(s, "weighted_wheel"); cheats.buy(s, "weighted_wheel")
    T.eq(cheats.rig(s, "slots").pity, 2); T.eq(cheats.rig(s, "roulette").weight, 2); T.eq(cheats.total(s), 3)
  end,
```
Also update `shown_once_the_requirement_is_bought_else_a_question_mark` only if it referenced a stub (it doesn't).

- [ ] **Step 2: Run `luajit tests/run.lua cheats`** — Expected: the four new tests FAIL.
- [ ] **Step 3: Implement.** Branch angles: plinko up-left, slots up-right, roulette right (where the stubs sat), chains of nodes ~44 px apart. Remove `stub` handling only where it would now be dead (keep `status`'s "stub" branch harmless). Placeholder icons are fine here; Task 6 draws them.
- [ ] **Step 4: Run the full suite** — Expected: all pass (backroom tests that counted stubs updated to the new node count).
- [ ] **Step 5: Commit** `feat(7b): the plinko, slots and roulette cheats as tree nodes, and the rig each game reads`

### Task 2: Plinko cheats

**Files:**
- Modify: `src/plinko/board.lua`, `src/scenes/plinko.lua`
- Test: `tests/test_plinko_cheats.lua` (new)

**Interfaces:**
- Consumes: `cheats.rig(save, "plinko")`.
- Produces: `board.new(cfg, x, y, rig)` (rig optional); `board.dropBall(b, x)` records `ball.aimX = x`; `board.payout(b, i) -> amount` (bucket i's amount, ×2 for gold indices); `board.gold(b, i) -> bool` (edges always; 2 and nb−1 with `rig.gold`); `board.award(save, bucket, mult)`; `b.pegs[k].bumper = true` for the two bumpers.
- Magnet: each substep, `vx += (aimX − x) × MAGNET_K × fade`, fade = 1 at the top falling linearly to 0 at 70% of `b.bottom`. Pick MAGNET_K so the test below passes with margin, not more.
- Bumper: after a bounce off a bumper peg, `vx = outward × max(|vx|, 60)` where outward is −1 left of centre, +1 right.

- [ ] **Step 1: Tests** (seeded Monte Carlo, 400 drops each, `seededRng`)

```lua
  no_rig_is_todays_board = function() -- same rng, same landings, with and without an empty rig
  magnet_lands_nearer_the_aim = function() -- drop at x = bucket 3's centre; mean |landed bucket − 3| drops by ≥ 25%
  bumpers_send_more_balls_to_the_edges = function() -- drops across dropMin..dropMax; edge share rises by ≥ 30% (relative)
  gold_buckets_pay_double = function() -- board.payout(b, 2) == 2 × cfg.buckets[2].amount with rig.gold; == amount without; edges unchanged
  second_ball_drops_two_for_one_price = function() -- scene-free: plinko.buy(save, cfg, rig) returns 2 drop xs and charges once
```
Put the purchase+drop decision in a pure `board.buyDrop(save, cfg, rig, x) -> ok, xs` (xs = {x} or {x, x ± pegSpacing/2 clamped}) and test that: chips drop by exactly one price; `#xs == 2` with `rig.second`.

- [ ] **Step 2: Run `luajit tests/run.lua plinko_cheats`** — Expected: FAIL.
- [ ] **Step 3: Implement** the board changes, then the scene: build the board with the rig; use `buyDrop`; award with `board.payout`; draw gold buckets from `board.gold`; draw bumper pegs gold and a magnet on the dropper when bought; text says which buckets pay double ("Gold buckets pay double").
- [ ] **Step 4: Full suite** — Expected: pass. **Step 5: Commit** `feat(7b): plinko cheats: magnet, bumper pegs, gold buckets, second ball`

### Task 3: Slots cheats

**Files:**
- Modify: `src/game/slots.lua`, `src/scenes/slots.lua`, `data/slots.lua` (`extraPay = 500`)
- Test: `tests/test_slots.lua`

**Interfaces:**
- Consumes: `cheats.rig(save, "slots")`.
- Produces:
  - `slots.spin(save, rng, rig) -> r`: pays the gold chip and counts the spin, decides the result; takes it at once unless it can be nudged. `r.taken` says which.
  - `slots.canNudge(r, rig) -> bool`: `rig.nudge`, not taken, not already a nudge, kind not weapon/jackpot.
  - `slots.nudge(save, r, rng, rig) -> r2`: decides again (no new gold chip, no spin count), takes r2, `r2.nudged = true`.
  - `slots.take(save, r)`: applies the result and the pity counter, plus `cfg.extraPay` chips when `rig.extra`. Idempotent (`r.taken`).
  - `slots.pityLeft(save, rig)`; results carry `r.reels[4] = "sym_chip"` and `r.extra = 500` with Extra Reel.
- With `rig` nil, `spin` behaves exactly as today (same rng calls).

- [ ] **Step 1: Tests**

```lua
  held_reel_owes_a_weapon_after_one_miss = function() -- rig.pity = 2, sinceWeapon = 1, rng always 0.99 → weapon
  a_nudge_is_offered_only_off_a_weapon = function() -- rig.nudge; constRng(0.99) → relic/chips result, canNudge true, nothing applied yet (chips, relics unchanged; goldChips spent)
  nudging_rerolls_once_and_pays_the_second = function() -- nudge → r2 taken, r not applied, canNudge(r2) false, spins counted once
  taking_pays_the_first = function() -- take(r) applies it; a second take does nothing
  first_spin_cannot_be_nudged = function() -- spins 0 → weapon → taken
  extra_reel_pays_chips_on_top = function() -- rig.extra: chips +500 beyond the result, reels has 4 entries
```

- [ ] **Step 2: Run `luajit tests/run.lua slots`** — FAIL. **Step 3: Implement** logic, then the scene: when reels stop on a nudgeable result, the menu becomes "Take" / "Nudge" (Nudge spins the reels again to show r2); Back, Esc and `slotsScene:leave()` / `quit` call `slots.take` on a pending result before leaving. Draw a 4th narrower reel with Extra Reel; "HELD" tag on reel 1 while `pityLeft == 0`; the pity hint uses `rig`.
- [ ] **Step 4: Full suite** — pass. **Step 5: Commit** `feat(7b): slots cheats: held reel, nudge, extra reel`

### Task 4: Roulette cheats

**Files:**
- Modify: `src/game/roulette.lua`, `src/run/roulette_spin.lua`, `src/scenes/run.lua:116`
- Test: `tests/test_roulette.lua`, `tests/test_roulette_spin.lua`

**Interfaces:**
- Consumes: `cheats.rig(save, "roulette")`.
- Produces:
  - `roulette.wheel(all, won, rig)`: drops kind "curse" when `rig.noCurses`.
  - `roulette.weights(wedges, level) -> {w1..wn}` (blessing `1 + 0.25 × level`, others 1).
  - `roulette.pick(wedges, rng, forced, weights)`: weighted; a forced id not on the wheel is ignored; with weights nil or all 1 it makes the same single rng call as today.
  - `roulette.indexAt(angle, n, weights)`, `roulette.landingAngle(i, n, turns, weights)`: by cumulative widths; nil weights = today.
  - `spin.new(wedges, rng, forced, opts)` with `opts = { weights, respin = bool }`; after landing with `respin` unused, left/right chooses between "TAKE IT" and "SPIN AGAIN"; confirm on SPIN AGAIN re-picks and spins again (`s.respun = true`); the second result stands.

- [ ] **Step 1: Tests**

```lua
  weights_favour_blessings = function() -- level 3: blessing weight 1.75, curse 1; 10k seeded picks: blessing share rises vs level 0
  the_wedge_under_the_pointer_is_the_pick = function() -- for level 0..3 and every i: indexAt(landingAngle(i, n, 4, w), n, w) == i
  ripped_curses_leave_the_wheel = function() -- noCurses: no kind "curse", pairs still there
  a_forced_ripped_curse_is_ignored = function() -- pick(wheel without cold_deck, rng, "cold_deck") returns a valid index
  respin_once = function() -- spin with respin: land, right, confirm → spinning again; land → no choice, confirm → done
  no_rig_is_todays_wheel = function() -- weights nil: same index as before for seeds 1..50
```

- [ ] **Step 2: Run** — FAIL. **Step 3: Implement**, draw wedges at their widths and the choice under the wheel; `run.lua` builds the wheel and opts from the rig.
- [ ] **Step 4: Full suite** — pass. **Step 5: Commit** `feat(7b): roulette cheats: weighted wheel, re-spin, rip the curses`

### Task 5: The devil's mood and the new lines

**Files:**
- Create: `src/game/devil_mood.lua`
- Modify: `data/dialogue.lua`, `src/scenes/casino.lua`, `src/scenes/backroom.lua` (fixer lines for the new branches)
- Test: `tests/test_devil_mood.lua` (new)

**Interfaces:**
- Produces: `devil_mood.of(total) -> nil|"suspicious"|"annoyed"|"furious"`; `devil_mood.barks(mood) -> lines list` from `data/dialogue.lua` (`devilSuspicious`, `devilAnnoyed`, `devilFurious`, `devilMutter`); `devil_mood.mutters(mood) -> bool` (annoyed and furious).

- [ ] **Step 1: Tests**: thresholds 0→nil, 1/3→suspicious, 4/8→annoyed, 9→furious; every mood has ≥ 3 barks; mutters only from annoyed.
- [ ] **Step 2: Run** — FAIL. **Step 3: Implement**; casino: the after-buying bark picks from the mood's lines; at annoyed+ a mutter every 25–40 s from `devilMutter` (not while the fixer is mid-line). Fixer: a buy line or two per new branch.
- [ ] **Step 4: Full suite** — pass. **Step 5: Commit** `feat(7b): the devil's mood follows your cheating; new lines`

### Task 6: Icons, art, measurement, docs

**Files:**
- Modify: `data/sprites.lua` (ten 16×16 `cheat_*` icons), tree layout in `data/cheats.lua` if the screenshot shows overlap
- Modify: `docs/superpowers/roadmap.md`, `docs/superpowers/backlog/balancing.md`

- [ ] **Step 1:** Draw the icons; screenshot the back room with everything bought and with nothing bought (`--scene backroom`), plinko with all plinko cheats, slots mid-nudge, the wheel at weight 3 with the choice showing. Fix overlaps.
- [ ] **Step 2:** Measure (scratch script, not committed): plinko upgrade value per chip for each plinko cheat level (sum of bucket amounts normalised per stat × landing share, 2,000 seeded drops); blessing share by weight level. Log in `backlog/balancing.md`.
- [ ] **Step 3:** Roadmap: 7b done; next is step 8 (see the design doc). Full suite and the report (`luajit tools/balance/report.lua`, unchanged expected).
- [ ] **Step 4: Commit**, push, PR.
