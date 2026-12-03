# Passives and Weapon Evolutions Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Five passive slots, eight passives, one evolution per weapon from chests, and weapon/passive cards and loadout rows that look different, with locked weapon slots shown.

**Architecture:** Passives and evolutions are data (`data/passives.lua`, `data/weapons.lua`); pure modules turn them into stats (`src/game/stats.lua`, `src/game/weapon_stats.lua`), deals (`src/game/deal.lua`) and chest results (`src/game/chest.lua`). Weapon runtimes read new fields on the computed weapon table `w` to behave evolved. The UI (`src/run/card_pick.lua`, `src/ui/loadout.lua`, `src/run/chest_screen.lua`) draws from those.

**Tech Stack:** Lua 5.1 / LuaJIT, LÖVE 11.5. Tests: `luajit tests/run.lua [filter]` with globals `T.eq`, `T.near`, `T.ok`. Screenshots: `/Applications/love.app/Contents/MacOS/love . --scene run --shot <sec> <file>.png --mute [--at lairchest] [--keys ...]`, written to `~/Library/Application Support/LOVE/soulstakes-dev/`.

**Spec:** `docs/superpowers/specs/2026-12-03-passives-evolutions-design.md`

## Global Constraints

- Colours come only from `data/palette.lua` letters (gold `y`/`o`, purple `P`/`p`, black `k`, white `w`).
- `balance.passiveSlots = 5`; weapon slots: 3 at most, 1 open (`balance.weaponSlots = { max = 3, open = 1 }`).
- Every passive maxes at level 5; every weapon at level 8.
- Evolution condition: weapon at max level AND partner passive owned (any level) AND a chest is opened. Never offered as a card.
- New stats start at 0: `critChance`, `regen` (HP/s), `armor` (flat, hit never below 1).
- A hit that wins both the crit roll and the coin's flip deals double damage once.
- Armor applies to every hit the player takes; regen ticks only while run time passes.
- Evolution numbers live in `data/weapons.lua` under `evolution`.
- Icons are 16×16 pixel maps in `data/sprites.lua`.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. A save whose weapon starts at Lv 8 (blackjack levels): the weapon card never shows, and the first chest with the partner owned evolves it.
2. Picking a passive when all 5 slots are full: no new passive is offered, only upgrades of owned ones (and fallbacks once all five are maxed).
3. A chest opened while the weapon can evolve and every other level is maxed: the evolution line shows, the levels become chips, nothing crashes.
4. A boss bullet of 1 damage with Bouncer's Vest 5: the player still takes 1.
5. Card fly-to-slot when a passive lands in slot 5 or the weapon slot: the card flies to that slot, not the old fixed point.

Each has a test in the owning task (marked "Review Focus").

---

### Task 1: Passive data and the new stats

**Files:**
- Modify: `data/passives.lua`, `data/balance.lua`, `src/game/stats.lua`
- Test: `tests/test_stats.lua` (extend)

**Interfaces:**
- Produces: `data/passives.lua` entries `{ name, icon, desc, stat, perLevel, maxLevel = 5 }` for ids `sleight_of_hand, weighted_felt, lucky_streak, comp_drinks, loaded_pockets, house_edge, bouncers_vest, soft_shoes`; stat keys `fireRate, area, crit, regen, magnet, damage, armor, speed`.
- Produces: `stats.compute(...)` result gains `critChance`, `regen`, `armor` (numbers, default 0).
- Produces: `balance.passiveSlots = 5`, `balance.weaponSlots = { max = 3, open = 1 }`.

- [ ] **Step 1: Write the failing tests** in `tests/test_stats.lua`:

```lua
passives_feed_every_stat = function()
  local s0 = stats.compute({}, {})
  T.eq(s0.critChance, 0); T.eq(s0.regen, 0); T.eq(s0.armor, 0)
  local s = stats.compute({}, { weighted_felt = 2, lucky_streak = 3, comp_drinks = 5, house_edge = 1, bouncers_vest = 4, soft_shoes = 5 })
  T.near(s.areaMult, 1.2, 1e-9); T.near(s.critChance, 0.15, 1e-9); T.near(s.regen, 1.0, 1e-9)
  T.near(s.damageMult, 1.08, 1e-9); T.eq(s.armor, 4); T.near(s.speed, s0.speed * 1.30, 1e-9)
end,
passives_add_to_plinko_sums = function()
  local s = stats.compute({ damage = 0.10, area = 0.05 }, { house_edge = 1, weighted_felt = 1 })
  T.near(s.damageMult, 1.18, 1e-9); T.near(s.areaMult, 1.15, 1e-9)
end,
eight_passives_five_slots = function()
  local n = 0; for _, d in pairs(require("data.passives")) do n = n + 1; T.eq(d.maxLevel, 5) end
  T.eq(n, 8); T.eq(require("data.balance").passiveSlots, 5); T.eq(require("data.balance").weaponSlots.max, 3)
end,
```

- [ ] **Step 2: Run** `luajit tests/run.lua stats` — Expected: the three new tests FAIL (nil fields).
- [ ] **Step 3: Implement.** Passive per-level values from the spec table (fireRate 0.08, area 0.10, crit 0.05, regen 0.2, magnet 0.25, damage 0.08, armor 1, speed 0.06). In `stats.compute`, passive bonuses of `damage`, `area`, `speed` join the same sum as upgrades/relics (`g(k) + bonus[k]`); `critChance = bonus.crit`, `regen = bonus.regen`, `armor = bonus.armor`. Descs copy the spec's "Per level" column.
- [ ] **Step 4: Run** `luajit tests/run.lua` — Expected: all pass except (a) `tests/test_deal.lua`'s one-slot tests (`passive_slot_limit`, `test_deal_fallbacks_when_maxed`), fixed in Task 3, and (b) `test_sprites.every_loadout_item_has_an_icon_sprite`, which fails until Task 7 draws the new icons. Note both in the ledger; don't delete them.
- [ ] **Step 5: Commit** `feat(6c): eight passives, five passive slots, crit/regen/armor stats`.

### Task 2: Armor and regen on the player

**Files:**
- Modify: `src/run/player.lua`, `src/scenes/run.lua` (`run:recompute`, `run:update`)
- Test: `tests/test_player_stats.lua` (create)

**Interfaces:**
- Consumes: `stats.armor`, `stats.regen` (Task 1).
- Produces: `player.hurt(p, dmg, god)` subtracts `p.armor or 0` (result ≥ 1); `player.regen(p, dt)` adds `p.regen * dt`, capped at `p.maxHp`; `run:recompute` sets `p.armor, p.regen`.

- [ ] **Step 1: Write the failing tests:**

```lua
armor_softens_every_hit = function()
  local p = player.new({ maxHp = 100, speed = 100 }); p.armor = 4
  player.hurt(p, 10); T.eq(p.hp, 94)
end,
armor_never_below_one = function() -- Review Focus 4
  local p = player.new({ maxHp = 100, speed = 100 }); p.armor = 5
  player.hurt(p, 1); T.eq(p.hp, 99)
end,
regen_heals_up_to_max = function()
  local p = player.new({ maxHp = 100, speed = 100 }); p.hp, p.regen = 98, 1
  player.regen(p, 1.5); T.near(p.hp, 99.5, 1e-9); player.regen(p, 5); T.eq(p.hp, 100)
end,
```

`player.hurt` plays a sound through `src.audio.bus`, which already loads headless (the card-pick tests use it).
- [ ] **Step 2: Run** `luajit tests/run.lua player_stats` — Expected: FAIL.
- [ ] **Step 3: Implement** in `src/run/player.lua`; in `run:update`, call `player.regen(p, dt)` right after `player.update(p, dt)` (that line is only reached while the run is live: picks, chests and pause return earlier).
- [ ] **Step 4: Run** `luajit tests/run.lua` — Expected: PASS (apart from Task 3's noted deal tests).
- [ ] **Step 5: Commit** `feat(6c): armor and regen`.

### Task 3: The deal — five slots, the weapon card always offered, partner hints

**Files:**
- Modify: `src/game/deal.lua`, `data/weapons.lua` (only the `evolution.passive` field per weapon here; the rest in Task 4)
- Test: `tests/test_deal.lua` (update the `passiveSlots == 1` assumptions, add new tests)

**Interfaces:**
- Produces: deal state gains `evolved = false` and `passiveOrder = {}` (ids in the order taken; `deal.apply` appends a passive's id the first time it's taken). Cards gain `partner` (the run weapon's icon) on passive cards whose id is `weapons[state.weaponId].evolution.passive`.
- Produces: `deal.draw(state, rng)` → 3 cards: the weapon card at a random position while `deal.candidates` has it, the other spots random distinct passive candidates, fallbacks only when fewer than 3 candidates.
- Produces: `deal.canEvolve(state) -> bool`: `not state.evolved and state.weaponLevel >= maxLevel and (state.passives[partner] or 0) >= 1`.
- Partners: deck → `sleight_of_hand`, dice → `weighted_felt`, coin → `lucky_streak`, aura → `comp_drinks`.

- [ ] **Step 1: Write the failing tests:**

```lua
weapon_card_always_offered = function()
  for seed = 1, 200 do
    local st = deal.newState(3, "deck"); local r = seededRng(seed) -- the tests' global seeded rng helper
    local found = 0; for _, c in ipairs(deal.draw(st, r)) do if c.kind == "weapon" then found = found + 1 end end
    T.eq(found, 1)
  end
end,
five_passive_slots_then_only_upgrades = function() -- Review Focus 2
  local st = deal.newState(8, "deck")
  for _, id in ipairs({ "sleight_of_hand", "weighted_felt", "lucky_streak", "comp_drinks", "house_edge" }) do st.passives[id] = 1 end
  for _, c in ipairs(deal.candidates(st)) do T.ok(st.passives[c.id], "offered a sixth passive: " .. c.id) end
end,
maxed_weapon_and_passives_fall_back = function()
  local st = deal.newState(8, "deck")
  for _, id in ipairs({ "sleight_of_hand", "weighted_felt", "lucky_streak", "comp_drinks", "house_edge" }) do st.passives[id] = 5 end
  for _, c in ipairs(deal.draw(st, seededRng(1))) do T.eq(c.kind, "fallback") end
end,
partner_card_carries_the_weapon_icon = function()
  local st = deal.newState(1, "dice")
  for _, c in ipairs(deal.candidates(st)) do
    if c.id == "weighted_felt" then T.eq(c.partner, "icon_dice") elseif c.kind == "passive" then T.eq(c.partner, nil) end
  end
end,
can_evolve_needs_max_and_partner = function()
  local st = deal.newState(7, "deck"); st.passives.sleight_of_hand = 1
  T.eq(deal.canEvolve(st), false)
  st.weaponLevel = 8; T.eq(deal.canEvolve(st), true)
  st.passives.sleight_of_hand = nil; T.eq(deal.canEvolve(st), false)
  st.passives.sleight_of_hand = 2; st.evolved = true; T.eq(deal.canEvolve(st), false)
end,
```

- [ ] **Step 2: Run** `luajit tests/run.lua deal` — Expected: new tests FAIL; fix the old tests that assumed one passive slot so they describe five.
- [ ] **Step 3: Implement** in `src/game/deal.lua`; add `evolution = { passive = "<id>" }` to each weapon in `data/weapons.lua`.
- [ ] **Step 4: Run** `luajit tests/run.lua` — Expected: PASS.
- [ ] **Step 5: Commit** `feat(6c): five passive slots in the deal, the weapon card always offered`.

### Task 4: Evolution data, evolved stats, and the chest

**Files:**
- Modify: `data/weapons.lua`, `src/game/weapon_stats.lua`, `src/game/chest.lua`, `src/scenes/run.lua` (`run:recompute` passes `self.deal.evolved`)
- Test: `tests/test_evolution.lua` (create), `tests/test_chest.lua` (extend)

**Interfaces:**
- Produces: `weapons[id].evolution = { passive, name, icon, set = {...}, mult = {...} }`:
  - deck: `name = "Stacked Deck", icon = "icon_stacked_deck", set = { ring = 12, pierce = 5 }`
  - dice: `name = "Snake Eyes", icon = "icon_snake_eyes", set = { minRoll = 4, splits = 2, splitDelay = 0.15, splitDist = 20, splitScale = 0.5 }`
  - coin: `name = "Double Eagle", icon = "icon_double_eagle", set = { flip = 1, lifetime = 2.5, endless = true }`
  - aura: `name = "Wheel of Fortune", icon = "icon_wheel", set = { healChance = 0.05, heal = 1 }, mult = { radius = 2, spin = 1.5 }`
- Produces: `weapon_stats.compute(id, level, s, evolved)`: when `evolved`, after the normal computation copy `set` fields onto `w` and multiply `w[k]` by each `mult[k]`; `w.evolved = true`; `w.crit = s.critChance or 0` always.
- Produces: `chest.open(state, rng)` result gains `evolution = { from = <weapon name>, to = <evolution name>, icon = <evolution icon> }` (or nil); it sets `state.evolved = true` before rolling the level-ups.

- [ ] **Step 1: Write the failing tests:**

```lua
-- tests/test_evolution.lua
evolved_deck_throws_a_ring = function()
  local s = require("src.game.stats").compute({}, {})
  local w = ws.compute("deck", 8, s, true); T.eq(w.ring, 12); T.eq(w.pierce, 5); T.ok(w.evolved)
  T.eq(ws.compute("deck", 8, s, false).ring, nil)
end,
evolved_aura_doubles_its_ring = function()
  local s = require("src.game.stats").compute({}, {})
  local a, b = ws.compute("aura", 8, s, false), ws.compute("aura", 8, s, true)
  T.near(b.radius, a.radius * 2, 1e-9); T.near(b.spin, a.spin * 1.5, 1e-9); T.eq(b.healChance, 0.05)
end,
every_weapon_has_an_evolution = function()
  for _, id in ipairs(require("data.weapons").order) do
    local e = require("data.weapons")[id].evolution
    T.ok(e and e.name and e.icon and require("data.passives")[e.passive], id)
  end
end,
-- tests/test_chest.lua
chest_evolves_when_it_can = function()
  local st = deal.newState(8, "deck"); st.passives.sleight_of_hand = 1
  local r = chest.open(st, seededRng(3))
  T.eq(r.evolution.to, "Stacked Deck"); T.ok(st.evolved)
  T.eq(chest.open(st, seededRng(4)).evolution, nil) -- only once
end,
chest_without_partner_is_normal = function()
  local st = deal.newState(8, "deck")
  T.eq(chest.open(st, seededRng(3)).evolution, nil); T.eq(st.evolved, false)
end,
evolution_with_nothing_else_to_level = function() -- Review Focus 3
  local st = deal.newState(8, "deck")
  for _, id in ipairs({ "sleight_of_hand", "weighted_felt", "lucky_streak", "comp_drinks", "house_edge" }) do st.passives[id] = 5 end
  local r = chest.open(st, seededRng(5))
  T.ok(r.evolution); T.eq(#r.lines, 0); T.eq(r.fallback, r.count)
end,
start_at_max_level_evolves_on_first_chest = function() -- Review Focus 1
  local st = deal.newState(8, "coin"); st.passives.lucky_streak = 1
  for _, c in ipairs(deal.draw(st, seededRng(2))) do T.ok(c.kind ~= "weapon") end
  T.eq(chest.open(st, seededRng(2)).evolution.to, "Double Eagle")
end,
```

- [ ] **Step 2: Run** `luajit tests/run.lua evolution` and `luajit tests/run.lua chest` — Expected: FAIL.
- [ ] **Step 3: Implement**; `run:recompute` calls `weapon_stats.compute(self.deal.weaponId, self.deal.weaponLevel, self.stats, self.deal.evolved)`. `run:closeChest` already recomputes.
- [ ] **Step 4: Run** `luajit tests/run.lua` — Expected: PASS.
- [ ] **Step 5: Commit** `feat(6c): evolution data, evolved weapon stats, chests evolve`.

### Task 5: Crits, and the four evolved behaviours

**Files:**
- Create: `src/game/crit.lua`
- Modify: `src/run/projectiles.lua` (deck), `src/run/weapons/dice.lua`, `src/run/weapons/coin.lua`, `src/run/weapons/aura.lua`, `src/game/aim.lua` (ring helper)
- Test: `tests/test_crit.lua` (create), `tests/test_new_weapons.lua` (extend)

**Interfaces:**
- Consumes: `w.crit`, and Task 4's `set` fields on `w`.
- Produces: `crit.apply(damage, chance, rng, already) -> damage, didCrit` (doubles when `not already and rng() < chance`).
- Produces: `aim.ring(base, i, n) -> angle` = `base + (i - 1) * 2π / n`.
- Produces: `dice.roll(rng, minRoll)` → an integer in `[minRoll or 1, 6]`.
- Behaviour per spec: deck fires `w.ring` cards on `aim.ring` angles when `w.ring` is set (else the fan); dice roll ≥ `w.minRoll` and, when `w.splits`, queue `w.splits` follow-up blasts `w.splitDelay` s later at `w.splitDist` px in random directions with radius and damage × `w.splitScale` (the follow-ups don't split again); coin with `w.endless` keeps retargeting the nearest enemy within `bounceRange` until its life ends instead of stopping at `bounces`; aura hits heal the player `w.heal` HP (capped at max HP) with probability `w.healChance`. Every weapon's hit applies `crit.apply(dmg, w.crit, rng, flipped)` just before `mgr:hit` (coin passes `flipped`; the others pass nil).

- [ ] **Step 1: Write the failing tests:**

```lua
-- tests/test_crit.lua
crit_doubles_on_the_roll = function()
  T.eq(crit.apply(10, 0.5, function() return 0.2 end), 20); T.eq(crit.apply(10, 0.5, function() return 0.7 end), 10)
end,
crit_and_flip_double_once = function() T.eq(crit.apply(20, 1, function() return 0 end, true), 20) end,
-- tests/test_new_weapons.lua
snake_eyes_roll_four_to_six = function()
  for i = 0, 99 do local v = dice.roll(function() return i / 100 end, 4); T.ok(v >= 4 and v <= 6) end
  T.eq(dice.roll(function() return 0 end), 1)
end,
ring_spreads_evenly = function()
  T.near(aim.ring(0, 1, 12), 0, 1e-9); T.near(aim.ring(0, 4, 12), math.pi / 2, 1e-9)
end,
```

- [ ] **Step 2: Run** `luajit tests/run.lua crit` and `luajit tests/run.lua new_weapons` — Expected: FAIL.
- [ ] **Step 3: Implement** the helpers, then the runtime behaviours (draw split blasts like normal blasts; no new art needed).
- [ ] **Step 4: Run** `luajit tests/run.lua` — Expected: PASS. Then play-check each evolution with a temporary local edit of `run:enter` (`self.deal.weaponLevel, self.deal.evolved = 8, true`) for each weapon via `--scene run --shot 8 evo_<id>.png --keys return` after setting `Game.save.startWeapon` in the same temporary edit; look at the four screenshots; revert the temporary edit before committing.
- [ ] **Step 5: Commit** `feat(6c): crits and the evolved weapons`.

### Task 6: The chest shows the evolution

**Files:**
- Modify: `src/run/chest_screen.lua`, `src/scenes/run.lua` (`run:chestEvent`), `data/sfx.lua`
- Test: `tests/test_chest_screen.lua` (extend)

**Interfaces:**
- Consumes: `result.evolution` (Task 4).
- Produces: when `result.evolution`, `rows[1] = { title = from .. " → " .. to, icon = evolution.icon, evolution = true }`; the first "line" event for that row is `"evolve"` instead of `"line"`; celebration before the first line is at least the 5-chip one (`CELEBRATE[5]`).
- Produces: sfx `evolve` in `data/sfx.lua` (longer and lower than `plinko_jackpot`: a rising arpeggio plus a low note), played on `"evolve"` with `juice.freeze(0.12)`, `juice.shake(7, 0.7)`, `self.flashT = 0.15`, `bus.duck(1.6)`.

- [ ] **Step 1: Write the failing tests:**

```lua
evolution_is_the_first_row = function()
  local s = cs.new({ count = 1, lines = { { title = "Weighted Felt", icon = "icon_felt", level = "Lv 1 > 2" } }, fallback = 0,
    evolution = { from = "Dice Bombs", to = "Snake Eyes", icon = "icon_snake_eyes" } })
  T.ok(s.rows[1].evolution); T.eq(#s.rows, 2)
end,
evolution_row_fires_evolve = function()
  local s = cs.new({ count = 1, lines = {}, fallback = 0, evolution = { from = "Deck of Cards", to = "Stacked Deck", icon = "icon_stacked_deck" } })
  local seen; for _ = 1, 600 do local ev = cs.update(s, 1 / 60); if ev == "evolve" then seen = true end end
  T.ok(seen)
end,
```

- [ ] **Step 2: Run** `luajit tests/run.lua chest_screen` — Expected: FAIL.
- [ ] **Step 3: Implement**; draw the evolution row in gold with the new icon, slightly larger than the others, with light rays behind it (reuse the 3-chip rays).
- [ ] **Step 4: Run** `luajit tests/run.lua` — Expected: PASS. Screenshot: temporarily start the deck at 8 with `sleight_of_hand = 1` in `run:enter`, run `--scene run --at lairchest --shot 6 chest_evo.png --keys return`; check the row; revert.
- [ ] **Step 5: Commit** `feat(6c): chests celebrate the evolution`.

### Task 7: Icons

**Files:**
- Modify: `data/sprites.lua`
- Test: `tests/test_sprites.lua`

**Interfaces:**
- Produces: 16×16 pixel maps `icon_felt, icon_streak, icon_drinks, icon_edge, icon_vest, icon_shoes, icon_stacked_deck, icon_snake_eyes, icon_double_eagle, icon_wheel, icon_lock` (palette letters only, `.` transparent).
- Icon ideas (builder's call on pixels): felt = a green felt square with a die; streak = a four-leaf clover with a 2×; drinks = a cocktail glass; edge = a house with a spade; vest = a black vest with gold buttons; shoes = a pair of shoes with speed lines; stacked deck = a fanned ring of card backs; snake eyes = two dice showing one pip; double eagle = a gold coin with an eagle; wheel = a roulette wheel with a gold rim; lock = a gold padlock.

- [ ] **Step 1: Write the failing test:** add each new icon to `expected` at size 16, and restore `every_loadout_item_has_an_icon_sprite` to check all eight passives and all four evolution icons exist.
- [ ] **Step 2: Run** `luajit tests/run.lua sprites` — Expected: FAIL.
- [ ] **Step 3: Draw the maps.** Render a contact sheet (as the scratchpad `render.py` does) and look at it before committing.
- [ ] **Step 4: Run** `luajit tests/run.lua` — Expected: PASS.
- [ ] **Step 5: Commit** `feat(6c): passive, evolution and lock icons`.

### Task 8: The loadout — two rows, locked weapon slots, EVO

**Files:**
- Modify: `src/ui/loadout.lua`, `src/run/hud.lua`, `src/run/pause.lua`
- Test: `tests/test_loadout.lua` (create)

**Interfaces:**
- Consumes: `balance.weaponSlots`, `balance.passiveSlots`, `deal.evolved`, `weapons[id].evolution.icon`.
- Produces: `loadout.layout(deal, x, bottomY) -> { weapons = { {x, y, item|nil, locked = bool}... }, passives = { {x, y, item|nil}... } }`. Weapon row above the passive row; slots 22 px with 4 px gaps; rows 4 px apart; `bottomY` is the passive row's bottom edge. Passives in `deal.passiveOrder` (Task 3).
- Produces: `loadout.slotFor(deal, card) -> cx, cy` (HUD position: `x = 8`, `bottomY = 352`): the weapon slot for a weapon card, the passive's own slot if owned, else the next free passive slot.
- Produces: `loadout.draw(x, bottomY, deal) -> w, h`. Weapon frames gold, passive frames purple, empty slots dim frames, locked slots dark with `icon_lock`; an evolved weapon shows its evolution icon, a slow gold glow behind it and "EVO" in place of the level.
- `hud.slotFlash(x, y)` flashes the slot a pick landed in (`run:openDeal`'s onPick and `run:closeChest` pass the slot; with no argument it flashes the weapon slot). `pause.lua` draws the same two rows.

- [ ] **Step 1: Write the failing tests:**

```lua
two_rows_with_locked_weapon_slots = function()
  local st = deal.newState(3, "deck")
  local L = loadout.layout(st, 8, 352)
  T.eq(#L.weapons, 3); T.eq(#L.passives, 5)
  T.ok(L.weapons[1].item and not L.weapons[1].locked); T.ok(L.weapons[2].locked and L.weapons[3].locked)
  T.ok(L.weapons[1].y < L.passives[1].y)
end,
evolved_weapon_shows_evo = function()
  local st = deal.newState(8, "dice"); st.evolved = true
  local it = loadout.layout(st, 8, 352).weapons[1].item
  T.eq(it.icon, "icon_snake_eyes"); T.eq(it.level, "EVO")
end,
new_passive_lands_in_next_free_slot = function()
  local st = deal.newState(1, "deck")
  deal.apply(st, { kind = "passive", id = "house_edge" }); deal.apply(st, { kind = "passive", id = "soft_shoes" })
  local L = loadout.layout(st, 8, 352)
  local x, y = loadout.slotFor(st, { kind = "passive", id = "comp_drinks" })
  T.eq(x, L.passives[3].x + 11); T.eq(y, L.passives[3].y + 11)
  x = loadout.slotFor(st, { kind = "passive", id = "house_edge" }); T.eq(x, L.passives[1].x + 11)
end,
```

- [ ] **Step 2: Run** `luajit tests/run.lua loadout` — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `luajit tests/run.lua` — Expected: PASS. Screenshots: the HUD in a run (`--scene run --shot 6 hud.png --keys return`) and the pause menu (add `escape` to the keys); check the rows fit and don't cover the power-up list.
- [ ] **Step 5: Commit** `feat(6c): the loadout shows weapon and passive rows, locked slots and EVO`.

### Task 9: Cards — weapon and passive looks, partner hint, fly to the right slot

**Files:**
- Modify: `src/run/card_pick.lua`, `src/scenes/run.lua` (`run:openDeal`)
- Test: `tests/test_card_anim.lua` (extend)

**Interfaces:**
- Consumes: card `kind`, `partner` (Task 3); `loadout.slotFor(deal, card)` (Task 8).
- Produces: `card_pick.new(cards, onPick, target)` where `target(card) -> x, y` is the screen centre of the slot the card goes to (default: the old fixed point `19, 341`). `card_pick.flyTarget(cp) -> x, y`.
- Look: weapon cards gold border (`y`) and a "WEAPON" tag; passive cards purple border (`P`) and a "PASSIVE" tag; a card with `partner` draws that icon in its top-right corner on a small dark plate; fallback cards unchanged.

- [ ] **Step 1: Write the failing test:**

```lua
picked_card_flies_to_its_slot = function() -- Review Focus 5
  local cp = card_pick.new({ { kind = "passive", id = "weighted_felt" } }, function() end, function(card) return 140, 330 end)
  local x, y = card_pick.flyTarget(cp); T.eq(x, 140); T.eq(y, 330)
end,
```

- [ ] **Step 2: Run** `luajit tests/run.lua card_anim` — Expected: FAIL.
- [ ] **Step 3: Implement**; `run:openDeal` passes `function(card) return loadout.slotFor(self.deal, card) end`.
- [ ] **Step 4: Run** `luajit tests/run.lua` — Expected: PASS. Screenshot a deal (`--scene run --shot 9 deal.png --keys return` once a pick is owed; if none by 9 s, use `--haul` or a temporary `self.owed = 1`), check borders, tags and the partner icon; revert anything temporary.
- [ ] **Step 5: Commit** `feat(6c): weapon and passive cards look different`.

### Task 10: Final check

- [ ] **Step 1:** `luajit tests/run.lua` — Expected: all pass; record the count.
- [ ] **Step 2:** Screenshots of: a deal with a partner passive, the HUD with a few passives, an evolution chest, and one evolved weapon firing. Look at each.
- [ ] **Step 3:** Update `docs/superpowers/roadmap.md`: move 6c to Done.
- [ ] **Step 4:** Commit `docs: 6c done`, push, open a PR against `main` (after PR #13 merges; until then, against `feature/casino-art`), call `mcp__ccd_pr__get_status`.
